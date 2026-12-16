class_name OnlineLobby
extends Control

signal exit_requested
signal locker_requested
signal local_match_requested(config: Dictionary)
signal online_match_requested(state: Dictionary)

var local := false
var room: Dictionary = {}
var last_room_snapshot: Dictionary = {}
var local_directory := RoomDirectory.new()
var elapsed := 0.0
var social: Dictionary = {}
var sheets: Dictionary = {}
var roster: Array[Dictionary] = []
var view: Control
var notice: Label
var code_field: LineEdit
var invite_field: LineEdit
var lan_list: VBoxContainer
var discovered_rooms: Dictionary = {}
var lan_refresh_elapsed := 0.0
var invite_lookup_code := ""
var invite_lookup_elapsed := 0.0
var mapper := UPNPMapper.new()
var external_address := ""
var network_interfaces: Array[Dictionary] = []
var selected_interface := 0
var upnp_status := ""
var wheel: Control
var network_help_overlay: Control
var clock_label: Label
var local_id := 2
var wheel_index := 0
var social_at := -1.0
var connecting_action := ""
var target_address := ""
var connection_pending := false
var connection_elapsed := 0.0
var retry_elapsed := 0.0
var retry_count := 0
var hosting_here := false
var local_host_ip := ""
var pending_mode := "voodoo"
var local_vote: ArenaVote
var vote_view: ArenaVoteView
var background := preload("res://assets/ui/lobby_mazmorra.png")
# Servidor online (fase 15): idle → probing → online / offline.
var online_state := "idle"
var online_elapsed := 0.0
var ping_elapsed := 0.0
var ping_ms := -1
var online_action := "" # create / join / quick: se lanza en cuanto hay conexión
var online_code := ""
var online_room := false # la sala actual está en el servidor online
var status_label: Label
var status_dot: Panel
var status_pill: Panel
var link_field: LineEdit
var invite_feedback: Label
var invite_feedback_left := 0.0
var duration_button: Button
var lan_screen := false
var quick_clock: Label
var quick_bots_button: Button
var public_wait_base := 0.0
var public_wait_at := 0.0

func _ready() -> void:
	size = Vector2(1280, 720)
	theme = ThemeBuilder.build()
	hosting_here = Net.hosted_server_pid > 0
	local_host_ip = Net.hosted_server_ip
	Net.connected.connect(_connected)
	Net.room_changed.connect(_room_changed)
	Net.room_failed.connect(_error)
	Net.disconnected.connect(_error)
	Net.events_received.connect(_events)
	Net.pong_received.connect(_on_pong)
	if not PhotonSession.connected_to_photon.is_connected(_photon_connected): PhotonSession.connected_to_photon.connect(_photon_connected)
	if not PhotonSession.room_joined.is_connected(_photon_room_joined): PhotonSession.room_joined.connect(_photon_room_joined)
	if not PhotonSession.connection_failed.is_connected(_photon_connection_failed): PhotonSession.connection_failed.connect(_photon_connection_failed)
	LanDiscovery.room_found.connect(_on_lan_room_found)
	mapper.finished.connect(_on_upnp_finished)
	online_room = Net.is_online_connected()
	if not Net.room.is_empty(): _room_changed(Net.room)
	else:
		_entry()
		if not Net.pending_invite_code.is_empty():
			var code := Net.pending_invite_code
			Net.pending_invite_code = ""
			_join_online(code)

func _new_view() -> void:
	if is_instance_valid(view): remove_child(view); view.queue_free()
	view = Control.new()
	view.size = size
	add_child(view)
	notice = _label("", Vector2(80, 588), Vector2(1120, 40), 24)

func _label(value: String, at: Vector2, dimensions: Vector2, font_size: int = 24) -> Label:
	var node := Label.new()
	node.text = value
	node.position = at
	node.size = dimensions
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", font_size)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(node)
	return node

func _button(key: String, at: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var node := Button.new()
	node.set_script(load("res://ui/widgets/ember_button.gd"))
	node.text = I18n.t(key)
	node.position = at
	node.size = dimensions
	node.pressed.connect(action)
	view.add_child(node)
	return node

# ── JUGAR (online primero) ──────────────────────────────────────────────
func _entry() -> void:
	lan_screen = false
	_new_view()
	notice.position = Vector2(80, 532)
	var title := _label(I18n.t("online"), Vector2(0, 22), Vector2(1280, 64), 46)
	title.add_theme_font_override("font", ThemeBuilder.title_font(46))
	title.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	status_dot = Panel.new()
	status_dot.size = Vector2(12, 12)
	status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(status_dot)
	status_pill = Panel.new()
	status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color(0.04, 0.02, 0.07, 0.88)
	pill_style.set_corner_radius_all(16)
	status_pill.add_theme_stylebox_override("panel", pill_style)
	view.add_child(status_pill)
	view.move_child(status_pill, status_dot.get_index())
	status_label = _label("", Vector2(0, 80), Vector2(1280, 30), 18)
	status_label.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	# Izquierda: jugar con amigos.
	_entry_panel(Rect2(106, 132, 522, 376)).add_theme_stylebox_override("panel", _network_panel_style())
	var friends := _label(I18n.t("play_friends_title"), Vector2(126, 160), Vector2(482, 50), 30)
	friends.add_theme_font_override("font", ThemeBuilder.title_font(30))
	friends.add_theme_color_override("font_color", GameConfig.EMBER)
	_label(I18n.t("play_friends_text"), Vector2(126, 216), Vector2(482, 62), 19)
	_label(I18n.t("play_friends_hint"), Vector2(126, 286), Vector2(482, 28), 15).add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)
	var create := _solid_button("create_room", Vector2(200, 352), Vector2(334, 64), func(): _mode_select("online"))
	create.grab_focus()
	# Derecha: enlace o código (fase 16: se quitó la partida rápida, con amigos no se usaba).
	_entry_panel(Rect2(652, 132, 522, 376))
	var join_title := _label(I18n.t("join_link_title"), Vector2(662, 166), Vector2(502, 40), 18)
	join_title.add_theme_font_override("font", ThemeBuilder.title_font(18))
	var join_hint := _label(I18n.t("join_link_hint"), Vector2(672, 214), Vector2(482, 30), 18)
	join_hint.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)
	link_field = LineEdit.new()
	link_field.max_length = 200
	link_field.placeholder_text = I18n.t("join_link_placeholder")
	link_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	link_field.position = Vector2(712, 280)
	link_field.size = Vector2(402, 60)
	link_field.add_theme_font_size_override("font_size", 26)
	link_field.text_submitted.connect(func(_text: String): _join_link())
	view.add_child(link_field)
	code_field = link_field
	_solid_button("join_enter", Vector2(746, 352), Vector2(334, 64), _join_link)
	if not OS.has_feature("web"):
		var paste := _button("online_paste", Vector2(813, 428), Vector2(200, 40), func(): link_field.text = DisplayServer.clipboard_get().strip_edges(); link_field.grab_focus())
		paste.add_theme_font_size_override("font_size", 16)
		paste.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)
	# Abajo: contra bots, sin internet (no en la web: el navegador no abre servidores ni UDP) y menú.
	# Pulido: botones de verdad justo debajo de los paneles (antes eran texto suelto encima de las velas del fondo).
	# Contra bots es el botón principal: es como se juega sin servidor.
	var web := OS.has_feature("web")
	var row_y := GameConfig.LOBBY_ENTRY_BUTTONS_Y
	_solid_button("bots", Vector2(190 if not web else 330, row_y), Vector2(300, 54), func(): _mode_select("bots"))
	if not web:
		_solid_button("offline_play", Vector2(510, row_y), Vector2(300, 54), _lan_entry, false)
	_solid_button("menu", Vector2(830 if not web else 650, row_y), Vector2(260, 54), _back_to_menu, false)
	_start_probe()
	_update_status()

