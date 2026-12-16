extends Node

# La clave identifica al cliente de Firebase. Los tokens de sesión se guardan por separado.
const API_KEY := "AIzaSyAISA-U2HN_kyssF2EEGI6oKnEsvco1TkI"
const PROJECT_ID := "voodoocombo-aaaa17fc"
const SESSION_PATH := "user://firebase-session.cfg"
const AUTH_URL := "https://identitytoolkit.googleapis.com/v1/accounts:"
const TOKEN_URL := "https://securetoken.googleapis.com/v1/token"
const GOOGLE_AUTH_URL := "https://accounts.google.com/o/oauth2/v2/auth"
const GOOGLE_TOKEN_URL := "https://oauth2.googleapis.com/token"
const GOOGLE_REDIRECT_PORT_MIN := 43000
const GOOGLE_REDIRECT_PORT_SPAN := 20000
const GOOGLE_AUTH_TIMEOUT_SECONDS := 180
const GOOGLE_AUTH_SCOPE := "openid email profile"

var uid := ""
var email := ""
var refresh_token := ""
var id_token := ""
var token_until := 0
var busy := false
var dirty := false
var revision := 0
var retry_elapsed := 0.0

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) == OK:
		uid = str(config.get_value("session", "uid", ""))
		email = str(config.get_value("session", "email", ""))
		refresh_token = str(config.get_value("session", "refresh_token", ""))
		dirty = bool(config.get_value("session", "dirty", false))
		if uid.is_empty() or refresh_token.is_empty(): _clear_session()
	Profile.profile_saved.connect(_on_profile_saved)

func _request(url: String, body: String, content_type: String, method: HTTPClient.Method = HTTPClient.METHOD_POST, bearer: String = "") -> Dictionary:
	var request := HTTPRequest.new()
	request.timeout = 20.0
	add_child(request)
	var headers := PackedStringArray(["Content-Type: " + content_type])
	if not bearer.is_empty(): headers.append("Authorization: Bearer " + bearer)
	var error := request.request(url, headers, method, body)
	if error != OK:
		request.queue_free()
		return {"ok": false, "error": "NETWORK"}
	var response: Array = await request.request_completed
	request.queue_free()
	if int(response[0]) != HTTPRequest.RESULT_SUCCESS: return {"ok": false, "error": "NETWORK"}
	var parsed: Variant = JSON.parse_string((response[3] as PackedByteArray).get_string_from_utf8())
	var data: Dictionary = parsed if parsed is Dictionary else {}
	var status := int(response[1])
	if status >= 200 and status < 300: return {"ok": true, "data": data}
	var details: Variant = data.get("error", {})
	var message := "HTTP_ERROR"
	if details is Dictionary:
		message = str(details.get("message", details.get("status", "HTTP_ERROR")))
	elif details is String:
		message = str(details)
	return {
		"ok": false,
		"error": message.get_slice(" : ", 0),
		"status": status,
		"detail": str(data.get("error_description", ""))
	}

func _auth(action: String, payload: Dictionary) -> Dictionary:
	return await _request(AUTH_URL + action + "?key=" + API_KEY, JSON.stringify(payload), "application/json")

func _store_session(data: Dictionary) -> void:
	uid = str(data.get("localId", data.get("user_id", "")))
	email = str(data.get("email", email))
	refresh_token = str(data.get("refreshToken", data.get("refresh_token", "")))
	id_token = str(data.get("idToken", data.get("id_token", "")))
	token_until = int(Time.get_unix_time_from_system()) + int(data.get("expiresIn", data.get("expires_in", 3600))) - 60
	_save_session()

func _save_session() -> void:
	var config := ConfigFile.new()
	config.set_value("session", "uid", uid)
	config.set_value("session", "email", email)
	config.set_value("session", "refresh_token", refresh_token)
	config.set_value("session", "dirty", dirty)
	config.save(SESSION_PATH)

func _clear_session() -> void:
	uid = ""
	email = ""
	refresh_token = ""
	id_token = ""
	token_until = 0
	if FileAccess.file_exists(SESSION_PATH): DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION_PATH))

