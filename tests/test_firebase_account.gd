extends SceneTree

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func _run() -> void:
	var service: Node = root.get_node("FirebaseAccount")
	var original := {"schema_version": 1, "nick": "Tester", "xp": 42,
		"cosmetics": {"emotes": ["gg", "risa"]}, "wins": 2, "enabled": true}
	var fields: Dictionary = service.call("_encode_fields", original)
	var decoded: Dictionary = service.call("_decode_fields", fields)
	_check(decoded == original, "Firestore values must round-trip")
	var panel: CanvasLayer = load("res://ui/widgets/account_panel.gd").new()
	root.add_child(panel)
	_check(panel.get("email_field") != null and panel.get("password_field") != null, "Account form must be available")
	panel.queue_free()
	if "--live" in OS.get_cmdline_user_args(): await _test_live(service)
	if failures == 0: print("Firebase account tests passed")
	quit(0 if failures == 0 else 1)

func _test_live(service: Node) -> void:
	# Crea una cuenta temporal, prueba el vínculo y la elimina al terminar.
	var guest: Dictionary = await service.call("_auth", "signUp", {"returnSecureToken": true})
	_check(guest.ok, "Anonymous sign-up")
	if not guest.ok: return
	var token := str(guest.data.idToken)
	var address := "voodoo-test-%s@example.com" % Time.get_ticks_usec()
	var password := Crypto.new().generate_random_bytes(24).hex_encode()
	var linked: Dictionary = await service.call("_auth", "signUp", {"idToken": token,
		"email": address, "password": password, "returnSecureToken": true})
	_check(linked.ok, "Link email and password")
	if linked.ok:
		token = str(linked.data.idToken)
		_check(str(linked.data.localId) == str(guest.data.localId), "Linking must preserve UID")
		var login: Dictionary = await service.call("_auth", "signInWithPassword", {
			"email": address, "password": password, "returnSecureToken": true})
		_check(login.ok, "Email/password sign-in")
		if login.ok:
			token = str(login.data.idToken)
			var body := "grant_type=refresh_token&refresh_token=" + str(login.data.refreshToken).uri_encode()
			var refreshed: Dictionary = await service.call("_request",
				"https://securetoken.googleapis.com/v1/token?key=" + str(service.get_script().get_script_constant_map()["API_KEY"]),
				body, "application/x-www-form-urlencoded")
			_check(refreshed.ok, "Refresh Firebase session")
			if refreshed.ok: token = str(refreshed.data.id_token)
	var document_url: String = service.call("_document_url", str(guest.data.localId))
	var profile := {"schema_version": 1, "nick": "Tester", "character": "mago",
		"xp": 42, "games": 2, "wins": 1, "medals": {}, "cosmetics": {"emotes": ["gg"]}}
	var fields: Dictionary = service.call("_encode_fields", profile)
	var written: Dictionary = await service.call("_request", document_url,
		JSON.stringify({"fields": fields}), "application/json", HTTPClient.METHOD_PATCH, token)
	_check(written.ok, "Write own Firestore profile")
	if written.ok:
		var read: Dictionary = await service.call("_read_profile", str(guest.data.localId), token)
		_check(read.ok and read.exists and read.profile == profile, "Read own Firestore profile")
		var deleted: Dictionary = await service.call("_request", document_url, "", "application/json", HTTPClient.METHOD_DELETE, token)
		_check(deleted.ok, "Delete temporary Firestore profile")
	var removed: Dictionary = await service.call("_auth", "delete", {"idToken": token})
	_check(removed.ok, "Temporary account cleanup")