func _solid_button(key: String, at: Vector2, dimensions: Vector2, action: Callable, filled: bool = true) -> Button:
	var node := _button(key, at, dimensions, action)
	var normal := StyleBoxFlat.new()
	normal.bg_color = GameConfig.EMBER if filled else Color("2a1d40")
	normal.border_color = GameConfig.EMBER if filled else Color("5c496d")
	normal.set_border_width_all(0 if filled else 2)
	normal.set_corner_radius_all(int(dimensions.y * 0.5))
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("ff8a52") if filled else Color("3a2c52")
	hover.border_color = GameConfig.EMBER
	for state_name in ["normal", "disabled"]: node.add_theme_stylebox_override(state_name, normal)
	for state_name in ["hover", "pressed", "focus"]: node.add_theme_stylebox_override(state_name, hover)
	var text_color := Color("160e22") if filled else GameConfig.BONE_TEXT
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: node.add_theme_color_override(color_name, text_color)
	node.add_theme_font_override("font", ThemeBuilder.font("Oswald-Bold.woff2"))
	node.add_theme_font_size_override("font_size", int(dimensions.y * 0.42))
	return node

func _back_to_menu() -> void:
	if PhotonSession.is_cloud_connected() and room.is_empty(): PhotonSession.disconnect_from_photon()
	elif Net.is_online_connected() and room.is_empty(): Net.leave_server()
	exit_requested.emit()

func _update_status() -> void:
	if not is_instance_valid(status_label): return
	var color := Color("e0b84a")
	match online_state:
		"online":
			color = Color("5fd38d")
			status_label.text = I18n.t("server_online") % maxi(ping_ms, 1) if ping_ms >= 0 else I18n.t("server_checking")
		"offline":
			color = GameConfig.LOSS_TEXT
			status_label.text = I18n.t("server_offline")
		_:
			status_label.text = I18n.t("server_checking")
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = color
	dot_style.set_corner_radius_all(6)
	status_dot.add_theme_stylebox_override("panel", dot_style)
	var text_width := ThemeBuilder.font("Oswald-Medium.woff2").get_string_size(status_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x if ThemeBuilder.font("Oswald-Medium.woff2") != null else 300.0
	status_dot.position = Vector2(640.0 - text_width * 0.5 - 22.0, 89)
	if is_instance_valid(status_pill):
		status_pill.position = Vector2(640.0 - text_width * 0.5 - 38.0, 78)
		status_pill.size = Vector2(text_width + 60.0, 34)

# Se conecta al servidor online para saber si está y medir el ping. La conexión se queda abierta
# y CREAR SALA / ENTRAR / BUSCAR PARTIDA la usan al momento.
func _start_probe() -> void:
	if PhotonSession.is_cloud_connected():
		online_state = "online"
		return
	if online_state == "probing": return
	online_state = "probing"
	online_elapsed = 0.0
	PhotonSession.connect_to_photon()

func _photon_connected() -> void:
	online_state = "online"
	online_elapsed = 0.0
	ping_ms = -1
	_update_status()
	if not online_action.is_empty(): _run_online_action()

func _photon_room_joined(code: String, host: bool) -> void:
	online_code = code
	local_id = PhotonSession.local_player_id()
	online_room = true
	if host:
		notice.text = I18n.t("connecting")
	else:
		Net.request_room_join(code, Profile.nick, Profile.character, Profile.cosmetics, GameConfig.NET_VERSION)

func _photon_connection_failed(reason: String) -> void:
	online_action = ""
	online_state = "offline"
	online_elapsed = 0.0
	_update_status()
	if is_instance_valid(notice): notice.text = I18n.t("server_not_ready") + " (" + reason + ")"

func _online_failed() -> void:
	var had_action := not online_action.is_empty()
	online_state = "offline"
	online_elapsed = 0.0
	online_action = ""
	if not PhotonSession.in_room: PhotonSession.disconnect_from_photon()
	_update_status()
	if had_action and is_instance_valid(notice): notice.text = I18n.t("server_not_ready")

func _send_ping() -> void:
	ping_elapsed = 0.0
	if PhotonSession.in_room: Net.request_ping(Time.get_ticks_msec())

func _on_pong(stamp: int) -> void:
	ping_ms = Time.get_ticks_msec() - stamp
	if online_state == "online": _update_status()

# CREAR SALA / ENTRAR / BUSCAR PARTIDA: si ya hay conexión se hace ya; si no, en cuanto conecte.
func _online_request(action: String, code: String = "") -> void:
	online_action = action
	online_code = code
	if action == "join": notice.text = I18n.t("joining_room") % code
	else: notice.text = I18n.t("connecting")
	if PhotonSession.is_cloud_connected(): _run_online_action()
	elif online_state != "probing":
		online_state = "idle"
		_start_probe()
		_update_status()

func _run_online_action() -> void:
	var action := online_action
	online_action = ""
	local = false
	hosting_here = false
	match action:
		"create": PhotonSession.create_room(pending_mode)
		"join": PhotonSession.join_room(online_code)
		"quick": PhotonSession.create_room(pending_mode)

func _join_link() -> void:
	var text := link_field.text.strip_edges()
	# Una invitación antigua de "Alojar en mi PC" (con la IP dentro) sigue funcionando por la red local.
	if text.contains("-") and not InviteCode.decode(text.to_upper()).is_empty():
		_lan_entry()
		invite_field.text = text
		_join_invite()
		return
	var code := OnlineConfig.extract_code(text)
	if code.is_empty():
		notice.text = I18n.t("room_invalid_code")
		return
	link_field.text = code
	_join_online(code)

func _join_online(code: String) -> void:
	if is_instance_valid(link_field): link_field.text = code
	_online_request("join", code)

func _quick_select() -> void:
	pending_mode = "voodoo"
	_mode_select("quick")

# ── SIN INTERNET (en clase): red local y "Alojar en mi PC" (fase 14) ──────
func _lan_entry() -> void:
	if online_state == "probing" and not online_room: _online_failed()
	lan_screen = true
	if Net.is_online_connected(): Net.leave_server()
	online_state = "idle"
	online_action = ""
	LanDiscovery.start_discovery()
	_new_view()
	_refresh_interfaces()
	_add_title_backplate(Vector2(380, 24), Vector2(520, 76))
	var lan_title := _label(I18n.t("lan_title"), Vector2(0, 32), Vector2(1280, 58), 38)
	lan_title.add_theme_font_override("font", ThemeBuilder.title_font(38))
	_entry_panel(Rect2(52, 112, 550, 510))
	_entry_panel(Rect2(630, 112, 598, 510))
	_label(I18n.t("online_create_title"), Vector2(80, 132), Vector2(490, 44), 28)
	_button("host_here", Vector2(95, 195), Vector2(460, 58), func(): _mode_select("create")).grab_focus()
	_label(I18n.t("online_host_hint"), Vector2(95, 263), Vector2(460, 48), 18)
	_label(I18n.t("online_check_lan"), Vector2(95, 320), Vector2(460, 32), 17)
	_label(("✓ " if external_address != "" else "… ") + (I18n.t("online_check_upnp_ok") if external_address != "" else I18n.t("online_check_upnp_idle")), Vector2(95, 356), Vector2(460, 40), 17)
	_button("network_help", Vector2(95, 404), Vector2(460, 48), _open_network_help)
	var change_network := _button("online_network_change", Vector2(95, 462), Vector2(460, 44), _cycle_interface)
	if not network_interfaces.is_empty():
		change_network.text = I18n.t("online_network_label") % [str(network_interfaces[selected_interface].name), str(network_interfaces[selected_interface].ip)]
	_label(I18n.t("online_join_title"), Vector2(656, 132), Vector2(540, 40), 28)
	_label(I18n.t("online_lan_rooms"), Vector2(656, 178), Vector2(540, 30), 20)
	lan_list = VBoxContainer.new()
	lan_list.position = Vector2(656, 214)
	lan_list.size = Vector2(540, 188)
	view.add_child(lan_list)
	_label(I18n.t("online_invite_prompt"), Vector2(656, 414), Vector2(540, 30), 18)
	invite_field = LineEdit.new()
	invite_field.max_length = 32
	invite_field.placeholder_text = I18n.t("online_invite_placeholder")
	invite_field.position = Vector2(656, 449)
	invite_field.size = Vector2(338, 48)
	view.add_child(invite_field)
	code_field = invite_field
	_button("online_paste", Vector2(1004, 449), Vector2(192, 48), _paste_invite)
	_button("join_room", Vector2(656, 506), Vector2(540, 48), _join_invite)
	_solid_button("bots", Vector2(300, 640), Vector2(300, 50), func(): _mode_select("bots"), false)
	_solid_button("back", Vector2(940, 640), Vector2(260, 50), _entry, false)
	_refresh_room_list()

func _entry_panel(rect: Rect2) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color("170f20", 0.96)
	style.border_color = Color("5c496d")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)
	view.add_child(panel)
	return panel