func _ensure_token() -> bool:
	if not id_token.is_empty() and int(Time.get_unix_time_from_system()) < token_until: return true
	if refresh_token.is_empty(): return false
	var body := "grant_type=refresh_token&refresh_token=" + refresh_token.uri_encode()
	var result := await _request(TOKEN_URL + "?key=" + API_KEY, body, "application/x-www-form-urlencoded")
	if not result.ok: return false
	_store_session(result.data)
	return not id_token.is_empty()

func _finish(result: Dictionary) -> Dictionary:
	busy = false
	if not uid.is_empty(): _save_session()
	if dirty: _flush_profile.call_deferred()
	return result

func start_guest() -> Dictionary:
	if busy: return {"ok": false, "error": "BUSY"}
	if not uid.is_empty(): return {"ok": false, "error": "SESSION_EXISTS"}
	busy = true
	var result := await _auth("signUp", {"returnSecureToken": true})
	if result.ok:
		email = ""
		_store_session(result.data)
		dirty = true
	return _finish(result)

func register(address: String, password: String) -> Dictionary:
	if busy: return {"ok": false, "error": "BUSY"}
	if not email.is_empty(): return {"ok": false, "error": "SESSION_EXISTS"}
	busy = true
	var payload := {"email": address, "password": password, "returnSecureToken": true}
	if not uid.is_empty():
		if not await _ensure_token(): return _finish({"ok": false, "error": "SESSION_EXPIRED"})
		payload["idToken"] = id_token
	var result := await _auth("signUp", payload)
	if result.ok:
		email = address
		_store_session(result.data)
		dirty = true
	return _finish(result)

func sign_in(address: String, password: String) -> Dictionary:
	if busy: return {"ok": false, "error": "BUSY"}
	busy = true
	var result := await _auth("signInWithPassword", {"email": address, "password": password, "returnSecureToken": true})
	if not result.ok: return _finish(result)
	var account: Dictionary = result.data
	var profile_result := await _read_profile(str(account.localId), str(account.idToken))
	if not profile_result.ok: return _finish(profile_result)
	if profile_result.exists:
		if not Profile.apply_cloud_profile(profile_result.profile): return _finish({"ok": false, "error": "PROFILE_INVALID"})
	else:
		dirty = true
	email = address
	_store_session(account)
	return _finish({"ok": true})

## Inicia sesión con Google en el navegador del sistema y devuelve el perfil a Firebase.
## Si hay un invitado activo, primero vincula Google para conservar el mismo UID.
func sign_in_with_google() -> Dictionary:
	if busy: return {"ok": false, "error": "BUSY"}
	var client_id := str(ProjectSettings.get_setting("firebase/google_oauth_client_id", "")).strip_edges()
	if client_id.is_empty(): return {"ok": false, "error": "GOOGLE_NOT_CONFIGURED"}
	var client_secret := str(ProjectSettings.get_setting("firebase/google_oauth_client_secret", "")).strip_edges()
	if client_secret.is_empty():
		return {"ok": false, "error": "GOOGLE_CLIENT_SECRET_MISSING", "detail": "Esta compilación no incluye el secreto OAuth de escritorio."}
	busy = true
	var oauth_result: Dictionary = await _google_authorize(client_id, client_secret)
	if not oauth_result.ok:
		_reply_google_callback(oauth_result, false)
		return _finish(oauth_result)
	if not uid.is_empty() and not await _ensure_token():
		_reply_google_callback(oauth_result, false)
		return _finish({"ok": false, "error": "SESSION_EXPIRED"})

	var link_to_current := not uid.is_empty()
	var result: Dictionary = await _google_firebase_sign_in(str(oauth_result.access_token), str(oauth_result.request_uri), link_to_current)
	if not result.ok and link_to_current and str(result.get("error", "")).begins_with("FEDERATED_USER_ID_ALREADY_LINKED"):
		# Si esa cuenta Google ya existe, inicia sesión en ella y conserva una copia local
		# al sustituir el perfil, igual que hace el acceso con correo y contraseña.
		result = await _google_firebase_sign_in(str(oauth_result.access_token), str(oauth_result.request_uri), false)
	if not result.ok:
		_reply_google_callback(oauth_result, false)
		return _finish(result)

	var account: Dictionary = result.data
	var next_uid := str(account.get("localId", ""))
	if next_uid.is_empty():
		_reply_google_callback(oauth_result, false)
		return _finish({"ok": false, "error": "GOOGLE_PROFILE_INVALID"})
	if next_uid != uid:
		var profile_result := await _read_profile(next_uid, str(account.get("idToken", "")))
		if not profile_result.ok:
			_reply_google_callback(oauth_result, false)
			return _finish(profile_result)
		if profile_result.exists:
			if not Profile.apply_cloud_profile(profile_result.profile):
				_reply_google_callback(oauth_result, false)
				return _finish({"ok": false, "error": "PROFILE_INVALID"})
		else:
			dirty = true
	email = str(account.get("email", email))
	_store_session(account)
	_reply_google_callback(oauth_result, true)
	return _finish({"ok": true})

