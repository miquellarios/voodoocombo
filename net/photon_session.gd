extends Node

## Adaptador inicial del SDK Fusion. El transporte activo sigue siendo Net hasta migrar
## RPC, sala y simulación; este nodo prepara la conexión y las salas Photon.

const APP_ID := "b710be72-fcb5-4d77-894b-a8a692dfd56d"
const REGION := "eu"
const APP_VERSION := "0.24.0-fusion1"
const ROOM_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const ROOM_CODE_LENGTH := 6

signal connected_to_photon
signal disconnected_from_photon
signal room_joined(code: String, is_host: bool)
signal room_left
signal connection_failed(reason: String)

var _fusion: Object
var _connected := false
var _pending_action := ""
var _pending_code := ""
var room_code := ""
var is_host := false

func _ready() -> void:
	if not Engine.has_singleton("Fusion"):
		push_error("Fusion GDExtension no está cargada. Instala addons/fusion desde el SDK oficial.")
		return
	_fusion = Engine.get_singleton("Fusion")
	_fusion.set_app_id(APP_ID)
	_fusion.connected_to_photon.connect(_on_connected)
	_fusion.disconnected_from_photon.connect(_on_disconnected)
	_fusion.connection_failed.connect(_on_connection_failed)
	_fusion.room_joined.connect(_on_room_joined)
	_fusion.room_left.connect(_on_room_left)

func is_available() -> bool:
	return _fusion != null

func connect_to_photon() -> void:
	if _fusion == null:
		connection_failed.emit("fusion_missing")
		return
	if bool(_fusion.is_connected_to_photon()):
		_connected = true
		connected_to_photon.emit()
		_run_pending_action()
		return
	if int(_fusion.get_connection_status()) != 0:
		return
	var user_id := str(FirebaseAccount.uid)
	if user_id.is_empty(): user_id = "guest-%08x" % randi()
	_fusion.connect_to_photon(user_id, REGION, APP_VERSION)

func create_room() -> String:
	room_code = _new_room_code()
	_pending_action = "create"
	_pending_code = room_code
	connect_to_photon()
	return room_code

func join_room(code: String) -> void:
	var normalized := code.strip_edges().to_upper()
	if normalized.length() != ROOM_CODE_LENGTH or not _is_valid_room_code(normalized):
		connection_failed.emit("room_invalid_code")
		return
	_pending_action = "join"
	_pending_code = normalized
	connect_to_photon()

func leave_room() -> void:
	if _fusion != null and bool(_fusion.is_in_room()):
		_fusion.leave_room()
	else:
		room_code = ""
		is_host = false

func _run_pending_action() -> void:
	if not _connected or _pending_action.is_empty(): return
	var action := _pending_action
	var code := _pending_code
	_pending_action = ""
	_pending_code = ""
	if action == "create":
		var options: Object = ClassDB.instantiate("FusionRoomOptions")
		options.set("max_players", 4)
		options.set("is_visible", false)
		options.set("is_open", true)
		options.set("custom_properties", {"version": APP_VERSION})
		_fusion.create_room(code, options)
	else:
		_fusion.join_room(code)

func _on_connected() -> void:
	_connected = true
	connected_to_photon.emit()
	_run_pending_action()

func _on_disconnected() -> void:
	_connected = false
	room_code = ""
	is_host = false
	disconnected_from_photon.emit()

func _on_connection_failed(reason: String) -> void:
	_connected = false
	_pending_action = ""
	_pending_code = ""
	connection_failed.emit(reason)

func _on_room_joined() -> void:
	var room: Object = _fusion.get_room()
	if room == null:
		connection_failed.emit("room_state_missing")
		return
	room_code = str(room.get("room_name"))
	is_host = bool(_fusion.is_master_client())
	room_joined.emit(room_code, is_host)

func _on_room_left() -> void:
	room_code = ""
	is_host = false
	room_left.emit()

func _new_room_code() -> String:
	var code := ""
	for index in ROOM_CODE_LENGTH:
		code += ROOM_ALPHABET[randi_range(0, ROOM_ALPHABET.length() - 1)]
	return code

func _is_valid_room_code(code: String) -> bool:
	for character: String in code:
		if not ROOM_ALPHABET.contains(character): return false
	return true