func _refresh_interfaces() -> void:
	network_interfaces = NetworkAddresses.candidates()
	selected_interface = clampi(selected_interface, 0, maxi(0, network_interfaces.size() - 1))

func _cycle_interface() -> void:
	_refresh_interfaces()
	if network_interfaces.size() > 1: selected_interface = (selected_interface + 1) % network_interfaces.size()
	if is_instance_valid(view): _lan_entry()

func _refresh_room_list() -> void:
	if not is_instance_valid(lan_list): return
	for code: String in discovered_rooms.keys():
		if Time.get_ticks_msec() - int(discovered_rooms[code].get("seen_at", 0)) > GameConfig.LAN_DISCOVERY_STALE_SECONDS * 1000.0: discovered_rooms.erase(code)
	for child in lan_list.get_children(): child.queue_free()
	for code: String in discovered_rooms.keys():
		var info: Dictionary = discovered_rooms[code]
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 42
		lan_list.add_child(row)
		var label := Label.new()
		var version_ok := str(info.get("version", "")) == GameConfig.NET_VERSION
		label.text = "%s · %s · %s/%d" % [str(info.get("host", "?")), I18n.t(str(info.get("mode", "voodoo"))), str(info.get("players", "1")), GameConfig.ROOM_CAPACITY]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not version_ok:
			label.text += " · " + I18n.t("online_version_different")
			label.modulate = Color("817b88")
		row.add_child(label)
		var enter := Button.new()
		enter.text = I18n.t("online_enter")
		enter.disabled = not version_ok or int(info.get("player_count", 0)) >= GameConfig.ROOM_CAPACITY
		enter.pressed.connect(func(): _connect_resolved(str(info.get("ip", "")), int(info.get("port", GameConfig.NET_PORT)), code))
		row.add_child(enter)
	if discovered_rooms.is_empty():
		var empty := Label.new()
		empty.text = I18n.t("online_no_rooms")
		lan_list.add_child(empty)

func _on_lan_room_found(info: Dictionary) -> void:
	var code := str(info.get("code", ""))
	if code.is_empty(): return
	discovered_rooms[code] = info
	if invite_lookup_code == code and not connection_pending:
		invite_lookup_elapsed = 0.0
		_connect_resolved(str(info.get("ip", "")), int(info.get("port", GameConfig.NET_PORT)), code)

func _on_upnp_finished(result: Dictionary) -> void:
	external_address = str(result.get("ip", "")) if bool(result.get("mapped", false)) else ""
	upnp_status = "mapped" if not external_address.is_empty() else "unavailable"
	if not room.is_empty() and hosting_here: _build_room()

func _paste_invite() -> void:
	invite_field.text = DisplayServer.clipboard_get().strip_edges()
	invite_field.grab_focus()

func _join_invite() -> void:
	var text := invite_field.text.strip_edges().to_upper()
	var decoded := InviteCode.decode(text)
	if not decoded.is_empty():
		var local_room: Dictionary = discovered_rooms.get(str(decoded.room), {})
		var address := str(local_room.get("ip", decoded.ip))
		_connect_resolved(address, int(decoded.port), str(decoded.room))
		return
	var room_code := text.replace("-", "")
	if room_code.length() != GameConfig.ROOM_CODE_LENGTH:
		notice.text = I18n.t("online_invite_invalid")
		return
	room_code = room_code.to_upper()
	if discovered_rooms.has(room_code):
		var info: Dictionary = discovered_rooms[room_code]
		_connect_resolved(str(info.get("ip", "")), int(info.get("port", GameConfig.NET_PORT)), room_code)
	else:
		invite_lookup_code = room_code
		invite_lookup_elapsed = 0.001
		LanDiscovery.request_room(room_code)
		notice.text = I18n.t("online_searching_room") % room_code

func _connect_resolved(address: String, port: int, code: String) -> void:
	if address.is_empty():
		notice.text = I18n.t("online_address_missing")
		return
	Settings.server_port = clampi(port, 1, 65535)
	invite_field.text = code
	code_field = invite_field
	connecting_action = "join"
	_connect_to("join", address)

func _join_oracle() -> void:
	Settings.server_host = GameConfig.ONLINE_HOST
	Settings.server_port = GameConfig.NET_PORT
	_connect_to("join", GameConfig.ONLINE_HOST)

func _network_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("170f20")
	style.border_color = GameConfig.EMBER
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	return style

func _connect_to(action: String, address: String = "") -> void:
	if connection_pending: return
	connecting_action = action
	local = false
	hosting_here = action == "create"
	if hosting_here and not online_room:
		_refresh_interfaces()
		local_host_ip = str(network_interfaces[selected_interface].ip) if not network_interfaces.is_empty() else ""
		var server_pid := Net.start_host_server(Settings.server_port)
		if server_pid <= 0:
			hosting_here = false
			_error("host_start_failed")
			return
		Net.hosted_server_ip = local_host_ip
		target_address = "127.0.0.1"
		mapper.start(Settings.server_port)
	else:
		target_address = address.strip_edges()
		if target_address.is_empty(): target_address = Settings.server_host
	connection_pending = true
	connection_elapsed = 0.0
	retry_elapsed = 0.0
	retry_count = 0
	notice.text = I18n.t("connecting")
	_attempt_connect()

func _attempt_connect() -> void:
	retry_elapsed = 0.0
	retry_count += 1
	Net.join_server(target_address, Settings.server_port)