func _google_firebase_sign_in(access_token: String, request_uri: String, link_current_user: bool) -> Dictionary:
	var post_body := "access_token=" + access_token.uri_encode() + "&providerId=google.com"
	var payload := {"postBody": post_body, "requestUri": request_uri, "returnIdpCredential": true, "returnSecureToken": true}
	if link_current_user: payload["idToken"] = id_token
	return await _auth("signInWithIdp", payload)

func _google_authorize(client_id: String, client_secret: String) -> Dictionary:
	var crypto := Crypto.new()
	var state := _base64url(crypto.generate_random_bytes(32))
	var verifier := _base64url(crypto.generate_random_bytes(48))
	var hash_context := HashingContext.new()
	if hash_context.start(HashingContext.HASH_SHA256) != OK: return {"ok": false, "error": "GOOGLE_AUTH_FAILED"}
	if hash_context.update(verifier.to_utf8_buffer()) != OK: return {"ok": false, "error": "GOOGLE_AUTH_FAILED"}
	var challenge := _base64url(hash_context.finish())

	var server := TCPServer.new()
	var port := _listen_google_callback(server, crypto)
	if port < 0: return {"ok": false, "error": "GOOGLE_CALLBACK_FAILED"}
	var redirect_uri := "http://127.0.0.1:%d" % port
	var query := _url_query({
		"client_id": client_id,
		"redirect_uri": redirect_uri,
		"response_type": "code",
		"scope": GOOGLE_AUTH_SCOPE,
		"state": state,
		"code_challenge": challenge,
		"code_challenge_method": "S256",
		"access_type": "online"
	})
	var open_error := OS.shell_open(GOOGLE_AUTH_URL + "?" + query)
	if open_error != OK:
		server.stop()
		return {"ok": false, "error": "GOOGLE_BROWSER_FAILED"}

	var authorization_code := ""
	var authorization_error := ""
	var callback_peer: StreamPeerTCP
	var deadline := Time.get_ticks_msec() + GOOGLE_AUTH_TIMEOUT_SECONDS * 1000
	while Time.get_ticks_msec() < deadline and authorization_code.is_empty() and authorization_error.is_empty():
		if server.is_connection_available():
			var peer := server.take_connection()
			var callback := await _read_google_callback(peer)
			if str(callback.get("state", "")) != state:
				_send_google_callback_page(peer, false)
				continue
			if not str(callback.get("error", "")).is_empty():
				var callback_error := str(callback.error)
				authorization_error = "GOOGLE_CANCELLED" if callback_error == "access_denied" else "GOOGLE_AUTH_FAILED: " + callback_error
				_send_google_callback_page(peer, false)
				continue
			authorization_code = str(callback.get("code", ""))
			if authorization_code.is_empty():
				_send_google_callback_page(peer, false)
				authorization_error = "GOOGLE_AUTH_FAILED"
			else:
				callback_peer = peer
			break
		await get_tree().create_timer(0.1).timeout
	server.stop()
	if not authorization_error.is_empty(): return {"ok": false, "error": authorization_error}
	if authorization_code.is_empty(): return {"ok": false, "error": "GOOGLE_TIMEOUT"}

	var token_body := _url_query({
		"client_id": client_id,
		"client_secret": client_secret,
		"code": authorization_code,
		"code_verifier": verifier,
		"grant_type": "authorization_code",
		"redirect_uri": redirect_uri
	})
	var token_result: Dictionary = await _request(GOOGLE_TOKEN_URL, token_body, "application/x-www-form-urlencoded")
	if not token_result.ok:
		var detail := str(token_result.get("error", ""))
		var description := str(token_result.get("detail", ""))
		if not description.is_empty(): detail += ": " + description
		return {"ok": false, "error": "GOOGLE_TOKEN_EXCHANGE_FAILED", "detail": detail, "http_status": int(token_result.get("status", 0)), "callback_peer": callback_peer}
	var access_token := str(token_result.data.get("access_token", ""))
	if access_token.is_empty(): return {"ok": false, "error": "GOOGLE_TOKEN_EXCHANGE_FAILED", "detail": "La respuesta OAuth no contenía access_token.", "callback_peer": callback_peer}
	return {"ok": true, "access_token": access_token, "redirect_uri": redirect_uri, "request_uri": "http://localhost", "callback_peer": callback_peer}

