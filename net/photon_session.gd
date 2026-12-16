extends Node

## Sesión Photon Fusion y puente con el protocolo de salas/partida existente en Net.

const REGION := "eu"
const APP_VERSION := "0.26.0-fusion1"
const ROOM_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const ROOM_CODE_LENGTH := GameConfig.ROOM_CODE_LENGTH

signal connected_to_photon
signal disconnected_from_photon
signal room_joined(code: String, is_host: bool)
signal room_left
signal connection_failed(reason: String)
signal player_left(player_id: int, is_inactive: bool)

var _fusion: Object
var _connected := false
var _pending_action := ""
var _pending_code := ""
var room_code := ""
var is_host := false
var in_room := false
var pending_mode := "voodoo"
var expected_room_leave := false
var _master_client_id := 0

func _ready() -> void:
	if not Engine.has_singleton("Fusion"):
		push_error("Fusion GDExtension no está cargada. Instala addons/fusion desde el SDK oficial.")
		return
	_fusion = Engine.get_singleton("Fusion")
	_fusion.connected_to_photon.connect(_on_connected)
	_fusion.disconnected_from_photon.connect(_on_disconnected)
	_fusion.connection_failed.connect(_on_connection_failed)
	_fusion.room_joined.connect(_on_room_joined)
	_fusion.room_left.connect(_on_room_left)
	_fusion.player_left.connect(func(player_id: int, is_inactive: bool): player_left.emit(player_id, is_inactive))
	_fusion.master_client_changed.connect(_on_master_client_changed)

func is_available() -> bool:
	return _fusion != null

func is_cloud_connected() -> bool:
	return _fusion != null and int(_fusion.get_connection_status()) in [2, 3, 4]

func local_player_id() -> int:
	return int(_fusion.get_local_player_id()) if _fusion != null and in_room else 0

func connect_to_photon() -> void:
	if _fusion == null:
		connection_failed.emit("fusion_missing")
		return
	if bool(_fusion.is_connected_to_photon()):
		_connected = true
		_run_pending_action()
		return
	if int(_fusion.get_connection_status()) != 0:
		return
	var user_id := str(FirebaseAccount.uid)
	if user_id.is_empty(): user_id = "guest-%08x" % randi()
	_fusion.call_deferred("connect_to_photon", user_id, REGION, APP_VERSION)

func create_room(mode: String = "voodoo") -> String:
	room_code = _new_room_code()
	pending_mode = mode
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
	expected_room_leave = true
	if is_host and in_room: Net.local_photon_request("leave", {})
	if _fusion != null and bool(_fusion.is_in_room()):
		_fusion.leave_room()
	else:
		room_code = ""
		is_host = false
		in_room = false

func disconnect_from_photon() -> void:
	if _fusion != null and int(_fusion.get_connection_status()) != 0:
		_fusion.disconnect_from_photon()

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
	var unexpected := in_room and not expected_room_leave
	_connected = false
	if unexpected:
		if _fusion != null: _fusion.unregister_broadcast_receiver(Net)
		Net.exit_photon_room()
		Net.disconnected.emit("server_lost")
	room_code = ""
	is_host = false
	in_room = false
	expected_room_leave = false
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
	in_room = true
	expected_room_leave = false
	_master_client_id = int(room.get("master_client_id"))
	_fusion.register_broadcast_receiver(Net)
	Net.enter_photon_room()
	if is_host:
		Net.local_photon_request("create", {"nick": Profile.nick, "character": Profile.character, "cosmetics": Profile.cosmetics, "version": GameConfig.NET_VERSION, "mode": pending_mode, "code": room_code})
	room_joined.emit(room_code, is_host)

func _on_room_left() -> void:
	var unexpected := in_room and not expected_room_leave
	if _fusion != null: _fusion.unregister_broadcast_receiver(Net)
	Net.exit_photon_room()
	if unexpected: Net.disconnected.emit("server_lost")
	room_code = ""
	is_host = false
	in_room = false
	expected_room_leave = false
	room_left.emit()
	_master_client_id = 0

func _on_master_client_changed(previous_id: int, next_id: int) -> void:
	if not in_room or previous_id != _master_client_id or previous_id == local_player_id(): return
	# No migración de autoridad: abandonar la sala evita que los clientes sigan jugando sin simulación.
	expected_room_leave = true
	_fusion.leave_room()
	Net.disconnected.emit("server_lost")

func _new_room_code() -> String:
	var code := ""
	for index in ROOM_CODE_LENGTH:
		code += ROOM_ALPHABET[randi_range(0, ROOM_ALPHABET.length() - 1)]
	return code

func _is_valid_room_code(code: String) -> bool:
	for character: String in code:
		if not ROOM_ALPHABET.contains(character): return false
	return true