func _connected() -> void:
	if Net.websocket and online_state == "probing":
		online_state = "online"
		ping_ms = -1
		_send_ping()
		_update_status()
		if not online_action.is_empty(): _run_online_action()
		return
	if not connection_pending: return
	connection_pending = false
	local_id = multiplayer.get_unique_id()
	if connecting_action == "create":
		Net.create_room.rpc_id(1, Profile.nick, Profile.character, Profile.cosmetics, GameConfig.NET_VERSION, pending_mode)
	else:
		Net.join_room.rpc_id(1, invite_field.text.strip_edges().to_upper(), Profile.nick, Profile.character, Profile.cosmetics, GameConfig.NET_VERSION)

func _mode_select(action: String) -> void:
	# Fase 20: con un solo modo no hay nada que elegir; se va directo a la sala.
	if GameConfig.MODES.size() == 1:
		pending_mode = str(GameConfig.MODES[0])
		if action == "bots": _local_room(pending_mode)
		elif action == "online": _entry(); _online_request("create")
		elif action == "quick": _entry(); _online_request("quick")
		else: _request_host()
		return
	_new_view()
	_add_title_backplate(Vector2(340, 18), Vector2(600, 78))
	var mode_title := _label(I18n.t("choose_mode"), Vector2(0, 26), Vector2(1280, 62), 40)
	mode_title.add_theme_font_override("font", ThemeBuilder.title_font(40))
	var modes: Array = GameConfig.MODES
	var card_buttons: Array[Button] = []
	for index in modes.size():
		var mode_id := str(modes[index])
		var card := Panel.new()
		card.position = Vector2(GameConfig.MODE_CARD_X[index], GameConfig.MODE_CARD_Y)
		card.size = GameConfig.MODE_CARD_SIZE
		var style := StyleBoxFlat.new()
		style.bg_color = Color("241838")
		style.border_color = Color("5c496d")
		style.set_border_width_all(2)
		style.set_corner_radius_all(12)
		card.add_theme_stylebox_override("panel", style)
		view.add_child(card)
		_add_mode_illustration(mode_id, card.position + Vector2(132, 32))
		var name_label := _label(I18n.t(mode_id), card.position + Vector2(16, 150), Vector2(328, 48), GameConfig.MODE_CARD_TITLE_SIZE)
		name_label.add_theme_font_override("font", ThemeBuilder.title_font(GameConfig.MODE_CARD_TITLE_SIZE))
		name_label.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
		var rules := _label(I18n.t("rules_" + mode_id), card.position + Vector2(24, 208), Vector2(312, 142), GameConfig.MODE_CARD_RULE_SIZE)
		rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var players_label := _label(I18n.t("mode_players_" + mode_id), card.position + Vector2(16, 358), Vector2(328, 40), GameConfig.MODE_CARD_PLAYERS_SIZE)
		players_label.add_theme_color_override("font_color", GameConfig.EMBER)
		var button := Button.new()
		button.set_script(load("res://ui/widgets/ember_button.gd"))
		button.position = card.position
		button.size = card.size
		button.text = ""
		# (fase 18: sin tooltip; la carta ya pone el nombre y el tooltip tapaba las reglas)
		button.focus_mode = Control.FOCUS_ALL
		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]: button.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
		button.focus_entered.connect(func() -> void: style.border_color = GameConfig.EMBER; style.set_border_width_all(4))
		button.focus_exited.connect(func() -> void: style.border_color = Color("5c496d"); style.set_border_width_all(2))
		button.mouse_entered.connect(button.grab_focus)
		button.pressed.connect(func() -> void:
			pending_mode = mode_id
			if action == "bots": _local_room(mode_id)
			elif action == "online": _entry(); _online_request("create")
			elif action == "quick": _entry(); _online_request("quick")
			else: _request_host()
		)
		view.add_child(button)
		card_buttons.append(button)
	_button("back", Vector2(490, 638), Vector2(300, 54), _lan_entry if action == "create" else _entry)
	if not card_buttons.is_empty(): card_buttons[0].grab_focus()

func _request_host() -> void:
	if Settings.firewall_notice_shown:
		_connect_to("create")
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = I18n.t("online_firewall_title")
	dialog.dialog_text = I18n.t("online_firewall_text")
	get_tree().root.add_child(dialog)
	dialog.confirmed.connect(func(): Settings.firewall_notice_shown = true; Settings.save(); dialog.queue_free(); _connect_to("create"))
	dialog.canceled.connect(func(): dialog.queue_free())
	dialog.close_requested.connect(func(): dialog.queue_free())
	dialog.popup_centered(Vector2i(620, 230))

func _add_mode_illustration(mode_id: String, at: Vector2, include_detail: bool = true) -> void:
	if mode_id == "voodoo":
		var coin := TextureRect.new()
		coin.position = at
		coin.size = Vector2(GameConfig.MODE_CARD_ICON_SIZE, GameConfig.MODE_CARD_ICON_SIZE)
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var atlas := AtlasTexture.new()
		atlas.atlas = load("res://assets/items/doblon.png")
		atlas.region = Rect2(0, 0, 64, 64)
		coin.texture = atlas
		view.add_child(coin)
		if include_detail:
			var combo := _label("x3", at + Vector2(82, 28), Vector2(110, 48), 34)
			combo.add_theme_color_override("font_color", GameConfig.EMBER)
	elif mode_id == "survival":
		var stitches := TextureRect.new()
		stitches.position = at + Vector2(5, 5)
		stitches.size = Vector2(84, 84)
		stitches.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var atlas := AtlasTexture.new()
		atlas.atlas = load("res://assets/ui/costuras.png")
		atlas.region = Rect2(0, 0, 128, 128)
		stitches.texture = atlas
		view.add_child(stitches)
		if include_detail:
			var stitch_label := _label("×3", at + Vector2(88, 28), Vector2(80, 48), 32)
			stitch_label.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	else:
		for team in 2:
			var chest := TextureRect.new()
			chest.position = at + Vector2(team * 48, 7)
			chest.size = Vector2(58, 82)
			chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var chest_texture: Texture2D = load("res://assets/items/cofre_equipo_%s.png" % ("coral" if team == 0 else "azul"))
			var chest_atlas := AtlasTexture.new()
			chest_atlas.atlas = chest_texture
			chest_atlas.region = Rect2(0, 0, 224, 256)
			chest.texture = chest_atlas
			view.add_child(chest)

func _local_room(selected_mode: String = "voodoo") -> void:
	# Contra bots no hace falta el servidor: se corta la comprobación en curso para que no interfiera.
	if online_state == "probing": _online_failed()
	local = true
	local_id = 2
	room = local_directory.create(local_id, Profile.nick, Profile.character, Profile.cosmetics, GameConfig.NET_VERSION, selected_mode)
	room.bots = 3
	_room_changed(room)

func _room_changed(value: Dictionary) -> void:
	if _is_duration_only_change(value):
		var previous_public_wait := float(room.get("public_wait", 0.0))
		room = value.duplicate(true)
		last_room_snapshot = room.duplicate(true)
		if not is_equal_approx(previous_public_wait, float(room.get("public_wait", 0.0))):
			public_wait_base = float(room.get("public_wait", 0.0))
			public_wait_at = elapsed
		_refresh_duration_button()
		return
	room = value.duplicate(true)
	last_room_snapshot = room.duplicate(true)
	public_wait_base = float(room.get("public_wait", 0.0))
	public_wait_at = elapsed
	if not local: local_id = Net.local_peer_id()
	roster = LobbyRules.roster(room)
	_load_sheets()
	if room.phase == "voting":
		if not is_instance_valid(vote_view):
			_new_view()
			vote_view = ArenaVoteView.new()
			vote_view.roster = roster
			view.add_child(vote_view)
			vote_view.voted.connect(func(id: String):
				if local: local_vote.vote(local_id, id)
				else: Net.request_lobby_action("vote", {"arena": id})
			)
		vote_view.update_state(local_vote.snapshot() if local else room.vote_state)
	elif room.phase == "loading":
		if local: local_match_requested.emit({"mode": room.mode, "arena_id": room.arena_id, "seed": local_vote.seed_value, "players": roster, "duration": room.duration, "bot_level": str(room.get("bot_level", "normal"))})
		else: online_match_requested.emit(room)
	else: _build_room()