func _listen_google_callback(server: TCPServer, crypto: Crypto) -> int:
	for attempt in 32:
		var random_bytes := crypto.generate_random_bytes(4)
		var candidate := GOOGLE_REDIRECT_PORT_MIN + int(random_bytes.decode_u32(0) % GOOGLE_REDIRECT_PORT_SPAN)
		if server.listen(candidate, "127.0.0.1") == OK: return candidate
	return -1

func _read_google_callback(peer: StreamPeerTCP) -> Dictionary:
	var buffer := PackedByteArray()
	var deadline := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline:
		peer.poll()
		var available := peer.get_available_bytes()
		if available > 0:
			var read_result: Array = peer.get_data(mini(available, 16384))
			if int(read_result[0]) == OK: buffer.append_array(read_result[1] as PackedByteArray)
			if buffer.get_string_from_utf8().contains("\r\n\r\n"): break
		await get_tree().create_timer(0.05).timeout
	var request := buffer.get_string_from_utf8()
	var first_line := request.get_slice("\r\n", 0)
	var parts := first_line.split(" ", false)
	if parts.size() < 2 or str(parts[0]) != "GET": return {}
	var target := str(parts[1])
	var query_index := target.find("?")
	if query_index < 0: return {}
	var query := target.substr(query_index + 1).get_slice("#", 0)
	var values := {}
	for pair in query.split("&", false):
		var separator := pair.find("=")
		if separator < 0: values[pair.uri_decode()] = ""
		else: values[pair.substr(0, separator).uri_decode()] = pair.substr(separator + 1).uri_decode()
	return values

func _send_google_callback_page(peer: StreamPeerTCP, success: bool) -> void:
	var title := I18n.t("account_google_success") if success else I18n.t("account_google_failure_title")
	var message := I18n.t("account_google_success_hint") if success else I18n.t("account_google_failure_hint")
	var close_button := I18n.t("account_google_close_tab")
	var close_fallback := I18n.t("account_google_close_fallback")
	var body := """<!doctype html>
<html lang="%s"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>%s</title><style>
*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;background:#100a18;color:#f6eee0;font:18px system-ui,sans-serif;padding:24px}
main{width:min(560px,100%%);padding:40px 32px;text-align:center;background:#241838;border:2px solid #ff682b;border-radius:22px;box-shadow:0 18px 55px #0008}
.seal{margin:0 auto 20px;width:62px;height:62px;display:grid;place-items:center;background:#ff682b;border-radius:18px;color:#241838;font:700 28px Georgia,serif}
h1{font:700 clamp(25px,5vw,36px) Georgia,serif;margin:0 0 16px}p{line-height:1.55;color:#cfc4d8}
button{margin-top:16px;min-height:50px;padding:0 24px;border:0;border-radius:12px;background:#f5f0e8;color:#241838;font-size:17px;font-weight:700;cursor:pointer}
button:hover{background:#fff}#fallback{font-size:14px;color:#ffd18d;margin-top:18px}
</style></head><body><main><div class="seal">V</div><h1>%s</h1><p>%s</p><button id="close-tab" type="button">%s</button><p id="fallback" hidden>%s</p></main>
<script>document.getElementById('close-tab').addEventListener('click',function(){window.close();setTimeout(function(){if(!window.closed){document.getElementById('fallback').hidden=false;}},150);});</script></body></html>""" % [I18n.language, title, title, message, close_button, close_fallback]
	var bytes := body.to_utf8_buffer()
	var response := "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % bytes.size()
	peer.put_data(response.to_utf8_buffer())
	peer.put_data(bytes)
	peer.disconnect_from_host()

