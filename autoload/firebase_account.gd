extends Node

# La clave identifica al cliente de Firebase. Los tokens de sesión se guardan por separado.
const API_KEY := "AIzaSyAISA-U2HN_kyssF2EEGI6oKnEsvco1TkI"
const PROJECT_ID := "voodoocombo-aaaa17fc"
const SESSION_PATH := "user://firebase-session.cfg"
const AUTH_URL := "https://identitytoolkit.googleapis.com/v1/accounts:"
const TOKEN_URL := "https://securetoken.googleapis.com/v1/token"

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
	var message := str(details.get("message", "HTTP_ERROR")) if details is Dictionary else "HTTP_ERROR"
	return {"ok": false, "error": message.get_slice(" : ", 0), "status": status}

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