func _is_duration_only_change(value: Dictionary) -> bool:
	if last_room_snapshot.is_empty() or value.is_empty(): return false
	if last_room_snapshot.get("phase") != "lobby" or value.get("phase") != "lobby": return false
	if int(last_room_snapshot.get("duration", -1)) == int(value.get("duration", -1)): return false
	var previous := last_room_snapshot.duplicate(true)
	var next := value.duplicate(true)
	for key in ["duration", "public_wait"]:
		previous.erase(key)
		next.erase(key)
	return previous == next

func _load_sheets() -> void:
	for index in roster.size():
		var color_index := int(roster[index].team) if room.get("mode") == "greed" else index
		var key := "%s_%s" % [roster[index].character, ["coral", "azul", "lima", "hueso"][color_index]]
		# Fase 23: los personajes nuevos solo existen como títere (piezas); la hoja de 3/4 es opcional.
		if not sheets.has(key): sheets[key] = load("res://assets/characters/" + key + ".png") if ResourceLoader.exists("res://assets/characters/" + key + ".png") else null

func _build_room() -> void:
	duration_button = null
	_new_view()
	if local:
		_label(I18n.t("bots_match"), Vector2(20, 30), Vector2(360, 60), 26)
	elif online_room:
		_build_invite_panel()
	else:
		_label(I18n.t("room_code") + "  " + str(room.code), Vector2(20, 30), Vector2(360, 60), 26)
		_button("copy", Vector2(35, 94), Vector2(150, 42), func(): DisplayServer.clipboard_set(str(room.code)))
	if hosting_here:
		var invite_ip := external_address if not external_address.is_empty() else local_host_ip
		var invite := InviteCode.encode(str(room.code), invite_ip, Settings.server_port)
		_label(I18n.t("online_invite_label"), Vector2(20, 137), Vector2(390, 32), 18)
		var invite_text := _label(invite if not invite.is_empty() else I18n.t("online_invite_pending"), Vector2(20, 169), Vector2(390, 42), 20)
		invite_text.add_theme_color_override("font_color", GameConfig.EMBER)
		_button("online_copy_invite", Vector2(25, 215), Vector2(190, 42), func(): if not invite.is_empty(): DisplayServer.clipboard_set(invite))
		_button("network_help", Vector2(225, 215), Vector2(180, 42), _open_network_help)
		var interface_text := I18n.t("online_network_label") % [str(network_interfaces[selected_interface].name), invite_ip] if not network_interfaces.is_empty() else I18n.t("host_ip_none")
		_label(interface_text, Vector2(20, 259), Vector2(390, 44), 16)
		_label(("✓ " if not external_address.is_empty() else "✕ ") + (I18n.t("online_check_upnp_ok") if not external_address.is_empty() else I18n.t("online_check_upnp_fail")), Vector2(20, 302), Vector2(390, 36), 16)
	var mode_panel := Panel.new()
	mode_panel.position = Vector2(430, 18)
	mode_panel.size = Vector2(408, 158)
	var mode_style := StyleBoxFlat.new()
	mode_style.bg_color = Color("241838")
	mode_style.border_color = GameConfig.EMBER if int(room.host) == local_id else Color("5c496d")
	mode_style.set_border_width_all(2)
	mode_style.set_corner_radius_all(10)
	mode_panel.add_theme_stylebox_override("panel", mode_style)
	view.add_child(mode_panel)
	_add_mode_illustration(str(room.mode), Vector2(445, 42), false)
	var mode_title := _label(I18n.t(str(room.mode)), Vector2(546, 28), Vector2(222, 38), 20)
	mode_title.add_theme_font_override("font", ThemeBuilder.title_font(20))
	mode_title.clip_text = true
	_label(I18n.t("rules_" + str(room.mode)), Vector2(552, 69), Vector2(210, 76), 17)
	var host_hint := _label("", Vector2(552, 146), Vector2(210, 24), 15)
	if int(room.host) != local_id and GameConfig.MODES.size() > 1: host_hint.text = I18n.t("host_chooses_mode")
	# Arreglo (fase 18): las flechas para cambiar de modo eran dos botones diminutos pegados al título y parecían
	# una coma. Ahora son dos botones redondos claros, a la derecha del panel, y solo los ve quien manda en la sala.
	if int(room.host) == local_id and GameConfig.MODES.size() > 1:
		var mode_left := _solid_button("‹", Vector2(776, 36), Vector2(50, 50), func(): _cycle_room_mode(-1), false)
		mode_left.add_theme_font_size_override("font_size", 30)
		var mode_right := _solid_button("›", Vector2(776, 100), Vector2(50, 50), func(): _cycle_room_mode(1), false)
		mode_right.add_theme_font_size_override("font_size", 30)
	# Duración como una pastilla junto al modo (antes flotaba sobre el estandarte).
	duration_button = _solid_button(str(room.duration) + " s", Vector2(852,64), Vector2(112,46), func(): _action("duration", {"seconds":GameConfig.MATCH_DURATIONS[(GameConfig.MATCH_DURATIONS.find(int(room.duration))+1)%3]}), false)
	_refresh_duration_button()
	# Fase 23: dificultad de los bots, solo en las partidas contra bots de este ordenador.
	if local:
		var level := str(room.get("bot_level", "normal"))
		var next_level: String = GameConfig.BOT_LEVELS[(GameConfig.BOT_LEVELS.find(level) + 1) % GameConfig.BOT_LEVELS.size()]
		var bots_button := _solid_button(I18n.t("bot_level_" + level), Vector2(852, 116), Vector2(112, 40), func(): _action("bot_level", {"level": next_level}), false)
		bots_button.add_theme_font_size_override("font_size", 15)
		bots_button.tooltip_text = I18n.t("bot_level_hint")
	var order := _display_order()
	for slot in GameConfig.ROOM_CAPACITY:
		var center: Vector2 = GameConfig.LOBBY_PEDESTALS[slot]
		var index: int = order[slot]
		if index < 0:
			_label(I18n.t("invite"), center + Vector2(-100, -40), Vector2(200, 60))
			if local_id == int(room.host): _button("add_bot", center + Vector2(-110, 50), Vector2(220, 45), func(): _action("bots", {"count": int(room.bots) + 1}))
		else:
			var player: Dictionary = roster[index]
			if room.mode == "greed":
				var team := _button("team_change",center + Vector2(-78,-245),Vector2(156,40),func(): _action("team",{"index":index}))
				team.disabled = local_id != int(room.host) or bool(player.is_bot)
			# Pulido: el muñeco está de pie en su peana; el nombre, sobre la cabeza; "¡LISTO!", en el frente de la peana.
			var name_y := _lobby_head_y(str(player.character), slot) - 42.0
			_label(str(player.name), Vector2(center.x - 115, name_y), Vector2(230, 36), 24)
			var ready_label := _label(I18n.t("lobby_ready") if bool(player.ready) else "…", Vector2(center.x - 115, GameConfig.LOBBY_READY_Y), Vector2(230, 30), 19)
			ready_label.modulate = Color("7ed957") if player.ready else Color(1, 1, 1, 0.6)
			if int(player.peer_id) == int(room.host):
				var crown := TextureRect.new()
				crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				crown.texture = load("res://assets/characters/crown.png")
				crown.position = Vector2(center.x - 24, name_y - 30)
				crown.size = Vector2(48, 32)
				crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				view.add_child(crown)
	if room.mode == "greed":
		for team_index in range(2):
			var team_x := 260.0 + team_index * 480.0
			var team_label := _label(I18n.t("team_%d" % team_index), Vector2(team_x, 210.0), Vector2(280.0, 40.0), 20)
			team_label.add_theme_font_override("font", ThemeBuilder.title_font(20))
			team_label.add_theme_color_override("font_color", GameConfig.COLORS[team_index])
	_button("characters", Vector2(40, 635), Vector2(240, 55), func(): locker_requested.emit())
	_button("lobby_ready", Vector2(320, 625), Vector2(350, 70), func(): _action("ready")).grab_focus()
	_button("dances", Vector2(700, 635), Vector2(240, 55), _open_wheel)
	_button("exit", Vector2(990, 635), Vector2(240, 55), _leave)
	var wheel_hint := _label(I18n.t("wheel"), Vector2(300, 694), Vector2(680, 24), 15)
	wheel_hint.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)

