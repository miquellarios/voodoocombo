extends Node2D

const OFFSET := Vector2(40, 60)
const ITEMS := ["magnet", "boots", "cloak", "pin", "frost", "sheep", "ring", "bomb", "gold_rain"]
const SKILL_ICONS := preload("res://assets/ui/habilidades.png")
const SKILL_ORDER := ["ember", "blink", "cleave", "roar", "wrench", "mine", "skull", "pit",
	"icicle", "blizzard", "hook", "barrel", "crows", "pumpkin", "bite", "smoke",
	"thrust", "charge", "spores", "shroom", "fang", "bats", "trident", "firetrail"]   # fase 23 (tools/arte/export_fase23.py)
const PROJECTILE_TEXTURE := preload("res://assets/items/proyectiles.png")
const PROJECTILE_ORDER := ["ember", "skull", "wrench", "bomb", "mine", "mine_armed",
	"icicle", "hook", "crow", "trident", "barrel", "pumpkin", "pumpkin_armed", "shroom"]   # fase 23
const SKILL_SLOT_SCRIPT := preload("res://ui/skill_slot.gd")
const COIN_TEXTURE := preload("res://assets/items/doblon.png")
const COIN_SHADOW_TEXTURE := preload("res://assets/items/doblon_sombra.png")
const CHEST_TEXTURE := preload("res://assets/items/cofre.png")
const SPELL_TEXTURE := preload("res://assets/items/hechizos.png")
const SPELL_EFFECT_TEXTURE := preload("res://assets/ui/efectos_hechizos.png")
const SPELL_EFFECT_ORDER := ["oveja_a", "oveja_b", "hielo", "capa", "iman", "botas", "anillo", "alfiler", "lanzar", "escarcha"]
const SPELL_SLOT_TEXTURE := preload("res://assets/ui/hechizo_ranura.png")
const SPELL_GLOW_TEXTURE := preload("res://assets/ui/hechizo_brillo.png")
const SPELL_KEY_E_TEXTURE := preload("res://assets/ui/tecla_e.png")
const STITCHES_TEXTURE := preload("res://assets/ui/costuras.png")
const TEAM_CHEST_TEXTURES := [preload("res://assets/items/cofre_equipo_coral.png"), preload("res://assets/items/cofre_equipo_azul.png")]
const MEDALS_TEXTURE := preload("res://assets/ui/medallas.png")
const SPELL_KEY_B_TEXTURE := preload("res://assets/ui/tecla_b.png")
const TRAP_ICONS_TEXTURE := preload("res://assets/ui/trampas_iconos.png")
const SAFE_ZONE_FOG_TEXTURE := preload("res://assets/ui/zona_niebla.png")
const SAFE_ZONE_FOG_SHADER := preload("res://assets/ui/safe_zone_fog.gdshader")
const BIOME_COLORS := [[Color("2b3a2a"), Color("243223")], [Color("33402a"), Color("2b3723")], [Color("2a3a4a"), Color("233241")], [Color("3a2a2a"), Color("322323")]]
const SETTINGS_VIEW := preload("res://scenes/settings/settings_view.gd")

var simulation: MatchSim
var simulation_accumulator := 0.0
var pending_dash := false
var pending_spell := false
var pending_skill1 := false
var pending_skill2 := false
# Fase 17: punto del suelo al que apunta el jugador (ratón o stick derecho), en coordenadas de la arena.
var aim_world := Vector2.ZERO
var skill_shots: Array[Dictionary] = []
var skill_zones: Array[Dictionary] = []
# Efectos que solo se dibujan (tajos, ondas, explosiones, almas): no afectan a la partida.
var skill_fx: Array[Dictionary] = []
var shots_age := 0.0
var skill_icon_atlases: Dictionary = {}
var cursor_in_match := false
var state := "menu"
var mode := "voodoo"
var elapsed := 0.0
var remaining := 90.0
var countdown := 0.0
var seed_value := 0
var arena: Dictionary = {}
var previous_arena_id := ""
var selected_arena_id := ""
var safe_zone_step := 0
var safe_zone_warning_step := 0
var fog_material: ShaderMaterial
var chest_fade_alpha: Array[float] = []
var obstacle_rects: Array[Rect2] = []
var player_hitbox_rects: Array[Rect2] = []
var hazard_runtime: Array[Dictionary] = []
var players: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var pin_projectiles: Array[Dictionary] = []
var chests: Array[Vector2] = []
var opened_chests: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var hud: CanvasLayer
var hud_root: Control
var floating: Array[Dictionary] = []
var spell_effects: Array[Dictionary] = []
var spell_screen_flash_time := 0.0
var spell_screen_flash_color := GameConfig.EMBER
var dash_trails: Array[Dictionary] = []
# Fase 16: polvo y estrellas en la arena (debajo y encima de los muñecos) y monedas que aparecen con rebote.
var world_dust: Array[Dictionary] = []
var world_stars: Array[Dictionary] = []
var world_rings: Array[Dictionary] = []
var dust_emit: Dictionary = {}
var coin_spawn_fx: Dictionary = {}
var countdown_shown := -1
var countdown_go_left := 0.0
const CROWN_TEXTURE := preload("res://assets/characters/crown.png")
var dash_trail_emit := 0.0
var roll_time := 0.0
var roll_player := -1
var roll_result := ""
var frenzy_notified := false
var arena_background: Texture2D
var arena_objects: Texture2D
var arena_object_rects: Array[Dictionary] = []
var character_metadata: Dictionary = {}
var loading_metadata: Dictionary = {}
var character_sheets: Dictionary = {}
var hazard_sheets: Dictionary = {}
var item_metadata: Dictionary = {}
var spell_atlases: Array[AtlasTexture] = []
var score_name_labels: Array[Label] = []
var score_cards: Array[NinePatchRect] = []
var score_tag_labels: Array[Label] = []
var score_number_labels: Array[Label] = []
var score_life_icons: Array = []
var score_portraits: Array[TextureRect] = []
var score_frames: Array[TextureRect] = []
var score_frame_skulls: Array[Label] = []
var score_crowns: Array[TextureRect] = []
var score_values: Array[int] = []
var score_change_times: Array[int] = []
var bots_dash_global_left := 0.0
var end_wait := 0.0
var results_elapsed := 0.0
var results_ranking: Array[Dictionary] = []
var results_awards: Dictionary = {}
var results_xp := 0
var results_characters: Array[PuppetView] = []
var results_bubbles: Array[Dictionary] = []
var results_emote_cooldown := 0.0
var settings_return_state := "menu"
var result_bot_emote_at: Array[float] = []
var character_preview: PuppetView
var character_preview_id := "mago"
var character_idle := 0.0
var locker_tab := "character"
var locker_name_label: Label
var locker_role_label: Label
var locker_frame_preview: TextureRect
var locker_trail_preview: Panel
var locker_social_slot := 0
var locker_preview_item := ""
var spell_notice_time := 0.0
var spell_notice_item := ""
var last_input_controller := false
var loading_elapsed := 0.0
var loading_tip_index := -1
var nick_line_edit: LineEdit
var nick_error_label: Label
var nick_dialog_returns_to_characters := false
var player_name_font: Font
var menu_dolls: Array[PuppetView] = []
var player_facing := {}
# Fase 20: pequeñas animaciones hechas en código sobre las hojas: arrancar/frenar, darse la vuelta y cambiar
# de dirección (índice del jugador → momento y tipo).
var move_kicks := {}
var walk_cycles := {}
# Fase 21: cámara que te sigue con zoom (estilo LoL). Solo en partida; en menús y resultados, sin cámara.
var camera: Camera2D
var arrow_layer: Node2D
var puppet_facing := {}   # fase 20: 1 mirando a la derecha, -1 a la izquierda (el títere solo se ve de lado)   # fase 20: las piernas van al ritmo de lo que avanza el muñeco (no patina)
var was_moving := {}
var facing_signs := {}
var facing_flip_at := {}
var facing_rows := {}
var facing_row_at := {}
## Solo para sacar las miniaturas de las arenas (tools): la partida sin muñecos ni punto de mira.
var hide_actors := false
var cast_started_at := {}
var hit_flashes: Array[Dictionary] = []
var zone_display_rect := Rect2()
var zone_burn := 0.0
var zone_edge_strength := 0.25
var respawn_rings: Array[Dictionary] = []
var kill_feed_layer: Control = null
var heart_lost_at := {}
# Fase 22 (sensación): inclinación suavizada, dash (inicio, aterrizaje y estela), golpes y lanzamientos.
var feel_lean := {}
var feel_time := {}
var dash_was := {}
var dash_start_at := {}
var dash_end_at := {}
var puppet_trails := {}
var hit_dir := {}
var cast_dir := {}
var camera_kick := Vector2.ZERO
# Fase 23: reloj de las animaciones de los muñecos (se para en el parón de golpe y va lento en la cámara lenta).
var puppet_clock := 0.0
var practice_mode := false   # fase 23: campo de práctica desde la taquilla
var slowmo_left := 0.0
var fps_layer: CanvasLayer = null
var taunt_pop_times := {}
var match_sheets := {}
var match_metadata := {}
var menu_doll_time := 0.0
var floating_coin_font: Font
var floating_notice_font: Font
var menu_logo_tween: Tween
var lobby_return := false
var network_match := false
var local_player := 0
var client_match: ClientMatch
var ping_ms := 0
var ping_clock := 0.0
var tension_second := -1
var challenges: Array[String] = []
var round_number := 1
var round_wait := 0.0
var sudden_death := false
var team_scores: Array[int] = [0,0]
var team_score_labels: Array[Label] = []
var team_chest_icons: Array[TextureRect] = []
var pickup_streak_value := 0
var pickup_streak_count := 0
var pickup_streak_time := 0.0
var pickup_streak_position := Vector2.ZERO
var hud_floating_labels: Array[Label] = []
var match_node_baseline := 0
var match_node_audit_time := 0.0
var match_node_warning_logged := false
var last_leader_index := -1
var leader_name_since := -100.0

func _build_online() -> void:
	_clear_hud()
	state = "online"
	var root := _new_overlay()
	var lobby := OnlineLobby.new()
	root.add_child(lobby)
	lobby.exit_requested.connect(_build_menu)
	lobby.online_match_requested.connect(_begin_online_match)
	lobby.locker_requested.connect(func(): lobby_return = true; _build_characters())
	lobby.local_match_requested.connect(func(config: Dictionary): _begin_match(str(config.arena_id), config))

func _locker_back() -> void:
	if lobby_return:
		lobby_return = false
		if not Net.room.is_empty(): Net.request_lobby_action("cosmetics", {"character": Profile.character, "cosmetics": Profile.cosmetics})
		_build_online()
	else: _build_menu()

func _begin_online_match(room: Dictionary) -> void:
	if network_match and state in ["loading", "countdown", "playing", "paused"]: return
	network_match = true
	skill_fx.clear()
	pending_skill1 = false
	pending_skill2 = false
	pickup_streak_value = 0
	pickup_streak_count = 0
	pickup_streak_time = 0.0
	team_scores = [0, 0]
	last_leader_index = -1
	simulation = null
	client_match = ClientMatch.new()
	client_match.setup(room.initial, Net.local_peer_id())
	local_player = client_match.player_index
	_read_state(room.initial)
	_load_match_art()
	_build_loading()

## Hoja de la partida (vista desde arriba). Si no existe, la de 3/4 de siempre.
func _load_match_sheet(key: String) -> Texture2D:
	var path := "res://assets/characters/cenital/%s.png" % key
	if ResourceLoader.exists(path): return load(path)
	var sheet_path := "res://assets/characters/%s.png" % key
	return load(sheet_path) if ResourceLoader.exists(sheet_path) else null

## Fase 19: si la arena tiene su versión en 3D (tools/arte/arenas3d.py), se usa esa, con la capa de obstáculos
## que se vuelve a pintar encima del muñeco que pasa por detrás.
func _load_arena_background() -> void:
	arena_background = null
	arena_objects = null
	arena_object_rects.clear()
	if str(arena.background).is_empty(): return
	var folder := "res://assets/arenas/" + str(arena.background).get_base_dir() + "/"
	if ResourceLoader.exists(folder + "fondo3d.png"):
		arena_background = load(folder + "fondo3d.png")
		if ResourceLoader.exists(folder + "objetos3d.png") and FileAccess.file_exists(folder + "objetos3d.json"):
			arena_objects = load(folder + "objetos3d.png")
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + "objetos3d.json"))
			if parsed is Dictionary:
				for entry: Dictionary in parsed.get("obstacles", []):
					var index := int(entry.get("index", -1))
					var r: Array = entry.get("rect", [])
					if index < 0 or index >= arena.obstacles.size() or r.size() < 4: continue
					var hitbox: Array = arena.obstacles[index].get("hitbox", arena.obstacles[index].get("rect", [0, 0, 0, 0]))
					arena_object_rects.append({"rect": Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])), "base_y": float(hitbox[1]) + float(hitbox[3])})
	else:
		arena_background = load("res://assets/arenas/" + str(arena.background))

## Vuelve a pintar los obstáculos que tienen un muñeco detrás (con los pies más arriba que su base), para que
## lo tapen como en 3D. La capa de obstáculos es igual que el fondo, así que no se nota la costura.
func _draw_arena_occluders() -> void:
	if arena_objects == null or arena_object_rects.is_empty(): return
	var scale_x := float(arena_objects.get_width()) / 1280.0
	var scale_y := float(arena_objects.get_height()) / 680.0
	for entry in arena_object_rects:
		var rect: Rect2 = entry.rect
		var behind := false
		for player in players:
			if bool(player.get("disconnected", false)) or float(player.get("dead_left", 0.0)) > 0.0: continue
			var feet: Vector2 = Vector2(player.pos) + Vector2(0, GameConfig.PLAYER_FEET_BELOW)   # fase 20: los pies de verdad del títere
			if feet.y >= float(entry.base_y): continue
			var body := Rect2(feet + Vector2(-34, -110), Vector2(68, 116))
			if body.intersects(rect): behind = true
		if behind:
			var source := Rect2((rect.position.x + 40.0) * scale_x, (rect.position.y + 40.0) * scale_y, rect.size.x * scale_x, rect.size.y * scale_y)
			draw_texture_rect_region(arena_objects, rect, source)

func debug_hide_actors(value: bool) -> void:
	hide_actors = value

func _load_match_art() -> void:
	_load_arena_background()
	for player in players:
		var key := "%s_%s" % [player.character, player.sprite_color]
		if not character_sheets.has(key): character_sheets[key] = load("res://assets/characters/%s.png" % key) if ResourceLoader.exists("res://assets/characters/%s.png" % key) else null
		if not match_sheets.has(key): match_sheets[key] = _load_match_sheet(key)

func _network_snapshot(snapshot: Dictionary) -> void:
	if not network_match or client_match == null or state in ["results", "match_end"]: return
	client_match.receive(snapshot)
	shots_age = 0.0
	if state in ["loading", "countdown"]:
		state = "playing"
		_build_hud()

func _network_events(events: Array) -> void:
	if network_match: _handle_events(events)

func _network_lost(reason: String) -> void:
	if not network_match: return
	network_match = false
	_build_menu()
	_label(hud_root, I18n.t(reason), Vector2(0, 265), 22, GameConfig.LOSS_TEXT, true)

func _network_process(delta: float) -> void:
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	simulation_accumulator += minf(delta, GameConfig.NET_MAX_FRAME)
	while simulation_accumulator >= GameConfig.NET_TICK:
		simulation_accumulator -= GameConfig.NET_TICK
		client_match.predict(move, GameConfig.NET_TICK, pending_dash)
		Net.request_input(client_match.seq, move, pending_dash, pending_spell)
		if pending_dash: Net.request_intent(client_match.seq, "dash", aim_world)
		if pending_spell: Net.request_intent(client_match.seq, "spell", aim_world)
		if pending_skill1: Net.request_intent(client_match.seq, "skill1", aim_world)
		if pending_skill2: Net.request_intent(client_match.seq, "skill2", aim_world)
		pending_dash = false
		pending_spell = false
		pending_skill1 = false
		pending_skill2 = false
	_read_state(client_match.render(delta, simulation_accumulator / GameConfig.NET_TICK))
	ping_clock += delta
	if ping_clock >= 1.0:
		ping_clock = 0.0
		Net.request_ping(Time.get_ticks_msec())
	_update_hud()
	queue_redraw()

func _ready() -> void:
	Net.snapshot_received.connect(_network_snapshot)
	Net.events_received.connect(_network_events)
	Net.disconnected.connect(_network_lost)
	Net.room_changed.connect(func(room: Dictionary):
		if network_match and room.phase == "lobby" and state in ["results", "match_end"]: _build_online()
	)
	Net.pong_received.connect(func(stamp: int): ping_ms = Time.get_ticks_msec() - stamp)
	get_window().title = "VoodooCombo " + GameConfig.PROJECT_VERSION
	_setup_glow_layer()
	Settings.apply_display()
	player_name_font = ThemeBuilder.font("Oswald-Medium.woff2")
	floating_coin_font = ThemeBuilder.font("Oswald-Bold.woff2")
	floating_notice_font = ThemeBuilder.font("Cinzel-Bold.woff2")
	previous_arena_id = Profile.last_arena_id
	var metadata: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/characters.json"))
	if metadata is Dictionary:
		character_metadata = metadata
	var loading_source: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/carga.json"))
	if loading_source is Dictionary:
		loading_metadata = loading_source
	var items_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/items/items.json"))
	if items_data is Dictionary:
		item_metadata = items_data.get("items", {})
	var spell_info: Dictionary = item_metadata.get("hechizos", {})
	for frame in range(ITEMS.size()):
		var atlas := AtlasTexture.new()
		atlas.atlas = SPELL_TEXTURE
		atlas.region = Rect2(frame * int(spell_info.get("frame_w", 128)), 0, int(spell_info.get("frame_w", 128)), int(spell_info.get("frame_h", 128)))
		spell_atlases.append(atlas)
	Fx.floating_text.connect(_on_floating_text)
	Fx.shake.connect(_on_shake)
	# Enlace de invitación (?sala=KWET7): al terminar el arranque te mete directamente en esa sala.
	Net.pending_invite_code = OnlineConfig.take_invite_from_page()
	if OS.has_feature("web"):
		_build_web_start()
	else:
		_after_start()
	if SessionLog.previous_session_crashed: call_deferred("_show_crash_notice")

func _after_start() -> void:
	if Profile.nick.strip_edges().is_empty(): _build_nickname_dialog()
	elif not Net.pending_invite_code.is_empty(): _build_online()
	else: _build_menu()

# Web: el navegador no deja sonar el audio hasta que el jugador toca algo, así que la primera pantalla pide un clic.
func _build_web_start() -> void:
	_clear_hud()
	state = "web_start"
	var root := _new_overlay()
	var backdrop := _screen_backdrop()
	root.add_child(backdrop)
	var logo := TextureRect.new()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture = load("res://assets/ui/logo_brasa.png")
	logo.position = Vector2(360, 150)
	logo.size = Vector2(560, 253)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)
	var prompt := _label(root, I18n.t("web_click_to_play"), Vector2(0, 470), 26, GameConfig.EMBER, false)
	if not Settings.reduce_motion:
		# El tween va ligado al texto: si fuese del nodo principal, al borrar la pantalla daría vueltas sin fin.
		var blink := prompt.create_tween().set_loops()
		blink.tween_property(prompt, "modulate:a", 0.35, 0.7)
		blink.tween_property(prompt, "modulate:a", 1.0, 0.7)
	if not Net.pending_invite_code.is_empty():
		_label(root, I18n.t("joining_room") % Net.pending_invite_code, Vector2(0, 530), 20, GameConfig.BONE_TEXT, false)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(func(event: InputEvent): if event is InputEventMouseButton and event.pressed: _leave_web_start())

func _leave_web_start() -> void:
	if state != "web_start": return
	Sfx.play_tone(660.0, 0.08)
	_after_start()