func _reply_google_callback(result: Dictionary, success: bool) -> void:
	var peer := result.get("callback_peer") as StreamPeerTCP
	if peer != null: _send_google_callback_page(peer, success)

func _url_query(values: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in values:
		parts.append(str(key).uri_encode() + "=" + str(values[key]).uri_encode())
	return "&".join(parts)

func _base64url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")

func sign_out() -> Dictionary:
	if busy: return {"ok": false, "error": "BUSY"}
	if not Profile.reset_for_guest(): return {"ok": false, "error": "PROFILE_INVALID"}
	_clear_session()
	dirty = false
	return {"ok": true}

func _on_profile_saved() -> void:
	revision += 1
	if uid.is_empty(): return
	dirty = true
	_save_session()
	_flush_profile.call_deferred()

func _flush_profile() -> void:
	if busy or not dirty or uid.is_empty(): return
	await sync_now()

func _process(delta: float) -> void:
	retry_elapsed += delta
	if retry_elapsed >= 30.0:
		retry_elapsed = 0.0
		if dirty and not busy and not uid.is_empty(): _flush_profile()

func sync_now() -> Dictionary:
	if busy: return {"ok": false, "error": "BUSY"}
	if uid.is_empty(): return {"ok": false, "error": "NO_SESSION"}
	var profile := Profile.cloud_profile()
	if not NicknameRules.is_valid(str(profile.nick)): return {"ok": false, "error": "PROFILE_INVALID"}
	busy = true
	var sent_revision := revision
	var result := {"ok": false, "error": "NETWORK"}
	if await _ensure_token():
		var fields := _encode_fields(profile)
		result = await _request(_document_url(uid), JSON.stringify({"fields": fields}), "application/json", HTTPClient.METHOD_PATCH, id_token)
		if result.ok and sent_revision == revision: dirty = false
	busy = false
	_save_session()
	if sent_revision != revision: _flush_profile.call_deferred()
	return result

func _document_url(user_id: String) -> String:
	return "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/profiles/%s" % [PROJECT_ID, user_id.uri_encode()]

func _read_profile(user_id: String, token: String) -> Dictionary:
	var result := await _request(_document_url(user_id), "", "application/json", HTTPClient.METHOD_GET, token)
	if not result.ok:
		if int(result.get("status", 0)) == 404: return {"ok": true, "exists": false}
		return result
	var fields: Variant = result.data.get("fields", {})
	if not fields is Dictionary: return {"ok": false, "error": "PROFILE_INVALID"}
	return {"ok": true, "exists": true, "profile": _decode_fields(fields)}

static func _encode_fields(data: Dictionary) -> Dictionary:
	var fields := {}
	for key in data: fields[str(key)] = _encode_value(data[key])
	return fields

static func _encode_value(value: Variant) -> Dictionary:
	if value is bool: return {"booleanValue": value}
	if value is int: return {"integerValue": str(value)}
	if value is String: return {"stringValue": value}
	if value is Dictionary: return {"mapValue": {"fields": _encode_fields(value)}}
	if value is Array:
		var values := []
		for item in value: values.append(_encode_value(item))
		return {"arrayValue": {"values": values}}
	return {"nullValue": null}

static func _decode_fields(fields: Dictionary) -> Dictionary:
	var data := {}
	for key in fields: data[key] = _decode_value(fields[key])
	return data

static func _decode_value(value: Dictionary) -> Variant:
	if value.has("integerValue"): return int(value.integerValue)
	if value.has("stringValue"): return str(value.stringValue)
	if value.has("booleanValue"): return bool(value.booleanValue)
	if value.has("mapValue"): return _decode_fields(value.mapValue.get("fields", {}))
	if value.has("arrayValue"):
		var items := []
		for item in value.arrayValue.get("values", []): items.append(_decode_value(item))
		return items
	return null