func _refresh_duration_button() -> void:
	if not is_instance_valid(duration_button) or room.is_empty(): return
	duration_button.text = str(int(room.get("duration", 90))) + " s"
	duration_button.disabled = local_id != int(room.get("host", 0)) or str(room.get("mode", "")) == "survival"

# Arriba a la izquierda del lobby online: SALA KWET7 en grande y el botón INVITAR.
func _build_invite_panel() -> void:
	var panel := _entry_panel(Rect2(20, 18, 392, 156))
	panel.add_theme_stylebox_override("panel", _network_panel_style())
	var room_label := _label(I18n.t("invite_panel_title"), Vector2(40, 25), Vector2(350, 22), 15)
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	room_label.add_theme_color_override("font_color", GameConfig.EMBER)
	quick_clock = null
	quick_bots_button = null
	if bool(room.get("public", false)):
		# Partida rápida: se ve cuánto llevas buscando y, si estás solo, puedes empezar con bots.
		quick_clock = room_label
		quick_clock.add_theme_color_override("font_color", GameConfig.EMBER)
		quick_bots_button = _solid_button("quick_start_bots", Vector2(20, 184), Vector2(392, 46), func(): _action("start_bots"), false)
		quick_bots_button.visible = false
		_update_quick_clock()
	var code := _label(str(room.code), Vector2(40, 46), Vector2(180, 66), 54)
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	code.add_theme_font_override("font", ThemeBuilder.font("Oswald-Bold.woff2"))
	code.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	_solid_button("copy_room_code", Vector2(222, 42), Vector2(172, 36), _copy_room_code)
	_solid_button("copy_invite_link", Vector2(222, 84), Vector2(172, 36), _copy_invite_link, false)
	invite_feedback = _label("", Vector2(30, 138), Vector2(372, 22), 14)
	invite_feedback.add_theme_color_override("font_color", Color("5fd38d"))

func _update_quick_clock() -> void:
	if not is_instance_valid(quick_clock): return
	var wait := public_wait_base + elapsed - public_wait_at
	quick_clock.text = I18n.t("quick_searching") % ("%d:%02d" % [int(wait) / 60, int(wait) % 60])
	if is_instance_valid(quick_bots_button):
		quick_bots_button.visible = room.get("phase") == "lobby" and room.players.size() == 1 and wait >= GameConfig.QUICK_SOLO_BOTS_SECONDS

# Los dos botones copian contenido directo: código corto o enlace que abre la sala.
func _copy_room_code() -> void:
	_copy_invite_text(str(room.code), false)

func _copy_invite_link() -> void:
	_copy_invite_text(OnlineConfig.invite_link(str(room.code)), true)

func _copy_invite_text(value: String, shareable: bool) -> void:
	DisplayServer.clipboard_set(value)
	if shareable and OS.has_feature("web"):
		var share := "if (navigator.share && ('ontouchstart' in window)) { navigator.share({title: 'VoodooCombo', url: %s}).catch(function(){}); }" % JSON.stringify(value)
		JavaScriptBridge.eval(share, true)
	if is_instance_valid(invite_feedback): invite_feedback.text = I18n.t("invite_copied")
	invite_feedback_left = GameConfig.INVITE_COPIED_SECONDS
	Sfx.play_tone(880.0, 0.08)

func _display_order() -> Array[int]:
	if room.get("mode") == "greed":
		var teams: Array[int] = []
		for team in 2:
			for index in roster.size():
				if int(roster[index].team) == team: teams.append(index)
		while teams.size() < 4: teams.append(-1)
		return teams
	var order: Array[int] = [-1, -1, -1, -1]
	var others: Array[int] = []
	for index in roster.size():
		if int(roster[index].peer_id) == local_id: order[1] = index
		else: others.append(index)
	var slots := [0, 2, 3]
	for index in others.size(): order[slots[index]] = others[index]
	return order

func _cycle_room_mode(step: int) -> void:
	if int(room.host) != local_id: return
	var current := GameConfig.MODES.find(str(room.mode))
	var next_index := posmod(current + step, GameConfig.MODES.size())
	_action("mode", {"mode":GameConfig.MODES[next_index]})

func _action(action: String, data: Dictionary = {}) -> void:
	if local:
		if LobbyRules.apply(room, local_id, action, data):
			if LobbyRules.all_ready(room):
				local_vote = ArenaVote.new()
				local_vote.setup(randi(), LobbyRules.roster(room))
				room.phase = "voting"
			_room_changed(room)
	else: Net.request_lobby_action(action, data)

func _leave() -> void:
	if online_room and Net.is_online_connected():
		Net.request_leave_room()
		Net.room.clear()
		room.clear()
		roster.clear()
		online_room = false
		_entry()
		return
	if not local and Net.peer != null:
		Net.leave_room.rpc_id(1)
	Net.leave_server()
	Net.stop_host_server()
	mapper.close()
	external_address = ""
	hosting_here = false
	exit_requested.emit()

func _error(reason: String) -> void:
	# Arreglo (fase 18): si estás en una sala contra bots, que falle la comprobación del servidor online (va en
	# segundo plano y tarda unos segundos) no te saca de la sala. Antes borraba la sala y te devolvía a JUGAR,
	# así que al pulsar ¡LISTO! nunca se llegaba a la partida.
	if local and not online_room and not room.is_empty() and reason in ["connect_failed", "server_lost"]:
		_online_failed()
		return
	if reason in ["connect_failed", "server_lost"] and (online_state == "probing" or online_room or (Net.websocket and not lan_screen)):
		var was_in_room := not room.is_empty()
		room.clear()
		roster.clear()
		online_room = false
		_online_failed()
		if was_in_room or not is_instance_valid(link_field): _entry()
		return
	if online_room or (not lan_screen and not local):
		online_room = false
		if reason.begins_with("version:") and not OS.has_feature("web"):
			notice.text = I18n.t("version_new_available")
			var download := _button("download_windows", Vector2(440, 650), Vector2(400, 40), func(): OS.shell_open(OnlineConfig.download_url()))
			download.add_theme_color_override("font_color", GameConfig.EMBER)
			return
		notice.text = I18n.t("room_" + reason)
		if reason == "missing":
			var own := _solid_button("create_my_room", Vector2(500, 646), Vector2(280, 46), func(): _mode_select("online"), false)
			own.grab_focus()
		return
	if reason == "connect_failed" and connection_pending: return
	if reason == "host_start_failed":
		notice.text = I18n.t("host_start_failed")
		return
	if reason.begins_with("version:"):
		notice.text = I18n.t("version_mismatch_detail") % [GameConfig.PROJECT_VERSION, reason.trim_prefix("version:")]
		return
	if reason == "server_lost":
		room.clear()
		roster.clear()
		_entry()
		return
	notice.text = I18n.t("room_" + reason)