func _show_crash_notice() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	Settings.scale_canvas_layer(layer)
	add_child(layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color("0b0710", 0.86)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(backdrop)
	var panel := PanelContainer.new()
	# Centrado y del alto justo de lo que lleva dentro (antes tenía un alto fijo y sobraba medio panel vacío).
	panel.custom_minimum_size = Vector2(640, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("241838")
	panel_style.border_color = GameConfig.EMBER
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	# Arreglo (fase 18): el margen va en el estilo del panel (un VBoxContainer no tiene margen y el título
	# quedaba pegado al borde).
	panel_style.content_margin_left = 32
	panel_style.content_margin_right = 32
	panel_style.content_margin_top = 28
	panel_style.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)
	var title := Label.new()
	title.text = I18n.t("crash_notice_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ThemeBuilder.title_font(25))
	title.add_theme_color_override("font_color", GameConfig.EMBER)
	content.add_child(title)
	var message := Label.new()
	message.text = I18n.t("crash_notice_body")
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_font_size_override("font_size", 18)
	content.add_child(message)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	content.add_child(buttons)
	var open_logs := Button.new()
	open_logs.text = I18n.t("logs_open")
	open_logs.pressed.connect(func(): OS.shell_open(ProjectSettings.globalize_path("user://logs")))
	buttons.add_child(open_logs)
	var close := Button.new()
	close.text = I18n.t("menu")
	close.pressed.connect(func():
		layer.queue_free()
		_focus_first_button())
	buttons.add_child(close)
	close.call_deferred("grab_focus")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: Net.stop_host_server()

func _process(delta: float) -> void:
	_update_camera(delta)
	slowmo_left = maxf(0.0, slowmo_left - delta)
	puppet_clock += delta * (0.0 if Fx.hitstop > 0.0 else _time_scale())
	if state in ["loading", "countdown", "playing"]: _audit_match_node_growth(delta)
	if state == "playing" and pickup_streak_value > 0:
		pickup_streak_time = maxf(0.0, pickup_streak_time - delta)
		if pickup_streak_time <= 0.0: _finish_pickup_streak()
	if state == "match_end":
		end_wait = maxf(0.0, end_wait - delta)
		if end_wait == 0.0: _show_results()
		return
	if state == "results":
		results_elapsed += delta
		results_emote_cooldown = maxf(0.0, results_emote_cooldown - delta)
		_update_result_emotes(delta)
		if not network_match and results_elapsed >= GameConfig.RESULTS_AUTO_MENU_SECONDS: _build_menu()
		return
	if state == "menu":
		_update_menu_dolls(delta)
		if not Settings.reduce_motion: character_idle += delta
		if is_instance_valid(character_preview): _update_character_preview()
		return
	if state == "locker":
		if not Settings.reduce_motion:
			character_idle += delta
			if is_instance_valid(locker_trail_preview): locker_trail_preview.modulate.a = GameConfig.LOCKER_TRAIL_PULSE_ALPHA + sin(character_idle * GameConfig.LOCKER_TRAIL_PULSE_RATE) * GameConfig.LOCKER_TRAIL_PULSE_AMOUNT
		if is_instance_valid(character_preview): _update_character_preview()
		return
	if state == "loading":
		loading_elapsed = minf(GameConfig.LOADING_SECONDS, loading_elapsed + delta)
		var next_tip := posmod(floori(loading_elapsed / GameConfig.LOADING_TIP_INTERVAL), GameConfig.LOADING_TIP_COUNT)
		if next_tip != loading_tip_index:
			loading_tip_index = next_tip
			var tip_label := hud_root.get_node_or_null("LoadingTip") as Label if is_instance_valid(hud_root) else null
			if tip_label: tip_label.text = I18n.t("loading_tip_%d" % (loading_tip_index + 1))
		var progress := hud_root.get_node_or_null("LoadingProgress") as ProgressBar if is_instance_valid(hud_root) else null
		if progress: progress.value = loading_elapsed / GameConfig.LOADING_SECONDS * GameConfig.LOADING_PERCENT_MAX
		var skip_prompt := hud_root.get_node_or_null("LoadingSkip") as Label if is_instance_valid(hud_root) else null
		if skip_prompt: skip_prompt.visible = loading_elapsed >= GameConfig.LOADING_SKIP_SECONDS and _is_practice_match()
		if loading_elapsed >= GameConfig.LOADING_SECONDS: _start_countdown()
		return
	if state == "playing" and Input.is_action_just_pressed("dash"):
		_start_dash(0)
	if state == "playing" and Input.is_action_just_pressed("use_spell"):
		_use_spell(0)
	if state == "playing":
		if Input.is_action_just_pressed("skill_1"): pending_skill1 = true
		if Input.is_action_just_pressed("skill_2"): pending_skill2 = true
		aim_world = _current_aim()
		shots_age += delta
		_update_skill_fx(delta)
	_update_cursor()
	if state in ["playing", "countdown"]: _update_world_fx(delta)
	if state in ["playing", "countdown", "match_end"]: _update_glow_particles(delta)
	if state == "playing":
		_update_dash_trails(delta)
		for flash_index in range(hit_flashes.size() - 1, -1, -1):
			hit_flashes[flash_index].time = float(hit_flashes[flash_index].time) + delta
			if float(hit_flashes[flash_index].time) >= 0.25: hit_flashes.remove_at(flash_index)
		for ring_index in range(respawn_rings.size() - 1, -1, -1):
			respawn_rings[ring_index].time = float(respawn_rings[ring_index].time) + delta
			if float(respawn_rings[ring_index].time) >= 0.6: respawn_rings.remove_at(ring_index)
		_update_death_overlay()
		_update_spell_effects(delta)
		spell_notice_time = maxf(0.0, spell_notice_time - delta)
	if state == "countdown":
		countdown -= delta
		if ceili(countdown) != countdown_shown and countdown > 0.0:
			countdown_shown = ceili(countdown)
			Sfx.play("tick", 1.0 + (3 - countdown_shown) * 0.12)
		if countdown <= 0.0:
			state = "playing"
			countdown_shown = 0
			countdown_go_left = GameConfig.COUNTDOWN_GO_SECONDS
			Sfx.play("go")
			Fx.shake.emit(3.0)
		_update_hud()
		queue_redraw()
		return
	if state != "playing":
		_animate_floating(delta)
		return
	if network_match:
		_network_process(delta)
		return
	# El parón de golpe congela también la simulación; si no, al soltarlo todo daba un salto.
	if Fx.hitstop <= 0.0: simulation_accumulator += minf(delta, 0.25) * _time_scale()
	while simulation_accumulator >= GameConfig.LOCAL_SIM_TICK and state == "playing":
		var inputs: Array[Dictionary] = [{"move": Input.get_vector("move_left", "move_right", "move_up", "move_down"), "aim": aim_world, "dash": pending_dash, "spell": pending_spell, "skill1": pending_skill1, "skill2": pending_skill2}]
		sim_prev_positions = _simulation_positions()
		simulation.step(GameConfig.LOCAL_SIM_TICK, inputs)
		shots_age = 0.0
		pending_dash = false
		pending_spell = false
		pending_skill1 = false
		pending_skill2 = false
		simulation_accumulator -= GameConfig.LOCAL_SIM_TICK
		_read_simulation()
		_show_simulation_events()
	if state == "playing": _interpolate_player_positions(simulation_accumulator / GameConfig.LOCAL_SIM_TICK)
	if state == "playing":
		if not players.is_empty() and float(players[local_player].dash_left) > 0.0 and dash_trail_emit <= 0.0:
			_add_dash_trail(players[local_player].pos, players[local_player].color)
			dash_trail_emit = GameConfig.DASH_TRAIL_INTERVAL
		if fog_material != null:
			# Fase 19: la zona se cierra poco a poco (antes saltaba de golpe) y quema en rojo si estás fuera.
			var safe_rect := ZoneRules.safe_rect(safe_zone_step)
			if zone_display_rect.size == Vector2.ZERO or Settings.reduce_motion: zone_display_rect = safe_rect
			var close_step := minf(1.0, delta * GameConfig.ZONE_CLOSE_SPEED)
			zone_display_rect = Rect2(zone_display_rect.position.lerp(safe_rect.position, close_step), zone_display_rect.size.lerp(safe_rect.size, close_step))
			var zone_a := _ws(OFFSET + zone_display_rect.position)
			var zone_b := _ws(OFFSET + zone_display_rect.end)
			fog_material.set_shader_parameter("safe_bounds", Vector4(zone_a.x, zone_a.y, zone_b.x, zone_b.y))
			fog_material.set_shader_parameter("scroll_time", 0.0 if Settings.reduce_motion else elapsed * GameConfig.ZONE_FOG_SCROLL_SPEED)
			var outside := local_player < players.size() and mode == "voodoo" and float(players[local_player].get("dead_left", 0.0)) <= 0.0 and not safe_rect.has_point(players[local_player].pos)
			zone_burn = move_toward(zone_burn, 1.0 if outside and not Settings.reduce_flashes else 0.0, delta * 3.0)
			fog_material.set_shader_parameter("burn", zone_burn)
			# Mientras la zona no se ha empezado a cerrar, el borde brilla poco (si no, parece un marco).
			zone_edge_strength = move_toward(zone_edge_strength, 0.25 if safe_zone_step <= 0 else 1.0, delta * 1.5)
			fog_material.set_shader_parameter("edge_strength", zone_edge_strength)
		var public_players: Array[Dictionary] = []
		for player in players: public_players.append({"name": player.name, "score": player.score, "combo": player.combo})
		HttpEndpoint.set_status({"mode": mode, "time": remaining, "players": public_players})
		_update_hud()
		_animate_floating(delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if state == "web_start" and ((event is InputEventKey and event.pressed) or (event is InputEventJoypadButton and event.pressed)):
		get_viewport().set_input_as_handled()
		_leave_web_start()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == GameConfig.SETTINGS_F11_KEY:
		Settings.toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return
	# Fase 18b: F3 enseña los FPS arriba a la derecha (para ver si va fluido en cada ordenador).
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_toggle_fps_label()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		last_input_controller = true
	elif event is InputEventKey or event is InputEventMouseButton:
		last_input_controller = false
	if state == "results":
		if event is InputEventKey and event.pressed and not event.echo:
			results_elapsed = 0.0
			if event.keycode >= KEY_1 and event.keycode <= KEY_4:
				_launch_result_emote(int(event.keycode - KEY_1))
				get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton and event.pressed:
			results_elapsed = 0.0
			var dpad_emote := {JOY_BUTTON_DPAD_UP: 0, JOY_BUTTON_DPAD_RIGHT: 1, JOY_BUTTON_DPAD_DOWN: 2, JOY_BUTTON_DPAD_LEFT: 3}
			if dpad_emote.has(event.button_index):
				_launch_result_emote(int(dpad_emote[event.button_index]))
				get_viewport().set_input_as_handled()
	if state == "playing" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_SHIFT]:
			_start_dash(0)
		elif event.keycode == KEY_ESCAPE:
			state = "paused"
			_build_pause()
			get_viewport().set_input_as_handled()
	elif state == "paused" and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		state = "playing"
		_build_hud()
	elif state == "arena_select" and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_build_menu()
	elif state == "loading" and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE and loading_elapsed >= GameConfig.LOADING_SKIP_SECONDS and _is_practice_match():
		_start_countdown()
		get_viewport().set_input_as_handled()

func _begin_match(arena_id: String = "", overrides: Dictionary = {}) -> void:
	sim_prev_positions.clear()
	zone_display_rect = Rect2()
	zone_burn = 0.0
	zone_edge_strength = 0.25
	Fx.clear_text()
	spell_effects.clear()
	pin_projectiles.clear()
	skill_shots.clear()
	skill_zones.clear()
	skill_fx.clear()
	pending_skill1 = false
	pending_skill2 = false
	pickup_streak_value = 0
	pickup_streak_count = 0
	pickup_streak_time = 0.0
	team_scores = [0, 0]
	last_leader_index = -1
	network_match = false
	local_player = 0
	simulation = MatchSim.new()
	seed_value = int(Time.get_unix_time_from_system()) + randi()
	var roster: Array[Dictionary] = [
		{"name": Profile.nick, "character": Profile.character, "is_bot": false},
		{"name": "Mordisquitos", "character": "trol", "is_bot": true},
		{"name": "Conde Costura", "character": "gnomo", "is_bot": true},
		{"name": "Dama del Pantano", "character": "nigro", "is_bot": true}
	]
	var config := {"seed": seed_value, "mode": "voodoo", "arena_id": arena_id, "previous_arena": previous_arena_id, "players": roster}
	config.merge(overrides, true)
	simulation.setup(config)
	match_node_baseline = get_tree().get_node_count()
	match_node_audit_time = 0.0
	match_node_warning_logged = false
	_read_simulation()
	rng.seed = seed_value
	simulation_accumulator = 0.0
	pending_dash = false
	pending_spell = false
	previous_arena_id = str(arena.map_id)
	selected_arena_id = previous_arena_id
	Profile.last_arena_id = previous_arena_id
	Profile.save()
	_load_arena_background()
	for player in players:
		var key := "%s_%s" % [player.character, player.sprite_color]
		if not character_sheets.has(key): character_sheets[key] = load("res://assets/characters/%s.png" % key) if ResourceLoader.exists("res://assets/characters/%s.png" % key) else null
		if not match_sheets.has(key): match_sheets[key] = _load_match_sheet(key)
	floating.clear()
	_build_loading()

# La simulación va a 30 pasos por segundo. Para que en pantallas de 60/144 Hz los muñecos no se muevan a saltos,
# se dibujan entre la posición del paso anterior y la del actual.
var sim_prev_positions: Array[Vector2] = []

func _simulation_positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	if simulation != null:
		for player: Dictionary in simulation.players: result.append(player.pos)
	return result

func _interpolate_player_positions(alpha: float) -> void:
	if simulation == null or Fx.hitstop > 0.0: return
	var current := _simulation_positions()
	if sim_prev_positions.size() != current.size(): sim_prev_positions = current
	for index in mini(players.size(), current.size()):
		var from: Vector2 = sim_prev_positions[index]
		var to: Vector2 = current[index]
		players[index].pos = to if from.distance_to(to) > GameConfig.RENDER_SNAP_DISTANCE else from.lerp(to, clampf(alpha, 0.0, 1.0))

func _read_simulation() -> void:
	_read_state(simulation.snapshot())

func _read_state(data: Dictionary) -> void:
	if Fx.hitstop > 0 and state == "playing" and not bool(data.get("finished", false)): return
	if not Settings.reduce_motion and state == "playing" and remaining <= 5 and players.size() >= 2:
		var order := _score_order()
		if int(players[order[0]].score) - int(players[order[1]].score) <= 3:
			data = data.duplicate(true)
			for index in mini(players.size(), data.players.size()): data.players[index].pos = players[index].pos.lerp(data.players[index].pos, 0.7)
	for key in data:
		if key not in ["finished", "ack"]: set(key, data[key])

func _start_dash(_index: int) -> void:
	pending_dash = true

func _use_spell(_index: int) -> void:
	pending_spell = true

func _show_simulation_events() -> void:
	_handle_events(simulation.pop_events())

func _handle_events(events: Array) -> void:
	for event: Dictionary in events:
		Fx.feedback(event, local_player)
		if event.type == "coin_taken" and int(event.player) < score_number_labels.size():
			var label := score_number_labels[int(event.player)]
			var mine_pickup := int(event.player) == local_player
			# Fase 17: menos ruido visual. Las monedas que vuelan al marcador y el anillo grande son solo tuyos;
			# las de los rivales hacen un destello pequeño.
			if mine_pickup: Fx.fly_coin(_ws(event.pos + OFFSET), label.global_position + label.size * 0.5)
			world_rings.append({"pos": event.pos, "time": GameConfig.PICKUP_RING_SECONDS * (1.0 if mine_pickup else 0.6), "color": GameConfig.EMBER if int(event.combo) >= 12 else GameConfig.GOLD})
			Sfx.play("coin", pow(2.0, mini(int(event.combo), GameConfig.JUICE_COMBO_PITCH_STEPS) / 12.0), 1.0 if mine_pickup else 0.25)
			if int(event.player) == local_player:
				pickup_streak_value += int(event.value)
				pickup_streak_count += 1
				pickup_streak_time = GameConfig.PICKUP_STREAK_SECONDS
				pickup_streak_position = players[local_player].pos
				if int(event.combo) == 5: Fx.shake.emit(1.5)
			if int(event.player) < players.size() and SpellRules.is_active(players[int(event.player)], "ring"):
				Fx.sparks(_ws(event.pos + OFFSET), GameConfig.GOLD, 3)
		if event.type == "player_hit" and int(event.attacker) >= 0 and int(event.dropped) > 0 and bool(event.get("direct", false)) and score_number_labels.size() > int(event.victim):
			# Robo directo (fosa de almas): los doblones vuelan de un marcador al otro.
			Fx.fly_coin(score_number_labels[int(event.victim)].global_position, score_number_labels[int(event.attacker)].global_position)
			if int(event.attacker) == local_player or int(event.victim) == local_player:
				Fx.pop(I18n.t("steal"), _ws(players[int(event.attacker)].pos + OFFSET), GameConfig.EMBER)
		if event.type == "player_hit" and int(event.dropped) >= GameConfig.JUICE_HEAVY_COINS and (int(event.victim) == local_player or int(event.attacker) == local_player): _camera_punch()
		match str(event.type):
			"skill_cast", "skill_hit", "skill_end", "skill_bounce", "blink", "blast", "pit_open", "mine_armed", "coin_grabbed", "zone_end", "hook_pull", "bite_jump", "bite_steal", "bats", "heal", "midgame_rain":
				_skill_event(event)
			"coin_spawned":
				coin_spawn_fx[_coin_key(event.pos)] = -float(event.get("order", 0)) * GameConfig.COIN_SPAWN_STAGGER
				if int(event.get("order", 0)) == 0: Sfx.play("coin_spawn", randf_range(0.95, 1.1), 0.55)
			"dash_started":
				var dash_dir: Vector2 = event.get("dir", Vector2.RIGHT)
				# Fase 22: arranque con más impacto (polvo detrás, anillo en los pies y un tirón de cámara).
				_emit_dust(Vector2(event.pos) + Vector2(0, 20), -dash_dir, GameConfig.FEEL_DASH_DUST, 120.0)
				if int(event.player) < players.size():
					dash_start_at[int(event.player)] = elapsed
					world_rings.append({"pos": Vector2(event.pos) + Vector2(0, 20), "time": GameConfig.PICKUP_RING_SECONDS * 0.7, "color": Color(players[int(event.player)].color).lightened(0.4)})
				if int(event.player) == local_player: camera_kick += dash_dir.normalized() * GameConfig.CAMERA_KICK_DASH
				Sfx.play("whoosh", randf_range(0.92, 1.1), 1.0 if int(event.player) == local_player else 0.4)
			"player_bump":
				_emit_stars(event.pos, 6, 1.0)
				for key in ["a", "b"]: Fx.squash[int(event[key])] = GameConfig.JUICE_SQUASH_SECONDS * 1.6
				var bump_mine := int(event.a) == local_player or int(event.b) == local_player
				Sfx.play("bump", randf_range(0.9, 1.12), 0.85 if bump_mine else 0.3)
				if bump_mine:
					Fx.shake.emit(GameConfig.BUMP_SHAKE)
					Fx.vibrate(0.25)
			"dash_clash":
				_emit_stars(event.pos, 10, 1.5)
				Sfx.play("clang")
				if int(event.get("a", -1)) == local_player or int(event.get("b", -1)) == local_player: Fx.shake.emit(GameConfig.CLASH_SHAKE)
			"dash_wall":
				var wall_dir: Vector2 = event.get("dir", Vector2.RIGHT)
				_emit_dust(Vector2(event.pos) + wall_dir * 18.0, -wall_dir, 7, 90.0)
				_emit_stars(Vector2(event.pos) + wall_dir * 22.0 + Vector2(0, -16), 3, 0.8)
				Fx.squash[int(event.player)] = GameConfig.JUICE_SQUASH_SECONDS * 1.6
				Sfx.play("thud", randf_range(0.9, 1.1), 1.0 if int(event.player) == local_player else 0.4)
				if int(event.player) == local_player: Fx.shake.emit(GameConfig.WALL_SHAKE)
			"bot_taunt":
				# Fase 20: sin texto; el baile con notas ya se entiende y el "¡Olé!" tapaba el marcador.
				pass
			"player_hit":
				heart_lost_at[int(event.victim)] = elapsed
				if int(event.victim) < players.size():
					# Fase 22: hacia dónde le han dado (para que se incline y salga despedido hacia ese lado).
					var victim_pos: Vector2 = players[int(event.victim)].pos
					var from_pos: Vector2 = players[int(event.attacker)].pos if int(event.attacker) >= 0 and int(event.attacker) < players.size() else victim_pos + Vector2(0, 30)
					var push_dir := (victim_pos - from_pos).normalized() if victim_pos.distance_to(from_pos) > 1.0 else Vector2.RIGHT
					hit_dir[int(event.victim)] = push_dir
					if int(event.victim) == local_player:
						camera_kick += push_dir * GameConfig.CAMERA_KICK_HIT
						Fx.shake.emit(GameConfig.FEEL_HIT_SHAKE)
					elif int(event.attacker) == local_player:
						camera_kick += push_dir * GameConfig.CAMERA_KICK_HIT * 0.4
					var hit_at: Vector2 = Vector2(players[int(event.victim)].pos) + Vector2(0, -24)
					hit_flashes.append({"pos": hit_at, "time": 0.0, "color": GameConfig.HEART_COLOR if int(event.attacker) >= 0 else Color(0.8, 0.6, 1.0)})
					var hit_mine := int(event.victim) == local_player or int(event.attacker) == local_player
					_glow_burst(hit_at, Color(1.0, 0.55, 0.3, 0.9), 8 if hit_mine else 4, 240.0, 6.0, 0.3)
				Sfx.play("hit", randf_range(0.92, 1.08), 1.0 if int(event.victim) == local_player or int(event.attacker) == local_player else 0.5)
			"deposit":
				if int(event.team) >= 0 and int(event.team) < team_scores.size(): team_scores[int(event.team)] += int(event.value)
				Fx.fly_coin(_ws(event.pos + OFFSET), _ws(event.base + OFFSET))
				Sfx.play_tone(420,0.04)
			"round_over":
				Fx.pop(I18n.t("round") % int(event.next_round), Vector2(640,300), GameConfig.EMBER)
			"round_started":
				_read_state(event.snapshot)
				if network_match: client_match.setup(event.snapshot, Net.local_peer_id())
				_load_match_art()
				Fx.pop(I18n.t("objective_" + mode),Vector2(640,230),GameConfig.EMBER)
			"eliminated":
				Fx.sparks(_ws(event.pos + OFFSET), GameConfig.BONE_TEXT, 24)
			# Fase 19: muertes y vuelta a la partida.
			"player_killed":
				var victim := int(event.victim)
				var killer := int(event.attacker)
				var at: Vector2 = Vector2(event.pos) + OFFSET
				var kill_mine := victim == local_player or killer == local_player
				_emit_dust(Vector2(event.pos), Vector2.UP, 8 if kill_mine else 5, 120.0)
				if kill_mine:
					Fx.sparks(_ws(at), GameConfig.HEART_COLOR, 18)
					Fx.pop(I18n.t("ko"), _ws(at + Vector2(0, -70)), GameConfig.HEART_COLOR)
					_glow_burst(Vector2(event.pos) + Vector2(0, -20), GameConfig.HEART_COLOR, 18, 320.0, 9.0, 0.55)
				else:
					_glow_burst(Vector2(event.pos) + Vector2(0, -20), GameConfig.HEART_COLOR, 8, 220.0, 7.0, 0.45)
				Sfx.play("thud", 0.7, 1.0 if victim == local_player or killer == local_player else 0.5)
				if victim == local_player or killer == local_player:
					if not Settings.reduce_motion:
						Fx.hitstop = GameConfig.KILL_HITSTOP
						Fx.shake.emit(10.0)
						slowmo_left = GameConfig.SLOWMO_KILL_SECONDS   # fase 23: tras el parón, un momento a cámara lenta
					Fx.vibrate(1.0)
				_show_kill_feed(killer, victim, int(event.get("coins", 0)))
				# Fase 24: baja espectacular (relleno, alfileres y trozos de tela) y anunciador.
				_spawn_stuffing(Vector2(event.pos), Color(players[victim].color) if victim < players.size() else GameConfig.BONE_TEXT, kill_mine)
				Sfx.play("stuffing", randf_range(0.92, 1.05), 1.0 if kill_mine else 0.55)
				_track_kill_announce(killer, victim)
			"respawned":
				var spawn_at: Vector2 = Vector2(event.pos)
				_emit_dust(spawn_at, Vector2.UP, 10, 90.0)
				Fx.sparks(_ws(spawn_at + OFFSET), players[int(event.player)].color if int(event.player) < players.size() else GameConfig.BONE_TEXT, 18)
				_glow_burst(spawn_at + Vector2(0, -20), Color(0.75, 0.6, 1.0, 0.9), 18, 200.0, 8.0, 0.5)
				respawn_rings.append({"pos": spawn_at, "time": 0.0, "color": players[int(event.player)].color if int(event.player) < players.size() else GameConfig.BONE_TEXT})
				if int(event.player) == local_player: Sfx.play_tone(660, 0.12)
				# Fase 24: sale de un portal en el suelo con un rebote.
				portals.append({"pos": spawn_at, "time": 0.0, "color": players[int(event.player)].color if int(event.player) < players.size() else GameConfig.BONE_TEXT})
				spawn_pop_at[int(event.player)] = elapsed
				Sfx.play("portal", 1.0, 0.9 if int(event.player) == local_player else 0.4)
			"challenge":
				pass   # fase 21: los retos se ven al final, en los resultados (Miquel: "retos y medallas al final")
			"medal":
				pass   # fase 21: las medallas se ven al final, en los resultados
			"combo_lost":
				Fx.sparks(_ws(event.pos + OFFSET), Color("b8a9d1"), 8)
				Sfx.play_tone(110, 0.06)
				if int(event.player) == local_player and pickup_streak_value > 0: _finish_pickup_streak()
			"social":
				if state == "results":
					for index in results_ranking.size():
						if int(results_ranking[index].get("peer_id", 0)) == int(event.peer_id): _add_result_emote(index, str(event.item))
			"text":
				if int(event.get("player", -1)) >= 0 and int(event.player) != local_player: continue
				var text: String = event.text
				var expression := RegEx.new()
				expression.compile("\\{([^}]+)\\}")
				for token in expression.search_all(text):
					text = text.replace(token.get_string(), I18n.t(token.get_string(1)))
				Fx.pop(text, _ws(event.position), event.color)
				if text == I18n.t("voodoo_combo") and int(event.get("player", -1)) == local_player:
					_camera_punch()
					Fx.flash()
					for edge in 20: Fx.sparks(Vector2(edge * 64, 5), GameConfig.EMBER, 3)
			"tone":
				Sfx.play_tone(event.frequency, event.duration)
			"hit_feedback":
				Fx.hit()
			"item_rolled":
				if int(event.player) == local_player:
					spell_notice_item = str(event.item)
					spell_notice_time = GameConfig.SPELL_NOTICE_SECONDS
			"item_used":
				_spawn_spell_effect(event)
			"cloak_broken":
				Fx.sparks(_ws(event.pos + OFFSET), GameConfig.FROST_COLOR, 10)
				Sfx.play_tone(GameConfig.SPELL_SOUND_CLOAK * 1.4, 0.1)
			"frost_ended":
				Fx.sparks(_ws(event.pos + OFFSET), GameConfig.FROST_COLOR, GameConfig.SPELL_CRYSTAL_COUNT)
			"sheep_transformed", "sheep_ended":
				Fx.sparks(_ws(event.pos + OFFSET), GameConfig.BONE_TEXT, GameConfig.SPELL_SMOKE_PARTICLES)
				Sfx.play_tone(GameConfig.SPELL_SOUND_SHEEP * (1.2 if event.type == "sheep_ended" else 1.0), 0.12)
			"spell_projectile_impact", "spell_projectile_end":
				spell_effects.append({"kind":"impact","item":"pin","pos":event.pos,"age":0.0,"duration":GameConfig.SPELL_CAST_EFFECT_SECONDS})
			"match_over":
				if event.has("snapshot"): _read_state(event.snapshot)
				_finish_match(event.get("ranking", []), event.get("awards", {}))
				break

func _build_loading() -> void:
	state = "loading"
	for fx_list in [world_dust, world_stars, world_rings]: fx_list.clear()
	coin_spawn_fx.clear()
	dust_emit.clear()
	_reset_feel_state()
	loading_elapsed = 0.0
	loading_tip_index = -1
	_clear_hud()
	var root := _new_overlay()
	var backdrop := _screen_backdrop()
	root.add_child(backdrop)
	root.move_child(backdrop, 0)
	var title := _label(root, I18n.t("arena_" + String(arena.map_id)), Vector2(0.0, GameConfig.LOADING_TITLE_Y), GameConfig.LOADING_TITLE_SIZE, GameConfig.BONE_TEXT, true)
	var title_font := ThemeBuilder.font("Cinzel-Bold.woff2")
	if title_font != null: title.add_theme_font_override("font", title_font)
	var mode_rules := _hud_label(root, GameConfig.LOADING_MODE_RULES_POSITION, GameConfig.LOADING_MODE_RULES_SIZE, GameConfig.LOADING_MODE_RULES_FONT_SIZE, HORIZONTAL_ALIGNMENT_CENTER)
	mode_rules.text = I18n.t("rules_" + mode).replace("\n", "   ·   ")
	mode_rules.add_theme_color_override("font_color", GameConfig.EMBER)
	# Mapa grande a la izquierda, con marco fino.
	var frame := Panel.new()
	frame.position = GameConfig.LOADING_THUMB_POSITION - Vector2.ONE * GameConfig.LOADING_THUMB_BORDER
	frame.size = GameConfig.LOADING_THUMB_SIZE + Vector2.ONE * GameConfig.LOADING_THUMB_BORDER * 2
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _loading_panel_style())
	root.add_child(frame)
	var thumbnail := TextureRect.new()
	thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumbnail.texture = load(_arena_thumbnail_path(String(arena.map_id)))
	thumbnail.position = GameConfig.LOADING_THUMB_POSITION
	thumbnail.size = GameConfig.LOADING_THUMB_SIZE
	thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(thumbnail)
	# Columna derecha: trampas de la arena y retos de la partida.
	_loading_section(root, I18n.t("loading_traps_title"), Vector2(GameConfig.LOADING_RIGHT_X, GameConfig.LOADING_TRAPS_TITLE_Y))
	var trap_keys: Array = GameConfig.ARENA_TRAP_KEYS.get(String(arena.map_id), [])
	var trap_icons: Array = GameConfig.ARENA_TRAP_ICONS.get(String(arena.map_id), [])
	var trap_manifest: Dictionary = loading_metadata.get("trampas_iconos", {})
	var icon_frame := float(trap_manifest.get("frame_w", GameConfig.ARENA_ICON_FRAME_SIZE))
	for index in range(trap_keys.size()):
		var trap_name := String(trap_keys[index])
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var atlas := AtlasTexture.new()
		atlas.atlas = TRAP_ICONS_TEXTURE
		atlas.region = Rect2(float(trap_icons[index]) * icon_frame, 0.0, icon_frame, float(trap_manifest.get("frame_h", icon_frame)))
		icon.texture = atlas
		icon.position = GameConfig.LOADING_TRAP_POSITION + Vector2(0.0, index * GameConfig.LOADING_TRAP_ROW_GAP)
		icon.size = Vector2.ONE * GameConfig.LOADING_TRAP_ICON_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		root.add_child(icon)
		var full_text := I18n.t("loading_trap_" + trap_name)
		var parts := full_text.split(" · ", true, 1)
		var trap_title := _hud_label(root, icon.position + Vector2(GameConfig.LOADING_TRAP_TEXT_OFFSET, 0.0), GameConfig.LOADING_TRAP_NAME_SIZE, GameConfig.LOADING_TRAP_NAME_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
		trap_title.text = parts[0]
		var trap_text := _hud_label(root, icon.position + Vector2(GameConfig.LOADING_TRAP_TEXT_OFFSET, GameConfig.LOADING_TRAP_NAME_SIZE.y), GameConfig.LOADING_TRAP_TEXT_SIZE, GameConfig.LOADING_TRAP_TEXT_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
		var description := parts[1].strip_edges() if parts.size() > 1 else ""
		trap_text.text = description.substr(0, 1).to_upper() + description.substr(1)
		trap_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		trap_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		trap_text.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)
	# Los retos suben si la arena tiene menos de 3 trampas, para no dejar un hueco.
	var challenge_shift := float(maxi(0, 3 - trap_keys.size())) * GameConfig.LOADING_TRAP_ROW_GAP
	_loading_section(root, I18n.t("loading_challenges_title"), Vector2(GameConfig.LOADING_RIGHT_X, GameConfig.LOADING_CHALLENGE_TITLE_Y - challenge_shift))
	var challenge_text := ""
	for index in challenges.size():
		challenge_text += "%d.  %s%s" % [index + 1, I18n.t("challenge_" + str(challenges[index])), "\n" if index < challenges.size() - 1 else ""]
	var challenge_label := _hud_label(root, GameConfig.LOADING_CHALLENGE_POSITION - Vector2(0.0, challenge_shift), GameConfig.LOADING_CHALLENGE_SIZE, GameConfig.LOADING_CHALLENGE_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
	challenge_label.text = challenge_text
	challenge_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	challenge_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Abajo: tu muñeco, el consejo que va cambiando, controles y barra.
	var portrait_path := "res://assets/ui/retrato_%s_coral.png" % String(players[local_player].character)
	var portrait := TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.texture = load(portrait_path)
	portrait.position = GameConfig.LOADING_CHARACTER_POSITION
	portrait.size = GameConfig.LOADING_PORTRAIT_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(portrait)
	var player_text := _hud_label(root, GameConfig.LOADING_CHARACTER_POSITION + GameConfig.LOADING_PLAYER_TEXT_OFFSET, GameConfig.LOADING_PLAYER_TEXT_SIZE, GameConfig.LOADING_PLAYER_TEXT_FONT_SIZE, HORIZONTAL_ALIGNMENT_CENTER)
	var character_info: Dictionary = character_metadata.get("characters", {}).get(String(players[local_player].character), {})
	player_text.text = "%s\n%s" % [String(players[local_player].name), str(character_info.get("name", String(players[local_player].character))).capitalize()]
	player_text.clip_text = true
	player_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_loading_skills(root, String(players[local_player].character))
	_loading_section(root, I18n.t("loading_tip_title"), Vector2(GameConfig.LOADING_TIP_POSITION.x, GameConfig.LOADING_TIP_TITLE_Y))
	var tip := _hud_label(root, GameConfig.LOADING_TIP_POSITION, GameConfig.LOADING_TIP_SIZE, GameConfig.LOADING_TIP_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
	tip.name = "LoadingTip"
	tip.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_constant_override("line_spacing", -4)
	tip.max_lines_visible = 2
	var controls := _hud_label(root, Vector2(GameConfig.LOADING_TIP_POSITION.x, GameConfig.LOADING_CONTROLS_Y), GameConfig.LOADING_CONTROLS_SIZE, GameConfig.LOADING_CONTROLS_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
	controls.text = I18n.t("loading_controls")
	controls.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)
	var progress := ProgressBar.new()
	progress.name = "LoadingProgress"
	progress.position = GameConfig.LOADING_PROGRESS_POSITION
	progress.size = GameConfig.LOADING_PROGRESS_SIZE
	progress.custom_minimum_size = Vector2(0.0, GameConfig.LOADING_PROGRESS_SIZE.y)
	progress.max_value = GameConfig.LOADING_PERCENT_MAX
	progress.show_percentage = false
	var progress_background := StyleBoxFlat.new()
	progress_background.bg_color = GameConfig.LOADING_PANEL_BORDER_COLOR
	progress_background.set_corner_radius_all(4)
	progress.add_theme_stylebox_override("background", progress_background)
	var progress_fill := StyleBoxFlat.new()
	progress_fill.bg_color = GameConfig.EMBER
	progress_fill.set_corner_radius_all(4)
	progress.add_theme_stylebox_override("fill", progress_fill)
	root.add_child(progress)
	progress.size = GameConfig.LOADING_PROGRESS_SIZE # fuera del árbol el tamaño mínimo aún incluye la fuente
	var skip_text := _hud_label(root, GameConfig.LOADING_SKIP_POSITION, GameConfig.LOADING_SKIP_SIZE, GameConfig.LOADING_SKIP_FONT_SIZE, HORIZONTAL_ALIGNMENT_RIGHT)
	skip_text.name = "LoadingSkip"
	skip_text.text = I18n.t("loading_skip")
	skip_text.add_theme_color_override("font_color", GameConfig.EMBER)
	skip_text.visible = false
	_update_loading_text()

func _loading_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = GameConfig.LOADING_PANEL_COLOR
	style.border_color = GameConfig.LOADING_PANEL_BORDER_COLOR
	style.set_border_width_all(GameConfig.LOADING_THUMB_BORDER)
	style.set_corner_radius_all(6)
	return style

# Fase 17: "TUS HABILIDADES" con los dos iconos, la tecla y una frase de cada una.
func _loading_skills(root: Control, character: String) -> void:
	_loading_section(root, I18n.t("skills_title"), Vector2(GameConfig.LOADING_RIGHT_X, GameConfig.LOADING_SKILLS_TITLE_Y))
	for slot in 2:
		var skill := SkillRules.skill_for(character, slot)
		var row := GameConfig.LOADING_SKILL_POSITION + Vector2(0.0, slot * GameConfig.LOADING_SKILL_ROW_GAP)
		var icon := TextureRect.new()
		icon.name = "LoadingSkillIcon%d" % (slot + 1)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = _skill_icon(skill)
		icon.position = row
		icon.size = Vector2.ONE * GameConfig.LOADING_SKILL_ICON_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		root.add_child(icon)
		var name_label := _hud_label(root, row + Vector2(GameConfig.LOADING_SKILL_TEXT_OFFSET, -1.0), GameConfig.LOADING_SKILL_TEXT_SIZE, GameConfig.LOADING_SKILL_NAME_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
		name_label.text = "%s  ·  %s" % [I18n.t("skill_" + skill), I18n.t("key_skill_%d" % (slot + 1))]
		var desc_label := _hud_label(root, row + Vector2(GameConfig.LOADING_SKILL_TEXT_OFFSET, GameConfig.LOADING_SKILL_TEXT_SIZE.y), GameConfig.LOADING_SKILL_TEXT_SIZE, GameConfig.LOADING_SKILL_DESC_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
		desc_label.text = I18n.t("skill_desc_" + skill)
		desc_label.clip_text = true
		desc_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		desc_label.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)

func _loading_section(root: Control, text: String, position: Vector2) -> Label:
	var label := _hud_label(root, position, Vector2(GameConfig.LOADING_RIGHT_WIDTH, GameConfig.LOADING_SECTION_HEIGHT), GameConfig.LOADING_SECTION_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
	label.text = text
	var section_font := ThemeBuilder.font("Cinzel-Bold.woff2")
	if section_font != null: label.add_theme_font_override("font", section_font)
	label.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)
	label.add_theme_constant_override("outline_size", 0)
	return label

func _update_loading_text() -> void:
	var tip := hud_root.get_node_or_null("LoadingTip") as Label if is_instance_valid(hud_root) else null
	if tip:
		loading_tip_index = posmod(floori(loading_elapsed / GameConfig.LOADING_TIP_INTERVAL), GameConfig.LOADING_TIP_COUNT)
		tip.text = I18n.t("loading_tip_%d" % (loading_tip_index + 1))

func _is_practice_match() -> bool:
	if network_match: return false
	for index in range(1, players.size()):
		if not bool(players[index].is_bot): return false
	return true

func _arena_thumbnail_path(arena_id: String) -> String:
	var manifest: Dictionary = loading_metadata.get("arena_mini", {})
	var filename := String(manifest.get("file", "arena_<id>_mini.png")).replace("<id>", arena_id)
	return "res://assets/ui/" + filename

func _start_countdown() -> void:
	if state != "loading": return
	countdown = 3.0
	state = "countdown"
	_build_hud()
	Fx.pop(I18n.t("objective_" + mode),Vector2(640,240),GameConfig.EMBER)
	queue_redraw()

# Si un muñeco pasa por debajo del marcador, esa tarjeta se vuelve translúcida para que se le vea.
func _fade_covered_score_cards() -> void:
	for card in score_cards:
		if not is_instance_valid(card) or not card.visible: continue
		var card_rect := Rect2(card.global_position, card.size).grow(GameConfig.HUD_FADE_MARGIN)
		var covered := false
		for player: Dictionary in players:
			if not player.get("pos") is Vector2: continue
			var screen_pos: Vector2 = OFFSET + Vector2(player.pos)
			if card_rect.intersects(Rect2(screen_pos + GameConfig.HUD_FADE_DOLL_RECT.position, GameConfig.HUD_FADE_DOLL_RECT.size)):
				covered = true
				break
		card.modulate.a = move_toward(card.modulate.a, GameConfig.HUD_FADE_ALPHA_TARGET if covered else 1.0, GameConfig.HUD_FADE_STEP)

func _set_label_color(label: Label, color: Color) -> void:
	if label.get_meta("vc_font_color", Color(0, 0, 0, -1)) == color: return
	label.set_meta("vc_font_color", color)
	label.add_theme_color_override("font_color", color)

func _set_label_font_size(label: Label, font_size: int) -> void:
	if int(label.get_meta("vc_font_size", -1)) == font_size: return
	label.set_meta("vc_font_size", font_size)
	label.add_theme_font_size_override("font_size", font_size)

func _update_hud() -> void:
	if not is_instance_valid(hud_root): return
	_fade_covered_score_cards()
	if fog_material != null and mode != "greed":
		var bounds := ZoneRules.safe_rect(safe_zone_step)
		var bounds_a := _ws(OFFSET + bounds.position)
		var bounds_b := _ws(OFFSET + bounds.end)
		fog_material.set_shader_parameter("safe_bounds", Vector4(bounds_a.x, bounds_a.y, bounds_b.x, bounds_b.y))
		fog_material.set_shader_parameter("scroll_time",0.0 if Settings.reduce_motion else elapsed * GameConfig.ZONE_FOG_SCROLL_SPEED)
	if state == "playing" and not players.is_empty(): Sfx.music(int(players[local_player].combo), frenzy_notified, remaining)
	if mode == "greed":
		for team_index in range(mini(team_score_labels.size(), team_scores.size())):
			team_score_labels[team_index].text = str(team_scores[team_index])
	if state == "playing" and remaining <= 5 and ceili(remaining) != tension_second:
		tension_second = ceili(remaining)
		Fx.pop(str(tension_second), Vector2(640,330), GameConfig.EMBER)
		Sfx.play("tick", 0.75, 0.9)
	if network_match:
		var ping := hud_root.get_node_or_null("Ping") as Label
		if ping == null:
			ping = _hud_label(hud_root, Vector2(1150, 78), Vector2(110,28),18, HORIZONTAL_ALIGNMENT_RIGHT)
			ping.name = "Ping"
		var unstable := Net.snapshot_loss_percent > GameConfig.NET_UNSTABLE_LOSS_PERCENT
		ping.text = (I18n.t("connection_unstable") + " · " if unstable else "") + "%d ms" % ping_ms
		ping.modulate = Color.RED if unstable or ping_ms >= 150 else (Color.YELLOW if ping_ms >= 80 else Color.GREEN)
	var time_label := hud_root.get_node_or_null("Timer") as Label
	if time_label:
		var seconds := maxi(0, ceili(remaining))
		time_label.text = ("3 · 2 · 1" if state == "countdown" else "%d:%02d" % [seconds / 60, seconds % 60])
		_set_label_color(time_label, GameConfig.EMBER if remaining <= 15.0 and mode == "voodoo" else GameConfig.BONE_TEXT)
		_update_final_rush(time_label)
	var leader := _leader_index() if not players.is_empty() else -1
	_track_comeback(leader)
	if leader != last_leader_index:
		last_leader_index = leader
		leader_name_since = elapsed
	# Fase 20: el marcador ya no se reordena cada vez que cambian los puntos (las tarjetas bailaban sin parar);
	# tú siempre a la izquierda y los demás en su sitio. Quién va primero lo dice la corona.
	var card_order: Array[int] = []
	for slot_index in range(players.size()): card_order.append(slot_index)
	if mode == "greed":
		# Fase 18: en Codicia, cada equipo en su lado, junto a su marcador (rojo a la izquierda, azul a la derecha).
		var by_team: Array[int] = []
		for team_id in range(2):
			var team_slots: Array[int] = []
			for player_index in card_order:
				if int(players[player_index].get("team", 0)) == team_id: team_slots.append(player_index)
			if local_player in team_slots:
				team_slots.erase(local_player)
				team_slots.push_front(local_player)
			while team_slots.size() < 2: team_slots.append(-1)
			by_team.append_array(team_slots.slice(0, 2))
		card_order = by_team
	elif local_player in card_order:
		card_order.erase(local_player)
		card_order.push_front(local_player)
	_layout_score_cards(card_order)
	for player_index in range(score_name_labels.size()):
		var active := player_index < players.size() and player_index in card_order and not bool(players[player_index].get("disconnected",false))
		for control in [score_name_labels[player_index], score_portraits[player_index], score_frames[player_index], score_frame_skulls[player_index]]:
			control.visible = active
		score_tag_labels[player_index].visible = false
		var own_ring := score_cards[player_index].get_node_or_null("OwnRing") if player_index < score_cards.size() else null
		if own_ring: own_ring.visible = active and player_index == local_player
		score_number_labels[player_index].visible = active and mode not in ["survival", "greed"]
		for stitch in GameConfig.SURVIVAL_LIVES:
			score_life_icons[player_index][stitch].visible = active and mode == "survival"
		score_crowns[player_index].visible = active and player_index == leader
		if not active: continue
		var player: Dictionary = players[player_index]
		# Fase 17 (pulido): solo se toca lo que cambia. Cambiar colores o tamaños de letra en cada fotograma
		# obliga a Godot a recomponer el texto y se comía ~4 ms por fotograma.
		score_name_labels[player_index].text = String(player.name)
		_set_label_color(score_name_labels[player_index], player.color)
		var frame_id := str(player.get("cosmetics",{}).get("frame","madera"))
		var look_key := "%s|%s|%s" % [player.character, player.sprite_color, frame_id]
		if score_portraits[player_index].get_meta("vc_look", "") != look_key:
			score_portraits[player_index].set_meta("vc_look", look_key)
			var portrait_texture: Texture2D = load("res://assets/ui/retrato_%s_%s.png" % [player.character, player.sprite_color])
			if portrait_texture != null: score_portraits[player_index].texture = portrait_texture
			var frame_texture: Texture2D = load("res://assets/ui/marco_%s.png" % ("hueso" if frame_id == "calavera" else frame_id))
			if frame_texture != null: score_frames[player_index].texture = frame_texture
		score_frame_skulls[player_index].visible = frame_id == "calavera"
		var value := int(player.score)
		if score_values[player_index] != value:
			var previous_value := maxi(0, score_values[player_index])
			score_values[player_index] = value
			score_change_times[player_index] = Time.get_ticks_msec()
			_animate_score(score_number_labels[player_index], previous_value, value)
		if mode == "survival":
			for stitch in GameConfig.SURVIVAL_LIVES:
				var atlas := score_life_icons[player_index][stitch].texture as AtlasTexture
				atlas.region = Rect2(0.0 if stitch < int(player.lives) else 128.0, 0.0, 128.0, 128.0)
			if score_number_labels[player_index].has_meta("score_tween"): (score_number_labels[player_index].get_meta("score_tween") as Tween).kill()
	if not players.is_empty() and local_player < players.size():
		var me: Dictionary = players[local_player]
		for skill_slot in 2:
			var slot_control := hud_root.get_node_or_null("Skill%d" % (skill_slot + 1))
			if slot_control == null: continue
			var skill := SkillRules.skill_for(str(me.character), skill_slot)
			slot_control.set("icon", _skill_icon(skill))
			slot_control.set("key_text", I18n.t("key_skill_%d_pad" % (skill_slot + 1)) if last_input_controller else I18n.t("key_skill_%d" % (skill_slot + 1)))
			var blocked := bool(me.get("ghost", false)) or float(me.get("stun", 0.0)) > 0.0 or float(me.get("rooted_left", 0.0)) > 0.0 or SpellRules.is_active(me, "sheep")
			slot_control.call("set_state", float(me.get(SkillRules.cooldown_key(skill_slot), 0.0)), SkillRules.cooldown(skill), blocked)
			slot_control.visible = state in ["playing", "countdown"]
	var skill_intro := hud_root.get_node_or_null("SkillIntro") as Control
	if skill_intro:
		var intro_alpha := 1.0 if state == "countdown" else clampf((GameConfig.SKILL_INTRO_SECONDS - elapsed) / GameConfig.SKILL_INTRO_FADE, 0.0, 1.0)
		# Si tu muñeco pasa por debajo, el panel se aparta (casi transparente) para no taparte.
		if not players.is_empty() and local_player < players.size():
			var me_screen: Vector2 = OFFSET + Vector2(players[local_player].pos)
			if Rect2(skill_intro.position, skill_intro.size).grow(40.0).has_point(me_screen): intro_alpha = minf(intro_alpha, 0.2)
		# Fase 19: si sale el aviso de hechizo nuevo (en el mismo sitio), el panel de habilidades se esconde.
		if spell_notice_time > 0.0: intro_alpha = 0.0
		skill_intro.modulate.a = intro_alpha
		skill_intro.visible = intro_alpha > 0.0 and state in ["countdown", "playing"]
	var spell_icon := hud_root.get_node_or_null("SpellIcon") as TextureRect
	var spell_name := hud_root.get_node_or_null("SpellName") as Label
	var spell_glow := hud_root.get_node_or_null("SpellGlow") as TextureRect
	var spell_key := hud_root.get_node_or_null("SpellKey") as TextureRect
	if spell_icon and not players.is_empty():
		var spell_index := ITEMS.find(String(players[local_player].item))
		spell_icon.visible = spell_index >= 0
		spell_icon.texture = spell_atlases[spell_index] if spell_index >= 0 else null
		spell_icon.pivot_offset = spell_icon.size * 0.5
		spell_icon.scale = Vector2.ONE * (1.0 if Settings.reduce_motion or spell_index < 0 else 1.0 + sin(Time.get_ticks_msec() / 230.0) * GameConfig.SPELL_SLOT_ICON_PULSE_AMOUNT)
		if spell_glow:
			spell_glow.visible = spell_index >= 0
			spell_glow.modulate.a = 0.65 + 0.25 * sin(Time.get_ticks_msec() / 180.0) if not Settings.reduce_motion else 0.8
		if spell_key:
			spell_key.texture = SPELL_KEY_B_TEXTURE if last_input_controller else SPELL_KEY_E_TEXTURE
			spell_key.visible = spell_index >= 0
	var duration_ring := hud_root.get_node_or_null("SpellDurationRing") as Control
	if duration_ring and not players.is_empty():
		var current_item := String(players[local_player].item)
		var duration := SpellRules.duration(current_item)
		var time_left := float(players[local_player].item_time)
		duration_ring.visible = duration > 0.0 and time_left > 0.0
		duration_ring.set("progress", clampf(time_left / duration, 0.0, 1.0) if duration > 0.0 else 0.0)
	if spell_name and not players.is_empty():
		var item := String(players[local_player].item)
		spell_name.text = I18n.t(ItemTable.display_key(item,mode)) if not item.is_empty() else ""
		spell_name.visible = not item.is_empty()
		spell_name.modulate.a = 1.0 if SpellRules.can_activate(players[local_player]) else 0.72
	var notice := hud_root.get_node_or_null("SpellNotice") as Control
	if notice:
		notice.visible = spell_notice_time > 0.0
		notice.modulate.a = clampf(spell_notice_time / 0.3, 0.0, 1.0)
		# Arreglo (fase 19): el icono y los textos son hijos del panel, no del HUD; antes no se encontraban y el
		# aviso de hechizo nuevo salía vacío.
		var notice_icon := notice.get_node_or_null("SpellNoticeIcon") as TextureRect
		var notice_name := notice.get_node_or_null("SpellNoticeName") as Label
		var notice_text := notice.get_node_or_null("SpellNoticeText") as Label
		var notice_key := notice.get_node_or_null("SpellNoticeKey") as TextureRect
		var notice_press := notice.get_node_or_null("SpellNoticePress") as Label
		var notice_index := ITEMS.find(spell_notice_item)
		if notice_icon and notice_index >= 0: notice_icon.texture = spell_atlases[notice_index]
		if notice_name: notice_name.text = I18n.t("spell_" + spell_notice_item)
		if notice_text: notice_text.text = I18n.t("spell_desc_" + spell_notice_item)
		if notice_key: notice_key.texture = SPELL_KEY_B_TEXTURE if last_input_controller else SPELL_KEY_E_TEXTURE
		if notice_press: notice_press.text = ""

func _layout_score_cards(order: Array[int]) -> void:
	var positions := [6.0, 292.0, 706.0, 992.0]   # la propia (282) y la segunda (280) no se tocan; la segunda acaba antes del reloj (574)
	# Fase 18: en Codicia las tarjetas iban en una segunda fila y tapaban la parte de arriba de la arena (y los portales
	# de la biblioteca). Ahora van en la misma fila, más estrechas, con el marcador de equipos junto al reloj.
	if mode == "greed": positions = [6.0, 226.0, 840.0, 1060.0]
	for player_index in range(score_cards.size()):
		var visual_slot := order.find(player_index)
		var active := visual_slot >= 0
		score_cards[player_index].visible = active
		if not active: continue
		var x: float = positions[visual_slot]
		var local := player_index == local_player
		score_cards[player_index].size.x = GameConfig.SCORE_CARD_GREED_WIDTH if mode == "greed" else (GameConfig.SCORE_CARD_LOCAL_WIDTH if local else GameConfig.SCORE_CARD_RIVAL_WIDTH)
		# Fase 21 (marcador mínimo): la tuya grande a la izquierda; los rivales, pequeños y más apagados a la derecha.
		if mode != "greed":
			score_cards[player_index].pivot_offset = Vector2.ZERO
			score_cards[player_index].scale = Vector2.ONE if local else Vector2.ONE * GameConfig.SCORE_CARD_RIVAL_SCALE
			score_cards[player_index].modulate.a = 1.0 if local else GameConfig.SCORE_CARD_RIVAL_ALPHA
			score_name_labels[player_index].size.x = 154.0 if local else GameConfig.SCORE_CARD_RIVAL_WIDTH - 118.0
			score_number_labels[player_index].position.x = 216.0 if local else GameConfig.SCORE_CARD_RIVAL_WIDTH - 62.0
			score_name_labels[player_index].text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if not local:
				var rival_width := GameConfig.SCORE_CARD_RIVAL_WIDTH * GameConfig.SCORE_CARD_RIVAL_SCALE + 6.0
				x = 1274.0 - rival_width * (order.size() - visual_slot)
		if mode == "greed":
			score_name_labels[player_index].size.x = GameConfig.SCORE_CARD_GREED_WIDTH - 66.0
			var ring := score_cards[player_index].get_node_or_null("OwnRing") as Control
			if ring != null: ring.size.x = GameConfig.SCORE_CARD_GREED_WIDTH + 4.0
		var target := Vector2(x, 8.0 if local or mode == "greed" else 12.0)
		if score_cards[player_index].get_meta("score_layout_target", Vector2(-10000.0, -10000.0)) != target:
			var first_layout := not score_cards[player_index].has_meta("score_layout_target")
			score_cards[player_index].set_meta("score_layout_target", target)
			if Settings.reduce_motion or first_layout or not score_cards[player_index].is_inside_tree():
				score_cards[player_index].position = target
			else:
				if score_cards[player_index].has_meta("score_layout_tween"):
					var previous := score_cards[player_index].get_meta("score_layout_tween") as Tween
					if is_instance_valid(previous): previous.kill()
				var card := score_cards[player_index]
				var slide := card.create_tween()
				# Arreglo (fase 18): al cambiar de puesto, las tarjetas se cruzaban y se tapaban unas a otras a media
				# animación. Ahora la tarjeta se "da la vuelta": se pliega, cambia de sitio y se despliega con rebote.
				card.pivot_offset = card.size * 0.5
				slide.tween_property(card, "scale:y", 0.0, GameConfig.SCORE_CARD_SLIDE_SECONDS * 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
				slide.tween_callback(func(): card.position = target)
				slide.tween_property(card, "scale:y", 1.0, GameConfig.SCORE_CARD_SLIDE_SECONDS * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				card.set_meta("score_layout_tween", slide)
		_set_label_font_size(score_number_labels[player_index], 32 if local else GameConfig.SCORE_CARD_RIVAL_NUMBER_SIZE)
		for stitch in GameConfig.SURVIVAL_LIVES:
			score_life_icons[player_index][stitch].position = Vector2(198.0 + stitch * GameConfig.SURVIVAL_HUD_STITCH_GAP, 5.0)

func _build_menu() -> void:
	practice_mode = false
	Sfx.stop_music()
	Net.stop_host_server()
	if network_match: Net.leave_server()
	network_match = false
	_clear_hud()
	_end_match_cleanup()
	state = "menu"
	var root := _new_overlay()
	var background := TextureRect.new()
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.texture = load("res://assets/ui/menu_fondo.png")
	background.size = Vector2(1280, 720)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	root.move_child(background, 0)
	var logo := TextureRect.new()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.name = "MenuLogo"
	logo.texture = load("res://assets/ui/logo_brasa.png")
	logo.position = Vector2(360, 14)
	logo.size = Vector2(560, 253)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)
	if not Settings.reduce_motion:
		logo.pivot_offset = logo.size * 0.5
		menu_logo_tween = create_tween()
		menu_logo_tween.tween_property(logo, "scale", Vector2.ONE * 1.04, 0.2)
		menu_logo_tween.tween_property(logo, "scale", Vector2.ONE, 0.3)
		menu_logo_tween.tween_interval(3.5)
		menu_logo_tween.set_loops()
	var labels := [I18n.t("play"), I18n.t("characters"), I18n.t("settings"), I18n.t("history"), I18n.t("exit")]
	var actions: Array[Callable] = [_build_online, _build_characters, _build_settings, _build_history, func(): SessionLog.quit_game()]
	if OS.has_feature("web"):
		# En el navegador no se puede salir del juego; en su lugar, el enlace al .exe.
		labels.pop_back()
		actions.pop_back()
		var download := _hud_label(root, Vector2(30, 674), Vector2(320, 28), 16, HORIZONTAL_ALIGNMENT_LEFT)
		download.text = I18n.t("download_windows")
		download.add_theme_color_override("font_color", GameConfig.EMBER)
		download.mouse_filter = Control.MOUSE_FILTER_STOP
		download.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		download.gui_input.connect(func(event: InputEvent): if event is InputEventMouseButton and event.pressed: OS.shell_open(OnlineConfig.download_url()))
	for index in range(labels.size()):
		var button := _button(root, labels[index], Vector2(0, 302 + index * 59), actions[index])
		if not Settings.reduce_motion:
			button.modulate.a = 0.0
			var tween := create_tween()
			tween.tween_interval(index * 0.05)
			tween.tween_property(button, "modulate:a", 1.0, 0.2)
	var account_button := _button(root, I18n.t("account"), Vector2.ZERO, _open_account)
	account_button.position = Vector2(24, 24)
	account_button.size = Vector2(220, 48)
	account_button.add_theme_font_size_override("font_size", 22)
	_build_menu_dolls(root, background)
	_label(root, I18n.t("menu_controls"), Vector2(0, 682), 16, Color("b8a9d1"), false)
	var version_label := _hud_label(root, Vector2(1050, 674), Vector2(200, 28), 16, HORIZONTAL_ALIGNMENT_RIGHT)
	version_label.text = "v" + GameConfig.PROJECT_VERSION

func _open_account() -> void:
	state = "account"
	var panel := preload("res://ui/widgets/account_panel.gd").new()
	add_child(panel)
	panel.closed.connect(_build_menu)

# Fase 21: los cuatro muñecos 2D (títeres, como en la partida), animados sobre las peanas del fondo.
func _build_menu_dolls(root: Control, background: Control) -> void:
	menu_dolls.clear()
	var kinds := ["mago", "trol", "gnomo", "nigro"]
	var colors := ["coral", "azul", "lima", "hueso"]
	for index in 4:
		if not Puppet.available(kinds[index], colors[index]): continue
		var doll := PuppetView.new().setup(kinds[index], colors[index], "idle", index * 0.9)
		doll.name = "MenuDoll%d" % index
		doll.size = PuppetView.FRAME * GameConfig.MENU_DOLL_SCALE
		var feet: Vector2 = GameConfig.MENU_DOLL_FEET[index]
		doll.position = feet - PuppetView.FEET * GameConfig.MENU_DOLL_SCALE
		doll.flip = feet.x > 640.0
		root.add_child(doll)
		root.move_child(doll, background.get_index() + 1)
		menu_dolls.append(doll)

func _update_menu_dolls(delta: float) -> void:
	menu_doll_time += delta   # los muñecos (PuppetView) se animan solos

func _set_trail_preview_color(color: Color) -> void:
	if not is_instance_valid(locker_trail_preview): return
	var glow := StyleBoxFlat.new()
	glow.bg_color = Color(color, 0.7)
	glow.set_corner_radius_all(int(GameConfig.LOCKER_TRAIL_RECT.size.y * 0.5))
	glow.shadow_color = Color(color, 0.45)
	glow.shadow_size = 12
	locker_trail_preview.add_theme_stylebox_override("panel", glow)

func _build_characters() -> void:
	_build_locker("character")

func _build_locker(tab: String) -> void:
	_clear_hud()
	state = "locker"
	locker_tab = tab
	var root := _new_overlay()
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.043, 0.027, 0.063, 0.96)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)
	root.move_child(backdrop, 0)
	_label(root, I18n.t("characters"), GameConfig.LOCKER_TITLE_POSITION, GameConfig.LOCKER_TITLE_FONT_SIZE, GameConfig.BONE_TEXT, true)
	var tab_ids := ["character", "frame", "trail", "emotes"]
	var tab_keys := ["locker_character", "locker_frame", "locker_trail", "locker_emotes"]
	for index in range(tab_ids.size()):
		var tab_button := _button(root, I18n.t(tab_keys[index]), Vector2(0, 0), Callable(self, "_build_locker").bind(tab_ids[index]))
		tab_button.position = Vector2(GameConfig.LOCKER_TAB_START_X + index * GameConfig.LOCKER_TAB_SPACING, 76.0)
		tab_button.size = GameConfig.LOCKER_TAB_SIZE
		tab_button.add_theme_font_size_override("font_size", GameConfig.LOCKER_TAB_FONT_SIZE)
		tab_button.add_theme_font_override("font", ThemeBuilder.title_font(GameConfig.LOCKER_TAB_FONT_SIZE, true))
		if tab_ids[index] == tab: tab_button.add_theme_color_override("font_color", GameConfig.EMBER)
	if not GameConfig.CHARACTER_IDS.has(Profile.character) or not _character_unlocked(Profile.character): Profile.character = "mago"
	if tab == "character": character_preview_id = Profile.character
	elif character_preview_id.is_empty(): character_preview_id = Profile.character
	var preview_panel := Panel.new()
	preview_panel.position = GameConfig.LOCKER_PREVIEW_RECT.position
	preview_panel.size = GameConfig.LOCKER_PREVIEW_RECT.size
	var preview_style := StyleBoxFlat.new()
	preview_style.bg_color = Color("160f20")
	preview_style.border_color = Color("5c496d")
	preview_style.set_border_width_all(2)
	preview_style.set_corner_radius_all(10)
	preview_panel.add_theme_stylebox_override("panel", preview_style)
	root.add_child(preview_panel)
	# Pulido: la estela se ve como un brillo suave a los pies (antes era una barra plana que parecía un hueco).
	locker_trail_preview = Panel.new()
	locker_trail_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locker_trail_preview.position = GameConfig.LOCKER_TRAIL_RECT.position
	locker_trail_preview.size = GameConfig.LOCKER_TRAIL_RECT.size
	_set_trail_preview_color(_locker_trail_color(str(Profile.cosmetics.get("trail", "color"))))
	preview_panel.add_child(locker_trail_preview)
	locker_frame_preview = TextureRect.new()
	locker_frame_preview.position = GameConfig.LOCKER_FRAME_RECT.position
	locker_frame_preview.size = GameConfig.LOCKER_FRAME_RECT.size
	locker_frame_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	locker_frame_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_panel.add_child(locker_frame_preview)
	character_preview = PuppetView.new().setup(character_preview_id, "coral")
	character_preview.name = "CharacterPreview"
	character_preview.position = GameConfig.LOCKER_CHARACTER_RECT.position
	character_preview.size = GameConfig.LOCKER_CHARACTER_RECT.size
	preview_panel.add_child(character_preview)
	_update_character_preview()
	locker_name_label = _hud_label(preview_panel, GameConfig.LOCKER_NAME_RECT.position, GameConfig.LOCKER_NAME_RECT.size, GameConfig.LOCKER_NAME_FONT_SIZE, HORIZONTAL_ALIGNMENT_CENTER)
	locker_name_label.text = I18n.t("character_" + character_preview_id)
	locker_role_label = _hud_label(preview_panel, GameConfig.LOCKER_ROLE_RECT.position, GameConfig.LOCKER_ROLE_RECT.size, GameConfig.LOCKER_ROLE_FONT_SIZE, HORIZONTAL_ALIGNMENT_CENTER)
	locker_role_label.text = I18n.t("character_role_" + character_preview_id)
	var equipped_frame := str(Profile.cosmetics.get("frame", "madera"))
	locker_frame_preview.texture = load("res://assets/ui/marco_%s.png" % ("hueso" if equipped_frame == "calavera" else equipped_frame))
	var nick := _hud_label(preview_panel, GameConfig.LOCKER_NICK_RECT.position, GameConfig.LOCKER_NICK_RECT.size, GameConfig.CHARACTER_NICKNAME_FONT_SIZE, HORIZONTAL_ALIGNMENT_CENTER)
	nick.text = Profile.nick if not Profile.nick.strip_edges().is_empty() else I18n.t("profile_name_empty")
	var edit := _button(preview_panel, "✎", Vector2(339, 438), func(): _build_nickname_dialog(true))
	edit.position = GameConfig.LOCKER_EDIT_RECT.position
	edit.size = GameConfig.LOCKER_EDIT_RECT.size
	if tab == "character":
		# Fase 23: probar el personaje (también los bloqueados) contra un muñeco de paja.
		var try_button := _button(root, I18n.t("practice_try"), GameConfig.LOCKER_PRACTICE_RECT.position, _start_practice)
		try_button.size = GameConfig.LOCKER_PRACTICE_RECT.size
		try_button.add_theme_font_size_override("font_size", 18)
	var previous_button := _button(preview_panel, "‹", GameConfig.LOCKER_PREVIEW_PREVIOUS_POSITION, func(): _cycle_character(-1))
	previous_button.position = GameConfig.LOCKER_PREVIEW_PREVIOUS_POSITION
	previous_button.size = GameConfig.LOCKER_PREVIEW_ARROW_SIZE
	var next_button := _button(preview_panel, "›", GameConfig.LOCKER_PREVIEW_NEXT_POSITION, func(): _cycle_character(1))
	next_button.position = GameConfig.LOCKER_PREVIEW_NEXT_POSITION
	next_button.size = GameConfig.LOCKER_PREVIEW_ARROW_SIZE
	_style_round_arrow(previous_button)
	_style_round_arrow(next_button)
	_build_cosmetic_tab(root, tab)
	if tab == "character":
		var skills_box := Control.new()
		skills_box.name = "LockerSkills"
		skills_box.position = GameConfig.LOCKER_CHARACTER_SKILLS_POSITION
		skills_box.size = GameConfig.LOCKER_SKILLS_SIZE
		skills_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(skills_box)
		_update_locker_skills(character_preview_id)
	_button(root, I18n.t("menu"), GameConfig.LOCKER_MENU_RECT.position, _locker_back).size = GameConfig.LOCKER_MENU_RECT.size
	character_idle = 0.0

func _build_cosmetic_tab(root: Control, tab: String) -> void:
	if tab == "emotes":
		_build_social_locker(root)
		return
	var ids: Array[String] = []
	var levels: Dictionary = {}
	if tab == "frame":
		ids = ["madera", "hueso", "calavera", "plata", "oro", "almas"]
		levels = GameConfig.FRAME_UNLOCK_LEVELS
	elif tab == "trail":
		ids = ["color", "oro", "escarcha", "almas"]
		levels = GameConfig.TRAIL_UNLOCK_LEVELS
	else:
		for character in GameConfig.CHARACTER_IDS: ids.append(character)
		levels = GameConfig.CHARACTER_UNLOCK_LEVELS
	var scroll := ScrollContainer.new()
	scroll.position = GameConfig.LOCKER_SCROLL_RECT.position
	scroll.size = GameConfig.LOCKER_SCROLL_RECT.size
	root.add_child(scroll)
	var grid := GridContainer.new()
	# Fase 23: 12 personajes en una rejilla de 6 × 2 con fichas pequeñas (las habilidades van debajo).
	var compact := tab == "character"
	grid.columns = GameConfig.LOCKER_CHARACTER_COLUMNS if compact else GameConfig.LOCKER_GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", GameConfig.LOCKER_GRID_GAP)
	grid.add_theme_constant_override("v_separation", GameConfig.LOCKER_GRID_GAP)
	if compact: scroll.size = GameConfig.LOCKER_CHARACTER_SCROLL_SIZE
	scroll.add_child(grid)
	var equipped: Array = Profile.cosmetics.get("emotes", [])
	for index in range(ids.size()):
		var item_id := ids[index]
		var card := PanelContainer.new()
		card.custom_minimum_size = GameConfig.LOCKER_CHARACTER_CARD_SIZE if compact else GameConfig.LOCKER_CARD_SIZE
		card.focus_mode = Control.FOCUS_ALL
		if compact:
			card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			card.gui_input.connect(_on_locker_character_card_input.bind(card, item_id))
		card.mouse_entered.connect(_preview_locker_item.bind(tab, item_id))
		card.focus_entered.connect(_preview_locker_item.bind(tab, item_id))
		var style := StyleBoxFlat.new()
		style.bg_color = Color("241838")
		var selected: bool = Profile.cosmetics.get(tab, "") == item_id or equipped.has(item_id) or (tab == "character" and Profile.character == item_id)
		style.border_color = GameConfig.EMBER if selected else Color("5c496d")
		style.set_border_width_all(2)
		style.set_corner_radius_all(7)
		card.add_theme_stylebox_override("panel", style)
		grid.add_child(card)
		var content := VBoxContainer.new()
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 3)
		if compact: content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(content)
		var icon := TextureRect.new()
		icon.custom_minimum_size = GameConfig.LOCKER_CHARACTER_ICON_SIZE if compact else GameConfig.LOCKER_CARD_ICON_SIZE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if compact: icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if tab == "frame":
			icon.texture = load("res://assets/ui/marco_%s.png" % ("hueso" if item_id == "calavera" else item_id))
		elif tab == "character":
			icon.texture = load("res://assets/ui/retrato_%s_coral.png" % item_id)
		else:
			# Pulido: la muestra de estela se dibuja como la estela del dash (bolitas que crecen), centrada.
			var trail_color := _locker_trail_color(item_id)
			var swatch := Control.new()
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			swatch.set_anchors_preset(Control.PRESET_FULL_RECT)
			swatch.draw.connect(func() -> void:
				var middle := swatch.size * 0.5
				for step in 7:
					var u := float(step) / 6.0
					swatch.draw_circle(middle + Vector2(lerpf(-48.0, 38.0, u), 0.0), lerpf(3.5, 13.0, u), Color(trail_color, lerpf(0.12, 0.95, u)))
				swatch.draw_circle(middle + Vector2(42.0, -4.0), 4.0, Color(1, 1, 1, 0.75)))
			icon = TextureRect.new()
			icon.custom_minimum_size = GameConfig.LOCKER_CARD_ICON_SIZE
			icon.add_child(swatch)
		content.add_child(icon)
		var title := _hud_label(content, Vector2.ZERO, Vector2(104, 20) if compact else Vector2(158, 28), 14 if compact else 17, HORIZONTAL_ALIGNMENT_CENTER)
		if compact: title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if compact: title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if tab == "character": title.text = I18n.t("character_" + item_id)
		elif tab == "trail": title.text = I18n.t("trail_" + item_id)
		else: title.text = I18n.t("cosmetic_" + item_id)
		var unlocked := tab == "character" or Profile.level() >= int(levels.get(item_id, 99))
		if not compact:
			var action_text := "✓ " + I18n.t("locker_equipped") if selected else ("🔒 " + (I18n.t("unlock_level") % int(levels.get(item_id, 1))) if not unlocked else I18n.t("locker_select"))
			var pick := Button.new()
			pick.text = action_text
			pick.custom_minimum_size = GameConfig.LOCKER_CARD_STATUS_SIZE
			pick.clip_text = true
			pick.add_theme_font_size_override("font_size", 14)
			pick.add_theme_font_override("font", ThemeBuilder.font("Oswald-Medium.woff2"))
			pick.disabled = not unlocked and not selected
			pick.pressed.connect(_select_locker_item.bind(tab, item_id))
			pick.mouse_entered.connect(_preview_locker_item.bind(tab, item_id))
			pick.focus_entered.connect(_preview_locker_item.bind(tab, item_id))
			content.add_child(pick)

func _on_locker_character_card_input(event: InputEvent, card: PanelContainer, item_id: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		card.accept_event()
		_select_locker_item("character", item_id)
	elif event is InputEventKey and event.pressed and not event.echo and event.is_action_pressed("ui_accept"):
		card.accept_event()
		_select_locker_item("character", item_id)

func _select_locker_item(tab: String, item_id: String) -> void:
	if tab == "character":
		Profile.character = item_id
		Profile.save()
		_build_locker("character")
		return
	var levels: Dictionary = GameConfig.EMOTE_UNLOCK_LEVELS if tab == "emotes" else (GameConfig.FRAME_UNLOCK_LEVELS if tab == "frame" else GameConfig.TRAIL_UNLOCK_LEVELS)
	if Profile.level() < int(levels.get(item_id, 99)): return
	if tab == "emotes":
		var emotes: Array = Profile.cosmetics.get("emotes", []).duplicate()
		if emotes.has(item_id):
			if emotes.size() > 1: emotes.erase(item_id)
		else:
			if emotes.size() >= 4: emotes.pop_front()
			emotes.append(item_id)
		for default_emote in ["risa", "enfado", "gg", "corazon"]:
			if emotes.size() >= 4: break
			if not emotes.has(default_emote): emotes.append(default_emote)
		Profile.cosmetics.emotes = emotes
	else:
		Profile.cosmetics["frame" if tab == "frame" else "trail"] = item_id
	Profile.save()
	_build_locker(tab)

func _build_social_locker(root: Control) -> void:
	var equipped: Array = Profile.cosmetics.get("social", GameConfig.SOCIAL_DEFAULT).duplicate()
	while equipped.size() < 8: equipped.append("risa")
	var wheel_panel := Control.new()
	wheel_panel.position = GameConfig.LOCKER_SOCIAL_WHEEL_RECT.position
	wheel_panel.size = GameConfig.LOCKER_SOCIAL_WHEEL_RECT.size
	root.add_child(wheel_panel)
	# Rueda: un aro oscuro con 8 huecos redondos; el hueco elegido va en brasa.
	var ring := Panel.new()
	var ring_radius := GameConfig.LOCKER_SOCIAL_WHEEL_RADIUS + GameConfig.LOCKER_SOCIAL_SLOT_SIZE.x * 0.5 + 8.0
	ring.position = GameConfig.LOCKER_SOCIAL_WHEEL_CENTER - Vector2.ONE * ring_radius
	ring.size = Vector2.ONE * ring_radius * 2.0
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color("160f20")
	ring_style.border_color = Color("3a2c52")
	ring_style.set_border_width_all(2)
	ring_style.set_corner_radius_all(int(ring_radius))
	ring.add_theme_stylebox_override("panel", ring_style)
	wheel_panel.add_child(ring)
	for slot in 8:
		var button := Button.new()
		var direction := Vector2.from_angle(float(slot) * TAU / 8.0 - PI * 0.5)
		button.position = GameConfig.LOCKER_SOCIAL_WHEEL_CENTER + direction * GameConfig.LOCKER_SOCIAL_WHEEL_RADIUS - GameConfig.LOCKER_SOCIAL_SLOT_SIZE * 0.5
		button.size = GameConfig.LOCKER_SOCIAL_SLOT_SIZE
		var slot_style := StyleBoxFlat.new()
		slot_style.bg_color = Color("241838")
		slot_style.border_color = GameConfig.EMBER if slot == locker_social_slot else Color("5c496d")
		slot_style.set_border_width_all(3 if slot == locker_social_slot else 2)
		slot_style.set_corner_radius_all(int(GameConfig.LOCKER_SOCIAL_SLOT_SIZE.x * 0.5))
		var slot_hover := slot_style.duplicate() as StyleBoxFlat
		slot_hover.border_color = GameConfig.EMBER
		for style_name in ["normal", "pressed", "focus", "disabled"]: button.add_theme_stylebox_override(style_name, slot_style)
		button.add_theme_stylebox_override("hover", slot_hover)
		button.pressed.connect(func(): locker_social_slot = slot; _build_locker("emotes"))
		wheel_panel.add_child(button)
		var social_key: String = str(equipped[slot]) if slot < equipped.size() else "risa"
		if social_key.begins_with("shout"):
			var shout_icon := _hud_label(wheel_panel, button.position + Vector2(0, 22), Vector2(GameConfig.LOCKER_SOCIAL_SLOT_SIZE.x, 28), 24, HORIZONTAL_ALIGNMENT_CENTER)
			shout_icon.text = "✦"
			shout_icon.add_theme_color_override("font_color", GameConfig.EMBER)
			shout_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			var social_icon := _result_emote_icon(social_key if not social_key.begins_with("dance") else "jaja")
			social_icon.position = button.position + (GameConfig.LOCKER_SOCIAL_SLOT_SIZE - GameConfig.LOCKER_SOCIAL_ICON_SIZE) * 0.5
			social_icon.size = GameConfig.LOCKER_SOCIAL_ICON_SIZE
			wheel_panel.add_child(social_icon)
		var slot_number := _hud_label(wheel_panel, button.position + Vector2(GameConfig.LOCKER_SOCIAL_SLOT_SIZE.x - 18, -6), Vector2(20, 20), 13, HORIZONTAL_ALIGNMENT_CENTER)
		slot_number.text = str(slot + 1)
		slot_number.add_theme_color_override("font_color", GameConfig.EMBER if slot == locker_social_slot else Color("b9aecb"))
		slot_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot_caption := _hud_label(wheel_panel, GameConfig.LOCKER_SOCIAL_WHEEL_CENTER + Vector2(-80, -30), Vector2(160, 22), 13, HORIZONTAL_ALIGNMENT_CENTER)
	slot_caption.text = "%s %d" % [I18n.t("locker_slot"), locker_social_slot + 1]
	slot_caption.add_theme_color_override("font_color", Color("b9aecb"))
	var selected_social := _hud_label(wheel_panel, GameConfig.LOCKER_SOCIAL_WHEEL_CENTER + Vector2(-80, -8), Vector2(160, 32), 22, HORIZONTAL_ALIGNMENT_CENTER)
	selected_social.text = _social_name(str(equipped[locker_social_slot]))
	selected_social.add_theme_color_override("font_color", GameConfig.EMBER)
	selected_social.clip_text = true
	selected_social.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var ids: Array = GameConfig.SOCIAL_LEVELS.keys()
	var scroll := ScrollContainer.new()
	scroll.position = GameConfig.LOCKER_SOCIAL_GRID_RECT.position
	scroll.size = GameConfig.LOCKER_SOCIAL_GRID_RECT.size
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	root.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = GameConfig.LOCKER_SOCIAL_GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", GameConfig.LOCKER_GRID_GAP)
	grid.add_theme_constant_override("v_separation", GameConfig.LOCKER_GRID_GAP)
	scroll.add_child(grid)
	for entry: Variant in ids:
		var item := str(entry)
		var card := PanelContainer.new()
		card.custom_minimum_size = GameConfig.LOCKER_SOCIAL_CARD_SIZE
		var style := StyleBoxFlat.new()
		style.bg_color = Color("241838")
		style.border_color = GameConfig.EMBER if str(equipped[locker_social_slot]) == item else Color("5c496d")
		style.set_border_width_all(2)
		card.add_theme_stylebox_override("panel", style)
		grid.add_child(card)
		var content := VBoxContainer.new()
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(content)
		if item.begins_with("shout"):
			var shout := _hud_label(content, Vector2.ZERO, Vector2(156, 90), 14, HORIZONTAL_ALIGNMENT_CENTER)
			shout.text = I18n.t(item)
			shout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			shout.custom_minimum_size = Vector2(154, 76)
		else:
			var icon := _result_emote_icon(item if not item.begins_with("dance") else "jaja")
			icon.custom_minimum_size = GameConfig.LOCKER_SOCIAL_ICON_SIZE
			content.add_child(icon)
		var pick := Button.new()
		pick.text = _social_name(item)
		pick.clip_text = true
		pick.add_theme_font_size_override("font_size", 14)
		pick.add_theme_font_override("font", ThemeBuilder.font("Oswald-Medium.woff2"))
		pick.disabled = Profile.level() < int(GameConfig.SOCIAL_LEVELS[item])
		pick.custom_minimum_size = Vector2(154, 34)
		pick.pressed.connect(_select_social_item.bind(locker_social_slot, item))
		content.add_child(pick)

func _social_name(item: String) -> String:
	var key := item if item.begins_with("dance") or item.begins_with("shout") else ("emote_calavera" if item == "calavera" else "cosmetic_" + item)
	return I18n.t(key)

func _select_social_item(slot: int, item: String) -> void:
	var equipped: Array = Profile.cosmetics.get("social", GameConfig.SOCIAL_DEFAULT).duplicate()
	while equipped.size() < 8: equipped.append("risa")
	equipped[slot] = item
	Profile.cosmetics.social = equipped
	Profile.save()
	_build_locker("emotes")

# Fase 17: en la taquilla, las dos habilidades del personaje que estás mirando.
func _update_locker_skills(character: String) -> void:
	if not is_instance_valid(hud_root): return
	var box := hud_root.find_child("LockerSkills", true, false) as Control
	if box == null: return
	for child in box.get_children(): child.queue_free()
	var title := _hud_label(box, Vector2.ZERO, Vector2(box.size.x, GameConfig.LOADING_SECTION_HEIGHT), GameConfig.LOCKER_SKILLS_TITLE_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
	title.text = I18n.t("locker_skills_title")
	var title_font := ThemeBuilder.font("Cinzel-Bold.woff2")
	if title_font != null: title.add_theme_font_override("font", title_font)
	title.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)
	for slot in 2:
		var skill := SkillRules.skill_for(character, slot)
		var row := Vector2(0.0, GameConfig.LOCKER_SKILLS_FIRST_ROW_Y + slot * GameConfig.LOCKER_SKILLS_ROW_GAP)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = _skill_icon(skill)
		icon.position = row
		icon.size = Vector2.ONE * GameConfig.LOCKER_SKILLS_ICON_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(icon)
		var text_x := GameConfig.LOCKER_SKILLS_ICON_SIZE + 16.0
		var name_label := _hud_label(box, row + Vector2(text_x, 0.0), Vector2(box.size.x - text_x, 30.0), GameConfig.LOCKER_SKILLS_NAME_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
		name_label.text = "%s   %s" % [I18n.t("skill_" + skill), I18n.t("key_skill_%d" % (slot + 1))]
		var desc := _hud_label(box, row + Vector2(text_x, 30.0), Vector2(box.size.x - text_x, 44.0), GameConfig.LOCKER_SKILLS_DESC_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
		desc.text = I18n.t("skill_desc_" + skill)
		desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)

func _preview_locker_item(tab: String, item_id: String) -> void:
	locker_preview_item = item_id
	if tab == "character":
		character_preview_id = item_id
		_update_character_preview()
		if is_instance_valid(locker_name_label): locker_name_label.text = I18n.t("character_" + item_id)
		if is_instance_valid(locker_role_label):
			locker_role_label.text = I18n.t("character_role_" + item_id) if _character_unlocked(item_id) else "🔒 " + (I18n.t("locker_locked_hint") % int(GameConfig.CHARACTER_UNLOCK_LEVELS.get(item_id, 1)))
		_update_locker_skills(item_id)
	elif tab == "frame" and is_instance_valid(locker_frame_preview):
		locker_frame_preview.texture = load("res://assets/ui/marco_%s.png" % ("hueso" if item_id == "calavera" else item_id))
	elif tab == "trail" and is_instance_valid(locker_trail_preview):
		_set_trail_preview_color(_locker_trail_color(item_id))

func _locker_trail_color(item_id: String) -> Color:
	return {"color": Color("d9a8ff"), "oro": Color("ffd23f"), "escarcha": Color("7fe7ff"), "almas": Color("b06bff")}.get(item_id, Color("d9a8ff"))

func _build_nickname_dialog(return_to_characters: bool = false) -> void:
	_clear_hud()
	state = "nickname"
	nick_dialog_returns_to_characters = return_to_characters
	var root := _new_overlay()
	var backdrop := _screen_backdrop()
	root.add_child(backdrop)
	root.move_child(backdrop, 0)
	_label(root, I18n.t("name_title"), Vector2(0.0, GameConfig.NICK_DIALOG_TITLE_Y), GameConfig.NICK_DIALOG_TITLE_SIZE, GameConfig.BONE_TEXT, true)
	var hint := _hud_label(root, GameConfig.NICK_DIALOG_HINT_POSITION, GameConfig.NICK_DIALOG_HINT_SIZE, GameConfig.NICK_DIALOG_HINT_FONT_SIZE, HORIZONTAL_ALIGNMENT_CENTER)
	hint.text = I18n.t("name_hint")
	nick_line_edit = LineEdit.new()
	nick_line_edit.position = GameConfig.NICK_DIALOG_FIELD_POSITION
	nick_line_edit.size = GameConfig.NICK_DIALOG_FIELD_SIZE
	nick_line_edit.max_length = GameConfig.NICK_MAX_LENGTH
	nick_line_edit.text = Profile.nick
	nick_line_edit.placeholder_text = I18n.t("name_placeholder")
	nick_line_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	nick_line_edit.focus_mode = Control.FOCUS_ALL
	nick_line_edit.text_submitted.connect(_save_nickname)
	root.add_child(nick_line_edit)
	nick_error_label = _hud_label(root, Vector2(GameConfig.NICK_DIALOG_HINT_POSITION.x, GameConfig.NICK_DIALOG_ERROR_Y), GameConfig.NICK_DIALOG_ERROR_SIZE, GameConfig.NICK_DIALOG_ERROR_FONT_SIZE, HORIZONTAL_ALIGNMENT_CENTER)
	nick_error_label.add_theme_color_override("font_color", Color("ff7474"))
	var save_button := _button(root, I18n.t("name_save"), Vector2(0.0, GameConfig.NICK_DIALOG_BUTTON_Y), func(): _save_nickname(nick_line_edit.text))
	save_button.grab_focus()
	nick_line_edit.grab_focus()
	nick_line_edit.caret_column = nick_line_edit.text.length()

func _save_nickname(value: String) -> void:
	var cleaned := NicknameRules.normalize(value)
	if not NicknameRules.is_valid(cleaned):
		if is_instance_valid(nick_error_label): nick_error_label.text = I18n.t("name_invalid")
		return
	Profile.nick = cleaned
	Profile.save()
	if nick_dialog_returns_to_characters:
		_build_characters()
	elif not Net.pending_invite_code.is_empty():
		_build_online()
	else:
		_build_menu()

func _cycle_character(direction: int) -> void:
	var keys: Array = GameConfig.CHARACTER_IDS
	var index := keys.find(character_preview_id)
	character_preview_id = str(keys[posmod(index + direction, keys.size())])
	# Fase 23: los bloqueados se pueden ver (muñeco y habilidades), pero no elegir.
	if _character_unlocked(character_preview_id):
		Profile.character = character_preview_id
		Profile.save()
		_build_characters()
	else:
		_preview_locker_item("character", character_preview_id)

func _start_practice() -> void:
	var character := character_preview_id if GameConfig.CHARACTER_IDS.has(character_preview_id) else Profile.character
	var dummy_character := "calabaza" if character != "calabaza" else "caballero"
	var roster: Array[Dictionary] = [
		{"name": Profile.nick if not Profile.nick.strip_edges().is_empty() else I18n.t("profile_name_empty"), "character": character, "is_bot": false},
		{"name": I18n.t("practice_dummy"), "character": dummy_character, "is_bot": true, "dummy": true},
	]
	practice_mode = true
	_begin_match("taller", {"players": roster, "practice": true, "duration": GameConfig.PRACTICE_SECONDS})
	# El muñeco de paja, a tiro: un poco delante de ti.
	if simulation != null and simulation.players.size() > 1:
		simulation.players[0].pos = simulation._clear_point(GameConfig.ARENA_SIZE * 0.5, Vector2(GameConfig.ARENA_SIZE.x * 0.3, GameConfig.ARENA_SIZE.y * 0.5))
		simulation.players[1].pos = simulation._clear_point(simulation.players[0].pos, Vector2(simulation.players[0].pos) + Vector2(240, 0))
	_start_countdown()

func _character_unlocked(character: String) -> bool:
	return GameConfig.CHARACTER_IDS.has(character)

func _update_character_preview() -> void:
	if not is_instance_valid(character_preview): return
	character_preview.character_id = character_preview_id   # fase 21: muñeco 2D (PuppetView), se anima solo

func _build_history() -> void:
	_clear_hud()
	var root := _new_overlay()
	_label(root, I18n.t("history"), Vector2(0, 95), 42, GameConfig.BONE_TEXT, true)
	var dir := DirAccess.open("user://matches")
	var medal_count := 0
	for count: Variant in Profile.medal_totals.values(): medal_count += int(count)
	var medals := _label(root, I18n.t("history_medals") % medal_count, Vector2(0, 146), 18, Color("b9aecb"), false)
	medals.size.y = 30
	var y := 196.0
	var match_count := 0
	if dir:
		var files := dir.get_files()
		files.sort()
		files.reverse()
		for filename in files.slice(0, mini(7, files.size())):
			var file := FileAccess.open("user://matches/" + filename, FileAccess.READ)
			if not file: continue
			var data: Variant = JSON.parse_string(file.get_as_text())
			if data is Dictionary:
				_history_row(root, data, y)
				y += 52.0
				match_count += 1
	if match_count == 0:
		_label(root, I18n.t("history_empty"), Vector2(0, 210), 20, Color("b8a9d1"), false)
	_button(root, I18n.t("menu"), Vector2(0, 590), _build_menu)

# Una fila por partida: fecha, modo, ganador y en qué puesto quedaste tú.
func _history_row(root: Control, data: Dictionary, y: float) -> void:
	var row := Panel.new()
	row.position = Vector2(240, y)
	row.size = Vector2(800, 44)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1f1530")
	style.border_color = Color("3a2c52")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	row.add_theme_stylebox_override("panel", style)
	root.add_child(row)
	var date_text := str(data.get("date", ""))
	if date_text.length() >= 16: date_text = "%s/%s  %s" % [date_text.substr(8, 2), date_text.substr(5, 2), date_text.substr(11, 5)]
	var date_label := _hud_label(row, Vector2(16, 0), Vector2(130, 44), 16, HORIZONTAL_ALIGNMENT_LEFT)
	date_label.text = date_text
	date_label.add_theme_color_override("font_color", Color("b9aecb"))
	var mode_label := _hud_label(row, Vector2(150, 0), Vector2(200, 44), 17, HORIZONTAL_ALIGNMENT_LEFT)
	mode_label.text = I18n.t(str(data.get("mode", "voodoo")))
	mode_label.add_theme_color_override("font_color", GameConfig.EMBER)
	var crown := TextureRect.new()
	crown.texture = load("res://assets/characters/crown.png")
	crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crown.position = Vector2(370, 12)
	crown.size = Vector2(30, 20)
	row.add_child(crown)
	var winner_label := _hud_label(row, Vector2(408, 0), Vector2(250, 44), 18, HORIZONTAL_ALIGNMENT_LEFT)
	winner_label.text = str(data.get("winner", ""))
	winner_label.clip_text = true
	winner_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var place := 0
	var ranking: Array = data.get("ranking", [])
	for index in ranking.size():
		if ranking[index] is Dictionary and str(ranking[index].get("name", "")) == Profile.nick: place = index + 1
	if place > 0:
		var place_label := _hud_label(row, Vector2(680, 0), Vector2(104, 44), 18, HORIZONTAL_ALIGNMENT_RIGHT)
		place_label.text = "#%d" % place
		place_label.add_theme_color_override("font_color", GameConfig.EMBER if place == 1 else GameConfig.BONE_TEXT)

func _build_settings() -> void:
	settings_return_state = state
	if state != "paused": _clear_hud()
	state = "settings"
	var view := SETTINGS_VIEW.new()
	add_child(view)
	view.closed.connect(_on_settings_closed)

func _on_settings_closed() -> void:
	if settings_return_state == "paused":
		state = "paused"
		_build_pause()
	else:
		state = "menu"
		_build_menu()

func _build_pause() -> void:
	_clear_hud()
	var root := _new_overlay()
	Fx.clear_text()
	# Pulido: la arena se oscurece detrás del menú de pausa (antes el texto se mezclaba con muñecos y nombres).
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.8)
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	_label(root, I18n.t("pause"), Vector2(0, 190), 48, GameConfig.BONE_TEXT, true)
	_button(root, I18n.t("continue"), Vector2(0, 275), func(): state = "playing"; _build_hud())
	_button(root, I18n.t("settings"), Vector2(0, 345), _build_settings)
	_button(root, I18n.t("menu"), Vector2(0, 415), _build_menu)

func _build_server_settings() -> void:
	_clear_hud()
	var root := _new_overlay()
	_label(root, I18n.t("server"), Vector2(0, 90), 40, GameConfig.BONE_TEXT, true)
	var choice := OptionButton.new()
	choice.position = Vector2(390, 210)
	choice.size = Vector2(500, 60)
	for key in ["server_oracle", "server_lan", "server_pc"]: choice.add_item(I18n.t(key))
	choice.select(Settings.server_choice)
	root.add_child(choice)
	var address := LineEdit.new()
	address.position = Vector2(390, 310)
	address.size = Vector2(500, 60)
	address.max_length = 253
	address.text = Settings.server_host
	root.add_child(address)
	choice.item_selected.connect(func(index: int):
		Settings.server_choice = index
		address.text = GameConfig.ONLINE_HOST if index == 0 else ("127.0.0.1" if index == 2 else "")
		address.editable = index != 2
	)
	_button(root, I18n.t("name_save"), Vector2(0, 430), func():
		Settings.server_host = address.text.strip_edges()
		Settings.save()
		_build_settings()
	)
	_button(root, I18n.t("menu"), Vector2(0, 530), _build_settings)

func _build_hud() -> void:
	_clear_hud()
	var root := _new_overlay()
	if state == "menu": return
	if practice_mode and state in ["playing", "countdown"]:
		var practice_label := _label(root, I18n.t("practice_hint"), Vector2(0, 74), 18, GameConfig.BONE_TEXT, true)
		practice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if state in ["playing", "countdown"] and mode != "greed":
		var fog_rect := ColorRect.new()
		fog_rect.position = Vector2.ZERO
		fog_rect.size = Vector2(1280.0, 720.0)
		fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fog_rect.z_index = -1
		fog_material = ShaderMaterial.new()
		fog_material.shader = SAFE_ZONE_FOG_SHADER
		fog_material.set_shader_parameter("fog_texture", SAFE_ZONE_FOG_TEXTURE)
		fog_material.set_shader_parameter("logical_size", Vector2(1280.0, 720.0))
		fog_material.set_shader_parameter("tile_size", GameConfig.ZONE_FOG_TILE_SIZE)
		fog_material.set_shader_parameter("fog_alpha", GameConfig.ZONE_FOG_ALPHA)
		fog_material.set_shader_parameter("scroll_y_ratio", GameConfig.ZONE_FOG_SCROLL_Y_RATIO)
		fog_rect.material = fog_material
		root.add_child(fog_rect)
	if state in ["playing", "countdown"]:
		arrow_layer = Node2D.new()
		arrow_layer.z_index = 5
		root.add_child(arrow_layer)
		arrow_layer.draw.connect(_draw_offscreen_arrows)
	score_name_labels.clear()
	score_cards.clear()
	score_tag_labels.clear()
	score_number_labels.clear()
	score_life_icons.clear()
	score_portraits.clear()
	score_frames.clear()
	score_frame_skulls.clear()
	score_crowns.clear()
	team_score_labels.clear()
	team_chest_icons.clear()
	score_values.clear()
	score_change_times.clear()
	var card_x := [6.0, 292.0, 706.0, 992.0]
	var card_top := 8.0
	for slot in range(4):
		var card := NinePatchRect.new()
		card.texture = load("res://assets/ui/panel.png")
		card.patch_margin_left = 24
		card.patch_margin_top = 24
		card.patch_margin_right = 24
		card.patch_margin_bottom = 24
		card.position = Vector2(card_x[slot], card_top)
		card.size = Vector2(280, 54)
		root.add_child(card)
		score_cards.append(card)
		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.position = Vector2(6, 5)
		portrait.size = Vector2(44, 44)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture = load("res://assets/ui/retrato_mago_coral.png")
		card.add_child(portrait)
		var frame := TextureRect.new()
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.position = Vector2(3.0, 2.0)
		frame.size = Vector2(50.0, 50.0)
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(frame)
		var skull_overlay := _hud_label(card, Vector2(12.0, 15.0), Vector2(32.0, 28.0), 18, HORIZONTAL_ALIGNMENT_CENTER)
		skull_overlay.text = "☠"
		skull_overlay.visible = false
		score_frame_skulls.append(skull_overlay)
		var crown := TextureRect.new()
		crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crown.position = Vector2(11, -5)
		crown.size = Vector2(34, 20)
		crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crown.texture = load("res://assets/characters/crown.png")
		crown.visible = false
		card.add_child(crown)
		# Fase 16: ficha más limpia, solo retrato, nombre y puntos. La tuya lleva un borde en brasa.
		var own_ring := Panel.new()
		own_ring.name = "OwnRing"
		own_ring.position = Vector2(-2, -2)
		own_ring.size = Vector2(284, 58)
		own_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var own_style := StyleBoxFlat.new()
		own_style.draw_center = false
		own_style.border_color = GameConfig.EMBER
		own_style.set_border_width_all(2)
		own_style.set_corner_radius_all(12)
		own_ring.add_theme_stylebox_override("panel", own_style)
		own_ring.visible = false
		card.add_child(own_ring)
		var name_label := _hud_label(card, Vector2(58, 12), Vector2(154, 30), 20, HORIZONTAL_ALIGNMENT_LEFT)
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var tag_label := _hud_label(card, Vector2(58, 23), Vector2(158, 22), 13, HORIZONTAL_ALIGNMENT_LEFT)
		tag_label.visible = false
		tag_label.add_theme_color_override("font_color", Color("b8a9d1"))
		var number := _hud_label(card, Vector2(216, -2), Vector2(58, 48), 32, HORIZONTAL_ALIGNMENT_RIGHT)
		var life_icons: Array[TextureRect] = []
		for stitch in GameConfig.SURVIVAL_LIVES:
			var icon := TextureRect.new()
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			var atlas := AtlasTexture.new()
			atlas.atlas = STITCHES_TEXTURE
			atlas.region = Rect2(0.0, 0.0, 128.0, 128.0)
			icon.texture = atlas
			icon.position = Vector2(198.0 + stitch * GameConfig.SURVIVAL_HUD_STITCH_GAP, 5.0)
			icon.size = Vector2.ONE * GameConfig.SURVIVAL_HUD_STITCH_SIZE
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(icon)
			life_icons.append(icon)
		score_name_labels.append(name_label)
		score_tag_labels.append(tag_label)
		score_number_labels.append(number)
		score_life_icons.append(life_icons)
		score_portraits.append(portrait)
		score_frames.append(frame)
		score_crowns.append(crown)
		score_values.append(-1)
		score_change_times.append(0)
	if mode == "greed":
		var team_chest_textures: Array[Texture2D] = [TEAM_CHEST_TEXTURES[0], TEAM_CHEST_TEXTURES[1]]
		var chest_x := [446.0, 790.0]
		var total_x := [484.0, 704.0]
		for team_index in range(2):
			var chest := TextureRect.new()
			chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var source: Texture2D = team_chest_textures[team_index]
			var frame_width := source.get_width() / 2.0
			var atlas := AtlasTexture.new()
			atlas.atlas = source
			atlas.region = Rect2(0.0, 0.0, frame_width, source.get_height())
			chest.texture = atlas
			chest.position = Vector2(chest_x[team_index], 7.0)
			chest.size = Vector2(46.0, 46.0)
			chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(chest)
			team_chest_icons.append(chest)
			var total := _hud_label(root, Vector2(total_x[team_index], 1.0), Vector2(88.0, 58.0), 38, HORIZONTAL_ALIGNMENT_CENTER)
			total.name = "TeamCoral" if team_index == 0 else "TeamBlue"
			total.add_theme_color_override("font_color", GameConfig.COLORS[team_index])
			team_score_labels.append(total)
	var timer := Label.new()
	timer.name = "Timer"
	timer.position = Vector2(574, 2)
	timer.size = Vector2(132, 58)
	timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer.add_theme_font_size_override("font_size", 44)
	var clock_font := ThemeBuilder.font("Oswald-Bold.woff2")
	if clock_font != null: timer.add_theme_font_override("font", clock_font)
	timer.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	root.add_child(timer)
	# Fase 17: las dos habilidades del personaje, a la izquierda del hueco del hechizo.
	for skill_slot in 2:
		var slot_control: Control = SKILL_SLOT_SCRIPT.new()
		slot_control.name = "Skill%d" % (skill_slot + 1)
		slot_control.position = Vector2(14 + skill_slot * 72, 630)
		slot_control.size = Vector2(66, 84)
		root.add_child(slot_control)
	_build_skill_intro(root)
	var slot_texture := TextureRect.new()
	slot_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot_texture.name = "SpellSlot"
	slot_texture.texture = SPELL_SLOT_TEXTURE
	slot_texture.position = Vector2(GameConfig.HUD_SPELL_X, 626)
	slot_texture.size = Vector2(80, 80)
	slot_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(slot_texture)
	var glow := TextureRect.new()
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.name = "SpellGlow"
	glow.texture = SPELL_GLOW_TEXTURE
	glow.position = Vector2(GameConfig.HUD_SPELL_X, 626)
	glow.size = Vector2(80, 80)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.visible = false
	root.add_child(glow)
	var duration_ring: Control = preload("res://ui/spell_duration_ring.gd").new()
	duration_ring.name = "SpellDurationRing"
	duration_ring.position = Vector2(GameConfig.HUD_SPELL_X, 626)
	duration_ring.size = Vector2(80, 80)
	duration_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	duration_ring.visible = false
	root.add_child(duration_ring)
	var spell_icon := TextureRect.new()
	spell_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spell_icon.name = "SpellIcon"
	spell_icon.position = Vector2(GameConfig.HUD_SPELL_X + 19, 638)
	spell_icon.size = Vector2(42, 42)
	spell_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spell_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spell_icon.visible = false
	root.add_child(spell_icon)
	var spell_key := TextureRect.new()
	spell_key.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spell_key.name = "SpellKey"
	spell_key.texture = SPELL_KEY_E_TEXTURE
	spell_key.position = Vector2(GameConfig.HUD_SPELL_X + 27, 690)
	spell_key.size = Vector2(22, 22)
	spell_key.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spell_key.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spell_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(spell_key)
	var spell_name := _hud_label(root, Vector2(GameConfig.HUD_SPELL_X + 89, 651), Vector2(180, 34), 17, HORIZONTAL_ALIGNMENT_LEFT)
	spell_name.name = "SpellName"
	var notice := Panel.new()
	notice.name = "SpellNotice"
	notice.position = GameConfig.SPELL_NOTICE_POSITION
	notice.size = GameConfig.SPELL_NOTICE_SIZE
	var notice_style := StyleBoxFlat.new()
	notice_style.bg_color = Color("241838", 0.86)
	notice_style.border_color = Color(GameConfig.EMBER, 0.8)
	notice_style.set_border_width_all(1)
	notice_style.set_corner_radius_all(23)
	notice.add_theme_stylebox_override("panel", notice_style)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.visible = false
	root.add_child(notice)
	var notice_icon := TextureRect.new()
	notice_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	notice_icon.name = "SpellNoticeIcon"
	notice_icon.position = Vector2(7, 6)
	notice_icon.size = Vector2(GameConfig.SPELL_NOTICE_ICON_SIZE, GameConfig.SPELL_NOTICE_ICON_SIZE)
	notice_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	notice_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	notice.add_child(notice_icon)
	var notice_name := _hud_label(notice, Vector2(48, 2), Vector2(254, 22), GameConfig.SPELL_NOTICE_TITLE_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
	notice_name.name = "SpellNoticeName"
	notice_name.add_theme_font_override("font", ThemeBuilder.title_font(GameConfig.SPELL_NOTICE_TITLE_SIZE))
	notice_name.add_theme_color_override("font_color", GameConfig.EMBER)
	var notice_text := _hud_label(notice, Vector2(48, 23), Vector2(254, 18), GameConfig.SPELL_NOTICE_BODY_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
	notice_text.name = "SpellNoticeText"
	notice_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	notice_text.add_theme_font_override("font", ThemeBuilder.font("Oswald-Medium.woff2"))
	notice_text.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	var notice_key := TextureRect.new()
	notice_key.name = "SpellNoticeKey"
	notice_key.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	notice_key.position = Vector2(-100, -100)   # fase 20: la tecla ya se ve en el hueco del hechizo
	notice_key.size = Vector2(1, 1)
	notice_key.visible = false
	notice_key.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	notice_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.add_child(notice_key)
	var notice_press := _hud_label(notice, Vector2(-500, -500), Vector2(1, 1), GameConfig.SPELL_NOTICE_BODY_SIZE, HORIZONTAL_ALIGNMENT_LEFT)
	notice_press.visible = false
	notice_press.name = "SpellNoticePress"
	notice_press.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	var pause := Button.new()
	pause.text = "Ⅱ"
	pause.position = Vector2(1200, 648)
	pause.size = Vector2(48, 44)
	pause.pressed.connect(func(): state = "paused"; _build_pause())
	root.add_child(pause)
	hud_floating_labels.clear()
	match_node_baseline = get_tree().get_node_count()
	match_node_audit_time = 0.0
	match_node_warning_logged = false
	_update_hud()

# Pulido: al empezar la partida, encima de los botones, qué hace cada habilidad. Se va sola a los pocos segundos.
func _build_skill_intro(root: Control) -> void:
	if players.is_empty() or local_player >= players.size(): return
	var box := Panel.new()
	box.name = "SkillIntro"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = GameConfig.SKILL_INTRO_POSITION
	box.size = GameConfig.SKILL_INTRO_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("120b1d", 0.88)
	style.border_color = Color("4a3170")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	box.add_theme_stylebox_override("panel", style)
	root.add_child(box)
	for slot in 2:
		var skill := SkillRules.skill_for(str(players[local_player].character), slot)
		var row := Vector2(12.0, 10.0 + slot * 44.0)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = _skill_icon(skill)
		icon.position = row
		icon.size = Vector2(36.0, 36.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)
		var name_label := _hud_label(box, row + Vector2(46.0, -3.0), Vector2(box.size.x - 64.0, 22.0), 17, HORIZONTAL_ALIGNMENT_LEFT)
		name_label.text = "%s  ·  %s" % [I18n.t("key_skill_%d" % (slot + 1)), I18n.t("skill_" + skill)]
		name_label.add_theme_color_override("font_color", GameConfig.EMBER if slot == 0 else GameConfig.BONE_TEXT)
		var desc := _hud_label(box, row + Vector2(46.0, 18.0), Vector2(box.size.x - 64.0, 20.0), 14, HORIZONTAL_ALIGNMENT_LEFT)
		desc.text = I18n.t("skill_desc_" + skill)
		desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		desc.add_theme_color_override("font_color", Color("c9bbdf"))

func _hud_label(root: Control, position: Vector2, label_size: Vector2, font_size: int, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.position = position
	label.size = label_size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	var font_path := "res://assets/fonts/Oswald-Bold.woff2" if font_size >= 30 else "res://assets/fonts/Oswald-Medium.woff2"
	var hud_font := ThemeBuilder.font(font_path.get_file())
	if hud_font != null: label.add_theme_font_override("font", hud_font)
	root.add_child(label)
	return label

func _finish_match(server_ranking: Array = [], server_awards: Dictionary = {}) -> void:
	if state in ["match_end", "results"]: return
	if practice_mode:
		# Fase 23: la práctica no da experiencia ni enseña resultados: vuelve a la taquilla.
		practice_mode = false
		Sfx.stop_music()
		_end_match_cleanup()
		_build_characters()
		return
	if pickup_streak_value > 0: _finish_pickup_streak()
	Sfx.stop_music()
	results_ranking.assign(server_ranking if not server_ranking.is_empty() else MatchRanking.rank(players))
	var place := 1
	for i in range(results_ranking.size()):
		if results_ranking[i].name == Profile.nick: place = i + 1
	results_xp = Profile.award_match(place, players[local_player].max_combo, int(players[local_player].get("challenge_xp", 0)))
	for medal: String in players[local_player].get("medals", []): Profile.medal_totals[medal] = int(Profile.medal_totals.get(medal, 0)) + 1
	Profile.save()
	results_awards = server_awards if not server_awards.is_empty() else MatchRanking.awards(players)
	var directory := "user://matches"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var public_players: Array[Dictionary] = []
	for player in results_ranking:
		public_players.append({"name": player.name, "score": player.score, "shape": player.shape})
	var record := {"date": Time.get_datetime_string_from_system(), "mode": mode, "winner": results_ranking[0].name, "ranking": public_players, "awards": results_awards}
	var file := FileAccess.open("%s/%s.json" % [directory, Time.get_datetime_string_from_system().replace(":", "-")], FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(record, "\t"))
	HttpEndpoint.add_result(record)
	_clear_hud()
	Fx.clear_text()
	state = "match_end"
	end_wait = 0.5
	if not results_ranking.is_empty():
		Fx.sparks(_ws(results_ranking[0].pos + OFFSET), GameConfig.GOLD, 60)
		_camera_punch()
	var root := _new_overlay()
	_label(root, I18n.t("time_up"), Vector2(0, 285), 64, GameConfig.EMBER, true)

## Fase 21: los retos ya no avisan en mitad de la partida; se ven aquí, al final (hechos en brasa, el resto apagado).
func _add_results_challenges(root: Control) -> void:
	if challenges.is_empty() or players.is_empty() or local_player >= players.size(): return
	var done: Array = players[local_player].get("challenges_done", [])
	var text := "[center][color=#b9aecb]%s[/color]   " % I18n.t("loading_challenges_title").to_upper()
	for index in challenges.size():
		var id := str(challenges[index])
		var completed := id in done
		text += "[color=%s]%s%s[/color]" % ["#FF6A2B" if completed else "#6f6385", "+ " if completed else "", I18n.t("challenge_" + id)]
		if index < challenges.size() - 1: text += "[color=#4a3d5e]   ·   [/color]"
	text += "[/center]"
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.position = Vector2(140.0, 148.0)
	label.size = Vector2(1000.0, 28.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("normal_font", ThemeBuilder.font("Oswald-Bold.woff2"))
	label.add_theme_font_size_override("normal_font_size", 16)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", GameConfig.OUTLINE_COLOR)
	label.text = text
	root.add_child(label)

## Fase 23: premios divertidos a la derecha del podio (más bajas, más doblones robados, más esquivas...).
func _add_results_awards(root: Control) -> void:
	var awards := MatchRanking.fun_awards(results_ranking, GameConfig.RESULTS_AWARD_MAX)
	for index in awards.size():
		var award: Dictionary = awards[index]
		var card := Panel.new()
		card.position = GameConfig.RESULTS_AWARD_POSITION + Vector2(0.0, index * (GameConfig.RESULTS_AWARD_SIZE.y + 10.0))
		card.size = GameConfig.RESULTS_AWARD_SIZE
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color("1a1226", 0.92)
		style.border_color = Color("5c496d")
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		card.add_theme_stylebox_override("panel", style)
		root.add_child(card)
		var title := _hud_label(card, Vector2(14, 6), Vector2(GameConfig.RESULTS_AWARD_SIZE.x - 28, 22), 15, HORIZONTAL_ALIGNMENT_LEFT)
		title.text = I18n.t("award_" + str(award.key)).to_upper()
		_set_label_color(title, GameConfig.EMBER)
		var who := _hud_label(card, Vector2(14, 28), Vector2(GameConfig.RESULTS_AWARD_SIZE.x - 28, 26), 18, HORIZONTAL_ALIGNMENT_LEFT)
		var value_key := "award_value_" + str(award.key)
		if int(award.value) == 1 and I18n.t(value_key + "_one") != value_key + "_one": value_key += "_one"
		var value_text := I18n.t(value_key)
		who.text = "%s · %s" % [str(award.name), value_text % int(award.value) if "%d" in value_text else value_text]
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var tween := card.create_tween()
		card.modulate.a = 0.0
		tween.tween_interval(0.6 + index * 0.25)
		tween.tween_property(card, "modulate:a", 1.0, 0.25)

func _show_results() -> void:
	Fx.clear_text()
	Sfx.fanfare()
	_clear_hud()
	state = "results"
	results_elapsed = 0.0
	results_characters.clear()
	results_bubbles.clear()
	results_emote_cooldown = 0.0
	var root := _new_overlay()
	var backdrop := TextureRect.new()
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.texture = load("res://assets/ui/resultados_fondo.png")
	backdrop.size = Vector2(1280.0, 720.0)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)
	root.move_child(backdrop, 0)
	var podium := TextureRect.new()
	podium.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	podium.texture = load("res://assets/ui/podio.png")
	podium.position = GameConfig.RESULTS_PODIUM_RECT.position
	podium.size = GameConfig.RESULTS_PODIUM_RECT.size
	podium.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	podium.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(podium)
	if mode == "greed":
		# Fase 19: en Codicia gana un equipo, no una persona; el número de cada uno es lo que ha guardado.
		var title := I18n.t("team_draw") if team_scores[0] == team_scores[1] else I18n.t("team_wins_%d" % (0 if team_scores[0] > team_scores[1] else 1))
		_label(root, title, Vector2(0, 26), 44, GameConfig.BONE_TEXT, true)
		_label(root, I18n.t("team_result") % [team_scores[0], team_scores[1]], Vector2(0, 168), 26, GameConfig.EMBER, true)
	else:
		_label(root, I18n.t("winner_named") % String(results_ranking[0].get("name", "")), Vector2(0, 26), 44, GameConfig.BONE_TEXT, true)
	if mode != "greed" and bool(results_ranking[0].get("last_at_half", false)): _label(root, I18n.t("comeback"), Vector2(0,90),30,GameConfig.EMBER,true)
	var podium_rank_for_player: Array[int] = []
	for place_index in range(results_ranking.size()):
		var player: Dictionary = results_ranking[place_index]
		var place := place_index + 1
		var center: Vector2 = GameConfig.RESULTS_PODIUM_TOPS.get(place, GameConfig.RESULTS_FOURTH_TOP)
		var sprite := PuppetView.new().setup(str(player.get("character", "mago")), str(player.get("sprite_color", "coral")), "idle", place_index * 0.7)
		sprite.name = "ResultCharacter%d" % place_index
		sprite.position = center - Vector2(GameConfig.RESULTS_CHARACTER_SIZE.x * 0.5, GameConfig.RESULTS_CHARACTER_SIZE.y - GameConfig.RESULTS_FEET_GAP)
		sprite.size = GameConfig.RESULTS_CHARACTER_SIZE
		root.add_child(sprite)
		results_characters.append(sprite)
		podium_rank_for_player.append(place_index)
		_update_result_character(place_index, "win" if place == 1 else ("hurt" if place == 4 else "idle"))
		var plaque := Panel.new()
		plaque.name = "ResultPlaque%d" % place
		plaque.size = GameConfig.RESULTS_PLAQUE_SIZE
		if place < 4: plaque.position = Vector2(center.x - plaque.size.x * 0.5, center.y + float(GameConfig.RESULTS_PLAQUE_OFFSET[place]))
		else: plaque.position = Vector2(GameConfig.RESULTS_PLAQUE_FOURTH_X, GameConfig.RESULTS_PLAQUE_FOURTH_Y)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("241838", 0.94)
		style.border_color = Color("5c496d")  # (fase 19: sin dorado ni marrón)
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		plaque.add_theme_stylebox_override("panel", style)
		root.add_child(plaque)
		var name_label := _hud_label(plaque, Vector2(10.0, 1.0), Vector2(112.0, 48.0), 17, HORIZONTAL_ALIGNMENT_LEFT)
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.text = String(player.get("name", ""))
		# Fase 19: bajas debajo del nombre ("3 KO").
		if mode == "voodoo" and int(player.get("kills", 0)) > 0:
			name_label.size.y = 32.0
			var kills_label := _hud_label(plaque, Vector2(10.0, 27.0), Vector2(112.0, 20.0), 13, HORIZONTAL_ALIGNMENT_LEFT)
			kills_label.text = "%d KO" % int(player.kills)
			kills_label.add_theme_color_override("font_color", GameConfig.HEART_COLOR)
		var medals: Array = player.get("medals", [])
		var medal_row_width := float(medals.size()) * 24.0
		for medal_index in medals.size():
			var medal_id := GameConfig.MEDAL_IDS.find(str(medals[medal_index]))
			if medal_id < 0: continue
			var medal_icon := TextureRect.new()
			medal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			var medal_atlas := AtlasTexture.new()
			medal_atlas.atlas = MEDALS_TEXTURE
			medal_atlas.region = Rect2(medal_id * 128.0, 0.0, 128.0, 128.0)
			medal_icon.texture = medal_atlas
			medal_icon.position = Vector2((GameConfig.RESULTS_PLAQUE_SIZE.x - medal_row_width) * 0.5 + medal_index * 24.0, GameConfig.RESULTS_PLAQUE_SIZE.y + 2.0)
			medal_icon.size = Vector2(24.0, 24.0)
			medal_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plaque.add_child(medal_icon)
		var coin_icon := TextureRect.new()
		coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var coin_atlas := AtlasTexture.new()
		coin_atlas.atlas = COIN_TEXTURE
		coin_atlas.region = Rect2(0.0, 0.0, 64.0, 64.0)
		coin_icon.texture = coin_atlas
		coin_icon.position = Vector2(124.0, 12.0)
		coin_icon.size = Vector2(26.0, 26.0)
		coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plaque.add_child(coin_icon)
		var score_label := _hud_label(plaque, Vector2(146.0, 1.0), Vector2(32.0, 48.0), 18, HORIZONTAL_ALIGNMENT_RIGHT)
		score_label.text = str(int(player.get("deposited", 0)) if mode == "greed" else int(player.get("score", 0)))
		score_label.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
		if place == 1:
			var crown := TextureRect.new()
			crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			crown.texture = load("res://assets/characters/crown.png")
			crown.position = center + Vector2(-24.0, -GameConfig.RESULTS_CHARACTER_SIZE.y - 30.0)
			crown.size = Vector2(48.0, 32.0)
			crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(crown)
	if not Profile.new_unlocks.is_empty(): _add_unlock_card(root, Profile.new_unlocks[0])
	_build_result_emote_bar(root)
	var progress := ProgressBar.new()
	progress.position = Vector2(440,128)
	progress.size = Vector2(400,12)
	progress.max_value = GameConfig.PROFILE_XP_PER_LEVEL
	progress.show_percentage = false
	var xp_background := StyleBoxFlat.new()
	xp_background.bg_color = Color("241838")
	xp_background.set_corner_radius_all(5)
	progress.add_theme_stylebox_override("background", xp_background)
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = GameConfig.EMBER
	xp_fill.set_corner_radius_all(5)
	progress.add_theme_stylebox_override("fill", xp_fill)
	root.add_child(progress)
	_add_results_challenges(root)
	_add_results_awards(root)
	var start_xp := Profile.xp - results_xp
	var level_label := _hud_label(root, Vector2(440, 96), Vector2(400, 28), 17, HORIZONTAL_ALIGNMENT_CENTER)
	level_label.text = "%s · %d/%d XP" % [I18n.t("unlock_level") % Profile.level(), posmod(Profile.xp, GameConfig.PROFILE_XP_PER_LEVEL), GameConfig.PROFILE_XP_PER_LEVEL]
	var xp_tween := progress.create_tween()
	xp_tween.tween_method(func(value: float):
		progress.value = int(value) % GameConfig.PROFILE_XP_PER_LEVEL
		level_label.text = "%s · %d/%d XP" % [I18n.t("unlock_level") % mini(GameConfig.PROFILE_MAX_LEVEL, floori(value / GameConfig.PROFILE_XP_PER_LEVEL) + 1), posmod(int(value), GameConfig.PROFILE_XP_PER_LEVEL), GameConfig.PROFILE_XP_PER_LEVEL]
		var tick := int(value) / 10
		if tick != int(progress.get_meta("tick", -1)):
			progress.set_meta("tick",tick)
			Sfx.play_tone(900,0.025)
		if int(value) / GameConfig.PROFILE_XP_PER_LEVEL > start_xp / GameConfig.PROFILE_XP_PER_LEVEL and not progress.has_meta("leveled"):
			progress.set_meta("leveled",true)
			Fx.sparks(Vector2(640,162), GameConfig.EMBER,30)
			Sfx.fanfare()
	, float(start_xp), float(Profile.xp), 1.5)
	var main_button := _button(root, I18n.t("main_menu"), Vector2(0.0, 600.0), _build_menu)
	main_button.name = "ResultsMainMenu"
	main_button.position = GameConfig.RESULTS_MAIN_BUTTON_POSITION
	main_button.size = GameConfig.RESULTS_MAIN_BUTTON_SIZE
	main_button.add_theme_font_size_override("font_size", GameConfig.RESULTS_BUTTON_FONT_SIZE)
	var again_button := _button(root, I18n.t("again"), Vector2(0.0, 600.0), func():
		if network_match: Net.request_lobby_action("rematch")
		else: _build_online()
	)
	again_button.name = "ResultsAgain"
	again_button.position = GameConfig.RESULTS_AGAIN_BUTTON_POSITION
	again_button.size = GameConfig.RESULTS_AGAIN_BUTTON_SIZE
	again_button.add_theme_font_size_override("font_size", GameConfig.RESULTS_BUTTON_FONT_SIZE)
	main_button.grab_focus()
	result_bot_emote_at.clear()
	for player in results_ranking:
		result_bot_emote_at.append(rng.randf_range(2.0, 10.0) if bool(player.get("is_bot", false)) else -1.0)
	for index in range(results_characters.size()):
		var character_node := results_characters[index]
		var target_y := character_node.position.y
		character_node.position.y = -150.0 - index * 35.0
		if not Settings.reduce_motion:
			var tween := create_tween()
			tween.tween_interval(index * 0.3)
			tween.tween_property(character_node, "position:y", target_y, 0.65).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		else:
			character_node.position.y = target_y

func _update_result_character(index: int, animation_name: String) -> void:
	if index < 0 or index >= results_characters.size(): return
	# Fase 21: muñeco 2D (PuppetView); el último, cabizbajo.
	results_characters[index].set_anim("sad" if animation_name == "hurt" else animation_name)

func _build_result_emote_bar(root: Control) -> void:
	var equipped: Array = Profile.cosmetics.get("emotes", ["risa", "enfado", "gg", "corazon"])
	for index in range(4):
		var emote_id := String(equipped[index]) if index < equipped.size() else "risa"
		var icon := _result_emote_icon(emote_id)
		icon.position = Vector2(20.0 + index * 66.0, GameConfig.RESULTS_EMOTE_BAR_Y)
		icon.size = Vector2(48.0, 48.0)
		root.add_child(icon)
		var key := _hud_label(root, Vector2(20.0 + index * 66.0, 690.0), Vector2(48.0, 24.0), 16, HORIZONTAL_ALIGNMENT_CENTER)
		key.text = str(index + 1)

func _result_emote_icon(emote_id: String) -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/ui/emotes.png")
	var ids := ["risa", "enfado", "llanto", "corazon", "gg", "calavera", "pulgar", "fuego"]
	var frame := ids.find(emote_id)
	if frame < 0: frame = 0
	atlas.region = Rect2(frame * 128.0, 0.0, 128.0, 128.0)
	icon.texture = atlas
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _launch_result_emote(index: int) -> void:
	if index < 0 or index >= 4 or results_emote_cooldown > 0.0: return
	var equipped: Array = Profile.cosmetics.get("emotes", ["risa", "enfado", "gg", "corazon"])
	if equipped.is_empty(): return
	var emote_id := String(equipped[posmod(index, equipped.size())])
	if network_match: Net.request_lobby_action("social", {"item": emote_id})
	else:
		for place in results_ranking.size():
			if str(results_ranking[place].name) == Profile.nick: _add_result_emote(place, emote_id)
	results_emote_cooldown = GameConfig.RESULTS_EMOTE_COOLDOWN
	results_elapsed = 0.0

func _add_result_emote(index: int, emote_id: String) -> void:
	if index < 0 or index >= results_characters.size(): return
	var bubble := _result_emote_icon(emote_id)
	bubble.size = Vector2.ONE * GameConfig.RESULTS_EMOTE_SIZE
	bubble.position = results_characters[index].position + Vector2(24.0, -48.0)
	hud_root.add_child(bubble)
	results_bubbles.append({"node": bubble, "player": index, "time": GameConfig.RESULTS_EMOTE_SECONDS})

func _update_result_emotes(delta: float) -> void:
	for index in range(results_characters.size()): _update_result_character(index, "win" if index == 0 else ("hurt" if index == 3 else "idle"))
	for index in range(results_bubbles.size() - 1, -1, -1):
		var bubble: Dictionary = results_bubbles[index]
		bubble.time = float(bubble.time) - delta
		var char_index := int(bubble.player)
		if char_index < results_characters.size(): (bubble.node as Control).position = results_characters[char_index].position + Vector2(24.0, -48.0)
		if float(bubble.time) <= 0.0:
			(bubble.node as Control).queue_free()
			results_bubbles.remove_at(index)
	for index in range(results_ranking.size()):
		if index < result_bot_emote_at.size() and result_bot_emote_at[index] >= 0.0 and results_elapsed >= result_bot_emote_at[index]:
			var ids := ["risa", "enfado", "llanto", "corazon", "gg", "calavera", "pulgar", "fuego"]
			_add_result_emote(index, ids[rng.randi_range(0, ids.size() - 1)])
			result_bot_emote_at[index] = results_elapsed + rng.randf_range(4.0, 8.0)

func _add_unlock_card(root: Control, unlock: Dictionary) -> void:
	var equip := _button(root, I18n.t("equip"), Vector2.ZERO, func():
		if str(unlock.type) == "social": Profile.cosmetics.social[7] = unlock.id
		elif str(unlock.type) == "emote": Profile.cosmetics.social[7] = unlock.id
		else: Profile.cosmetics[str(unlock.type)] = unlock.id
		Profile.save()
	)
	equip.position = Vector2(25,450)
	equip.size = Vector2(230,45)
	var card := Panel.new()
	card.position = Vector2(24.0, 505.0)
	card.size = Vector2(230.0, 128.0)  # (fase 18b: más alto; el nombre tapaba el marco)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241838", 0.96)
	style.border_color = GameConfig.EMBER
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	card.add_theme_stylebox_override("panel", style)
	root.add_child(card)
	var title := _hud_label(card, Vector2(8, 2), Vector2(214, 32), 17, HORIZONTAL_ALIGNMENT_CENTER)
	title.text = I18n.t("unlock_new")
	if String(unlock.type) == "frame":
		var frame := TextureRect.new()
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.texture = load("res://assets/ui/marco_%s.png" % ("hueso" if String(unlock.id) == "calavera" else unlock.id))
		frame.position = Vector2(87, 32)
		frame.size = Vector2(56, 56)
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(frame)
	elif String(unlock.type) == "emote":
		var emote_icon := _result_emote_icon(String(unlock.id))
		emote_icon.position = Vector2(87, 32)
		emote_icon.size = Vector2(56, 56)
		card.add_child(emote_icon)
	else:
		var trail_swatch := ColorRect.new()
		trail_swatch.position = Vector2(103, 36)
		trail_swatch.size = Vector2(24, 48)
		trail_swatch.color = {"oro": GameConfig.GOLD, "escarcha": Color("7fe7ff"), "almas": Color("b06bff")}.get(String(unlock.id), Color.WHITE)
		card.add_child(trail_swatch)
	var name := _hud_label(card, Vector2(6, 92), Vector2(218, 30), 16, HORIZONTAL_ALIGNMENT_CENTER)
	name.text = I18n.t("cosmetic_" + String(unlock.id))

func _end_match_cleanup() -> void:
	Fx.clear_text()
	zone_display_rect = Rect2()
	zone_burn = 0.0
	zone_edge_strength = 0.25
	respawn_rings.clear()
	heart_lost_at.clear()
	_reset_feel_state()
	players.clear()
	coins.clear()
	chests.clear()
	chest_fade_alpha.clear()
	opened_chests.clear()
	hazard_runtime.clear()
	obstacle_rects.clear()
	floating.clear()
	arena.clear()
	arena_background = null
	roll_time = 0.0
	roll_player = -1
	roll_result = ""
	elapsed = 0.0
	remaining = 90.0
	countdown = 0.0
	safe_zone_step = 0
	safe_zone_warning_step = 0
	fog_material = null
	end_wait = 0.0
	bots_dash_global_left = 0.0
	score_name_labels.clear()
	score_tag_labels.clear()
	score_number_labels.clear()
	score_life_icons.clear()
	score_portraits.clear()
	score_frames.clear()
	score_frame_skulls.clear()
	score_crowns.clear()
	score_values.clear()
	score_change_times.clear()
	queue_redraw()

func _add_dash_trail(position: Vector2, player_color: Color) -> void:
	var trail_id := String(Profile.cosmetics.get("trail", "color"))
	var trail_color := player_color
	if trail_id == "oro": trail_color = GameConfig.GOLD
	elif trail_id == "escarcha": trail_color = Color("7fe7ff")
	elif trail_id == "almas": trail_color = Color("b06bff")
	dash_trails.append({"pos": position, "color": trail_color, "time": GameConfig.DASH_TRAIL_LIFETIME})

# Dónde acaba por arriba el muñeco (el gnomo es bajito, el mago lleva sombrero): ahí van corona, nombre y flecha.
func _head_top(player: Dictionary) -> float:
	var top := float(GameConfig.PLAYER_HEAD_TOPS.get(String(player.get("character", "")), GameConfig.PLAYER_HEAD_TOP_Y))
	if Puppet.available(str(player.get("character", "")), str(player.get("sprite_color", ""))):
		top = GameConfig.PLAYER_FEET_BELOW + Puppet.head_height(str(player.character), str(player.sprite_color), GameConfig.PUPPET_SCALE)
	if mode == "greed": top *= TeamRules.scale_for(int(player.get("coins", 0)))
	return top

func _coin_key(position: Vector2) -> String:
	return "%d:%d" % [roundi(position.x), roundi(position.y)]

func _emit_dust(at: Vector2, direction: Vector2, count: int, speed: float) -> void:
	if Settings.reduce_motion: return
	for index in count:
		var spread := Vector2.from_angle(direction.angle() + randf_range(-0.9, 0.9)) if direction != Vector2.ZERO else Vector2.from_angle(randf() * TAU)
		world_dust.append({"pos": at + Vector2(randf_range(-6, 6), randf_range(-3, 3)), "vel": spread * speed * randf_range(0.4, 1.0) + Vector2(0, -12), "time": GameConfig.DUST_LIFETIME, "radius": randf_range(3.0, 5.0)})

func _emit_stars(at: Vector2, count: int, size: float) -> void:
	for index in count:
		var direction := Vector2.from_angle(TAU * index / count + randf_range(-0.3, 0.3))
		world_stars.append({"pos": at, "vel": direction * randf_range(90.0, 160.0) * (0.0 if Settings.reduce_motion else 1.0), "time": GameConfig.STAR_LIFETIME, "size": size * randf_range(4.0, 6.5), "spin": randf_range(-8.0, 8.0)})

# Polvo al andar, estrellas de los choques y la animación de aparición de las monedas.
func _update_world_fx(delta: float) -> void:
	for index in range(world_rings.size() - 1, -1, -1):
		world_rings[index].time = float(world_rings[index].time) - delta
		if float(world_rings[index].time) <= 0.0: world_rings.remove_at(index)
	for list: Array[Dictionary] in [world_dust, world_stars]:
		for index in range(list.size() - 1, -1, -1):
			var particle: Dictionary = list[index]
			particle.time = float(particle.time) - delta
			particle.pos = Vector2(particle.pos) + Vector2(particle.vel) * delta
			particle.vel = Vector2(particle.vel) * (1.0 - minf(1.0, 5.0 * delta))
			if float(particle.time) <= 0.0: list.remove_at(index)
	for key: String in coin_spawn_fx.keys():
		coin_spawn_fx[key] = float(coin_spawn_fx[key]) + delta
		if float(coin_spawn_fx[key]) > GameConfig.COIN_SPAWN_SECONDS: coin_spawn_fx.erase(key)
	countdown_go_left = maxf(0.0, countdown_go_left - delta)
	_update_stuffing(delta)
	for portal_index in range(portals.size() - 1, -1, -1):
		portals[portal_index].time = float(portals[portal_index].time) + delta
		if float(portals[portal_index].time) >= GameConfig.PORTAL_SECONDS: portals.remove_at(portal_index)
	if state != "playing": return
	for index in players.size():
		var walk_speed := Vector2(players[index].get("vel", Vector2.ZERO)).length()
		walk_cycles[index] = fposmod(float(walk_cycles.get(index, 0.0)) + walk_speed * delta / GameConfig.WALK_STRIDE_PIXELS, 1.0)
		var moving := walk_speed > GameConfig.MOVE_KICK_SPEED
		if moving != bool(was_moving.get(index, false)):
			was_moving[index] = moving
			move_kicks[index] = {"at": elapsed, "start": moving}
	for index in players.size():
		var player: Dictionary = players[index]
		if bool(player.get("disconnected", false)) or bool(player.get("ghost", false)): continue
		var velocity: Vector2 = player.get("vel", Vector2.ZERO)
		if velocity.length() < GameConfig.DUST_MIN_SPEED or float(player.get("dash_left", 0.0)) > 0.0: continue
		dust_emit[index] = float(dust_emit.get(index, 0.0)) - delta
		if float(dust_emit[index]) <= 0.0:
			dust_emit[index] = GameConfig.DUST_STEP_SECONDS
			_emit_dust(Vector2(player.pos) + Vector2(0, 22), -velocity.normalized(), 1, 30.0)

func _draw_world_dust() -> void:
	for particle in world_dust:
		var life := clampf(float(particle.time) / GameConfig.DUST_LIFETIME, 0.0, 1.0)
		draw_circle(particle.pos, float(particle.radius) * (1.6 - life * 0.6), Color(GameConfig.DUST_COLOR, GameConfig.DUST_COLOR.a * life))

func _draw_world_rings() -> void:
	for ring in world_rings:
		var t := 1.0 - clampf(float(ring.time) / GameConfig.PICKUP_RING_SECONDS, 0.0, 1.0)
		var radius := lerpf(8.0, GameConfig.PICKUP_RING_RADIUS, 1.0 - pow(1.0 - t, 3.0))
		draw_arc(ring.pos, radius, 0.0, TAU, 28, Color(ring.color, 1.0 - t), lerpf(4.0, 1.0, t), true)

func _draw_world_stars() -> void:
	_draw_world_rings()
	for star in world_stars:
		var life := clampf(float(star.time) / GameConfig.STAR_LIFETIME, 0.0, 1.0)
		var radius := float(star.size) * (0.5 + life * 0.5)
		var angle := float(star.spin) * (1.0 - life)
		var points := PackedVector2Array()
		for corner in 8:
			points.append(Vector2(star.pos) + Vector2.from_angle(angle + corner * TAU / 8.0) * (radius if corner % 2 == 0 else radius * 0.38))
		draw_colored_polygon(points, Color(GameConfig.STAR_COLOR, life))

# Escala y salto de una moneda que acaba de aparecer (0 = todavía no ha salido; 1 = normal).
func _coin_spawn_offset(position: Vector2) -> Vector2:
	var key := _coin_key(position)
	if not coin_spawn_fx.has(key) or Settings.reduce_motion: return Vector2(1.0, 0.0)
	var t := clampf(float(coin_spawn_fx[key]) / GameConfig.COIN_SPAWN_SECONDS, 0.0, 1.0)
	if float(coin_spawn_fx[key]) < 0.0: return Vector2(0.0, 0.0)
	var c1 := 1.70158
	var back := 1.0 + (c1 + 1.0) * pow(t - 1.0, 3) + c1 * pow(t - 1.0, 2)
	var drop := GameConfig.COIN_SPAWN_DROP * (1.0 - t) * (1.0 - t)
	return Vector2(maxf(0.0, back), drop)

func _update_dash_trails(delta: float) -> void:
	dash_trail_emit = maxf(0.0, dash_trail_emit - delta)
	for index in range(dash_trails.size() - 1, -1, -1):
		dash_trails[index].time = float(dash_trails[index].time) - delta
		if float(dash_trails[index].time) <= 0.0: dash_trails.remove_at(index)

func _screen_backdrop() -> ColorRect:
	var backdrop := ColorRect.new()
	backdrop.color = GameConfig.BACKGROUND
	backdrop.size = Vector2(1280, 720)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return backdrop

func _draw() -> void:
	if state in ["menu", "results", "nickname"]:
		draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), GameConfig.BACKGROUND)
		return
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), GameConfig.BACKGROUND)
	draw_set_transform(OFFSET)
	if arena_background != null:
		draw_texture_rect(arena_background, Rect2(-40.0, -40.0, 1280.0, 680.0), false)
	else:
		draw_rect(Rect2(Vector2.ZERO, GameConfig.ARENA_SIZE), Color("2b3a2a"))
	_draw_arena_hazards()
	if mode == "greed":
		for team in 2:
			var base: Vector2 = GameConfig.TEAM_BASES[team]
			draw_arc(base,GameConfig.TEAM_DEPOSIT_RADIUS,0,TAU,48,GameConfig.COLORS[team],2,true)
			var chest: Texture2D = TEAM_CHEST_TEXTURES[team]
			var frame_size := Vector2(chest.get_width() / 2.0,chest.get_height())
			var depositing := false
			for player in players:
				if int(player.team) == team and player.coins > 0 and player.pos.distance_to(base) <= GameConfig.TEAM_DEPOSIT_RADIUS: depositing = true
			draw_texture_rect_region(chest,Rect2(base - Vector2(44,54),Vector2(88,88)),Rect2(Vector2(frame_size.x if depositing else 0,0),frame_size))
	_draw_world_dust()
	# Sombras de los muñecos: los asientan en el suelo.
	for shadow_player in (players if not hide_actors else []):
		if bool(shadow_player.get("disconnected", false)) or float(shadow_player.get("dead_left", 0.0)) > 0.0: continue
		var shadow_alpha := GameConfig.PLAYER_SHADOW_ALPHA * (0.35 if bool(shadow_player.get("ghost", false)) else 1.0)
		var shadow_rect := Rect2(Vector2(shadow_player.pos) + GameConfig.PLAYER_SHADOW_RECT.position, GameConfig.PLAYER_SHADOW_RECT.size)
		draw_texture_rect(COIN_SHADOW_TEXTURE, shadow_rect, false, Color(1, 1, 1, shadow_alpha))
	for trail in dash_trails:
		var alpha := clampf(float(trail.time) / GameConfig.DASH_TRAIL_LIFETIME, 0.0, 1.0)
		var color: Color = trail.color
		color.a = alpha * 0.72
		draw_circle(trail.pos, GameConfig.DASH_TRAIL_RADIUS * alpha, color)
	for coin in coins:
		var pos: Vector2 = coin.pos
		var phase := float(coin.get("phase", 0.0))
		var spawn := _coin_spawn_offset(pos)
		if spawn.x <= 0.0: continue
		draw_texture_rect(COIN_SHADOW_TEXTURE, Rect2(pos + Vector2(-16.0, 5.0) * minf(1.0, spawn.x), Vector2(32.0, 12.0) * minf(1.0, spawn.x)), false)
		var coin_bounce := GameConfig.COIN_BOB_PIXELS * absf(sin(elapsed * GameConfig.COIN_BOB_SPEED + phase)) + spawn.y
		var coin_meta: Dictionary = item_metadata.get("doblon", {})
		var coin_size := Vector2(int(coin_meta.get("frame_w", 64)), int(coin_meta.get("frame_h", 64)))
		_draw_strip_frame(COIN_TEXTURE, coin_size, floori(elapsed * float(coin_meta.get("fps", 10.0)) + phase), pos - Vector2(0.0, coin_bounce), float(coin_meta.get("scale", 0.5)) * spawn.x, int(coin_meta.get("frames", 8)), Color(1.0, 1.0, 1.0, float(coin.get("fade_alpha", 1.0))))
		for magnet_player in players:
			if not SpellRules.is_active(magnet_player, "magnet") or magnet_player.pos.distance_to(pos) > GameConfig.SPELL_MAGNET_RADIUS: continue
			for trail_point in 3:
				var t := (trail_point + 1.0) / 4.0
				var spiral := Vector2.from_angle(elapsed * 9.0 + phase + trail_point * TAU / 3.0) * (10.0 * (1.0 - t))
				draw_circle(pos.lerp(magnet_player.pos, t) + spiral, 2.0 - t, GameConfig.GOLD)
	for chest_index in range(chests.size()):
		var chest: Vector2 = chests[chest_index]
		var chest_meta: Dictionary = item_metadata.get("cofre", {})
		var chest_size := Vector2(int(chest_meta.get("frame_w", 224)), int(chest_meta.get("frame_h", 256)))
		var chest_bounce := GameConfig.CHEST_BOB_PIXELS * sin(elapsed * GameConfig.CHEST_BOB_SPEED)
		_draw_strip_frame(CHEST_TEXTURE, chest_size, 0, chest - Vector2(0.0, chest_bounce), float(chest_meta.get("scale", 0.5)), int(chest_meta.get("frames", 6)), Color(1.0, 1.0, 1.0, chest_fade_alpha[chest_index]))
	for chest in opened_chests:
		var opened_meta: Dictionary = item_metadata.get("cofre", {})
		var opened_size := Vector2(int(opened_meta.get("frame_w", 224)), int(opened_meta.get("frame_h", 256)))
		var progress: float = clampf(float(chest.elapsed) / GameConfig.CHEST_OPEN_SECONDS, 0.0, 0.999)
		var opening_frame := 1 + mini(4, floori(progress * 5.0))
		_draw_strip_frame(CHEST_TEXTURE, opened_size, opening_frame, chest.pos, float(opened_meta.get("scale", 0.5)), int(opened_meta.get("frames", 6)))
	_draw_skill_zones()
	_draw_respawn_rings()
	var name_rects: Array[Rect2] = []
	var name_draws: Array[Dictionary] = []
	var heart_draws: Array[Dictionary] = []
	for i in range(players.size()):
		if bool(players[i].get("disconnected", false)): continue
		var player: Dictionary = players[i]
		if hide_actors: continue
		# Fase 19: muerto, en vez del muñeco se ve su lápida con la cuenta atrás para volver.
		if float(player.get("dead_left", 0.0)) > 0.0:
			_draw_dead_marker(i, player)
			continue
		# Fase 23: en su nube de humo, la rata no se ve (ni nombre ni corazones); solo un leve temblor del aire.
		var smoke_hidden := _smoke_hidden(i)
		if smoke_hidden and i != local_player:
			draw_arc(Vector2(player.pos) + Vector2(0, 10), 18.0 + sin(elapsed * 9.0) * 3.0, 0.0, TAU, 20, Color(1, 1, 1, 0.08), 2.0, true)
			continue
		var hearts_lift := GameConfig.HEART_ROW_HEIGHT if mode != "survival" else 0.0
		if mode != "survival": heart_draws.append({"pos": Vector2(player.pos) + Vector2(0.0, _head_top(player) - GameConfig.HEART_ROW_GAP), "hp": int(player.get("hp", GameConfig.PLAYER_HEARTS)), "player": i})
		# Fase 19: tras un golpe o al volver, el muñeco parpadea a medias (antes desaparecía del todo cada 90 ms y,
		# como con corazones hay muchos golpes, los muñecos se veían a ratos invisibles).
		var blink_alpha := 0.35 if player.invuln > 0.0 and floori(float(Time.get_ticks_msec()) / 90.0) % 2 == 0 else 1.0
		if smoke_hidden: blink_alpha *= 0.45
		var pos: Vector2 = player.pos
		if SpellRules.is_active(player, "magnet"):
			var angle := elapsed * GameConfig.SPELL_MAGNET_ORBIT_SPEED + float(i) * 1.7
			_draw_spell_sprite("iman", pos + Vector2.from_angle(angle) * GameConfig.SPELL_ORBIT_RADIUS, GameConfig.SPELL_EFFECT_SOFT_VISIBILITY_ALPHA, GameConfig.SPELL_EFFECT_SCALE * GameConfig.SPELL_EFFECT_SOFT_VISIBILITY_SCALE, angle)
		if SpellRules.is_active(player, "boots") and player.vel.length() > 10.0:
			var boot_angle: float = player.vel.angle() + PI
			_draw_spell_sprite("botas", pos + Vector2.from_angle(boot_angle) * 25.0, 0.75, GameConfig.SPELL_EFFECT_SCALE, boot_angle)
		if SpellRules.is_active(player, "ring"):
			_draw_spell_sprite("anillo", pos + Vector2(0, 3), GameConfig.SPELL_EFFECT_SOFT_VISIBILITY_ALPHA, GameConfig.SPELL_EFFECT_SCALE * GameConfig.SPELL_EFFECT_SOFT_VISIBILITY_SCALE, elapsed * 1.6)
		if mode == "survival":
			for stitch in GameConfig.SURVIVAL_LIVES:
				var texture: Texture2D = STITCHES_TEXTURE
				draw_texture_rect_region(texture,Rect2(pos + Vector2(-27 + stitch * GameConfig.SURVIVAL_HEAD_STITCH_SIZE,_head_top(player) - GameConfig.PLAYER_STITCH_GAP),Vector2.ONE * GameConfig.SURVIVAL_HEAD_STITCH_SIZE),Rect2(0 if stitch < int(player.lives) else 128,0,128,128))
		if int(player.combo) > 0 and i == local_player:   # fase 20: el anillo del combo, solo el tuyo
			var combo_left := clampf(1.0 - (elapsed - float(player.last_pickup)) / GameConfig.COMBO_WINDOW, 0, 1)
			var multiplier := Scoring.multiplier(int(player.combo))
			draw_arc(pos + Vector2(0, 12), 27, -PI / 2, -PI / 2 + TAU * combo_left, 32, GameConfig.EMBER if multiplier >= 3 else GameConfig.BONE_TEXT, 3, true)
			if multiplier >= 3:
				for spark in 6:
					var angle: float = spark * TAU / 6 + (0.0 if Settings.reduce_motion else elapsed * 2.0)
					draw_circle(pos + Vector2.from_angle(angle) * 32, 3, Color("b06bff", 0.6))
		var casting := float(player.get("cast_left", 0.0)) > 0.0
		var anim_name := "hurt" if player.stun > 0.0 else ("dash" if player.dash_left > 0.0 or casting else ("walk" if player.vel.length() > 10.0 else "idle"))
		# Fase 19: al lanzar una habilidad, animación de lanzar (prepara, golpea y vuelve) si la hoja la tiene.
		var anim_time := elapsed + i * 0.37
		var since_cast := elapsed - float(cast_started_at.get(i, -10.0))
		if player.stun <= 0.0 and player.dash_left <= 0.0 and since_cast < GameConfig.CAST_ANIM_SECONDS and CharacterAnim.animation(CharacterAnim.match_metadata(), "cast").has("dirs"):
			anim_name = "cast"
			anim_time = since_cast
		# Fase 18b: el bot que va muy por delante se para a bailar (animación de victoria, mirando a cámara).
		if float(player.get("bot_taunt_left", 0.0)) > 0.0 and player.stun <= 0.0: anim_name = "win"
		if float(player.get("slow_left", 0.0)) > 0.0 or float(player.get("rooted_left", 0.0)) > 0.0:
			# Ralentizado (calavera, rugido) o atrapado en la fosa: almas verdes girando a los pies.
			var tint := GameConfig.SOUL_COLOR if float(player.get("rooted_left", 0.0)) > 0.0 or float(player.get("slow_mult", 1.0)) <= SkillRules.SKULL_SLOW else GameConfig.EMBER
			draw_arc(pos + Vector2(0, 20), 24, 0.0, TAU, 28, Color(tint, 0.5), 2.0, true)
			for wisp in 3:
				var wisp_angle: float = elapsed * 5.0 + wisp * TAU / 3.0
				draw_circle(pos + Vector2(0, 20) + Vector2(cos(wisp_angle) * 24.0, sin(wisp_angle) * 8.0), 3.5, Color(tint, 0.85))
		if match_metadata.is_empty(): match_metadata = CharacterAnim.match_metadata()
		var frame_width := int(match_metadata.get("frame_w", 224))
		var frame_height := int(match_metadata.get("frame_h", 256))
		# Fase 18: vistos desde arriba, miran hacia donde van (abajo, lado o arriba; la izquierda en espejo).
		# Al dash, hacia donde salen; al lanzar una habilidad o parados, hacia donde apuntan.
		var facing: Vector2 = Vector2(player.dash_dir) if player.dash_left > 0.0 else (Vector2(player.look_dir) if casting or Vector2(player.vel).length() <= 10.0 else Vector2(player.vel))
		if i == local_player and state == "playing" and player.dash_left <= 0.0 and Vector2(player.vel).length() <= 10.0 and not casting: facing = aim_world - pos
		var direction := CharacterAnim.direction_for(facing, str(player_facing.get(i, "down")))
		player_facing[i] = direction
		var sprite_row := CharacterAnim.row(match_metadata, anim_name, direction)
		# Cada muñeco con su propio desfase, para que no se muevan los cuatro a la vez como robots.
		var frame := CharacterAnim.frame_at(match_metadata, anim_name, anim_time) if anim_name == "cast" else posmod(floori(anim_time * CharacterAnim.fps(match_metadata, anim_name)), CharacterAnim.frames(match_metadata, anim_name))
		if anim_name == "walk": frame = posmod(floori(float(walk_cycles.get(i, 0.0)) * CharacterAnim.frames(match_metadata, "walk")), CharacterAnim.frames(match_metadata, "walk"))
		var sheet: Texture2D = match_sheets.get("%s_%s" % [player.character, player.sprite_color])
		if String(player.item) == "sheep":
			var sheep_frame := "oveja_a" if player.vel.length() <= 10.0 or floori(elapsed * GameConfig.SPELL_EFFECT_FRAMES_PER_SECOND) % 2 == 0 else "oveja_b"
			_draw_spell_sprite(sheep_frame, pos, 1.0, GameConfig.SPELL_EFFECT_SCALE, 0.0)
		elif Puppet.available(str(player.character), str(player.sprite_color)):
			_draw_puppet_player(i, player, anim_name, facing, blink_alpha, casting, since_cast)
		elif sheet != null:
			var sprite_scale := GameConfig.PLAYER_SPRITE_SCALE
			if mode == "greed": sprite_scale *= TeamRules.scale_for(int(player.coins))
			var face_left: bool = direction == "side" and facing.x < 0.0
			# Al andar se inclina hacia donde va y da saltitos; parado, respira.
			var speed_ratio := clampf(Vector2(player.vel).length() / GameConfig.PLAYER_SPEED, 0.0, 1.0)
			# Fase 18: solo se inclina un poco al ir de lado (de frente o de espaldas iría torcido; "que miren rectos").
			var lean := 0.0 if Settings.reduce_motion or direction != "side" else clampf(float(player.vel.x) / GameConfig.PLAYER_SPEED, -1.0, 1.0) * GameConfig.PLAYER_LEAN_RADIANS
			var bob := 0.0 if Settings.reduce_motion else absf(sin(elapsed * GameConfig.PLAYER_BOB_SPEED + i * 1.3)) * GameConfig.PLAYER_BOB_PIXELS * speed_ratio
			var breathe := Vector2.ONE if Settings.reduce_motion or speed_ratio > 0.1 else Vector2(1.0 - 0.015 * sin(elapsed * 3.0 + i), 1.0 + 0.02 * sin(elapsed * 3.0 + i))
			var anchor := Vector2(CharacterAnim.feet_x(match_metadata), CharacterAnim.feet_y(match_metadata) - GameConfig.PLAYER_FEET_BELOW / sprite_scale)
			var motion_scale := _motion_scale(i, player, direction, face_left)
			var flip_x := _flip_amount(i, face_left)
			var hit_shake := Vector2.ZERO
			var since_hit := elapsed - float(heart_lost_at.get(i, -10.0))
			if since_hit < GameConfig.HIT_SHAKE_SECONDS and not Settings.reduce_motion:
				hit_shake.x = sin(since_hit * 70.0) * GameConfig.HIT_SHAKE_PIXELS * (1.0 - since_hit / GameConfig.HIT_SHAKE_SECONDS)
			# Fase 20: al esquivar (dash) deja tres siluetas detrás y se estira hacia donde va.
			if player.dash_left > 0.0 and not Settings.reduce_motion:
				var dash_dir: Vector2 = Vector2(player.dash_dir).normalized()
				for ghost_index in 3:
					var afterimage_pos: Vector2 = OFFSET + pos - dash_dir * (ghost_index + 1) * GameConfig.DASH_AFTERIMAGE_SPACING
					draw_set_transform(afterimage_pos, lean, Vector2(sprite_scale * flip_x, sprite_scale) * motion_scale)
					draw_texture_rect_region(sheet, Rect2(-anchor.x, -anchor.y, frame_width, frame_height), Rect2(frame * frame_width, sprite_row * frame_height, frame_width, frame_height), Color(Color(player.color).lightened(0.35), 0.32 - ghost_index * 0.09))
			if SpellRules.is_active(player, "boots") and player.vel.length() > 10.0:
				for ghost_index in GameConfig.SPELL_TRAIL_COUNT:
					var ghost_alpha := 0.22 - ghost_index * 0.05
					var ghost_pos: Vector2 = OFFSET + pos - player.vel.normalized() * (ghost_index + 1) * 13.0
					draw_set_transform(ghost_pos, 0.0, Vector2(-sprite_scale if face_left else sprite_scale, sprite_scale))
					draw_texture_rect_region(sheet, Rect2(-anchor.x, -anchor.y, frame_width, frame_height), Rect2(frame * frame_width, sprite_row * frame_height, frame_width, frame_height), Color(1.0,1.0,1.0,ghost_alpha))
			draw_set_transform(OFFSET + pos + Vector2(0, -bob) + hit_shake, lean, Vector2(sprite_scale * flip_x, sprite_scale) * Fx.squash_scale(i) * breathe * motion_scale)
			draw_texture_rect_region(sheet, Rect2(-anchor.x, -anchor.y, frame_width, frame_height), Rect2(frame * frame_width, sprite_row * frame_height, frame_width, frame_height), Color(1,1,1,0.35) if bool(player.get("ghost",false)) else Color(1,1,1,blink_alpha))
			draw_set_transform(OFFSET)
		if SpellRules.is_active(player, "cloak"):
			var shield_center := pos + Vector2(0, -10)
			draw_arc(shield_center, 36.0, 0.0, TAU, 48, Color(GameConfig.FROST_COLOR, 0.14), 7.0, true)
			for arc_index in 3:
				var start_angle := elapsed * 2.2 + arc_index * TAU / 3.0
				draw_arc(shield_center, 36.0, start_angle, start_angle + 1.3, 18, Color(GameConfig.FROST_COLOR, 0.7), 2.5, true)
		if float(player.get("frozen_left", 0.0)) > 0.0:
			_draw_spell_sprite("hielo", pos, 0.62, GameConfig.SPELL_EFFECT_SCALE, 0.0)
		var name_color: Color = player.color if i == local_player else Color.WHITE
		var name_font: Font = player_name_font if player_name_font != null else ThemeDB.fallback_font
		var show_rival_name := i != local_player and elapsed <= GameConfig.PLAYER_NAME_INTRO_SECONDS
		if show_rival_name:
			# El nombre no se sale de la pantalla ni se mete debajo del marcador.
			var name_text_width := name_font.get_string_size(String(player.name), HORIZONTAL_ALIGNMENT_LEFT, -1, GameConfig.PLAYER_NAME_FONT_SIZE).x
			var name_center_x := clampf(pos.x, GameConfig.PLAYER_NAME_SCREEN_MARGIN + name_text_width * 0.5 - OFFSET.x, 1280.0 - GameConfig.PLAYER_NAME_SCREEN_MARGIN - name_text_width * 0.5 - OFFSET.x)
			var name_y := pos.y + _head_top(player) - hearts_lift - GameConfig.PLAYER_NAME_HEAD_GAP - (GameConfig.PLAYER_CROWN_SIZE.y if i == _leader_index() and mode == "voodoo" else 0.0)
			if OFFSET.y + name_y < GameConfig.PLAYER_NAME_MIN_SCREEN_Y: name_y = pos.y + GameConfig.PLAYER_NAME_BELOW_Y
			var name_position := Vector2(name_center_x - GameConfig.PLAYER_NAME_WIDTH * 0.5, name_y)
			# Pulido: si dos nombres se pisan (muñecos juntos), el segundo sube una línea.
			var name_rect := Rect2(name_center_x - name_text_width * 0.5 - 4.0, name_y - GameConfig.PLAYER_NAME_FONT_SIZE, name_text_width + 8.0, GameConfig.PLAYER_NAME_FONT_SIZE + 4.0)
			for _attempt in 3:
				var clash := false
				for other in name_rects:
					if other.intersects(name_rect): clash = true
				if not clash: break
				name_rect.position.y -= GameConfig.PLAYER_NAME_FONT_SIZE + 3.0
				name_position.y -= GameConfig.PLAYER_NAME_FONT_SIZE + 3.0
			name_rects.append(name_rect)
			# Se dibujan al final, por encima de todos los muñecos (si no, el siguiente muñeco tapaba el nombre).
			name_draws.append({"font": name_font, "pos": name_position, "text": String(player.name), "color": name_color})
		if i == local_player:
			var arrow_center: Vector2 = pos + Vector2(0.0, _head_top(player) - hearts_lift - GameConfig.PLAYER_ARROW_NAME_GAP - (GameConfig.PLAYER_CROWN_SIZE.y if i == _leader_index() and mode == "voodoo" else 0.0))
			draw_colored_polygon(PackedVector2Array([arrow_center + Vector2(-GameConfig.PLAYER_ARROW_HALF_WIDTH, -GameConfig.PLAYER_ARROW_HEAD_HEIGHT), arrow_center + Vector2(GameConfig.PLAYER_ARROW_HALF_WIDTH, -GameConfig.PLAYER_ARROW_HEAD_HEIGHT), arrow_center + Vector2(0.0, GameConfig.PLAYER_ARROW_TIP_LENGTH)]), name_color)
			var aura_center: Vector2 = pos + Vector2(0.0, GameConfig.PLAYER_AURA_CENTER_Y)
			var aura_alpha := GameConfig.PLAYER_AURA_REDUCED_ALPHA if Settings.reduce_motion else (GameConfig.PLAYER_AURA_MIN_ALPHA + GameConfig.PLAYER_AURA_ALPHA_RANGE * (sin(elapsed * GameConfig.PLAYER_AURA_PULSE_SPEED) * 0.5 + 0.5))
			draw_arc(aura_center, GameConfig.PLAYER_AURA_RADIUS, 0.0, TAU, GameConfig.PLAYER_AURA_SEGMENTS, Color(name_color, aura_alpha), GameConfig.PLAYER_AURA_WIDTH, true)
		# Forma de cada jugador (para quien no distingue colores), en su color y más discreta.
		draw_string_outline(ThemeDB.fallback_font, pos + Vector2(-7, 33), player.shape, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.04, 0.02, 0.08, 0.8))
		draw_string(ThemeDB.fallback_font, pos + Vector2(-7, 33), player.shape, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(player.color, 0.9))
		if i == local_player and Scoring.multiplier(player.combo) >= 2:
			var badge_center: Vector2 = pos + GameConfig.COMBO_BADGE_OFFSET
			draw_circle(badge_center, GameConfig.COMBO_BADGE_RADIUS, Color("241838", 0.92))
			draw_arc(badge_center, GameConfig.COMBO_BADGE_RADIUS, 0.0, TAU, GameConfig.PLAYER_AURA_SEGMENTS, GameConfig.EMBER, GameConfig.COMBO_BADGE_OUTLINE_WIDTH, true)
			var badge_text_position := badge_center + Vector2(-GameConfig.COMBO_BADGE_RADIUS, GameConfig.COMBO_BADGE_TEXT_OFFSET_Y)
			var badge_text_width := GameConfig.COMBO_BADGE_RADIUS * GameConfig.COMBO_BADGE_DIAMETER_FACTOR
			draw_string(floating_coin_font if floating_coin_font != null else ThemeDB.fallback_font, badge_text_position, "x%d" % Scoring.multiplier(player.combo), HORIZONTAL_ALIGNMENT_CENTER, badge_text_width, GameConfig.COMBO_BADGE_TEXT_SIZE, GameConfig.BONE_TEXT)
		if i == _leader_index() and mode == "voodoo":
			var crown_bob := 0.0 if Settings.reduce_motion else sin(elapsed * 4.0) * GameConfig.PLAYER_CROWN_BOB
			var crown_rect := Rect2(pos + Vector2(-GameConfig.PLAYER_CROWN_SIZE.x * 0.5, _head_top(player) - hearts_lift - GameConfig.PLAYER_CROWN_SIZE.y + GameConfig.PLAYER_CROWN_SINK + crown_bob), GameConfig.PLAYER_CROWN_SIZE)
			draw_texture_rect(CROWN_TEXTURE, crown_rect, false)
	_draw_arena_occluders()
	for name_draw in name_draws:
		draw_string_outline(name_draw.font, name_draw.pos, name_draw.text, HORIZONTAL_ALIGNMENT_CENTER, GameConfig.PLAYER_NAME_WIDTH, GameConfig.PLAYER_NAME_FONT_SIZE, GameConfig.PLAYER_NAME_OUTLINE_SIZE, GameConfig.PLAYER_NAME_OUTLINE_COLOR)
		draw_string(name_draw.font, name_draw.pos, name_draw.text, HORIZONTAL_ALIGNMENT_CENTER, GameConfig.PLAYER_NAME_WIDTH, GameConfig.PLAYER_NAME_FONT_SIZE, name_draw.color)
	for heart_draw in heart_draws: _draw_heart_row(heart_draw.pos, int(heart_draw.hp), int(heart_draw.player))
	_draw_world_stars()
	_draw_stuffing()
	_draw_skill_shots()
	_draw_skill_fx()
	for projectile in pin_projectiles:
		_draw_spell_sprite("alfiler", projectile.pos, 1.0, GameConfig.SPELL_EFFECT_SCALE, projectile.direction.angle())
	for effect in spell_effects:
		var age := float(effect.age)
		var duration := float(effect.duration)
		var alpha := clampf(1.0 - age / duration, 0.0, 1.0)
		var origin: Vector2 = effect.pos
		var rune_progress := clampf(age / GameConfig.SPELL_RUNE_SECONDS, 0.0, 1.0)
		var rune_scale := lerpf(0.4, 1.1, rune_progress) if rune_progress < 0.5 else lerpf(1.1, 1.0, (rune_progress - 0.5) * 2.0)
		if effect.kind == "cast":
			# Fase 20: un anillo del color del hechizo que se abre y su icono pequeño subiendo por encima de la
			# cabeza (antes una runa y un icono grandes que tapaban al muñeco).
			if age <= GameConfig.SPELL_CAST_EFFECT_SECONDS:
				var cast_t := clampf(age / GameConfig.SPELL_CAST_EFFECT_SECONDS, 0.0, 1.0)
				var spell_color := _spell_color(String(effect.item))
				draw_arc(origin + Vector2(0, 6), lerpf(16.0, 58.0, ease(cast_t, 0.4)), 0.0, TAU, 48, Color(spell_color, 0.75 * (1.0 - cast_t)), lerpf(4.0, 1.2, cast_t), true)
				var spell_frame := ITEMS.find(String(effect.item))
				var icon_pop := 1.0 + 0.3 * sin(clampf(cast_t * 3.0, 0.0, 1.0) * PI)
				_draw_strip_frame(SPELL_TEXTURE, Vector2(128,128), spell_frame, origin + Vector2(0, -78.0 - 24.0 * cast_t), 0.3 * icon_pop, ITEMS.size(), Color(1, 1, 1, alpha))
		if effect.kind == "impact":
			_draw_spell_sprite("alfiler", origin, alpha, GameConfig.SPELL_EFFECT_SCALE * (0.5 + age), 0.0)
		elif effect.item == "frost":
			var wave_progress := clampf(age / GameConfig.SPELL_FROST_WAVE_SECONDS, 0.0, 1.0)
			var wave := ease(wave_progress, 0.4)
			draw_circle(origin, GameConfig.SPELL_FROST_RADIUS * wave, Color(GameConfig.FROST_COLOR, 0.07 * (1.0 - wave_progress)))
			draw_arc(origin, GameConfig.SPELL_FROST_RADIUS * wave, 0.0, TAU, 72, Color(GameConfig.FROST_COLOR, 0.85 * (1.0 - wave_progress)), 3.0, true)
			draw_arc(origin, GameConfig.SPELL_FROST_RADIUS * wave * 0.82, 0.0, TAU, 72, Color(1, 1, 1, 0.4 * (1.0 - wave_progress)), 1.5, true)
		elif effect.item == "sheep":
			var target_index := int(effect.target)
			if target_index >= 0 and target_index < players.size():
				var target_pos: Vector2 = players[target_index].pos
				var beam_progress := clampf(age / GameConfig.SPELL_SHEEP_TRAVEL_SECONDS, 0.0, 1.0)
				var control_point := (origin + target_pos) * 0.5 + Vector2(0, -GameConfig.SPELL_SHEEP_ARC_HEIGHT)
				var previous_point := origin
				for segment in range(1, GameConfig.SPELL_SHEEP_ARC_SEGMENTS + 1):
					var t := minf(float(segment) / GameConfig.SPELL_SHEEP_ARC_SEGMENTS, beam_progress)
					var inverse := 1.0 - t
					var arc_point := origin * inverse * inverse + control_point * 2.0 * inverse * t + target_pos * t * t
					draw_line(previous_point, arc_point, Color(GameConfig.ZONE_WARNING_COLOR, alpha), 5.0, true)
					previous_point = arc_point
					if t >= beam_progress: break
				var beam_position := origin.lerp(target_pos, beam_progress)
				_draw_spell_sprite("oveja_a", beam_position, alpha, GameConfig.SPELL_EFFECT_SCALE, beam_position.angle_to_point(target_pos))
	if pickup_streak_value > 0 and local_player >= 0 and local_player < players.size():
		var streak_age := GameConfig.PICKUP_STREAK_SECONDS - pickup_streak_time
		var streak_size := roundi(lerpf(GameConfig.PICKUP_STREAK_MIN_FONT, GameConfig.PICKUP_STREAK_MAX_FONT, clampf(float(pickup_streak_count - 1) / 8.0, 0.0, 1.0)))
		var streak_pop := 1.0 if Settings.reduce_motion else 1.0 + 0.12 * (1.0 - clampf(streak_age / GameConfig.FLOAT_POP_SECONDS, 0.0, 1.0))
		var streak_text := "+%d" % pickup_streak_value
		var streak_pos := pickup_streak_position + Vector2(-GameConfig.PICKUP_STREAK_TEXT_WIDTH * 0.5, -GameConfig.PICKUP_STREAK_HEIGHT)
		var streak_color := GameConfig.BONE_TEXT if pickup_streak_value == 1 else GameConfig.EMBER
		draw_string_outline(floating_coin_font if floating_coin_font != null else ThemeDB.fallback_font, streak_pos, streak_text, HORIZONTAL_ALIGNMENT_CENTER, GameConfig.PICKUP_STREAK_TEXT_WIDTH, roundi(streak_size * streak_pop), GameConfig.FLOAT_COIN_OUTLINE_SIZE, GameConfig.PLAYER_NAME_OUTLINE_COLOR)
		draw_string(floating_coin_font if floating_coin_font != null else ThemeDB.fallback_font, streak_pos, streak_text, HORIZONTAL_ALIGNMENT_CENTER, GameConfig.PICKUP_STREAK_TEXT_WIDTH, roundi(streak_size * streak_pop), streak_color)
	if safe_zone_warning_step > safe_zone_step:
		var warning_rect := ZoneRules.safe_rect(safe_zone_step + GameConfig.VOODOO_ZONE_STEP_SIZE)
		var warning_alpha := 0.78 if Settings.reduce_motion else (0.55 + 0.45 * sin(elapsed * GameConfig.ZONE_WARNING_FLASH_SPEED))
		draw_rect(warning_rect, Color(GameConfig.ZONE_WARNING_COLOR, warning_alpha), false, GameConfig.ZONE_WARNING_LINE_WIDTH)
	if roll_time > 0.0 and roll_player >= 0 and roll_player < players.size():
		var spell_meta: Dictionary = item_metadata.get("hechizos", {})
		var spell_size := Vector2(int(spell_meta.get("frame_w", 128)), int(spell_meta.get("frame_h", 128)))
		var roll_frame := posmod(floori(elapsed * 20.0), ITEMS.size())
		_draw_strip_frame(SPELL_TEXTURE, spell_size, roll_frame, players[roll_player].pos + Vector2(0.0, _head_top(players[roll_player]) - GameConfig.PLAYER_ROLL_ICON_GAP), 0.5, ITEMS.size())
	if mode == "voodoo" and remaining <= 15.0:
		draw_rect(Rect2(Vector2.ZERO, GameConfig.ARENA_SIZE), Color(1.0, 0.72, 0.12, 0.035 + 0.025 * sin(elapsed * 8.0)), false, 7.0)
	if state == "playing" and not hide_actors: _draw_aim()
	draw_set_transform(Vector2.ZERO)
	for effect in floating:
		var duration := float(effect.duration)
		var age := duration - float(effect.time)
		var pop := 1.0 if Settings.reduce_motion else (GameConfig.FLOAT_POP_SCALE if age <= 0.0 else (1.0 + (GameConfig.FLOAT_POP_SCALE - 1.0) * maxf(0.0, 1.0 - age / GameConfig.FLOAT_POP_SECONDS)))
		var alpha := clampf(float(effect.time) / GameConfig.FLOAT_FADE_SECONDS, 0.0, 1.0)
		var color := Color(effect.color, alpha)
		if bool(effect.is_coin):
			var points := int(String(effect.text).trim_prefix("+"))
			var coin_font_size := GameConfig.FLOAT_COIN_BONUS_FONT_SIZE if points >= 3 else GameConfig.FLOAT_COIN_FONT_SIZE
			var font := floating_coin_font if floating_coin_font != null else ThemeDB.fallback_font
			var text_position: Vector2 = effect.pos - Vector2(GameConfig.FLOAT_COIN_TEXT_WIDTH * 0.5, 0.0)
			draw_string_outline(font, text_position, effect.text, HORIZONTAL_ALIGNMENT_CENTER, GameConfig.FLOAT_COIN_TEXT_WIDTH, roundi(coin_font_size * pop), GameConfig.FLOAT_COIN_OUTLINE_SIZE, Color(GameConfig.PLAYER_NAME_OUTLINE_COLOR, alpha))
			draw_string(font, text_position, effect.text, HORIZONTAL_ALIGNMENT_CENTER, GameConfig.FLOAT_COIN_TEXT_WIDTH, roundi(coin_font_size * pop), color)
		else:
			var notice_font_size := GameConfig.FLOAT_NOTICE_LARGE_FONT_SIZE if String(effect.text) in [I18n.t("voodoo_combo"), I18n.t("frenzy")] else GameConfig.FLOAT_NOTICE_FONT_SIZE
			var font := floating_notice_font if floating_notice_font != null else ThemeDB.fallback_font
			var text_position: Vector2 = effect.pos - Vector2(GameConfig.FLOAT_NOTICE_TEXT_WIDTH * 0.5, 0.0)
			draw_string_outline(font, text_position, effect.text, HORIZONTAL_ALIGNMENT_CENTER, GameConfig.FLOAT_NOTICE_TEXT_WIDTH, roundi(notice_font_size * pop), GameConfig.FLOAT_NOTICE_OUTLINE_SIZE, Color(GameConfig.PLAYER_NAME_OUTLINE_COLOR, alpha))
			draw_string(font, text_position, effect.text, HORIZONTAL_ALIGNMENT_CENTER, GameConfig.FLOAT_NOTICE_TEXT_WIDTH, roundi(notice_font_size * pop), color)
	if state == "countdown" or countdown_go_left > 0.0:
		_draw_countdown()
	else:
		draw_set_transform(Vector2.ZERO)

# 3 · 2 · 1 · ¡YA! en grande: cada número entra con un golpe y se encoge; ¡YA! en brasa se desvanece.
func _draw_countdown() -> void:
	var font := ThemeBuilder.font("Cinzel-Bold.woff2")
	var go := state != "countdown"
	var text := I18n.t("ready") if go else str(maxi(1, ceili(countdown)))
	var phase := (1.0 - countdown_go_left / GameConfig.COUNTDOWN_GO_SECONDS) if go else (1.0 - (countdown - floorf(countdown)))
	if not go and is_equal_approx(countdown, floorf(countdown)): phase = 0.0
	var pop := 1.0 if Settings.reduce_motion else 1.0 + GameConfig.COUNTDOWN_POP * pow(1.0 - clampf(phase * 3.0, 0.0, 1.0), 2.0)
	var size := roundi(GameConfig.COUNTDOWN_FONT_SIZE * pop * (0.8 if go else 1.0))
	var alpha := clampf(1.0 - maxf(0.0, phase - 0.6) / 0.4, 0.0, 1.0) if go else 1.0
	var color := Color(GameConfig.EMBER if go else GameConfig.BONE_TEXT, alpha)
	var width := 900.0
	var baseline := Vector2(640.0 - width * 0.5, 360.0 + size * 0.35)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 14, Color(GameConfig.PLAYER_NAME_OUTLINE_COLOR, alpha))
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func _draw_strip_frame(texture: Texture2D, frame_size: Vector2, frame_index: int, center: Vector2, scale_factor: float, frame_count: int, modulate: Color = Color.WHITE) -> void:
	if texture == null or frame_count <= 0:
		return
	var frame := posmod(frame_index, frame_count)
	var draw_size := frame_size * scale_factor
	draw_texture_rect_region(texture, Rect2(center - draw_size * 0.5, draw_size), Rect2(frame * frame_size.x, 0.0, frame_size.x, frame_size.y), modulate)

func _draw_arena_hazards() -> void:
	for hazard_index in range(arena.get("hazards", []).size()):
		var hazard: Dictionary = arena.hazards[hazard_index]
		var runtime: Dictionary = hazard_runtime[hazard_index]
		var kind := String(hazard.get("type", ""))
		if kind == "pinchos":
			var spike_state := HazardRules.spike_state(elapsed, float(hazard.get("phase", 0.0)), GameConfig.SPIKE_DOWN_SECONDS, GameConfig.SPIKE_WARN_SECONDS, GameConfig.SPIKE_UP_SECONDS)
			var frame := 0 if spike_state == "down" else (1 if spike_state == "warn" else 2)
			for tile in hazard.get("tiles", []):
				var parts: Variant = tile if tile is Array else String(tile).split(" ", false)
				if parts.size() >= 4:
					_draw_hazard_sprite("pinchos", Vector2(float(parts[0]) + float(parts[2]) * 0.5, float(parts[1]) + float(parts[3]) * 0.5), frame)
		elif kind == "cinta":
			var belt_tiles: Array = hazard.get("tiles", [])
			var belt_direction := _json_point(hazard.get("dir", [1.0, 0.0]))
			for tile_index in range(belt_tiles.size()):
				var tile: Variant = belt_tiles[tile_index]
				var parts: Variant = tile if tile is Array else String(tile).split(" ", false)
				if parts.size() >= 4:
					var tile_center := Vector2(float(parts[0]) + float(parts[2]) * 0.5, float(parts[1]) + float(parts[3]) * 0.5)
					_draw_hazard_sprite("cinta", tile_center, floori(elapsed * 8.0), belt_direction.x < 0.0)
					if tile_index == 0 or tile_index == belt_tiles.size() - 1:
						_draw_hazard_sprite("cinta_rodillo", tile_center, floori(elapsed * 8.0))
		elif kind == "portal":
			var portal_sprite := String(hazard.get("sprite", "portal_cian"))
			_draw_hazard_sprite(portal_sprite, _json_point(hazard.get("a", [])), floori(elapsed * 8.0))
			_draw_hazard_sprite(portal_sprite, _json_point(hazard.get("b", [])), floori(elapsed * 8.0))
		elif kind == "vapor":
			var center := _json_point(hazard.get("center", []))
			var steam_state := HazardRules.steam_state(elapsed, GameConfig.STEAM_PERIOD, GameConfig.STEAM_WARN_SECONDS, GameConfig.STEAM_BLAST_SECONDS)
			_draw_hazard_sprite("vapor_rejilla", center)
			if steam_state == "warn":
				_draw_hazard_sprite("vapor_aviso", center, floori(elapsed * 8.0))
			elif steam_state == "blast":
				_draw_hazard_sprite("vapor_chorro", center, floori(elapsed * 10.0))
		elif kind == "barril":
			if runtime.get("barrel_state", "idle") == "idle":
				_draw_hazard_sprite("barril", _json_point(hazard.get("center", [])))
			elif runtime.barrel_state == "fusing":
				_draw_hazard_sprite("barril_mecha", _json_point(hazard.get("center", [])), floori((GameConfig.BARREL_FUSE_SECONDS - float(runtime.barrel_timer)) * 5.0))
			elif runtime.barrel_state == "exploding":
				_draw_hazard_sprite("barril_explosion", _json_point(hazard.get("center", [])), floori((GameConfig.BARREL_EXPLOSION_SECONDS - float(runtime.barrel_timer)) * 12.0))
		elif kind == "rayo":
			var center := _json_point(hazard.get("center", []))
			_draw_ray_beams(center, elapsed * TAU / GameConfig.RAY_PERIOD)
			_draw_hazard_sprite("rayo_orbe", center, floori(elapsed * 5.0))
		elif kind == "raices" and String(runtime.get("roots_state", "idle")) != "idle":
			var sprite_id := "raices_aviso" if runtime.roots_state == "warn" else "raices_activas"
			_draw_hazard_sprite(sprite_id, runtime.roots_position, floori(elapsed * 8.0))
		elif kind == "fantasma":
			var position := _ghost_position(hazard)
			_draw_hazard_sprite("fantasma", position, floori(elapsed * 8.0))

func _draw_hazard_sprite(sprite_id: String, center: Vector2, frame_index: int = 0, flip_h: bool = false) -> void:
	var info: Dictionary = arena.get("sprites", {}).get(sprite_id, {})
	if info.is_empty():
		return
	if not hazard_sheets.has(sprite_id):
		hazard_sheets[sprite_id] = load("res://assets/arenas/" + String(info.file))
	var texture: Texture2D = hazard_sheets[sprite_id]
	if texture == null:
		return
	var frame_width := int(info.get("frame_w", 1))
	var frame_height := int(info.get("frame_h", 1))
	var frame_count := int(info.get("frames", 1))
	var frame := posmod(frame_index, frame_count)
	var scale_factor := float(info.get("scale", 0.5))
	var frame_size := Vector2(frame_width, frame_height) * scale_factor
	var source := Rect2(frame * frame_width, 0, frame_width, frame_height)
	if flip_h:
		draw_set_transform(center + OFFSET, 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect_region(texture, Rect2(-frame_size.x * 0.5, -frame_size.y * 0.5, frame_size.x, frame_size.y), source)
		draw_set_transform(OFFSET)
	else:
		draw_texture_rect_region(texture, Rect2(center - frame_size * 0.5, frame_size), source)

func _draw_spell_sprite(frame_name: String, position: Vector2, alpha: float = 1.0, scale_factor: float = GameConfig.SPELL_EFFECT_SCALE, angle: float = 0.0) -> void:
	var frame_index := SPELL_EFFECT_ORDER.find(frame_name)
	if frame_index < 0: return
	var frame_size := float(GameConfig.SPELL_EFFECT_FRAME_SIZE)
	var draw_scale := Vector2.ONE * scale_factor
	draw_set_transform(OFFSET + position + Vector2(0.0, GameConfig.SPELL_EFFECT_BASE_Y), angle, draw_scale)
	draw_texture_rect_region(SPELL_EFFECT_TEXTURE, Rect2(Vector2(-frame_size * 0.5, -frame_size * 0.5), Vector2(frame_size, frame_size)), Rect2(frame_index * frame_size, 0.0, frame_size, frame_size), Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(OFFSET)

func _json_point(value: Variant) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO

func _tile_rect(tile: Variant) -> Rect2:
	var values: Variant = tile if tile is Array else String(tile).split(" ", false)
	if values.size() < 4:
		return Rect2()
	return Rect2(Vector2(float(values[0]), float(values[1])), Vector2(float(values[2]), float(values[3])))

## Fase 19: si te eliminan, la pantalla se oscurece un poco y sale cuándo vuelves.
func _update_death_overlay() -> void:
	if hud_root == null or not is_instance_valid(hud_root): return
	var overlay := hud_root.get_node_or_null("DeathOverlay") as Control
	var dead := local_player < players.size() and float(players[local_player].get("dead_left", 0.0)) > 0.0
	if not dead:
		if overlay != null: overlay.visible = false
		return
	if overlay == null:
		overlay = Control.new()
		overlay.name = "DeathOverlay"
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dim := ColorRect.new()
		dim.color = Color(0.03, 0.01, 0.06, 0.35)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(dim)
		var title := Label.new()
		title.name = "Title"
		title.position = Vector2(0, 270)
		title.size = Vector2(1280, 60)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_override("font", ThemeBuilder.title_font(40))
		title.add_theme_font_size_override("font_size", 40)
		title.add_theme_color_override("font_color", GameConfig.HEART_COLOR)
		title.add_theme_constant_override("outline_size", 8)
		title.add_theme_color_override("font_outline_color", Color("0b0710"))
		overlay.add_child(title)
		var count := Label.new()
		count.name = "Count"
		count.position = Vector2(0, 330)
		count.size = Vector2(1280, 50)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.add_theme_font_override("font", ThemeBuilder.font("Oswald-Bold.woff2"))
		count.add_theme_font_size_override("font_size", 30)
		count.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
		count.add_theme_constant_override("outline_size", 6)
		count.add_theme_color_override("font_outline_color", Color("0b0710"))
		overlay.add_child(count)
		hud_root.add_child(overlay)
	overlay.visible = true
	(overlay.get_node("Title") as Label).text = I18n.t("you_died")
	(overlay.get_node("Count") as Label).text = I18n.t("respawn_in") % ceili(float(players[local_player].dead_left))

## Aviso arriba de quién ha eliminado a quién (como mucho 3 a la vez; se van solos).
func _show_kill_feed(killer: int, victim: int, coins_lost: int) -> void:
	if hud_root == null or not is_instance_valid(hud_root) or victim >= players.size(): return
	if kill_feed_layer == null or not is_instance_valid(kill_feed_layer):
		kill_feed_layer = VBoxContainer.new()
		kill_feed_layer.position = Vector2(860, 66)
		kill_feed_layer.size = Vector2(400, 60)
		kill_feed_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kill_feed_layer.add_theme_constant_override("separation", 2)
		hud_root.add_child(kill_feed_layer)
	while kill_feed_layer.get_child_count() >= 2: kill_feed_layer.get_child(0).free()
	var line := RichTextLabel.new()
	line.bbcode_enabled = true
	line.fit_content = true
	line.scroll_active = false
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.custom_minimum_size = Vector2(400, 24)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_override("normal_font", ThemeBuilder.font("Oswald-Bold.woff2"))
	line.add_theme_font_size_override("normal_font_size", 15)
	line.add_theme_constant_override("outline_size", 5)
	line.add_theme_color_override("font_outline_color", Color("0b0710"))
	var victim_text := "[color=#%s]%s[/color]" % [Color(players[victim].color).to_html(false), String(players[victim].name)]
	var text := ""
	if killer >= 0 and killer < players.size():
		var killer_text := "[color=#%s]%s[/color]" % [Color(players[killer].color).to_html(false), String(players[killer].name)]
		text = I18n.t("kill_feed") % [killer_text, victim_text]
	else:
		text = I18n.t("kill_feed_self") % victim_text
	if coins_lost > 0: text += "  [color=#ffc94d]−%d[/color]" % coins_lost
	line.text = "[right]%s[/right]" % text
	kill_feed_layer.add_child(line)
	var tween := line.create_tween()
	tween.tween_interval(GameConfig.KILL_FEED_SECONDS)
	tween.tween_property(line, "modulate:a", 0.0, 0.4)
	tween.tween_callback(line.queue_free)

func _draw_respawn_rings() -> void:
	_draw_portals()
	for ring in respawn_rings:
		var t := float(ring.time) / 0.6
		draw_arc(Vector2(ring.pos) + Vector2(0, 20), lerpf(10.0, 60.0, t), 0.0, TAU, 40, Color(ring.color, 1.0 - t), 4.0 * (1.0 - t) + 1.0, true)
		draw_circle(Vector2(ring.pos) + Vector2(0, -10), lerpf(30.0, 4.0, t), Color(1, 1, 1, 0.35 * (1.0 - t)))


# ---------------------------------------------------------------------------------------------
# Fase 19: capa de luz (mezcla aditiva) para que las habilidades brillen de verdad: bolas de fuego con
# núcleo blanco y estela de llamas, almas con estela verde, chispas, ondas y destellos al golpear.
# ---------------------------------------------------------------------------------------------
var glow_layer: Node2D
var glow_texture: Texture2D
var glow_particles: Array[Dictionary] = []

func _setup_glow_layer() -> void:
	glow_layer = Node2D.new()
	glow_layer.name = "GlowLayer"
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_layer.material = additive
	glow_layer.z_index = 1
	glow_layer.position = OFFSET
	add_child(glow_layer)
	glow_layer.draw.connect(_draw_glow_layer)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.35, Color(1, 1, 1, 0.45))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	glow_texture = texture

func _glow(center: Vector2, radius: float, color: Color) -> void:
	glow_layer.draw_texture_rect(glow_texture, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)

func _spawn_glow(position: Vector2, velocity: Vector2, life: float, size: float, color: Color, drag: float = 2.0, grow: float = 0.0) -> void:
	if glow_particles.size() >= GameConfig.GLOW_PARTICLE_MAX: glow_particles.pop_front()
	glow_particles.append({"pos": position, "vel": velocity, "life": life, "max": life, "size": size, "color": color, "drag": drag, "grow": grow})

func _glow_burst(position: Vector2, color: Color, count: int, speed: float, size: float = 6.0, life: float = 0.45) -> void:
	if Settings.reduce_motion: count = count / 3
	for k in count:
		var dir := Vector2.from_angle(randf() * TAU)
		_spawn_glow(position, dir * randf_range(speed * 0.35, speed), randf_range(life * 0.6, life), randf_range(size * 0.6, size), color, 3.5)

func _update_glow_particles(delta: float) -> void:
	for index in range(glow_particles.size() - 1, -1, -1):
		var particle: Dictionary = glow_particles[index]
		particle.life = float(particle.life) - delta
		if float(particle.life) <= 0.0:
			glow_particles.remove_at(index)
			continue
		particle.pos = Vector2(particle.pos) + Vector2(particle.vel) * delta
		particle.vel = Vector2(particle.vel) * maxf(0.0, 1.0 - float(particle.drag) * delta)
		particle.size = float(particle.size) + float(particle.grow) * delta
	# Estelas: las bolas de fuego y las calaveras van soltando llamas por detrás.
	if state == "playing" and not Settings.reduce_motion:
		for shot in skill_shots:
			var direction: Vector2 = shot.get("dir", Vector2.RIGHT)
			var at: Vector2 = shot.pos
			match str(shot.kind):
				"ember":
					for k in 2: _spawn_glow(at - direction * randf_range(4.0, 14.0) + Vector2(randf_range(-4, 4), randf_range(-4, 4)), -direction * randf_range(30.0, 90.0) + Vector2(0, -20), randf_range(0.18, 0.35), randf_range(7.0, 12.0), Color(1.0, 0.45, 0.12, 0.85), 3.0, -14.0)
				"skull":
					_spawn_glow(at - direction * 10.0 + Vector2(randf_range(-5, 5), randf_range(-5, 5)), -direction * 40.0 + Vector2(0, -30), randf_range(0.3, 0.5), randf_range(6.0, 10.0), Color(GameConfig.SOUL_COLOR, 0.8), 2.0, -8.0)
				"wrench":
					if randf() < 0.5: _spawn_glow(at + Vector2(randf_range(-10, 10), randf_range(-10, 10)), Vector2.ZERO, 0.15, 5.0, Color(0.7, 0.85, 1.0, 0.7), 1.0, -10.0)
		# Fase 20: el alfiler vudú deja una estela fina (antes no se veía casi).
		for projectile in pin_projectiles:
			var pin_dir: Vector2 = projectile.direction
			_spawn_glow(Vector2(projectile.pos) - pin_dir * 10.0, -pin_dir * 40.0, 0.22, 6.0, Color(0.5, 0.95, 1.0, 0.8), 2.0, -10.0)
	if glow_layer != null: glow_layer.queue_redraw()

func _draw_glow_layer() -> void:
	if not state in ["playing", "countdown", "match_end"]: return
	for particle in glow_particles:
		var t := float(particle.life) / float(particle.max)
		var color: Color = particle.color
		color.a *= t
		_glow(particle.pos, maxf(1.0, float(particle.size)), color)
	var extrapolate := minf(shots_age, GameConfig.SHOT_EXTRAPOLATE_MAX)
	for shot in skill_shots:
		var direction: Vector2 = shot.get("dir", Vector2.RIGHT)
		var position: Vector2 = Vector2(shot.pos) + direction * float(shot.get("speed", 0.0)) * extrapolate
		match str(shot.kind):
			"ember":
				var flicker := 1.0 + sin(elapsed * 40.0) * 0.08
				_glow(position, 46.0 * flicker, Color(1.0, 0.35, 0.08, 0.55))
				_glow(position, 22.0 * flicker, Color(1.0, 0.75, 0.35, 0.9))
				_glow(position, 9.0, Color(1.0, 1.0, 0.9, 1.0))
			"skull":
				_glow(position, 40.0, Color(GameConfig.SOUL_COLOR, 0.5))
				_glow(position, 16.0, Color(0.85, 1.0, 0.9, 0.6))
			"wrench":
				_glow(position, 28.0, Color(0.6, 0.8, 1.0, 0.35))
	for zone in skill_zones:
		var at: Vector2 = zone.pos
		match str(zone.kind):
			"mine":
				var blink := 0.5 + 0.5 * sin(elapsed * 8.0)
				_glow(at, 14.0 + blink * 6.0, Color(1.0, 0.3, 0.2, 0.25 + 0.35 * blink))
			"pit":
				var warn := 1.0 - clampf(float(zone.get("timer", 0.0)) / maxf(0.01, SkillRules.PIT_WARN_SECONDS), 0.0, 1.0)
				_glow(at, SkillRules.PIT_RADIUS * (1.2 + 0.1 * sin(elapsed * 10.0)), Color(GameConfig.SOUL_COLOR, 0.18 + 0.25 * warn))
	for effect in skill_fx:
		var t := clampf(float(effect.age) / float(effect.dur), 0.0, 1.0)
		var fade := 1.0 - t
		match str(effect.kind):
			"burst":
				_glow(effect.pos, float(effect.radius) * lerpf(0.6, 1.6, t), Color(effect.color, 0.6 * fade))
				_glow(effect.pos, float(effect.radius) * 0.5, Color(1, 1, 1, 0.7 * fade * fade))
			"roar":
				_glow(effect.pos, SkillRules.range_of("roar") * lerpf(0.3, 1.0, t), Color(1.0, 0.45, 0.15, 0.2 * fade))
			"blink":
				_glow(effect.to, 46.0 * fade + 10.0, Color(1.0, 0.5, 0.15, 0.55 * fade))
				_glow(effect.from, 40.0 * fade, Color(1.0, 0.4, 0.1, 0.5 * fade))
			"cleave":
				var player_index := int(effect.player)
				var center: Vector2 = players[player_index].pos if player_index < players.size() else Vector2(effect.pos)
				var direction: Vector2 = effect.dir
				var reach := SkillRules.range_of("cleave")
				for step in 6:
					var a := direction.angle() - SkillRules.CLEAVE_HALF_ANGLE + SkillRules.CLEAVE_HALF_ANGLE * 2.0 * step / 5.0
					_glow(center + Vector2.from_angle(a) * reach * 0.85, 26.0, Color(1.0, 0.95, 0.85, 0.4 * fade))
	for flash in hit_flashes:
		var t := float(flash.time) / 0.25
		_glow(flash.pos, lerpf(20.0, 70.0, t), Color(flash.color, 0.9 * (1.0 - t)))
		_glow(flash.pos, 18.0 * (1.0 - t), Color(1, 1, 1, 1.0 - t))

# ---------------------------------------------------------------------------------------------
# Fase 19: corazones, lápida al morir y efecto al volver.
# ---------------------------------------------------------------------------------------------
var _heart_shape := PackedVector2Array()

func _heart_points() -> PackedVector2Array:
	if _heart_shape.is_empty():
		for step in 24:
			var t := TAU * step / 24.0
			var x := 16.0 * pow(sin(t), 3)
			var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
			_heart_shape.append(Vector2(x, y + 1.5) / 17.0)
	return _heart_shape

func _draw_heart(center: Vector2, size: float, filled: bool, pulse: float = 0.0) -> void:
	var points := PackedVector2Array()
	var scale_now := size * (1.0 + pulse)
	for point in _heart_points(): points.append(center + point * scale_now)
	var outline := PackedVector2Array()
	for point in _heart_points(): outline.append(center + point * (scale_now + 2.2))
	draw_colored_polygon(outline, Color("0b0710", 0.92))
	draw_colored_polygon(points, GameConfig.HEART_COLOR if filled else Color("3a2c48"))
	if filled: draw_circle(center + Vector2(-0.32, -0.38) * scale_now, scale_now * 0.16, Color(1, 1, 1, 0.55))

func _draw_heart_row(center: Vector2, hp: int, player_index: int) -> void:
	var count := GameConfig.PLAYER_HEARTS
	var spacing := GameConfig.HEART_SIZE * 2.3
	var lost_at := float(heart_lost_at.get(player_index, -10.0))
	for heart in count:
		var heart_center := center + Vector2((heart - (count - 1) * 0.5) * spacing, 0.0)
		# El corazón que se acaba de perder da un saltito antes de vaciarse.
		var pulse := 0.0
		if heart == hp and elapsed - lost_at < 0.35 and not Settings.reduce_motion: pulse = sin((elapsed - lost_at) / 0.35 * PI) * 0.6
		_draw_heart(heart_center, GameConfig.HEART_SIZE, heart < hp, pulse)

func _draw_dead_marker(index: int, player: Dictionary) -> void:
	var pos: Vector2 = player.pos
	var left := float(player.get("dead_left", 0.0))
	# Fase 19: primero cae (animación de muerte, si la hoja la tiene) y luego aparece la lápida.
	var since_death := GameConfig.RESPAWN_SECONDS - left
	if since_death < GameConfig.DEATH_ANIM_SECONDS and Puppet.available(str(player.character), str(player.sprite_color)):
		var facing := float(puppet_facing.get(index, 1.0))
		Puppet.draw(self, str(player.character), str(player.sprite_color), OFFSET + pos + Vector2(0.0, GameConfig.PLAYER_FEET_BELOW), GameConfig.PUPPET_SCALE, facing, Vector2.ONE, Puppet.pose("death", 0.0, 0.0, elapsed, since_death), Color.WHITE)
		draw_set_transform(OFFSET)
		return
	var meta := CharacterAnim.match_metadata()
	var sheet: Texture2D = match_sheets.get("%s_%s" % [player.character, player.sprite_color])
	if since_death < GameConfig.DEATH_ANIM_SECONDS and sheet != null and CharacterAnim.animation(meta, "death").has("row"):
		var frame_size := CharacterAnim.frame_size(meta)
		var frame := CharacterAnim.frame_at(meta, "death", since_death)
		var row := CharacterAnim.row(meta, "death", "down")
		var sprite_scale := GameConfig.PLAYER_SPRITE_SCALE
		var anchor := Vector2(CharacterAnim.feet_x(meta), CharacterAnim.feet_y(meta) - GameConfig.PLAYER_FEET_BELOW / sprite_scale)
		var fade := clampf(1.0 - (since_death - GameConfig.DEATH_ANIM_SECONDS * 0.7) / (GameConfig.DEATH_ANIM_SECONDS * 0.3), 0.0, 1.0)
		draw_set_transform(OFFSET + pos, 0.0, Vector2(sprite_scale, sprite_scale))
		draw_texture_rect_region(sheet, Rect2(-anchor.x, -anchor.y, frame_size.x, frame_size.y), Rect2(frame * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y), Color(1, 1, 1, fade))
		draw_set_transform(OFFSET)
		return
	var progress := 1.0 - left / GameConfig.RESPAWN_SECONDS
	var color: Color = player.color
	# Lápida pequeña con la forma del jugador, y un anillo que se llena hasta que vuelve.
	var stone := Rect2(pos + Vector2(-14, -30), Vector2(28, 32))
	draw_rect(Rect2(pos + Vector2(-16, 0), Vector2(32, 6)), Color("0b0710", 0.6))
	draw_rect(stone, Color("4a3f5c"))
	draw_circle(pos + Vector2(0, -30), 14.0, Color("4a3f5c"))
	draw_rect(Rect2(stone.position + Vector2(3, 3), Vector2(22, 26)), Color("5c4f70"))
	draw_circle(pos + Vector2(0, -29), 11.0, Color("5c4f70"))
	draw_string(ThemeDB.fallback_font, pos + Vector2(-6, -12), String(player.shape), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(color, 0.9))
	draw_arc(pos + Vector2(0, -14), 30.0, -PI / 2, -PI / 2 + TAU * progress, 40, Color(color, 0.85), 3.0, true)
	var font: Font = floating_coin_font if floating_coin_font != null else ThemeDB.fallback_font
	var number := str(ceili(left))
	draw_string_outline(font, pos + Vector2(-20, -52), number, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, 5, Color("0b0710"))
	draw_string(font, pos + Vector2(-20, -52), number, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, GameConfig.BONE_TEXT)
	# Un alma que sube de la lápida.
	if not Settings.reduce_motion:
		var soul_y := -40.0 - fposmod(elapsed * 30.0 + index * 11.0, 40.0)
		draw_circle(pos + Vector2(sin(elapsed * 3.0 + index) * 6.0, soul_y), 4.0, Color(color, 0.5 * (1.0 + soul_y / 80.0)))

func _ghost_position(hazard: Dictionary) -> Vector2:
	var raw_path: Array = hazard.get("path", [])
	var path: Array[Vector2] = []
	for point in raw_path:
		path.append(_json_point(point) if point is Array else _string_point(point))
	if path.is_empty():
		return Vector2.ZERO
	if path.size() == 1:
		return path[0]
	var total_length := 0.0
	for index in range(path.size()):
		total_length += path[index].distance_to(path[(index + 1) % path.size()])
	var distance := fposmod(elapsed * float(hazard.get("speed", GameConfig.GHOST_SPEED)), total_length)
	for index in range(path.size()):
		var next := path[(index + 1) % path.size()]
		var segment_length := path[index].distance_to(next)
		if distance <= segment_length:
			return path[index].lerp(next, distance / maxf(segment_length, 0.001))
		distance -= segment_length
	return path[0]

func _string_point(value: Variant) -> Vector2:
	var parts: PackedStringArray = String(value).split(" ", false)
	if parts.size() >= 2:
		return Vector2(float(parts[0]), float(parts[1]))
	return Vector2.ZERO

func _draw_ray_beams(center: Vector2, angle: float) -> void:
	var info: Dictionary = arena.get("sprites", {}).get("rayo_haz", {})
	if info.is_empty():
		return
	if not hazard_sheets.has("rayo_haz"):
		hazard_sheets["rayo_haz"] = load("res://assets/arenas/" + String(info.file))
	var texture: Texture2D = hazard_sheets["rayo_haz"]
	if texture == null:
		return
	var width := int(info.get("frame_w", 584))
	var height := int(info.get("frame_h", 60))
	for arm in range(2):
		draw_set_transform(center + OFFSET, angle + float(arm) * PI, Vector2.ONE * float(info.get("scale", 0.5)))
		draw_texture_rect_region(texture, Rect2(6.0, -float(height) * 0.5, width, height), Rect2(0.0, 0.0, width, height))
	draw_set_transform(OFFSET)

func _new_overlay() -> Control:
	Fx.curtain()
	hud = CanvasLayer.new()
	hud.layer = 10
	Settings.scale_canvas_layer(hud)
	add_child(hud)
	hud_root = Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.scale = Vector2.ONE
	hud_root.position = Vector2.ZERO
	hud_root.theme = ThemeBuilder.build()
	hud.add_child(hud_root)
	return hud_root

func _clear_hud() -> void:
	if menu_logo_tween != null and menu_logo_tween.is_running(): menu_logo_tween.kill()
	menu_logo_tween = null
	if is_instance_valid(hud): hud.queue_free()
	hud = null
	hud_root = null
	character_preview = null
	locker_frame_preview = null
	locker_trail_preview = null
	locker_name_label = null
	locker_role_label = null

func _label(root: Control, text: String, offset: Vector2, size: int, tint: Color, _bold: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(240, 0) + offset
	label.size = Vector2(800, 52)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	var label_font_path := "res://assets/fonts/Oswald-Bold.woff2" if _bold else "res://assets/fonts/Oswald-Medium.woff2"
	var label_font := ThemeBuilder.title_font(size) if _bold else ThemeBuilder.font("Oswald-Medium.woff2")
	if label_font != null: label.add_theme_font_override("font", label_font)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_shadow_color", Color("160e22"))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 3)
	root.add_child(label)
	return label

func _button(root: Control, text: String, offset: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.set_script(preload("res://ui/widgets/ember_button.gd"))
	button.text = text
	button.position = Vector2(470, 0) + offset
	button.size = Vector2(340, 54)
	button.add_theme_font_size_override("font_size", 26)
	var menu_font := ThemeBuilder.title_font(26, true)
	if menu_font != null: button.add_theme_font_override("font", menu_font)
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(func(): Sfx.play_tone(300.0, 0.07); action.call())
	button.focus_entered.connect(func(): Sfx.play_tone(470.0, 0.045))
	root.add_child(button)
	if not root.has_meta("focus_set"):
		button.grab_focus()
		root.set_meta("focus_set", true)
	return button

func _toggle_fps_label() -> void:
	if fps_layer != null and is_instance_valid(fps_layer):
		fps_layer.queue_free()
		fps_layer = null
		return
	fps_layer = CanvasLayer.new()
	fps_layer.layer = 120
	add_child(fps_layer)
	var label := Label.new()
	label.position = Vector2(1150, 64)
	label.size = Vector2(124, 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_override("font", ThemeBuilder.font("Oswald-Bold.woff2"))
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color("0b0710"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_layer.add_child(label)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func(): label.text = "%d FPS" % Engine.get_frames_per_second())
	fps_layer.add_child(timer)
	label.text = "%d FPS" % Engine.get_frames_per_second()

## Fase 18: flechas redondas y grandes (con la letra del menú, "‹" y "›" eran casi invisibles).
func _style_round_arrow(button: Button) -> void:
	button.size = Vector2(52, 52)
	button.position += Vector2(6, 1)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("2a1d40")
	normal.border_color = Color("5c496d")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(26)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("3a2c52")
	hover.border_color = GameConfig.EMBER
	for state_name in ["normal", "disabled"]: button.add_theme_stylebox_override(state_name, normal)
	for state_name in ["hover", "pressed", "focus"]: button.add_theme_stylebox_override(state_name, hover)
	button.add_theme_font_override("font", ThemeBuilder.font("Oswald-Bold.woff2"))
	button.add_theme_font_size_override("font_size", 32)

## Devuelve el foco al primer botón de la pantalla (por ejemplo, al cerrar un aviso), para poder seguir con teclado o mando.
func _focus_first_button() -> void:
	if hud_root == null or not is_instance_valid(hud_root): return
	for node in hud_root.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and button.focus_mode != Control.FOCUS_NONE and not button.disabled:
			button.grab_focus()
			return

func _leader_index() -> int:
	if players.is_empty(): return -1
	var best := 0
	for i in range(1, players.size()):
		if players[i].score > players[best].score: best = i
	return best

# Fase 20 ("mezcla"): muñeco por piezas (core/puppet.gd). Solo se ve de lado: mira a la derecha o a la izquierda
# según hacia dónde va o apunta; al ir arriba o abajo mantiene el lado que tenía.
func _draw_puppet_player(i: int, player: Dictionary, anim_name: String, facing: Vector2, blink_alpha: float, casting: bool, since_cast: float) -> void:
	var character_id := str(player.character)
	var color_id := str(player.sprite_color)
	var side := float(puppet_facing.get(i, 1.0 if i % 2 == 0 else -1.0))
	if absf(facing.x) > 0.2: side = signf(facing.x)
	puppet_facing[i] = side
	var flip := _flip_amount(i, side < 0.0)
	var pos: Vector2 = player.pos
	var vel: Vector2 = player.vel
	var speed_ratio := clampf(vel.length() / GameConfig.PLAYER_SPEED, 0.0, 1.0)
	var calm := Settings.reduce_motion
	var dt := clampf(elapsed - float(feel_time.get(i, elapsed)), 0.0, 0.1)
	feel_time[i] = elapsed
	var dash_now := float(player.get("dash_left", 0.0)) > 0.0
	var dash_dir: Vector2 = Vector2(player.get("dash_dir", Vector2.RIGHT)).normalized()
	var feet := OFFSET + pos + Vector2(0.0, GameConfig.PLAYER_FEET_BELOW)
	# Fase 22: aterrizaje del dash (polvo a los lados y aplastón con rebote).
	if dash_now and not bool(dash_was.get(i, false)) and elapsed - float(dash_start_at.get(i, -10.0)) > 0.1: dash_start_at[i] = elapsed
	if not dash_now and bool(dash_was.get(i, false)):
		dash_end_at[i] = elapsed
		if not calm:
			_emit_dust(pos + Vector2(0, 20), Vector2.LEFT, 3, 60.0)
			_emit_dust(pos + Vector2(0, 20), Vector2.RIGHT, 3, 60.0)
	dash_was[i] = dash_now
	var since_hit := _since(heart_lost_at, i)
	var since_dash := _since(dash_start_at, i)
	var since_land := _since(dash_end_at, i)
	if since_cast < 0.0: since_cast = 10.0
	# Qué pose: golpe > dash > lanzar > andar o quieto.
	var pose_name := anim_name
	var anim_time := 0.0
	if since_hit < GameConfig.FEEL_HIT_SECONDS:
		pose_name = "hurt"
		anim_time = since_hit
	elif dash_now:
		pose_name = "dash"
	elif since_cast < GameConfig.CAST_ANIM_SECONDS:
		pose_name = "cast"
		anim_time = since_cast
	elif anim_name in ["dash", "cast"] or (anim_name == "walk" and speed_ratio < 0.15):
		pose_name = "walk" if speed_ratio >= 0.15 else "idle"
	var pose := Puppet.pose(pose_name, float(walk_cycles.get(i, 0.0)), speed_ratio, puppet_clock + i * 0.37, anim_time)
	# Inclinación suavizada: hacia donde corre, mucho al esquivar, y hacia donde le empujan al recibir.
	var lean_target := 0.0
	if not calm:
		lean_target = clampf(vel.x / GameConfig.PLAYER_SPEED, -1.0, 1.0) * GameConfig.FEEL_LEAN
		if dash_now: lean_target = dash_dir.x * GameConfig.FEEL_DASH_LEAN
	var lean := lerpf(float(feel_lean.get(i, 0.0)), lean_target, 1.0 - exp(-dt * GameConfig.FEEL_LEAN_SPEED))
	feel_lean[i] = lean
	var tilt := lean
	var cast_offset := Vector2.ZERO
	if not calm:
		if since_hit < GameConfig.FEEL_HIT_SECONDS:
			var u := since_hit / GameConfig.FEEL_HIT_SECONDS
			var push: Vector2 = hit_dir.get(i, Vector2.RIGHT)
			tilt += signf(push.x if absf(push.x) > 0.2 else 1.0) * GameConfig.FEEL_HIT_TILT * pow(1.0 - u, 2.0) * cos(u * PI * 1.4)
		if since_cast < GameConfig.CAST_ANIM_SECONDS * 1.2:
			# Retroceso al soltar la habilidad (en el golpe del brazo) y se inclina hacia donde lanza.
			var aim: Vector2 = cast_dir.get(i, Vector2(player.get("look_dir", Vector2.RIGHT)))
			var u := since_cast / (GameConfig.CAST_ANIM_SECONDS * 1.2)
			var windup := sin(clampf(u / 0.3, 0.0, 1.0) * PI * 0.5) * (1.0 - clampf((u - 0.3) / 0.15, 0.0, 1.0))
			var release := sin(clampf((u - 0.3) / 0.7, 0.0, 1.0) * PI) * (1.0 - u * 0.4)
			cast_offset = -aim * GameConfig.FEEL_CAST_RECOIL * release + aim * 2.0 * windup
			tilt += signf(aim.x) * (GameConfig.FEEL_CAST_LEAN * release - GameConfig.FEEL_CAST_LEAN * 0.6 * windup)
	# Escala: la de siempre (arrancar, frenar, girar) + estirón en la dirección del dash/carrera + aplastón al aterrizar.
	var extra := Fx.squash_scale(i) * _motion_scale(i, player, "side", side < 0.0)
	var since_spawn := _since(spawn_pop_at, i)
	if not calm and since_spawn < GameConfig.SPAWN_POP_SECONDS:
		var su := since_spawn / GameConfig.SPAWN_POP_SECONDS
		var pop := 1.0 - exp(-5.0 * su) * cos(su * PI * 2.2) * 0.8
		extra *= Vector2(pop, pop * (1.0 + 0.18 * (1.0 - su)))
	if mode == "greed": extra *= TeamRules.scale_for(int(player.coins))
	if not calm and since_land < GameConfig.FEEL_LAND_SECONDS:
		var u := since_land / GameConfig.FEEL_LAND_SECONDS
		var bounce := exp(-5.0 * u) * cos(u * PI * 2.5)
		extra *= Vector2.ONE.lerp(GameConfig.FEEL_LAND_SQUASH, bounce)
	var stretch := 0.0
	var stretch_dir := Vector2.RIGHT
	if not calm:
		if dash_now:
			stretch = lerpf(GameConfig.FEEL_DASH_STRETCH, GameConfig.FEEL_DASH_STRETCH * 0.35, clampf(since_dash / GameConfig.DASH_DURATION, 0.0, 1.0))
			stretch_dir = dash_dir
		elif speed_ratio > 0.1:
			stretch = speed_ratio * GameConfig.FEEL_RUN_STRETCH
			stretch_dir = vel.normalized()
	var center := feet + Vector2(0.0, -GameConfig.FEEL_STRETCH_CENTER)
	var base := Transform2D.IDENTITY
	if stretch > 0.001:
		var angle := stretch_dir.angle()
		base = Transform2D(0.0, center) * Transform2D(angle, Vector2.ZERO) * Transform2D(0.0, Vector2(1.0 + stretch, 1.0 - stretch * 0.55), 0.0, Vector2.ZERO) * Transform2D(-angle, Vector2.ZERO) * Transform2D(0.0, -center)
	feet += cast_offset
	if since_hit < GameConfig.HIT_SHAKE_SECONDS and not calm:
		feet.x += sin(since_hit * 70.0) * GameConfig.HIT_SHAKE_PIXELS * (1.0 - since_hit / GameConfig.HIT_SHAKE_SECONDS)
	# Estela del dash: siluetas de su color en las posiciones de hace unas centésimas (sigue la curva real).
	var trail: Array = puppet_trails.get(i, [])
	if dash_now and not calm:
		if trail.is_empty() or Vector2(trail[0].feet).distance_to(feet) > 2.0: trail.push_front({"feet": feet, "at": elapsed})
	while not trail.is_empty() and elapsed - float(trail[trail.size() - 1].at) > GameConfig.FEEL_TRAIL_SECONDS: trail.pop_back()
	puppet_trails[i] = trail
	var trail_color := Color(player.color).lightened(0.35)
	if trail.size() > 1:
		if dash_now:
			# Líneas de velocidad detrás.
			var side_dir := dash_dir.orthogonal()
			for line in 3:
				var off := side_dir * (line - 1) * 12.0 + Vector2(0, -22.0)
				var tail := feet + off - dash_dir * (28.0 + line * 8.0)
				draw_line(tail, tail - dash_dir * (34.0 + 10.0 * (line % 2)), Color(1, 1, 1, 0.45), 2.5, true)
		for index in range(trail.size() - 1, 0, -1):
			var age := (elapsed - float(trail[index].at)) / GameConfig.FEEL_TRAIL_SECONDS
			Puppet.draw(self, character_id, color_id, trail[index].feet, GameConfig.PUPPET_SCALE, flip, extra, pose, Color(trail_color, GameConfig.FEEL_TRAIL_ALPHA * (1.0 - age)), tilt, base)
	elif SpellRules.is_active(player, "boots") and vel.length() > 60.0 and not calm:
		var run_dir: Vector2 = vel.normalized()
		for ghost_index in 2:
			Puppet.draw(self, character_id, color_id, feet - run_dir * (ghost_index + 1) * 15.0, GameConfig.PUPPET_SCALE, flip, extra, pose, Color(0.75, 1.0, 0.85, 0.2 - ghost_index * 0.08), tilt, base)
	var tint := Color(1, 1, 1, 0.35) if bool(player.get("ghost", false)) else Color(1, 1, 1, blink_alpha)
	Puppet.draw(self, character_id, color_id, feet, GameConfig.PUPPET_SCALE, flip, extra, pose, tint, tilt, base)
	# Destello blanco al recibir (se pinta el muñeco otra vez muy aclarado encima).
	if since_hit < GameConfig.FEEL_HIT_FLASH_SECONDS and not Settings.reduce_flashes:
		var flash := 1.0 - since_hit / GameConfig.FEEL_HIT_FLASH_SECONDS
		Puppet.draw(self, character_id, color_id, feet, GameConfig.PUPPET_SCALE, flip, extra, pose, Color(GameConfig.FEEL_FLASH_BOOST, GameConfig.FEEL_FLASH_BOOST, GameConfig.FEEL_FLASH_BOOST, 0.85 * flash), tilt, base)
	draw_set_transform(OFFSET)

# Fase 20: estirón al arrancar, aplastón al frenar, estirón hacia donde se esquiva y un pellizco al cambiar de
# dirección (de frente, de lado, de espaldas), para que el cambio de dibujo no sea un salto seco.
func _motion_scale(index: int, player: Dictionary, direction: String, face_left: bool) -> Vector2:
	if Settings.reduce_motion: return Vector2.ONE
	var result := Vector2.ONE
	if float(player.get("dash_left", 0.0)) > 0.0:
		var dash_dir: Vector2 = Vector2(player.get("dash_dir", Vector2.RIGHT)).normalized()
		var along := absf(dash_dir.x) if direction == "side" else absf(dash_dir.y)
		result *= Vector2(1.0 + GameConfig.DASH_STRETCH * along, 1.0 - GameConfig.DASH_STRETCH * 0.6 * along) if direction == "side" else Vector2(1.0 - GameConfig.DASH_STRETCH * 0.6 * along, 1.0 + GameConfig.DASH_STRETCH * along)
	var kick: Dictionary = move_kicks.get(index, {})
	if not kick.is_empty():
		var t := (elapsed - float(kick.at)) / GameConfig.MOVE_KICK_SECONDS
		if t >= 0.0 and t < 1.0:
			var amount := sin(t * PI) * (1.0 - t * 0.5)
			result *= Vector2.ONE.lerp(GameConfig.MOVE_START_SQUASH if bool(kick.start) else GameConfig.MOVE_STOP_SQUASH, amount)
	if str(facing_rows.get(index, "")) != direction:
		facing_rows[index] = direction
		facing_row_at[index] = elapsed
	var row_t := (elapsed - float(facing_row_at.get(index, -10.0))) / GameConfig.TURN_PINCH_SECONDS
	if row_t >= 0.0 and row_t < 1.0: result *= Vector2(lerpf(GameConfig.TURN_PINCH, 1.0, row_t), 1.0)
	return result

# Al darse la vuelta de lado, el muñeco gira como una carta (la escala horizontal pasa por cero) en vez de saltar.
func _flip_amount(index: int, face_left: bool) -> float:
	var target := -1.0 if face_left else 1.0
	var previous := float(facing_signs.get(index, target))
	if previous != target:
		facing_signs[index] = target
		facing_flip_at[index] = elapsed
	var t := (elapsed - float(facing_flip_at.get(index, -10.0))) / GameConfig.TURN_FLIP_SECONDS
	if Settings.reduce_motion or t >= 1.0 or t < 0.0: return target
	var amount := lerpf(-target, target, smoothstep(0.0, 1.0, t))
	return signf(amount if absf(amount) > 0.001 else target) * maxf(absf(amount), 0.12)

func _score_order() -> Array[int]:
	var indices: Array[int] = []
	for i in range(players.size()): indices.append(i)
	indices.sort_custom(func(a: int, b: int) -> bool: return players[a].score > players[b].score)
	return indices

func _on_floating_text(text: String, world_pos: Vector2, tint: Color) -> void:
	Fx.render_pop(text, world_pos, Color("7fe7ff") if text == I18n.t("trap_zap") else tint)

func _update_spell_effects(delta: float) -> void:
	spell_screen_flash_time = maxf(0.0, spell_screen_flash_time - delta)
	for index in range(spell_effects.size() - 1, -1, -1):
		spell_effects[index].age = float(spell_effects[index].age) + delta
		if float(spell_effects[index].age) >= float(spell_effects[index].duration): spell_effects.remove_at(index)

func _spawn_spell_effect(event: Dictionary) -> void:
	var item := str(event.get("item", ""))
	if item not in ITEMS: return
	var player_index := int(event.get("player", -1))
	if player_index < 0 or player_index >= players.size(): return
	var position: Vector2 = players[player_index].pos
	var effect_duration := GameConfig.SPELL_SHEEP_TRAVEL_SECONDS if item == "sheep" else GameConfig.SPELL_EFFECT_BURST_SECONDS
	# Algunos hechizos no tienen objetivo y el evento trae null (int(null) rompía el script).
	var target_value: Variant = event.get("target", -1)
	var target_index := int(target_value) if target_value is int or target_value is float else -1
	spell_effects.append({"kind":"cast","item":item,"player":player_index,"pos":position,"target":target_index,"targets":event.get("targets", []),"age":0.0,"duration":effect_duration})
	_glow_burst(position + Vector2(0, -20), _spell_color(item), 10, 200.0, 7.0, 0.4)
	if item == "frost": _glow_burst(position, Color(0.75, 0.92, 1.0, 0.9), 22, GameConfig.SPELL_FROST_RADIUS * 2.4, 5.0, 0.5)
	if item == "gold_rain": _glow_burst(position + Vector2(0, -40), Color(1.0, 0.82, 0.3, 0.9), 18, 260.0, 6.0, 0.6)
	var tone := GameConfig.SPELL_SOUND_MAGNET
	match item:
		"boots": tone = GameConfig.SPELL_SOUND_BOOTS
		"cloak": tone = GameConfig.SPELL_SOUND_CLOAK
		"pin": tone = GameConfig.SPELL_SOUND_PIN
		"frost": tone = GameConfig.SPELL_SOUND_FROST
		"sheep": tone = GameConfig.SPELL_SOUND_SHEEP
		"ring": tone = GameConfig.SPELL_SOUND_RING
	Sfx.play_tone(tone, 0.14)
	if item == "sheep":
		var sheep_target := target_index
		if sheep_target >= 0 and sheep_target < players.size(): Fx.sparks(_ws(players[sheep_target].pos + OFFSET), GameConfig.BONE_TEXT, GameConfig.SPELL_SMOKE_PARTICLES)
	if player_index == local_player: _spell_screen_flash(_spell_color(item))

func _spell_color(item: String) -> Color:
	match item:
		"frost": return GameConfig.FROST_COLOR
		"sheep": return GameConfig.ZONE_WARNING_COLOR
		"pin": return GameConfig.CYAN_TEXT
		"cloak": return GameConfig.FROST_COLOR
		"magnet", "ring": return GameConfig.GOLD
		_: return GameConfig.EMBER

func _spell_screen_flash(color: Color) -> void:
	if Settings.reduce_flashes or Settings.reduce_motion or not is_instance_valid(hud_root): return
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 100
	hud_root.add_child(overlay)
	for edge in 4:
		var border := ColorRect.new()
		border.color = Color(color, GameConfig.SPELL_SCREEN_FLASH_ALPHA)
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		match edge:
			0: border.position = Vector2.ZERO; border.size = Vector2(1280, GameConfig.SPELL_SCREEN_FLASH_WIDTH)
			1: border.position = Vector2(0, 720 - GameConfig.SPELL_SCREEN_FLASH_WIDTH); border.size = Vector2(1280, GameConfig.SPELL_SCREEN_FLASH_WIDTH)
			2: border.position = Vector2.ZERO; border.size = Vector2(GameConfig.SPELL_SCREEN_FLASH_WIDTH, 720)
			3: border.position = Vector2(1280 - GameConfig.SPELL_SCREEN_FLASH_WIDTH, 0); border.size = Vector2(GameConfig.SPELL_SCREEN_FLASH_WIDTH, 720)
		overlay.add_child(border)
	overlay.modulate.a = 0.0
	var tween := overlay.create_tween()
	tween.tween_property(overlay, "modulate:a", 1.0, GameConfig.SPELL_SCREEN_FLASH_SECONDS * 0.35)
	tween.tween_property(overlay, "modulate:a", 0.0, GameConfig.SPELL_SCREEN_FLASH_SECONDS * 0.65)
	tween.tween_callback(overlay.queue_free)

func _finish_pickup_streak() -> void:
	if pickup_streak_value <= 0: return
	var total := pickup_streak_value
	pickup_streak_value = 0
	pickup_streak_count = 0
	pickup_streak_time = 0.0
	var from := _ws(pickup_streak_position + OFFSET - Vector2(0.0, GameConfig.PICKUP_STREAK_HEIGHT))
	if is_instance_valid(hud_root) and local_player >= 0 and local_player < score_number_labels.size() and is_instance_valid(score_number_labels[local_player]):
		hud_floating_labels = hud_floating_labels.filter(func(active: Label) -> bool: return is_instance_valid(active))
		while hud_floating_labels.size() >= GameConfig.MAX_FLOATING_LABELS:
			var oldest: Label = hud_floating_labels.pop_front()
			if is_instance_valid(oldest): oldest.queue_free()
		var label := Label.new()
		label.text = "+%d" % total
		label.add_theme_font_override("font", ThemeBuilder.font("Oswald-Bold.woff2"))
		label.add_theme_font_size_override("font_size", GameConfig.PICKUP_STREAK_MIN_FONT)
		label.add_theme_color_override("font_color", GameConfig.EMBER)
		label.add_theme_constant_override("outline_size", GameConfig.FLOAT_COIN_OUTLINE_SIZE)
		label.add_theme_color_override("font_outline_color", GameConfig.BACKGROUND)
		label.size = Vector2(GameConfig.PICKUP_STREAK_TEXT_WIDTH, GameConfig.PICKUP_STREAK_MIN_FONT * 1.5)
		label.position = from - label.size * 0.5
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud_root.add_child(label)
		hud_floating_labels.append(label)
		var target_label := score_number_labels[local_player]
		var destination: Vector2 = target_label.global_position + target_label.size * 0.5 - hud_root.global_position - label.size * 0.5
		var tween := label.create_tween()
		tween.tween_property(label, "position", destination, GameConfig.JUICE_FLIGHT_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_callback(func():
			hud_floating_labels.erase(label)
			if is_instance_valid(label): label.queue_free()
		)
	else:
		Fx.pop("+%d" % total, from, GameConfig.EMBER)
	if local_player >= 0 and local_player < players.size() and local_player < score_number_labels.size():
		var value := int(players[local_player].score)
		if score_values[local_player] != value:
			var old_value := maxi(0, score_values[local_player])
			score_values[local_player] = value
			_animate_score(score_number_labels[local_player], old_value, value)

func _audit_match_node_growth(delta: float) -> void:
	if match_node_warning_logged or match_node_baseline <= 0 or not is_inside_tree(): return
	match_node_audit_time += delta
	if match_node_audit_time < 1.0: return
	match_node_audit_time = 0.0
	if get_tree().get_node_count() - match_node_baseline > GameConfig.MATCH_NODE_GROWTH_WARNING_THRESHOLD:
		match_node_warning_logged = true
		push_warning("La partida ha creado más de %d nodos desde el inicio; revisa la limpieza de nodos temporales." % GameConfig.MATCH_NODE_GROWTH_WARNING_THRESHOLD)

func _animate_score(label: Label, old_value: int, value: int) -> void:
	if label.has_meta("score_tween"):
		(label.get_meta("score_tween") as Tween).kill()
	var origin: Vector2 = label.get_meta("score_origin", label.position)
	label.set_meta("score_origin", origin)
	label.position = origin
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE
	var tint := GameConfig.LOSS_TEXT if value < old_value else GameConfig.EMBER
	label.add_theme_color_override("font_color", tint)
	var tween := label.create_tween().set_parallel(true)
	label.set_meta("score_tween", tween)
	tween.tween_method(func(display_value: float): label.text = str(roundi(display_value)), float(old_value), float(value), 0.3).set_delay(GameConfig.JUICE_FLIGHT_SECONDS if value > old_value and not Settings.reduce_motion else 0.0)
	tween.tween_method(func(color: Color): label.add_theme_color_override("font_color", color), tint, GameConfig.BONE_TEXT, 0.35)
	if not Settings.reduce_motion:
		label.scale = Vector2.ONE * 1.24
		tween.tween_property(label, "scale", Vector2.ONE, 0.17)
		if value < old_value:
			tween.tween_method(func(t: float): label.position.x = origin.x + sin(t * TAU * 4.0) * 3.0 * (1.0 - t), 0.0, 1.0, 0.2)

func _camera_active() -> bool:
	return not Settings.camera_fixed and state in ["countdown", "playing", "match_end"] and not players.is_empty() and local_player >= 0 and local_player < players.size()

func _update_camera(delta: float) -> void:
	if camera == null:
		camera = Camera2D.new()
		camera.position_smoothing_enabled = true
		camera.position_smoothing_speed = GameConfig.CAMERA_SMOOTHING
		camera.limit_left = int(GameConfig.CAMERA_LIMITS.position.x)
		camera.limit_top = int(GameConfig.CAMERA_LIMITS.position.y)
		camera.limit_right = int(GameConfig.CAMERA_LIMITS.end.x)
		camera.limit_bottom = int(GameConfig.CAMERA_LIMITS.end.y)
		camera.limit_smoothed = true
		add_child(camera)
	# Fase 24: cámara fija por defecto. Se ve toda la arena (sin zoom) y solo conserva el tirón corto de cámara.
	var in_match := state in ["countdown", "playing", "match_end"] and not players.is_empty()
	if Settings.camera_fixed and in_match:
		if not camera.enabled:
			camera.enabled = true
			camera.make_current()
			_set_camera_limits(false)
			camera.zoom = Vector2.ONE
			camera.position = Vector2(640, 360)
			camera.reset_smoothing()
		camera.position = Vector2(640, 360)
		camera.zoom = camera.zoom.lerp(Vector2.ONE, clampf(delta * 10.0, 0.0, 1.0))
		_update_camera_kick(delta)
		return
	var active := _camera_active() and not Settings.camera_fixed
	if not active:
		if camera.enabled:
			camera.enabled = false
			camera.zoom = Vector2.ONE
			camera.offset = Vector2.ZERO
		return
	var target: Vector2 = OFFSET + Vector2(players[local_player].pos)
	# Un poco por delante, hacia donde apuntas (como en los MOBA), para ver a quién disparas.
	var lead := (aim_world - Vector2(players[local_player].pos)) * GameConfig.CAMERA_AIM_LEAD
	target += lead.limit_length(GameConfig.CAMERA_AIM_LEAD_MAX)
	if not camera.enabled:
		camera.enabled = true
		camera.make_current()
		_set_camera_limits(true)
		camera.zoom = Vector2.ONE * GameConfig.CAMERA_ZOOM
		camera.position = target
		camera.reset_smoothing()
	camera.position = target
	var zoom_goal := GameConfig.CAMERA_ZOOM * (1.08 if _time_scale() < 0.99 else 1.0)   # fase 23: se acerca un poco en la cámara lenta
	camera.zoom = camera.zoom.lerp(Vector2.ONE * zoom_goal, clampf(delta * 6.0, 0.0, 1.0))
	_update_camera_kick(delta)
	if is_instance_valid(arrow_layer): arrow_layer.queue_redraw()

## Fase 22: tirón corto de cámara (dash, golpe, lanzar) que vuelve solo.
func _update_camera_kick(delta: float) -> void:
	if Settings.reduce_motion: camera_kick = Vector2.ZERO
	camera_kick = camera_kick.limit_length(GameConfig.CAMERA_KICK_MAX).lerp(Vector2.ZERO, 1.0 - exp(-delta * GameConfig.CAMERA_KICK_RETURN))
	var shake := Vector2.ZERO
	if cam_shake_t < 1.0:
		cam_shake_t = minf(1.0, cam_shake_t + delta / GameConfig.JUICE_SHAKE_SECONDS)
		shake = Vector2(sin(cam_shake_t * 80.0), cos(cam_shake_t * 93.0)) * cam_shake_amount * (1.0 - cam_shake_t)
	camera.offset = camera_kick + shake

## Con la cámara que sigue, no sale de la arena; con la fija no hay límites (si no, el tirón no se movería).
func _set_camera_limits(follow: bool) -> void:
	var limits := GameConfig.CAMERA_LIMITS if follow else Rect2(-100000, -100000, 200000, 200000)
	camera.limit_smoothed = follow
	camera.limit_left = int(limits.position.x)
	camera.limit_top = int(limits.position.y)
	camera.limit_right = int(limits.end.x)
	camera.limit_bottom = int(limits.end.y)

## Fase 21: de coordenadas del mundo dibujado (OFFSET + pos) a pantalla, para lo que se pinta encima (textos,
## chispas, flechas, la niebla de la zona) ahora que la cámara se mueve.
func _ws(world_point: Vector2) -> Vector2:
	return get_global_transform_with_canvas() * world_point

func _draw_offscreen_arrows() -> void:
	if not _camera_active() or camera == null or not camera.enabled: return
	var screen := GameConfig.OFFSCREEN_ARROW_AREA   # sin tapar el marcador ni los iconos de abajo
	for index in players.size():
		if index == local_player or bool(players[index].get("disconnected", false)) or float(players[index].get("dead_left", 0.0)) > 0.0: continue
		var at := _ws(OFFSET + Vector2(players[index].pos) + Vector2(0, -20))
		if Rect2(Vector2.ZERO, Vector2(1280, 720)).has_point(at): continue
		var center := Vector2(640, 380)
		var direction := (at - center).normalized()
		var edge := Vector2(clampf(at.x, screen.position.x, screen.end.x), clampf(at.y, screen.position.y, screen.end.y))
		var color: Color = players[index].color
		var tip := edge
		var base := tip - direction * 22.0
		var side := direction.orthogonal() * 11.0
		arrow_layer.draw_colored_polygon(PackedVector2Array([tip + direction * 2.0, base + side * 1.25, base - side * 1.25]), Color("0b0710", 0.85))
		arrow_layer.draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), color)
		if int(players[index].get("score", 0)) > 0 and index == _leader_index():
			arrow_layer.draw_circle(base - direction * 10.0, 6.0, GameConfig.GOLD)

var cam_shake_t := 1.0
var cam_shake_amount := 0.0

func _on_shake(amount: float) -> void:
	# La cámara es hija de este nodo: si está activa, mover el nodo no se vería. Entonces tiembla la cámara.
	if not Settings.reduce_motion and camera != null and camera.enabled:
		cam_shake_amount = maxf(amount, cam_shake_amount * (1.0 - cam_shake_t))
		cam_shake_t = 0.0
		return
	if not Settings.reduce_motion:
		var tween := create_tween()
		tween.tween_method(func(t: float): position = Vector2(sin(t * 80), cos(t * 93)) * amount * (1-t), 0.0, 1.0, GameConfig.JUICE_SHAKE_SECONDS)
		tween.tween_callback(func(): position = Vector2.ZERO)

func _camera_punch() -> void:
	if Settings.reduce_motion: return
	if camera != null and camera.enabled:
		# Con la cámara que sigue, el "golpe de cámara" es un pequeño zoom que vuelve solo (en _update_camera).
		camera.zoom = Vector2.ONE * (1.0 if Settings.camera_fixed else GameConfig.CAMERA_ZOOM) * GameConfig.JUICE_ZOOM
		return
	scale = Vector2.ONE * GameConfig.JUICE_ZOOM
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, GameConfig.JUICE_ZOOM_SECONDS)

func _animate_floating(delta: float) -> void:
	for i in range(floating.size() - 1, -1, -1):
		floating[i].time -= delta
		if not Settings.reduce_motion:
			floating[i].pos.y -= GameConfig.FLOAT_RISE_PIXELS / float(floating[i].duration) * delta
		if floating[i].time <= 0.0: floating.remove_at(i)

# ---------------------------------------------------------------------------------------------
# Fase 17: habilidades apuntadas. Aquí solo se dibujan y suenan; las reglas están en MatchSim y SkillRules.
# ---------------------------------------------------------------------------------------------

func _current_aim() -> Vector2:
	if players.is_empty() or local_player >= players.size(): return aim_world
	var origin: Vector2 = players[local_player].pos
	if not last_input_controller: return get_local_mouse_position() - OFFSET
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > 0.3: return origin + stick.normalized() * GameConfig.AIM_STICK_DISTANCE
	# Sin stick derecho: apunta hacia donde camina, y si hay un rival delante, a él (ayuda para mando).
	var look: Vector2 = Vector2(players[local_player].get("look_dir", Vector2.RIGHT)).normalized()
	var best := -1
	var best_distance := GameConfig.AIM_ASSIST_DISTANCE
	for index in players.size():
		if index == local_player or bool(players[index].get("disconnected", false)) or bool(players[index].get("ghost", false)): continue
		if mode == "greed" and players[index].team == players[local_player].team: continue
		var offset: Vector2 = Vector2(players[index].pos) - origin
		if offset.length() < best_distance and offset.normalized().dot(look) > 0.6:
			best = index
			best_distance = offset.length()
	return Vector2(players[best].pos) if best >= 0 else origin + look * GameConfig.AIM_STICK_DISTANCE

# Durante la partida, con ratón, el cursor del sistema se esconde y se dibuja una mira.
func _update_cursor() -> void:
	var want := state == "playing" and not last_input_controller
	if want == cursor_in_match: return
	cursor_in_match = want
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if want else Input.MOUSE_MODE_VISIBLE

func _skill_color(skill: String) -> Color:
	match skill:
		"ember", "blink", "roar", "bomb": return GameConfig.EMBER
		"skull", "pit": return GameConfig.SOUL_COLOR
		"wrench", "mine": return GameConfig.STEEL_COLOR
		"cleave": return GameConfig.BONE_TEXT
		# Fase 23.
		"icicle", "blizzard": return GameConfig.FROST_COLOR
		"hook", "thrust", "charge": return GameConfig.STEEL_COLOR
		"barrel", "pumpkin", "trident", "fire", "firetrail": return GameConfig.EMBER
		"crow", "crows", "bats", "smoke": return Color("b06bff")
		"bite", "fang": return Color("ff5a6a")
		"spores", "shroom": return Color("7dd35a")
	return GameConfig.BONE_TEXT

func _skill_icon(skill: String) -> AtlasTexture:
	if not skill_icon_atlases.has(skill):
		var atlas := AtlasTexture.new()
		atlas.atlas = SKILL_ICONS
		atlas.region = Rect2(maxi(0, SKILL_ORDER.find(skill)) * 128, 0, 128, 128)
		skill_icon_atlases[skill] = atlas
	return skill_icon_atlases[skill]

func _skill_event(event: Dictionary) -> void:
	var mine_event := false
	for key in ["player", "owner", "target"]:
		var who: Variant = event.get(key, -1)
		if who is int and int(who) == local_player: mine_event = true
	var volume := 1.0 if mine_event else 0.4
	match str(event.type):
		"skill_cast":
			var skill := str(event.skill)
			var origin: Vector2 = event.pos
			var direction: Vector2 = event.get("dir", Vector2.RIGHT)
			var sounds := {"ember": "fire", "skull": "hiss", "wrench": "throw", "cleave": "swing", "roar": "roar", "blink": "poof", "mine": "click", "pit": "hiss",
				"icicle": "throw", "blizzard": "hiss", "hook": "throw", "barrel": "throw", "crows": "whoosh", "pumpkin": "click", "bite": "swing", "smoke": "poof",
				"thrust": "swing", "charge": "whoosh", "spores": "hiss", "shroom": "click", "fang": "swing", "bats": "poof", "trident": "throw", "firetrail": "fire"}
			Sfx.play(str(sounds.get(skill, "throw")), randf_range(0.94, 1.06) * (0.7 if skill == "pit" else 1.0), volume)
			Fx.squash[int(event.player)] = GameConfig.JUICE_SQUASH_SECONDS
			cast_started_at[int(event.player)] = elapsed
			cast_dir[int(event.player)] = direction.normalized() if direction.length() > 0.01 else Vector2.RIGHT
			if int(event.player) == local_player: camera_kick -= direction.normalized() * GameConfig.CAMERA_KICK_CAST
			if skill in ["ember", "skull", "wrench"]:
				Fx.sparks(_ws(origin + OFFSET + direction * 28.0), _skill_color(skill), 5)
				_glow_burst(origin + direction * 26.0 + Vector2(0, -20), _skill_color(skill), 8, 160.0, 7.0, 0.3)
			if skill == "roar": _glow_burst(origin, Color(1.0, 0.5, 0.2, 0.7), 12, 380.0, 7.0, 0.4)
			if skill == "cleave": _glow_burst(origin + direction * 40.0, Color(1.0, 0.95, 0.85, 0.8), 12, 260.0, 6.0, 0.25)
			if skill == "cleave":
				skill_fx.append({"kind": "cleave", "pos": origin, "dir": direction, "age": 0.0, "dur": 0.3, "player": int(event.player)})
			# Fase 23: efectos al lanzar de los personajes nuevos.
			if skill in ["icicle", "hook", "crows", "trident"]:
				_glow_burst(origin + direction * 26.0 + Vector2(0, -20), _skill_color(skill), 6, 140.0, 6.0, 0.25)
			if skill == "thrust":
				skill_fx.append({"kind": "thrust", "pos": origin, "dir": direction, "age": 0.0, "dur": 0.22, "player": int(event.player)})
			if skill == "fang":
				skill_fx.append({"kind": "fang", "pos": origin, "dir": direction, "age": 0.0, "dur": 0.26, "player": int(event.player)})
			if skill == "smoke":
				_emit_dust(origin + Vector2(0, 10), Vector2.ZERO, 14, 140.0)
			if skill == "firetrail":
				_glow_burst(origin + Vector2(0, -10), Color(1.0, 0.5, 0.15, 0.9), 14, 220.0, 8.0, 0.4)
				if mine_event: Fx.shake.emit(1.5)
			if skill == "roar":
				skill_fx.append({"kind": "roar", "pos": origin, "age": 0.0, "dur": 0.55})
				if mine_event: Fx.shake.emit(3.0)
			if int(event.player) == local_player and skill in ["ember", "skull", "cleave", "wrench"]: Fx.shake.emit(1.2)
		"skill_hit":
			var hit_pos: Vector2 = event.pos
			var color := _skill_color(str(event.skill))
			Fx.sparks(_ws(hit_pos + OFFSET), color, 10)
			_emit_stars(hit_pos + Vector2(0, -18), 4, 0.8)
			Fx.squash[int(event.target)] = GameConfig.JUICE_SQUASH_SECONDS * 1.6
			skill_fx.append({"kind": "burst", "pos": hit_pos, "color": color, "age": 0.0, "dur": 0.28, "radius": 30.0})
			if str(event.skill) == "roar": Sfx.play("bump", randf_range(0.8, 0.95), volume)
			if str(event.skill) == "pit": Sfx.play("coin", 1.6, volume)
		"skill_end":
			var kind := str(event.kind)
			if bool(event.get("caught", false)):
				Sfx.play("click", 1.3, volume * 0.8)
				return
			skill_fx.append({"kind": "burst", "pos": event.pos, "color": _skill_color(kind), "age": 0.0, "dur": 0.22, "radius": 18.0})
			if kind in ["ember", "skull"]: Fx.sparks(_ws(Vector2(event.pos) + OFFSET), _skill_color(kind), 4)
		"skill_bounce":
			Sfx.play("clang", 1.7, volume * 0.5)
			Fx.sparks(_ws(Vector2(event.pos) + OFFSET), GameConfig.STEEL_COLOR, 6)
		"blink":
			skill_fx.append({"kind": "blink", "from": event.from, "to": event.to, "age": 0.0, "dur": 0.4})
			_emit_dust(Vector2(event.from) + Vector2(0, 20), Vector2.ZERO, 8, 80.0)
			_emit_dust(Vector2(event.to) + Vector2(0, 20), Vector2.ZERO, 8, 80.0)
			Fx.sparks(_ws(Vector2(event.to) + OFFSET), GameConfig.EMBER, 10)
			_glow_burst(Vector2(event.to) + Vector2(0, -20), Color(1.0, 0.5, 0.15, 0.9), 12, 240.0, 8.0, 0.4)
			_glow_burst(Vector2(event.from) + Vector2(0, -20), Color(1.0, 0.4, 0.1, 0.7), 6, 140.0, 7.0, 0.35)
		"blast":
			var blast_pos: Vector2 = event.pos
			skill_fx.append({"kind": "blast", "pos": blast_pos, "radius": float(event.radius), "age": 0.0, "dur": 0.5, "color": _skill_color(str(event.kind))})
			_emit_dust(blast_pos + Vector2(0, 10), Vector2.ZERO, 14, 160.0)
			_glow_burst(blast_pos, Color(1.0, 0.55, 0.2, 1.0), 18, float(event.radius) * 3.5, 11.0, 0.5)
			hit_flashes.append({"pos": blast_pos, "time": 0.0, "color": Color(1.0, 0.6, 0.25)})
			_emit_stars(blast_pos, 8, 1.2)
			var near := not players.is_empty() and Vector2(players[local_player].pos).distance_to(blast_pos) < 260.0
			Sfx.play("boom", randf_range(0.92, 1.05), 1.0 if near or mine_event else 0.45)
			if near or mine_event: Fx.shake.emit(GameConfig.BLAST_SHAKE)
		"pit_open":
			skill_fx.append({"kind": "pit", "pos": event.pos, "radius": float(event.radius), "age": 0.0, "dur": 0.8})
			Sfx.play("rumble", 1.0, volume)
			Fx.sparks(_ws(Vector2(event.pos) + OFFSET), GameConfig.SOUL_COLOR, 12)
			for soul in 12: _spawn_glow(Vector2(event.pos) + Vector2(randf_range(-30, 30), randf_range(-14, 14)), Vector2(randf_range(-20, 20), randf_range(-120, -60)), randf_range(0.5, 0.9), randf_range(6, 10), Color(GameConfig.SOUL_COLOR, 0.85), 1.0, -6.0)
		"mine_armed":
			Sfx.play("click", 1.0, 0.5 if mine_event else 0.15)
		"coin_grabbed":
			Sfx.play("coin", 1.5, 0.35 if mine_event else 0.15)
		"zone_end":
			_emit_dust(Vector2(event.pos) + Vector2(0, 6), Vector2.ZERO, 5, 50.0)
		# Fase 23.
		"hook_pull":
			Sfx.play("clang", 1.3, volume)
			Fx.sparks(_ws(Vector2(event.pos) + OFFSET), GameConfig.STEEL_COLOR, 8)
		"bite_jump":
			skill_fx.append({"kind": "hop", "from": event.from, "to": event.to, "age": 0.0, "dur": 0.25, "color": Color("ff5a6a")})
			_emit_dust(Vector2(event.to) + Vector2(0, 20), Vector2.ZERO, 6, 70.0)
		"bite_steal":
			var amount := int(event.get("amount", 0))
			var thief := int(event.get("owner", -1))
			if amount > 0 and thief >= 0 and thief < players.size():
				Fx.pop("+%d" % amount, _ws(Vector2(players[thief].pos) + OFFSET + Vector2(0, -60)), GameConfig.GOLD)
				for coin_index in amount: Fx.fly_coin(_ws(Vector2(event.pos) + OFFSET), _ws(Vector2(players[thief].pos) + OFFSET))
				Sfx.play("coin", 1.4, volume)
			Fx.squash[int(event.get("target", 0))] = GameConfig.JUICE_SQUASH_SECONDS * 1.6
			_emit_stars(Vector2(event.pos) + Vector2(0, -18), 4, 0.8)
		"bats":
			skill_fx.append({"kind": "bats", "from": event.from, "to": event.to, "age": 0.0, "dur": 0.45})
			_emit_dust(Vector2(event.from) + Vector2(0, 20), Vector2.ZERO, 8, 80.0)
			_glow_burst(Vector2(event.to) + Vector2(0, -20), Color(0.7, 0.45, 1.0, 0.8), 8, 160.0, 7.0, 0.35)
		"midgame_rain":
			Sfx.play("coin_spawn", 0.8, 1.0)
			if not Settings.reduce_motion: Fx.shake.emit(3.0)
			_camera_punch()
		"heal":
			var healed := int(event.get("player", -1))
			if healed >= 0 and healed < players.size():
				_glow_burst(Vector2(players[healed].pos) + Vector2(0, -20), GameConfig.HEART_COLOR, 10, 160.0, 7.0, 0.5)
				Fx.pop("+♥", _ws(Vector2(players[healed].pos) + OFFSET + Vector2(0, -64)), GameConfig.HEART_COLOR)
				Sfx.play_tone(880.0, 0.08)

func _update_skill_fx(delta: float) -> void:
	for index in range(skill_fx.size() - 1, -1, -1):
		skill_fx[index].age = float(skill_fx[index].age) + delta
		if float(skill_fx[index].age) >= float(skill_fx[index].dur): skill_fx.remove_at(index)

func _draw_projectile(kind: String, center: Vector2, angle: float, scale_factor: float, flip: bool = false, alpha: float = 1.0) -> void:
	var frame := PROJECTILE_ORDER.find(kind)
	if frame < 0: return
	# Fase 20: hoja de proyectiles en 3D (proyectiles3d.py) a 192 px; se dibuja al mismo tamaño que la de 96.
	var frame_size := Vector2(PROJECTILE_TEXTURE.get_height(), PROJECTILE_TEXTURE.get_height())
	var size_fix := 96.0 / frame_size.x
	draw_set_transform(OFFSET + center, angle, Vector2(-scale_factor if flip else scale_factor, scale_factor) * size_fix)
	draw_texture_rect_region(PROJECTILE_TEXTURE, Rect2(-frame_size * 0.5, frame_size), Rect2(Vector2(frame * frame_size.x, 0), frame_size), Color(1, 1, 1, alpha))
	draw_set_transform(OFFSET)

func _soft_glow(center: Vector2, radius: float, color: Color, strength: float = 1.0) -> void:
	draw_circle(center, radius, Color(color, 0.10 * strength))
	draw_circle(center, radius * 0.66, Color(color, 0.16 * strength))
	draw_circle(center, radius * 0.36, Color(color, 0.22 * strength))

# Minas, fosas y bombas en vuelo: van debajo de los muñecos.
func _draw_skill_zones() -> void:
	for zone in skill_zones:
		var position: Vector2 = zone.pos
		var owner := int(zone.owner)
		var owner_color: Color = players[owner].color if owner >= 0 and owner < players.size() else GameConfig.BONE_TEXT
		match str(zone.kind):
			"mine":
				var armed := str(zone.state) == "armed"
				draw_arc(position + Vector2(0, 6), SkillRules.MINE_TRIGGER_RADIUS, 0.0, TAU, 32, Color(owner_color, 0.22 if armed else 0.1), 2.0, true)
				var blink := armed and floori(elapsed * 4.0 + float(zone.id)) % 2 == 0
				if armed: _soft_glow(position + Vector2(0, -8), 16.0, Color("ff3b3b"), 0.8 if blink else 0.25)
				_draw_projectile("mine_armed" if blink else "mine", position, 0.0, 0.72)
			"pit":
				if str(zone.state) != "warn": continue
				var progress := 1.0 - clampf(float(zone.timer) / SkillRules.PIT_WARN_SECONDS, 0.0, 1.0)
				var radius := SkillRules.PIT_RADIUS * lerpf(0.35, 1.0, sqrt(progress))
				draw_circle(position, radius, Color(0.03, 0.01, 0.06, 0.25 + 0.3 * progress))
				var pulse := 0.6 + 0.4 * sin(elapsed * 22.0)
				draw_arc(position, radius, 0.0, TAU, 40, Color(GameConfig.SOUL_COLOR, 0.5 + 0.4 * pulse * progress), 3.0, true)
				draw_arc(position, SkillRules.PIT_RADIUS, 0.0, TAU, 40, Color(GameConfig.SOUL_COLOR, 0.18), 1.5, true)
			"bomb":
				var target: Vector2 = zone.pos
				var origin: Vector2 = zone.get("from", target)
				var progress := 1.0 - clampf(float(zone.timer) / SkillRules.BOMB_FLIGHT_SECONDS, 0.0, 1.0)
				draw_circle(target, SkillRules.BOMB_RADIUS, Color(GameConfig.EMBER, 0.06 + 0.12 * progress))
				draw_arc(target, SkillRules.BOMB_RADIUS, 0.0, TAU, 48, Color(GameConfig.EMBER, 0.35 + 0.45 * progress), 2.5, true)
				var ground := origin.lerp(target, progress)
				draw_texture_rect(COIN_SHADOW_TEXTURE, Rect2(ground + Vector2(-14, 4), Vector2(28, 10)), false, Color(1, 1, 1, 0.6))
				var height := sin(progress * PI) * GameConfig.BOMB_ARC_HEIGHT
				_draw_projectile("bomb", ground - Vector2(0, height), progress * TAU * 1.5, 0.85)
			# Fase 23: zonas de los personajes nuevos.
			"barrel":
				var target: Vector2 = zone.pos
				var origin: Vector2 = zone.get("from", target)
				var progress := 1.0 - clampf(float(zone.timer) / SkillRules.BARREL_FLIGHT_SECONDS, 0.0, 1.0)
				draw_circle(target, SkillRules.BARREL_RADIUS, Color(owner_color, 0.06 + 0.12 * progress))
				draw_arc(target, SkillRules.BARREL_RADIUS, 0.0, TAU, 48, Color(owner_color, 0.35 + 0.45 * progress), 2.5, true)
				var ground := origin.lerp(target, progress)
				draw_texture_rect(COIN_SHADOW_TEXTURE, Rect2(ground + Vector2(-16, 4), Vector2(32, 11)), false, Color(1, 1, 1, 0.6))
				_draw_projectile("barrel", ground - Vector2(0, sin(progress * PI) * GameConfig.BOMB_ARC_HEIGHT), progress * TAU, 0.8)
			"pumpkin":
				var lit := str(zone.state) == "armed"
				draw_arc(position + Vector2(0, 6), SkillRules.PUMPKIN_TRIGGER_RADIUS, 0.0, TAU, 32, Color(owner_color, 0.22 if lit else 0.1), 2.0, true)
				if lit: _soft_glow(position + Vector2(0, -6), 20.0, GameConfig.EMBER, 0.5 + 0.3 * sin(elapsed * 6.0))
				_draw_projectile("pumpkin_armed" if lit else "pumpkin", position + Vector2(0, -6), 0.0, 0.62)
			"blizzard":
				var life := clampf(float(zone.timer) / SkillRules.BLIZZARD_SECONDS, 0.0, 1.0)
				var appear := clampf((SkillRules.BLIZZARD_SECONDS - float(zone.timer)) / 0.2, 0.0, 1.0)
				var radius := SkillRules.BLIZZARD_RADIUS * lerpf(0.6, 1.0, appear)
				draw_circle(position, radius, Color(GameConfig.FROST_COLOR, 0.14 * minf(1.0, life * 4.0)))
				draw_arc(position, radius, 0.0, TAU, 48, Color(GameConfig.FROST_COLOR, 0.6 * minf(1.0, life * 4.0)), 3.0, true)
				for flake in 14:
					var angle := flake * 2.4 + elapsed * (1.6 + (flake % 3) * 0.4)
					var dist := radius * fmod(0.25 + flake * 0.37 + elapsed * 0.3, 1.0)
					draw_circle(position + Vector2.from_angle(angle) * dist, 2.5, Color(1, 1, 1, 0.8 * minf(1.0, life * 4.0)))
			"smoke":
				var life := clampf(float(zone.timer) / SkillRules.SMOKE_SECONDS, 0.0, 1.0)
				var grow := clampf((SkillRules.SMOKE_SECONDS - float(zone.timer)) / 0.25, 0.0, 1.0)
				for puff in 9:
					var angle := puff * TAU / 9.0 + elapsed * 0.4
					var spot := position + Vector2.from_angle(angle) * SkillRules.SMOKE_RADIUS * 0.55 * grow + Vector2(0, sin(elapsed * 2.0 + puff) * 4.0)
					_outlined_circle(spot, SkillRules.SMOKE_RADIUS * 0.42 * grow, Color("8c7f96"), 0.8 * minf(1.0, life * 3.0))
				_outlined_circle(position, SkillRules.SMOKE_RADIUS * 0.5 * grow, Color("a497ad"), 0.85 * minf(1.0, life * 3.0))
			"spores":
				var life := clampf(float(zone.timer) / SkillRules.SPORES_SECONDS, 0.0, 1.0)
				var grow := clampf((SkillRules.SPORES_SECONDS - float(zone.timer)) / 0.25, 0.0, 1.0)
				draw_circle(position, SkillRules.SPORES_RADIUS * grow, Color("7dd35a", 0.16 * minf(1.0, life * 3.0)))
				for puff in 7:
					var angle := puff * TAU / 7.0 - elapsed * 0.6
					_outlined_circle(position + Vector2.from_angle(angle) * SkillRules.SPORES_RADIUS * 0.55 * grow, 16.0 * grow, Color("7dd35a"), 0.7 * minf(1.0, life * 3.0))
				for dot in 10:
					var angle := dot * 1.7 + elapsed * 0.9
					draw_circle(position + Vector2.from_angle(angle) * SkillRules.SPORES_RADIUS * fmod(dot * 0.31 + elapsed * 0.4, 1.0), 2.5, Color("2e6a1e", 0.8 * life))
			"fire":
				var life := clampf(float(zone.timer) / SkillRules.FIRE_SECONDS, 0.0, 1.0)
				var flick := 1.0 + sin(elapsed * 30.0 + float(zone.id)) * 0.15
				_soft_glow(position, SkillRules.FIRE_RADIUS * 1.2, GameConfig.EMBER, life)
				draw_circle(position, SkillRules.FIRE_RADIUS * 0.55 * flick * lerpf(0.5, 1.0, life), Color(1.0, 0.55, 0.15, 0.75 * life))
				draw_circle(position + Vector2(0, -4), SkillRules.FIRE_RADIUS * 0.3 * flick * life, Color(1.0, 0.9, 0.5, 0.9 * life))
			"shroom":
				var bob := sin(elapsed * 3.0 + float(zone.id)) * 2.0
				draw_arc(position + Vector2(0, 6), SkillRules.SHROOM_PICK_RADIUS, 0.0, TAU, 28, Color("ff5a6a", 0.25), 2.0, true)
				_draw_projectile("shroom", position + Vector2(0, -10 + bob), 0.0, 0.55)

func _draw_skill_shots() -> void:
	var extrapolate := minf(shots_age, GameConfig.SHOT_EXTRAPOLATE_MAX)
	for shot in skill_shots:
		var direction: Vector2 = shot.get("dir", Vector2.RIGHT)
		var position: Vector2 = Vector2(shot.pos) + direction * float(shot.get("speed", 0.0)) * extrapolate
		var kind := str(shot.kind)
		# Fase 21 (habilidades más claras): una franja en el suelo marca por dónde va a pasar, del color de quien la tira.
		if str(shot.get("phase", "out")) == "out":
			var owner_index := int(shot.get("owner", -1))
			var lane_color: Color = players[owner_index].color if owner_index >= 0 and owner_index < players.size() else GameConfig.BONE_TEXT
			_draw_danger_lane(position, direction, minf(float(shot.get("speed", 0.0)) * GameConfig.SHOT_LANE_SECONDS, GameConfig.SHOT_LANE_MAX), lane_color)
		match kind:
			"ember":
				for trail in 4:
					var back := position - direction * (12.0 + trail * 11.0)
					draw_circle(back, 9.0 - trail * 1.6, Color(GameConfig.EMBER, 0.35 - trail * 0.07))
				_soft_glow(position, 34.0, GameConfig.EMBER, 1.2)
				_draw_projectile("ember", position, direction.angle(), GameConfig.SHOT_DRAW_SCALE.ember)
			"skull":
				for trail in 4:
					var wobble := direction.orthogonal() * sin(elapsed * 18.0 + trail) * 4.0
					draw_circle(position - direction * (12.0 + trail * 9.0) + wobble, 6.0 - trail, Color(GameConfig.SOUL_COLOR, 0.3 - trail * 0.06))
				_soft_glow(position, 32.0, GameConfig.SOUL_COLOR, 1.0)
				var flip := direction.x < 0.0
				_draw_projectile("skull", position + Vector2(0, sin(elapsed * 12.0) * 2.0), direction.angle() + (PI if flip else 0.0), GameConfig.SHOT_DRAW_SCALE.skull, flip)
			"wrench":
				_soft_glow(position, 26.0, GameConfig.STEEL_COLOR, 0.6)
				_draw_projectile("wrench", position, elapsed * 16.0, GameConfig.SHOT_DRAW_SCALE.wrench)
			# Fase 23: proyectiles de los personajes nuevos.
			"icicle":
				for trail in 3: draw_circle(position - direction * (10.0 + trail * 10.0), 5.0 - trail, Color(GameConfig.FROST_COLOR, 0.4 - trail * 0.1))
				_soft_glow(position, 26.0, GameConfig.FROST_COLOR, 0.9)
				_draw_projectile("icicle", position, direction.angle(), 0.95)
			"hook":
				var owner_index := int(shot.get("owner", -1))
				if owner_index >= 0 and owner_index < players.size():
					# La cadena del gancho, desde la mano del pirata.
					var hand: Vector2 = Vector2(players[owner_index].pos) + Vector2(0, -16)
					var links := int(hand.distance_to(position) / 14.0)
					for link in links:
						var at := hand.lerp(position, (link + 0.5) / maxf(1.0, links))
						draw_circle(at, 3.5, GameConfig.OUTLINE_COLOR)
						draw_circle(at, 2.0, GameConfig.STEEL_COLOR)
				_draw_projectile("hook", position, direction.angle(), 0.9)
			"crow":
				var flap := sin(elapsed * 30.0 + float(shot.get("id", 0))) * 0.15
				_draw_projectile("crow", position + Vector2(0, sin(elapsed * 14.0 + float(shot.get("id", 0))) * 3.0), direction.angle() + (PI if direction.x < 0.0 else 0.0) + flap, 0.75, direction.x < 0.0)
			"trident":
				for trail in 3: draw_circle(position - direction * (14.0 + trail * 10.0), 4.0, Color(GameConfig.EMBER, 0.35 - trail * 0.1))
				_soft_glow(position, 22.0, GameConfig.EMBER, 0.6)
				_draw_projectile("trident", position, direction.angle(), 0.95)

func _draw_danger_lane(from: Vector2, direction: Vector2, length: float, color: Color) -> void:
	if length <= 4.0: return
	var side := direction.orthogonal()
	var width := GameConfig.SHOT_LANE_WIDTH
	var tip := from + direction * length
	var points := PackedVector2Array([from + side * width, tip + side * width * 0.35, tip - side * width * 0.35, from - side * width])
	var colors := PackedColorArray([Color(color, 0.34), Color(color, 0.0), Color(color, 0.0), Color(color, 0.34)])
	draw_polygon(points, colors)

func _draw_skill_fx() -> void:
	for effect in skill_fx:
		var t := clampf(float(effect.age) / float(effect.dur), 0.0, 1.0)
		var fade := 1.0 - t
		if str(effect.kind) in ["thrust", "fang", "hop", "bats"]:
			_draw_new_skill_fx(effect, t, fade)
			continue
		match str(effect.kind):
			"cleave":
				# Fase 21: tajo de dibujo animado (media luna con contorno y líneas de velocidad).
				var player_index := int(effect.player)
				var center: Vector2 = players[player_index].pos if player_index < players.size() else Vector2(effect.pos)
				center += Vector2(0, -14)
				var direction: Vector2 = effect.dir
				var reach := SkillRules.range_of("cleave") + 8.0
				var half := SkillRules.CLEAVE_HALF_ANGLE
				var head := lerpf(-half, half, 1.0 - pow(1.0 - minf(1.0, t * 1.6), 3.0))
				var tail := lerpf(-half, half, clampf((t - 0.25) / 0.75, 0.0, 1.0))
				var tint: Color = players[player_index].color if player_index < players.size() else GameConfig.BONE_TEXT
				_draw_crescent(center, direction.angle() + tail, direction.angle() + head, reach, reach * 0.36, Color(1, 1, 1, 0.95 * fade), Color(tint, 0.9 * fade))
				if t < 0.6:
					for line in 3:
						var a := direction.angle() + head - 0.12 - line * 0.16
						var p0 := center + Vector2.from_angle(a) * (reach + 10.0 + line * 6.0)
						draw_line(p0, p0 + Vector2.from_angle(a + PI * 0.5) * -18.0, Color(1, 1, 1, 0.7 * (1.0 - t / 0.6)), 3.0, true)
			"roar":
				# Fase 21: onda de choque con contorno y polvo que sale hacia fuera (se nota el empujón).
				for ring in 2:
					var rt := clampf(t * 1.25 - ring * 0.2, 0.0, 1.0)
					if rt <= 0.0: continue
					var radius := lerpf(20.0, SkillRules.range_of("roar"), 1.0 - pow(1.0 - rt, 2.0))
					var width := lerpf(7.0, 2.0, rt)
					draw_arc(effect.pos, radius, 0.0, TAU, 56, Color(GameConfig.OUTLINE_COLOR, (1.0 - rt) * 0.45), width + 4.0, true)
					draw_arc(effect.pos, radius, 0.0, TAU, 56, Color(GameConfig.EMBER, (1.0 - rt) * 0.8), width, true)
				for puff in 10:
					var angle := puff * TAU / 10.0 + 0.3
					var distance := lerpf(26.0, SkillRules.range_of("roar") * 0.9, 1.0 - pow(1.0 - t, 2.0))
					_outlined_circle(Vector2(effect.pos) + Vector2.from_angle(angle) * distance, 7.0 * fade, Color("c9b9a6"), fade * 0.85)
			"burst":
				var radius := float(effect.radius) * lerpf(0.4, 1.3, 1.0 - pow(1.0 - t, 2.0))
				draw_circle(effect.pos, radius, Color(effect.color, 0.22 * fade))
				draw_arc(effect.pos, radius, 0.0, TAU, 24, Color(GameConfig.OUTLINE_COLOR, 0.5 * fade), 6.0, true)
				draw_arc(effect.pos, radius, 0.0, TAU, 24, Color(effect.color, 0.9 * fade), 3.0, true)
				for spark in 6:
					var a := spark * TAU / 6.0 + float(effect.pos.y) * 0.05
					var p0: Vector2 = Vector2(effect.pos) + Vector2.from_angle(a) * radius * 0.8
					draw_line(p0, p0 + Vector2.from_angle(a) * 14.0 * fade, Color(effect.color, fade), 3.0, true)
			"blink":
				var start: Vector2 = effect.from
				var finish: Vector2 = effect.to
				for dot in 8:
					var u := float(dot) / 7.0
					draw_circle(start.lerp(finish, u) + Vector2(0, -16), lerpf(3.0, 8.0, u) * fade, Color(GameConfig.EMBER, (0.3 + 0.6 * u) * fade))
				# Fase 21: nube al salir y estallido de llamas al llegar.
				for puff in 6:
					var angle := puff * TAU / 6.0
					_outlined_circle(start + Vector2(0, -10) + Vector2.from_angle(angle) * lerpf(8.0, 30.0, t), lerpf(11.0, 3.0, t), Color("8c7f96"), fade * 0.8)
				draw_circle(finish, 34.0 * (0.5 + t), Color(GameConfig.EMBER, 0.25 * fade))
				for ray in 8:
					var a := ray * TAU / 8.0 + 0.2
					var inner := lerpf(14.0, 40.0, t)
					draw_line(finish + Vector2.from_angle(a) * inner, finish + Vector2.from_angle(a) * (inner + 16.0 * fade), Color(GameConfig.EMBER, 0.9 * fade), 4.0, true)
			"blast":
				# Fase 21: explosión de dibujo animado: destello, nube de humo con contorno y anillo.
				var blast_radius := float(effect.radius)
				var grow := 1.0 - pow(1.0 - minf(1.0, t * 2.2), 3.0)
				draw_arc(effect.pos, blast_radius * grow, 0.0, TAU, 48, Color(effect.color, 0.9 * fade), 5.0 * fade + 1.0, true)
				var smoke := Color("ffd36b").lerp(Color("ff7a33"), clampf(t * 3.0, 0.0, 1.0)).lerp(Color("5e5566"), clampf((t - 0.35) * 2.0, 0.0, 1.0))
				for puff in 7:
					var angle := puff * TAU / 7.0 + float(effect.pos.x) * 0.02
					var spot: Vector2 = Vector2(effect.pos) + Vector2.from_angle(angle) * blast_radius * 0.5 * grow + Vector2(0, -t * 26.0)
					_outlined_circle(spot, blast_radius * 0.34 * grow * lerpf(1.0, 0.6, t), smoke, fade)
				_outlined_circle(Vector2(effect.pos) + Vector2(0, -t * 20.0), blast_radius * 0.42 * grow, smoke.lerp(Color(1, 0.95, 0.75), maxf(0.0, 1.0 - t * 3.0)), fade)
			"pit":
				var pit_radius := float(effect.radius)
				draw_circle(effect.pos, pit_radius, Color(0.03, 0.01, 0.06, 0.55 * fade))
				draw_arc(effect.pos, pit_radius, 0.0, TAU, 40, Color(GameConfig.SOUL_COLOR, 0.8 * fade), 3.0, true)
				for soul in 7:
					var angle := soul * TAU / 7.0 + float(effect.pos.x) * 0.01
					var base: Vector2 = Vector2(effect.pos) + Vector2.from_angle(angle) * pit_radius * 0.6
					var rise := t * 70.0
					_outlined_circle(base + Vector2(sin(t * 12.0 + soul) * 5.0, -rise), 6.0 * fade + 1.0, GameConfig.SOUL_COLOR, 0.85 * fade)

# Fase 23: lo que guarda cada muñeco con el tiempo de la partida se borra al empezar otra (el reloj vuelve a 0 y
# los tiempos viejos daban valores enormes: un muñeco gigante al aterrizar de un dash de la partida anterior).
## Fase 23: cámara lenta tras una baja tuya y en el último segundo y pico de la partida (solo contra bots o en
## tu red local; en el online manda el servidor).
func _time_scale() -> float:
	if Settings.reduce_motion or network_match or state != "playing": return 1.0
	if slowmo_left > 0.0: return GameConfig.SLOWMO_SCALE
	if remaining > 0.0 and remaining < GameConfig.SLOWMO_FINAL_SECONDS and mode == "voodoo": return lerpf(GameConfig.SLOWMO_SCALE, 0.7, remaining / GameConfig.SLOWMO_FINAL_SECONDS)
	return 1.0

## Tiempo desde que pasó algo (si es de otra partida, cuenta como hace mucho).
func _since(times: Dictionary, index: int) -> float:
	var value := elapsed - float(times.get(index, -10.0))
	return value if value >= 0.0 else 10.0

func _reset_feel_state() -> void:
	for state_dict in [feel_lean, feel_time, dash_was, dash_start_at, dash_end_at, puppet_trails, hit_dir, cast_dir, heart_lost_at, cast_started_at]:
		state_dict.clear()
	camera_kick = Vector2.ZERO
	stuffing.clear()
	portals.clear()
	spawn_pop_at.clear()
	kill_times.clear()
	deficit_peak.clear()
	announce_queue.clear()
	first_blood_done = false
	comeback_done = false
	final_rush_shown = false
	if is_instance_valid(announce_layer): announce_layer.queue_free()
	announce_layer = null
	announce_busy = false

# Fase 23: invisible mientras dura su humo (se deduce de la zona, así vale también en el online).
func _smoke_hidden(index: int) -> bool:
	for zone in skill_zones:
		if str(zone.get("kind", "")) == "smoke" and int(zone.get("owner", -1)) == index and float(zone.get("timer", 0.0)) > SkillRules.SMOKE_SECONDS - SkillRules.SMOKE_INVISIBLE_SECONDS:
			return true
	return false

# Fase 23: efectos de los personajes nuevos (se llama desde _draw_skill_fx).
func _draw_new_skill_fx(effect: Dictionary, t: float, fade: float) -> void:
	match str(effect.kind):
		"thrust":
			var player_index := int(effect.player)
			var center: Vector2 = (players[player_index].pos if player_index < players.size() else Vector2(effect.pos)) + Vector2(0, -14)
			var direction: Vector2 = effect.dir
			var reach := SkillRules.range_of("thrust") * (1.0 - pow(1.0 - minf(1.0, t * 2.5), 3.0))
			var tip := center + direction * reach
			var side := direction.orthogonal()
			var blade := PackedVector2Array([center + side * 9.0, tip, center - side * 9.0])
			draw_polyline(PackedVector2Array([blade[0], blade[1], blade[2], blade[0]]), Color(GameConfig.OUTLINE_COLOR, 0.8 * fade), 6.0, true)
			draw_colored_polygon(blade, Color(1, 1, 1, 0.9 * fade))
			for line in 3:
				var off := side * (line - 1) * 14.0
				draw_line(center + off + direction * reach * 0.3, center + off + direction * reach * 0.9, Color(1, 1, 1, 0.5 * fade), 2.5, true)
		"fang":
			var player_index := int(effect.player)
			var center: Vector2 = (players[player_index].pos if player_index < players.size() else Vector2(effect.pos)) + Vector2(0, -14)
			var direction: Vector2 = effect.dir
			var bite := center + direction * SkillRules.range_of("fang") * 0.7
			var close := minf(1.0, t * 3.0)
			for jaw in [-1.0, 1.0]:
				var side_sign: float = jaw
				var arc_center: Vector2 = bite + direction.orthogonal() * side_sign * lerpf(22.0, 6.0, close)
				var start: float = direction.angle() + (PI * 0.5 if side_sign > 0.0 else -PI * 0.5)
				draw_arc(arc_center, 18.0, start - 0.9, start + 0.9, 12, Color(GameConfig.OUTLINE_COLOR, 0.8 * fade), 7.0, true)
				draw_arc(arc_center, 18.0, start - 0.9, start + 0.9, 12, Color(1, 1, 1, 0.9 * fade), 3.5, true)
			if t > 0.3: _outlined_circle(bite, 10.0 * fade, Color("ff5a6a"), fade)
		"hop":
			var start: Vector2 = effect.from
			var finish: Vector2 = effect.to
			for dot in 7:
				var u := float(dot) / 6.0
				var at := start.lerp(finish, u) + Vector2(0, -sin(u * PI) * 36.0 - 16.0)
				draw_circle(at, lerpf(2.0, 5.0, u) * fade, Color(effect.color, (0.3 + 0.6 * u) * fade))
		"bats":
			var start: Vector2 = effect.from
			var finish: Vector2 = effect.to
			for bat in 6:
				var u := clampf(t * 1.4 - bat * 0.06, 0.0, 1.0)
				var at := start.lerp(finish, u) + Vector2(sin(u * PI * 3.0 + bat) * 18.0, -24.0 - cos(bat * 1.3 + t * 9.0) * 10.0)
				var wing := 8.0 + sin(elapsed * 40.0 + bat) * 4.0
				var color := Color("5a3f80", fade)
				draw_colored_polygon(PackedVector2Array([at, at + Vector2(-wing * 1.4, -wing * 0.6), at + Vector2(-wing * 0.6, wing * 0.2)]), color)
				draw_colored_polygon(PackedVector2Array([at, at + Vector2(wing * 1.4, -wing * 0.6), at + Vector2(wing * 0.6, wing * 0.2)]), color)
				draw_circle(at, 3.5, Color(GameConfig.OUTLINE_COLOR, fade))

# Fase 21: piezas de dibujo con contorno oscuro, como los muñecos 2D.
func _outlined_circle(center: Vector2, radius: float, color: Color, alpha: float) -> void:
	if radius <= 0.5 or alpha <= 0.01: return
	draw_circle(center, radius + 2.5, Color(GameConfig.OUTLINE_COLOR, alpha * 0.8))
	draw_circle(center, radius, Color(color, alpha))

func _draw_crescent(center: Vector2, from_angle: float, to_angle: float, radius: float, thickness: float, fill: Color, edge: Color) -> void:
	if to_angle - from_angle < 0.05: return
	var steps := 16
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for step in range(steps + 1):
		var u := float(step) / steps
		var a := lerpf(from_angle, to_angle, u)
		outer.append(center + Vector2.from_angle(a) * radius)
		# La punta (to_angle) es la parte gruesa; la cola se afila.
		inner.append(center + Vector2.from_angle(a) * (radius - thickness * pow(u, 0.7)))
	var shape := outer.duplicate()
	for step in range(steps, -1, -1): shape.append(inner[step])
	var outline := shape.duplicate()
	outline.append(shape[0])
	draw_polyline(outline, Color(GameConfig.OUTLINE_COLOR, fill.a * 0.8), 6.0, true)
	draw_colored_polygon(shape, fill)
	draw_polyline(outer, edge, 3.0, true)

# Mira del ratón y puntos hacia donde saldrá la habilidad principal.
func _draw_skill_preview(skill: String, origin: Vector2, direction: Vector2, ready: bool, primary: bool) -> void:
	var tint := (GameConfig.EMBER if primary else GameConfig.BONE_TEXT) if ready else Color("8f80aa")
	# Fase 20: guía más discreta (antes la del clic derecho siempre a 0,7 y llenaba la pantalla de círculos).
	var strength := (0.8 if primary else 0.4) * (1.0 if ready else 0.45)
	var target := SkillRules.clamp_target(origin, aim_world, skill)
	match skill:
		"ember", "skull", "wrench":
			var reach := minf(origin.distance_to(aim_world), SkillRules.range_of(skill)) if primary else SkillRules.range_of(skill)
			var dots := clampi(int(reach / 26.0), 2, 12)
			for dot in dots:
				var u := float(dot + 1) / float(dots + 1)
				draw_circle(origin + direction * (36.0 + (reach - 36.0) * u), 2.6, Color(tint, (0.16 + 0.3 * u) * strength))
		"cleave":
			var radius := SkillRules.range_of(skill)
			var points := PackedVector2Array([origin])
			for step in 13:
				points.append(origin + direction.rotated(lerpf(-SkillRules.CLEAVE_HALF_ANGLE, SkillRules.CLEAVE_HALF_ANGLE, step / 12.0)) * radius)
			draw_colored_polygon(points, Color(tint, 0.10 * strength))
			points.append(origin)
			draw_polyline(points, Color(tint, 0.55 * strength), 2.0, true)
		"roar":
			draw_arc(origin, SkillRules.range_of(skill), 0.0, TAU, 48, Color(tint, 0.2 * strength), 1.5, true)
		"blink":
			draw_line(origin + direction * 30.0, target, Color(tint, 0.14 * strength), 1.5, true)
			draw_arc(target, SkillRules.BLINK_BURST_RADIUS, 0.0, TAU, 40, Color(tint, 0.22 * strength), 1.5, true)
			draw_circle(target, 5.0, Color(tint, 0.6 * strength))
		"mine":
			draw_arc(target, SkillRules.MINE_TRIGGER_RADIUS, 0.0, TAU, 32, Color(tint, 0.45 * strength), 2.0, true)
			draw_circle(target, 6.0, Color(tint, 0.55 * strength))
		"pit":
			draw_circle(target, SkillRules.PIT_RADIUS, Color(tint, 0.04 * strength))
			draw_arc(target, SkillRules.PIT_RADIUS, 0.0, TAU, 48, Color(tint, 0.28 * strength), 1.5, true)

func _draw_aim() -> void:
	if players.is_empty() or local_player >= players.size(): return
	var player: Dictionary = players[local_player]
	if bool(player.get("ghost", false)) or bool(player.get("disconnected", false)): return
	var origin: Vector2 = player.pos
	var offset := aim_world - origin
	if offset.length() < 1.0: return
	var direction := offset.normalized()
	var primary := SkillRules.skill_for(str(player.character), 0)
	# Pulido: cada habilidad enseña su forma antes de lanzarla. Clic izquierdo en color brasa (o gris si recarga),
	# clic derecho más suave, para que se sepa qué va a pasar con cada botón.
	_draw_skill_preview(primary, origin, direction, SkillRules.can_cast(player, 0), true)
	_draw_skill_preview(SkillRules.skill_for(str(player.character), 1), origin, direction, SkillRules.can_cast(player, 1), false)
	var ready := SkillRules.can_cast(player, 0)
	var reticle_color := Color(GameConfig.EMBER if ready else GameConfig.BONE_TEXT, 0.95 if ready else 0.6)
	var r := 11.0
	draw_arc(aim_world, r, 0.0, TAU, 24, Color(0.04, 0.02, 0.08, 0.6), 5.0, true)
	draw_arc(aim_world, r, 0.0, TAU, 24, reticle_color, 2.2, true)
	for tick in 4:
		var a := tick * PI * 0.5
		draw_line(aim_world + Vector2.from_angle(a) * (r - 4.0), aim_world + Vector2.from_angle(a) * (r + 5.0), reticle_color, 2.2, true)
	draw_circle(aim_world, 1.8, reticle_color)


# ---------------------------------------------------------------------------------------------
# Fase 24: bajas espectaculares, portal al volver, anunciador y últimos 10 s con tensión.
# ---------------------------------------------------------------------------------------------
var stuffing: Array[Dictionary] = []
var portals: Array[Dictionary] = []
var spawn_pop_at := {}
var kill_times := {}
var deficit_peak := {}
var first_blood_done := false
var comeback_done := false
var final_rush_shown := false
var announce_layer: CanvasLayer
var announce_queue: Array[Dictionary] = []
var announce_busy := false
var rush_vignette: TextureRect
const STUFFING_PIN_HEADS := [Color("e8413c"), Color("ffd23f"), Color("3fa7ff"), Color("8be36b")]

## Al morir, el muñeco revienta: algodón que cae despacio, alfileres que giran y trozos de su tela.
func _spawn_stuffing(at: Vector2, color: Color, mine: bool) -> void:
	if Settings.reduce_motion:
		return
	var origin := at + Vector2(0, 18)
	var amount := 1.0 if mine else 0.7
	for index in int(GameConfig.STUFFING_FLUFF * amount):
		var direction := Vector2.from_angle(randf() * TAU)
		stuffing.append({"kind": "fluff", "pos": origin + direction * randf_range(0.0, 8.0), "z": randf_range(20.0, 40.0), "vel": direction * randf_range(60.0, 230.0), "vz": randf_range(160.0, 380.0), "time": 0.0, "life": GameConfig.STUFFING_LIFE * randf_range(0.8, 1.15), "size": randf_range(4.0, 7.5), "rot": randf() * TAU, "spin": randf_range(-3.0, 3.0), "color": Color("f3ecdf").darkened(randf_range(0.0, 0.12))})
	for index in GameConfig.STUFFING_PINS:
		var direction := Vector2.from_angle(randf() * TAU)
		stuffing.append({"kind": "pin", "pos": origin, "z": 30.0, "vel": direction * randf_range(140.0, 300.0), "vz": randf_range(280.0, 460.0), "time": 0.0, "life": GameConfig.STUFFING_LIFE * 1.2, "size": 15.0, "rot": randf() * TAU, "spin": randf_range(-18.0, 18.0), "color": STUFFING_PIN_HEADS[index % STUFFING_PIN_HEADS.size()]})
	for index in GameConfig.STUFFING_PATCHES:
		var direction := Vector2.from_angle(randf() * TAU)
		stuffing.append({"kind": "patch", "pos": origin, "z": 26.0, "vel": direction * randf_range(90.0, 200.0), "vz": randf_range(200.0, 340.0), "time": 0.0, "life": GameConfig.STUFFING_LIFE * 1.1, "size": randf_range(7.0, 10.0), "rot": randf() * TAU, "spin": randf_range(-9.0, 9.0), "color": color})
	world_rings.append({"pos": origin, "time": GameConfig.PICKUP_RING_SECONDS, "color": Color(1.0, 0.95, 0.9)})

func _update_stuffing(delta: float) -> void:
	for index in range(stuffing.size() - 1, -1, -1):
		var piece: Dictionary = stuffing[index]
		piece.time = float(piece.time) + delta
		if float(piece.time) >= float(piece.life):
			stuffing.remove_at(index)
			continue
		var fluff := str(piece.kind) == "fluff"
		var gravity := GameConfig.STUFFING_GRAVITY * (0.42 if fluff else 1.0)
		var airborne := float(piece.z) > 0.0 or float(piece.vz) > 0.0
		if airborne:
			piece.vz = float(piece.vz) - gravity * delta
			piece.z = float(piece.z) + float(piece.vz) * delta
			piece.rot = float(piece.rot) + float(piece.spin) * delta
			if fluff: piece.vel = Vector2(piece.vel) * (1.0 - minf(1.0, 1.8 * delta))
			if float(piece.z) <= 0.0:
				piece.z = 0.0
				# Rebota un poco (los alfileres más) y se queda en el suelo.
				piece.vz = -float(piece.vz) * (0.42 if str(piece.kind) == "pin" else 0.25)
				if float(piece.vz) < 60.0: piece.vz = 0.0
				piece.vel = Vector2(piece.vel) * 0.55
				piece.spin = float(piece.spin) * 0.4
		else:
			piece.vel = Vector2(piece.vel) * (1.0 - minf(1.0, 7.0 * delta))
		piece.pos = Vector2(piece.pos) + Vector2(piece.vel) * delta

func _draw_stuffing() -> void:
	for piece in stuffing:
		var fade := clampf((float(piece.life) - float(piece.time)) / 0.5, 0.0, 1.0)
		var ground: Vector2 = piece.pos
		var at := ground - Vector2(0.0, float(piece.z))
		var size := float(piece.size)
		if float(piece.z) > 2.0:
			draw_circle(ground, size * 0.7, Color(0, 0, 0, 0.18 * fade))
		match str(piece.kind):
			"fluff":
				var shrink := 0.6 + 0.4 * fade
				var tint: Color = piece.color
				for blob in 3:
					var offset := Vector2.from_angle(float(piece.rot) + blob * TAU / 3.0) * size * 0.45
					draw_circle(at + offset, size * 0.62 * shrink + 1.2, Color(0.25, 0.2, 0.3, 0.55 * fade))
				for blob in 3:
					var offset := Vector2.from_angle(float(piece.rot) + blob * TAU / 3.0) * size * 0.45
					draw_circle(at + offset, size * 0.62 * shrink, Color(tint, fade))
			"pin":
				var direction := Vector2.from_angle(float(piece.rot))
				var tip := at + direction * size * 0.5
				var head := at - direction * size * 0.5
				draw_line(tip, head, Color(0.1, 0.08, 0.12, 0.7 * fade), 3.5, true)
				draw_line(tip, head, Color(0.85, 0.87, 0.92, fade), 1.8, true)
				draw_circle(head, 3.6, Color(0.1, 0.08, 0.12, 0.7 * fade))
				draw_circle(head, 2.8, Color(piece.color, fade))
			"patch":
				var points := PackedVector2Array()
				for corner in 4:
					var radius := size * (1.0 if corner % 2 == 0 else 0.7)
					points.append(at + Vector2.from_angle(float(piece.rot) + corner * TAU / 4.0 + 0.3) * radius)
				var outline := points.duplicate()
				outline.append(points[0])
				draw_colored_polygon(points, Color(piece.color, fade))
				draw_polyline(outline, Color(0.1, 0.08, 0.12, 0.8 * fade), 1.6, true)
				draw_line(points[0].lerp(points[2], 0.25), points[0].lerp(points[2], 0.75), Color(1, 1, 1, 0.55 * fade), 1.2, true)

## Portal en el suelo: se abre, gira y se cierra mientras el muñeco sale de él.
func _draw_portals() -> void:
	for portal in portals:
		var t := float(portal.time) / GameConfig.PORTAL_SECONDS
		var open := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.7, 1.0, t))
		if open <= 0.01: continue
		var center: Vector2 = Vector2(portal.pos) + Vector2(0, 22)
		var radius := 40.0 * open
		var color: Color = portal.color
		var fill := PackedVector2Array()
		var inner := PackedVector2Array()
		for step in 32:
			var angle := step * TAU / 32.0
			fill.append(center + Vector2(cos(angle) * radius, sin(angle) * radius * 0.42))
			inner.append(center + Vector2(cos(angle) * radius * 0.62, sin(angle) * radius * 0.26))
		draw_colored_polygon(fill, Color("140a22", 0.92))
		draw_colored_polygon(inner, Color(color.lerp(Color("b98cff"), 0.5), 0.45))
		for arm in 3:
			var swirl := PackedVector2Array()
			for step in 14:
				var u := step / 13.0
				var angle := elapsed * 7.0 + arm * TAU / 3.0 + u * 2.6
				var r := radius * lerpf(1.0, 0.35, u)
				swirl.append(center + Vector2(cos(angle) * r, sin(angle) * r * 0.42))
			draw_polyline(swirl, Color(color.lightened(0.45), 0.9 * open), 2.5, true)
		draw_arc(center, radius, 0.0, TAU, 36, Color(color.lightened(0.3), open), 2.0, true)

## Anunciador: PRIMERA SANGRE, DOBLE BAJA, TRIPLE BAJA, MASACRE y REMONTADA.
func _track_kill_announce(killer: int, victim: int) -> void:
	if killer < 0 or killer == victim or killer >= players.size() or practice_mode: return
	var times: Array = kill_times.get(killer, [])
	times = times.filter(func(at: float) -> bool: return elapsed - at <= GameConfig.ANNOUNCE_MULTI_WINDOW)
	times.append(elapsed)
	kill_times[killer] = times
	if times.size() >= 4: _announce("ann_multi", killer)
	elif times.size() == 3: _announce("ann_triple", killer)
	elif times.size() == 2: _announce("ann_double", killer)
	elif not first_blood_done: _announce("ann_first_blood", killer)
	first_blood_done = true

func _track_comeback(leader: int) -> void:
	if state != "playing" or leader < 0 or players.size() < 2 or practice_mode: return
	var top := int(players[leader].score)
	for index in players.size():
		deficit_peak[index] = maxi(int(deficit_peak.get(index, 0)), top - int(players[index].score))
	if leader == last_leader_index or last_leader_index < 0: return
	# Solo si pasa a ir primero de verdad (sin empate) después de ir muy por detrás.
	for index in players.size():
		if index != leader and int(players[index].score) >= top: return
	# Una sola remontada por partida, y solo si de verdad iba muy por detrás (antes salía casi en cada cambio de líder).
	var needed := maxi(GameConfig.ANNOUNCE_COMEBACK_DEFICIT, int(ceil(top * GameConfig.ANNOUNCE_COMEBACK_RATIO)))
	if not comeback_done and int(deficit_peak.get(leader, 0)) >= needed and elapsed >= GameConfig.ANNOUNCE_COMEBACK_MIN_ELAPSED:
		comeback_done = true
		_announce("ann_comeback", leader)

func _announce(key: String, player_index: int, subtitle: String = "", subtitle_color: Color = Color.WHITE) -> void:
	var sub := subtitle
	var sub_color := subtitle_color
	if sub == "" and player_index >= 0 and player_index < players.size():
		sub = String(players[player_index].name)
		sub_color = Color(players[player_index].color).lightened(0.25)
	var entry := {"title": I18n.t(key), "sub": sub, "color": sub_color, "mine": player_index == local_player or player_index < 0}
	if announce_busy:
		if announce_queue.size() < 3: announce_queue.append(entry)
		return
	_show_announce(entry)

func _show_announce(entry: Dictionary) -> void:
	if not is_instance_valid(announce_layer):
		announce_layer = CanvasLayer.new()
		announce_layer.layer = 21
		Settings.scale_canvas_layer(announce_layer)
		add_child(announce_layer)
	announce_busy = true
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size = Vector2(1280, 120)
	box.position = Vector2(0, 104)   # encima de "TE HAN ELIMINADO" sin pisarlo
	box.pivot_offset = Vector2(640, 40)
	announce_layer.add_child(box)
	var title := Label.new()
	title.text = str(entry.title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(1280, 80)
	title.add_theme_font_override("font", ThemeBuilder.title_font(58))
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", GameConfig.EMBER)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color("0b0710"))
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.42, 0.17, 0.45))
	title.add_theme_constant_override("shadow_outline_size", 22)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	var sub := Label.new()
	sub.text = str(entry.sub)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 74)
	sub.size = Vector2(1280, 34)
	sub.add_theme_font_override("font", ThemeBuilder.font("Oswald-Bold.woff2"))
	sub.add_theme_font_size_override("font_size", 26)
	sub.add_theme_color_override("font_color", entry.color)
	sub.add_theme_constant_override("outline_size", 8)
	sub.add_theme_color_override("font_outline_color", Color("0b0710"))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sub)
	Sfx.play("announce", 1.0, 1.0 if bool(entry.mine) else 0.75)
	var tween := box.create_tween()
	if not Settings.reduce_motion:
		box.scale = Vector2.ONE * 2.6
		box.rotation = deg_to_rad(-7.0)
		box.modulate.a = 0.0
		tween.set_parallel(true)
		tween.tween_property(box, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(box, "rotation", 0.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(box, "modulate:a", 1.0, 0.08)
		tween.chain().tween_callback(func(): Fx.shake.emit(5.0 if bool(entry.mine) else 2.5))
		tween.chain().tween_property(box, "scale", Vector2.ONE * 1.05, 0.12)
		tween.chain().tween_property(box, "scale", Vector2.ONE, 0.12)
		tween.chain().tween_interval(GameConfig.ANNOUNCE_SECONDS - 0.75)
		tween.chain().tween_property(box, "position:y", box.position.y - 40.0, 0.3).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(box, "modulate:a", 0.0, 0.3)
		tween.chain().tween_callback(func(): _announce_done(box))
	else:
		tween.tween_interval(GameConfig.ANNOUNCE_SECONDS)
		tween.tween_callback(func(): _announce_done(box))

func _announce_done(box: Control) -> void:
	if is_instance_valid(box): box.queue_free()
	announce_busy = false
	if not announce_queue.is_empty(): _show_announce(announce_queue.pop_front())

## Últimos 10 s: aviso, reloj que late en rojo y borde rojo que late con él.
func _update_final_rush(time_label: Label) -> void:
	var rush := state == "playing" and mode == "voodoo" and remaining <= GameConfig.FINAL_RUSH_SECONDS and remaining > 0.0 and not practice_mode
	if rush and not final_rush_shown:
		final_rush_shown = true
		_announce("ann_final", -1, I18n.t("ann_final_sub"), GameConfig.GOLD)
	var beat := 0.0
	if rush:
		beat = exp(-(1.0 - fposmod(remaining, 1.0)) * 7.0)
	time_label.pivot_offset = time_label.size * 0.5
	time_label.scale = Vector2.ONE * (1.0 + (0.0 if Settings.reduce_motion else 0.22 * beat) + (0.08 if rush else 0.0))
	if rush: _set_label_color(time_label, GameConfig.HEART_COLOR.lerp(Color.WHITE, beat * 0.5))
	if rush_vignette == null or not is_instance_valid(rush_vignette):
		if not rush or hud_root == null: return
		rush_vignette = TextureRect.new()
		rush_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rush_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rush_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rush_vignette.stretch_mode = TextureRect.STRETCH_SCALE
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.74, 1.0])
		gradient.colors = PackedColorArray([Color(0.9, 0.1, 0.12, 0.0), Color(0.9, 0.1, 0.12, 0.0), Color(0.9, 0.08, 0.1, 0.85)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.08, 0.5)
		texture.width = 256
		texture.height = 144
		rush_vignette.texture = texture
		hud_root.add_child(rush_vignette)
		hud_root.move_child(rush_vignette, 0)
	var strength := 0.0 if Settings.reduce_flashes else GameConfig.FINAL_RUSH_VIGNETTE
	rush_vignette.modulate.a = (strength * (0.45 + 0.55 * beat)) if rush else 0.0