func _connection_failed() -> void:
	connection_pending = false
	Net.leave_server()
	if hosting_here:
		Net.stop_host_server()
		hosting_here = false
		notice.text = I18n.t("host_start_failed")
	else:
		notice.text = I18n.t("connect_failed_detail") % [target_address, Settings.server_port]

func _find_private_ipv4() -> String:
	for address: String in IP.get_local_addresses():
		var parts := address.split(".")
		if parts.size() != 4: continue
		var valid := true
		for part in parts:
			if not part.is_valid_int() or int(part) < 0 or int(part) > 255: valid = false
		if not valid: continue
		var first := int(parts[0])
		var second := int(parts[1])
		if first == 10 or (first == 172 and second >= 16 and second <= 31) or (first == 192 and second == 168): return address
	return ""

func _open_network_help() -> void:
	if is_instance_valid(network_help_overlay): return
	var overlay := Control.new()
	overlay.name = "NetworkHelpOverlay"
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(1280, 720)
	view.add_child(overlay)
	network_help_overlay = overlay
	var backdrop := ColorRect.new()
	backdrop.size = overlay.size
	backdrop.color = Color(0.02, 0.01, 0.04, 0.84)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(backdrop)
	var panel := Panel.new()
	panel.name = "NetworkHelpPanel"
	panel.position = Vector2(290, 155)
	panel.size = Vector2(700, 410)
	panel.add_theme_stylebox_override("panel", _network_panel_style())
	var title := Label.new()
	title.name = "NetworkHelpTitle"
	title.text = I18n.t("network_help")
	title.position = Vector2(30, 24)
	title.size = Vector2(640, 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ThemeBuilder.title_font(26))
	title.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	panel.add_child(title)
	var body := Label.new()
	body.name = "NetworkHelpBody"
	body.text = I18n.t("network_help_text")
	body.position = Vector2(46, 84)
	body.size = Vector2(608, 240)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.add_theme_font_override("font", ThemeBuilder.font("Oswald-Medium.woff2"))
	body.add_theme_font_size_override("font_size", 20)
	body.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	panel.add_child(body)
	var back := Button.new()
	back.name = "NetworkHelpBack"
	back.text = I18n.t("back")
	back.position = Vector2(230, 340)
	back.size = Vector2(240, 48)
	back.pressed.connect(func(): overlay.queue_free(); network_help_overlay = null)
	panel.add_child(back)
	overlay.add_child(panel)
	back.grab_focus()

func _add_title_backplate(at: Vector2, dimensions: Vector2) -> void:
	var plate := Panel.new()
	plate.position = at
	plate.size = dimensions
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.02, 0.07, 0.88)
	style.border_color = Color("5c496d", 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	plate.add_theme_stylebox_override("panel", style)
	view.add_child(plate)
	view.move_child(plate, 0)

func _events(events: Array) -> void:
	for event: Dictionary in events:
		if event.get("type") == "social":
			social[int(event.peer_id)] = {"item": str(event.item), "time": elapsed}

func _social(item: String) -> void:
	if elapsed - social_at < GameConfig.SOCIAL_COOLDOWN: return
	social_at = elapsed
	if local: _events([{"type": "social", "peer_id": local_id, "item": item}])
	else: Net.request_lobby_action("social", {"item": item})
	Sfx.play_tone(180.0 if item.begins_with("shout") else 440.0, 0.15)

func _open_wheel() -> void:
	if is_instance_valid(wheel): return
	wheel = Control.new()
	wheel.position = Vector2(640, 350)
	view.add_child(wheel)
	var equipped: Array = Profile.cosmetics.get("social", GameConfig.SOCIAL_DEFAULT)
	for index in 8:
		var button := Button.new()
		var item: String = str(equipped[index])
		button.text = ""
		button.tooltip_text = I18n.t(item if item.begins_with("dance") or item.begins_with("shout") else ("emote_calavera" if item == "calavera" else "cosmetic_" + item))
		button.position = Vector2.from_angle(index * TAU / 8.0 - PI / 2.0) * 134.0 - Vector2(36, 36)
		button.size = Vector2(72, 72)
		button.pressed.connect(func(): _social(item); _close_wheel())
		wheel.add_child(button)
		if item.begins_with("shout"):
			var symbol := Label.new()
			symbol.text = "✦"
			symbol.position = button.position + Vector2(8, 2)
			symbol.size = Vector2(56, 56)
			symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			symbol.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			symbol.add_theme_font_size_override("font_size", 34)
			symbol.add_theme_color_override("font_color", GameConfig.EMBER)
			wheel.add_child(symbol)
		else:
			var social_id := "jaja" if item.begins_with("dance") else item
			var frame := GameConfig.SOCIAL_EMOTES.find(social_id)
			if frame >= 0:
				var icon := TextureRect.new()
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.position = button.position + Vector2(8, 8)
				icon.size = Vector2(56, 56)
				var atlas := AtlasTexture.new()
				atlas.atlas = load("res://assets/ui/emotes%s.png" % ("2" if frame >= 8 else ""))
				atlas.region = Rect2((frame % 8) * 128.0, 0.0, 128.0, 128.0)
				icon.texture = atlas
				icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				wheel.add_child(icon)
	(wheel.get_child(0) as Button).grab_focus()

func _close_wheel() -> void:
	if is_instance_valid(wheel): wheel.queue_free()
	wheel = null

func _unhandled_input(event: InputEvent) -> void:
	if room.is_empty() or room.phase != "lobby": return
	if event is InputEventKey and not event.echo:
		if event.keycode == KEY_Q:
			if event.pressed: _open_wheel()
			else: _close_wheel()
		elif event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_4:
			_social(str(Profile.cosmetics.get("social", GameConfig.SOCIAL_DEFAULT)[event.keycode - KEY_1]))
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_Y:
		if event.pressed: _open_wheel()
		else: _close_wheel()
	if Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.1:
		if social.has(local_id) and str(social[local_id].item).begins_with("dance"): _social("stop")

func _process(delta: float) -> void:
	elapsed += delta
	if not OS.has_feature("web"): mapper.poll()
	if is_instance_valid(quick_clock): _update_quick_clock()
	if invite_feedback_left > 0.0:
		invite_feedback_left -= delta
		if invite_feedback_left <= 0.0 and is_instance_valid(invite_feedback): invite_feedback.text = ""
	if not lan_screen and room.is_empty():
		online_elapsed += delta
		if online_state == "probing" and online_elapsed >= GameConfig.ONLINE_STATUS_TIMEOUT_SECONDS: _online_failed()
		elif online_state == "offline" and online_elapsed >= GameConfig.ONLINE_RETRY_SECONDS: _start_probe(); _update_status()
		if online_state == "online":
			ping_elapsed += delta
			if ping_elapsed >= GameConfig.ONLINE_PING_SECONDS: _send_ping()
	if lan_screen and room.is_empty():
		lan_refresh_elapsed += delta
		if lan_refresh_elapsed >= GameConfig.LAN_DISCOVERY_INTERVAL_SECONDS:
			lan_refresh_elapsed = 0.0
			LanDiscovery.request_rooms()
			_refresh_room_list()
		if invite_lookup_elapsed > 0.0:
			invite_lookup_elapsed += delta
			if invite_lookup_elapsed >= 3.0:
				invite_lookup_elapsed = 0.0
				invite_lookup_code = ""
				notice.text = I18n.t("online_room_not_found")
	if connection_pending:
		connection_elapsed += delta
		retry_elapsed += delta
		if hosting_here and connection_elapsed >= GameConfig.HOST_START_TIMEOUT_SECONDS:
			_connection_failed()
		elif connection_elapsed >= GameConfig.NET_CONNECT_TIMEOUT_SECONDS:
			_connection_failed()
		elif retry_elapsed >= GameConfig.NET_CONNECT_RETRY_SECONDS and retry_count < GameConfig.NET_CONNECT_MAX_ATTEMPTS:
			_attempt_connect()
	if local and room.get("phase") == "voting":
		if local_vote.step(delta):
			room.arena_id = local_vote.winner
			room.phase = "loading"
		_room_changed(room)
	queue_redraw()

func _exit_tree() -> void:
	if connection_pending and hosting_here: Net.stop_host_server()
	mapper.close()

## Altura (en pantalla) de la coronilla del muñeco en su peana, para poner encima el nombre.
func _lobby_head_y(character: String, slot: int) -> float:
	var top: float = GameConfig.SPRITE_TOP_Y.get(character, 40.0)
	var grow := 1.15 if slot == 1 else 1.0
	return GameConfig.LOBBY_DOLL_FEET_Y - (CharacterAnim.feet_y(CharacterAnim.metadata()) - top) * GameConfig.LOBBY_DOLL_SCALE * grow

func _draw() -> void:
	draw_texture_rect(background, Rect2(Vector2.ZERO, size), false)
	var animation_time := 0.0 if Settings.reduce_motion else elapsed
	for center in [Vector2(125, 245), Vector2(1145, 245)]:
		draw_circle(center, 36.0 + sin(animation_time * 7.0) * 4.0, Color(1, 0.35, 0.08, 0.10))
	for index in 9:
		var dust := Vector2(fposmod(index * 173.0 + animation_time * 12.0, 1280), fposmod(index * 83.0 + animation_time * 24.0, 600))
		draw_circle(dust, 1.5, Color(0.9, 0.8, 0.7, 0.2))
	var spider := Vector2(1110, 100 + sin(animation_time * TAU / 10.0) * 45)
	draw_line(Vector2(1110, 0), spider, Color(0.5, 0.5, 0.5, 0.5), 1)
	draw_circle(spider, 5, Color("0b0710"))
	for index in 5:
		draw_circle(Vector2(fposmod(index * 330.0 + animation_time * 7, 1550) - 130, 580), 160, Color(0.5, 0.4, 0.6, 0.025))
	if room.is_empty(): return
	var order := _display_order()
	for slot in order.size():
		var index := order[slot]
		if index < 0: continue
		var player: Dictionary = roster[index]
		var center: Vector2 = GameConfig.LOBBY_PEDESTALS[slot]
		var color_index := int(player.team) if room.get("mode") == "greed" else index
		var key := "%s_%s" % [player.character, ["coral", "azul", "lima", "hueso"][color_index]]
		var sheet: Texture2D = sheets.get(key)
		var color_name: String = key.get_slice("_", key.get_slice_count("_") - 1)
		if sheet == null and not Puppet.available(str(player.character), color_name): continue
		var pose: Dictionary = social.get(int(player.peer_id), {})
		var item := str(pose.get("item", ""))
		var angle := 0.0
		var scale_value := Vector2.ONE * (1.15 if slot == 1 else 1.0)
		var lift := 0.0
		var row := 0
		if not Settings.reduce_motion:
			match item:
				"dance_0": angle = sin(animation_time * TAU * 4) * deg_to_rad(15); lift = absf(sin(animation_time * 8)) * 8
				"dance_1": scale_value.x *= -1 if int(animation_time / 0.12) % 2 else 1; lift = absf(sin(animation_time * 8)) * 12
				"dance_2": lift = absf(sin(animation_time * 5)) * 35; scale_value *= Vector2(1 - lift / 150, 1 + lift / 150)
				"dance_3": angle = sin(animation_time * 30) * 0.06; row = CharacterAnim.row(CharacterAnim.metadata(), "win")
		var feet := Vector2(center.x, GameConfig.LOBBY_DOLL_FEET_Y)
		if bool(player.get("ready", false)):
			draw_set_transform(feet + Vector2(0, 14), 0.0, Vector2(1.0, 0.26))
			draw_arc(Vector2.ZERO, 106.0, 0.0, TAU, 64, Color("7ed957", 0.6), 5.0, true)
			draw_circle(Vector2.ZERO, 100.0, Color("7ed957", 0.08))
		var anim_name := "win" if row != 0 else "idle"
		var color_id: String = ["coral", "azul", "lima", "hueso"][color_index]
		if Puppet.available(str(player.character), color_id):
			# Fase 21: muñeco 2D (títere), como en la partida y el menú.
			var base := Transform2D(angle, scale_value * GameConfig.LOBBY_DOLL_SCALE, 0.0, feet + Vector2(0, -lift))
			var doll_time := animation_time + slot * 0.9
			var pose_data := Puppet.pose(anim_name, fposmod(doll_time * 1.6, 1.0), 1.0, doll_time, doll_time)
			Puppet.draw(self, str(player.character), color_id, Vector2.ZERO, PuppetView.SCALE_IN_FRAME, 1.0, Vector2.ONE, pose_data, Color.WHITE, 0.0, base)
		else:
			draw_set_transform(feet + Vector2(0, -lift), angle, scale_value * GameConfig.LOBBY_DOLL_SCALE)
			var meta := CharacterAnim.metadata()
			var frame_index := CharacterAnim.frame_at(meta, anim_name, animation_time + slot * 0.37)
			draw_texture_rect_region(sheet, Rect2(-112, -CharacterAnim.feet_y(meta), 224, 256), Rect2(frame_index * 224, (row if row != 0 else CharacterAnim.row(meta, "idle", "down")) * 256, 224, 256))
		draw_set_transform(Vector2.ZERO)
		if item.begins_with("dance"):
			draw_string(ThemeDB.fallback_font, center + Vector2(55, -155 - lift), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GameConfig.EMBER)
		if elapsed - float(pose.get("time", -10)) < GameConfig.SOCIAL_SECONDS:
			if item.begins_with("shout"):
				draw_string(ThemeBuilder.title_font(18), center + Vector2(-160, -205), I18n.t(item), HORIZONTAL_ALIGNMENT_CENTER, 320, 18, GameConfig.EMBER)
			else:
				var frame := GameConfig.SOCIAL_EMOTES.find("jaja" if item == "dance_3" else item)
				if frame >= 0:
					var texture: Texture2D = load("res://assets/ui/emotes%s.png" % ("2" if frame >= 8 else ""))
					draw_texture_rect_region(texture, Rect2(center + Vector2(-32, -235), Vector2(64,64)), Rect2((frame % 8) * 128, 0, 128,128))
