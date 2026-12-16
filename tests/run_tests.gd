extends SceneTree

var failures := 0

func _initialize() -> void:
	_test_scoring()
	_test_drop_limits()
	_test_arena()
	_test_arena_physics()
	_test_player_foot_collision()
	_test_bot_pathfinding()
	_test_bot_dash_rate()
	_test_hazard_rules()
	_test_items()
	_test_spell_rules()
	_test_spell_projectiles()
	_test_nickname_rules()
	_test_safe_zone()
	_test_ranking()
	_test_match_sim()
	_test_settings_state()
	_test_history_i18n()
	_test_invite_codes()
	_test_quick_match()
	_test_skills()
	_test_new_characters()
	_test_corner_slide()
	if failures == 0:
		print("All VoodooCombo core tests passed")
		quit(0)
	else:
		push_error("%d test(s) failed" % failures)
		quit(1)

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("FAILED: " + label)

func _test_settings_state() -> void:
	var settings: Node = root.get_node_or_null("Settings")
	var i18n: Node = root.get_node_or_null("I18n")
	_check(settings != null and i18n != null, "settings and I18n autoloads are available to tests")
	if settings == null or i18n == null: return
	var old_language := str(i18n.get("language"))
	var old_flashes := bool(settings.get("reduce_flashes"))
	var old_vibration := bool(settings.get("vibration"))
	settings.set("reduce_flashes", not old_flashes)
	settings.set("vibration", not old_vibration)
	_check(str(i18n.get("language")) == old_language, "accessibility toggles do not change the selected language")
	# La escala de interfaz se quitó: siempre 1 y las capas sin transformar.
	_check(is_equal_approx(float(settings.get("ui_scale")), 1.0), "UI scale stays at 100%")
	var probe_layer := CanvasLayer.new()
	settings.call("scale_canvas_layer", probe_layer)
	_check(probe_layer.transform == Transform2D.IDENTITY, "canvas layers are not scaled")
	probe_layer.free()
	settings.set("reduce_flashes", old_flashes)
	settings.set("vibration", old_vibration)
	settings.call("save")

func _test_history_i18n() -> void:
	var i18n: Node = root.get_node_or_null("I18n")
	if i18n == null: return
	var old_language := str(i18n.get("language"))
	for language in ["es", "ca", "en"]:
		i18n.call("set_language", language)
		_check(str(i18n.call("t", "history_empty")) != "history_empty", "empty-history text is translated in " + language)
		for mode in GameConfig.MODES:
			_check(str(i18n.call("t", mode)) != mode, "history mode name is translated in " + language + ": " + mode)
	i18n.call("set_language", old_language)

# Partida rápida (15e): mismo modo → misma sala pública; otro modo → otra sala; CREAR SALA es privada.
func _test_quick_match() -> void:
	var directory := RoomDirectory.new()
	var version := GameConfig.NET_VERSION
	var private_room := directory.create(10, "Privado", "mago", {}, version, "voodoo")
	var first := directory.quick(11, "Uno", "trol", {}, version, "voodoo")
	var second := directory.quick(12, "Dos", "gnomo", {}, version, "voodoo")
	# Fase 20: de momento solo hay un modo (Voodoo Combo); pedir uno guardado acaba en la sala de Voodoo Combo.
	var hidden := directory.quick(13, "Tres", "nigro", {}, version, "greed")
	_check(not first.is_empty() and first.code != private_room.code and bool(first.public), "quick match never uses a private room")
	_check(second.code == first.code, "two quick players of the same mode share a room")
	_check(hidden.code == first.code if GameConfig.MODES.size() == 1 else hidden.code != first.code, "a mode that is not offered falls back to Voodoo Combo")
	_check(not directory.public_should_start(first), "a public room does not start before 30 s")
	directory.step(GameConfig.QUICK_AUTOSTART_SECONDS + 0.1)
	_check(directory.public_should_start(first), "a public room with 2 humans starts at 30 s")
	directory.start_public(first)
	_check(LobbyRules.all_ready(first) and int(first.bots) == GameConfig.ROOM_CAPACITY - 3, "starting a public room fills with bots and readies everyone")
	var alone_directory := RoomDirectory.new()
	var lonely := alone_directory.quick(14, "Cuatro", "mago", {}, version, "voodoo")
	alone_directory.step(GameConfig.QUICK_AUTOSTART_SECONDS + 0.1)
	_check(not alone_directory.public_should_start(lonely), "a public room with one human waits")
	lonely["start_now"] = true
	_check(alone_directory.public_should_start(lonely), "EMPEZAR CON BOTS starts a lonely public room")

func _test_invite_codes() -> void:
	_check(OnlineConfig.extract_code("voodoocombo://join/KWET7") == "KWET7", "desktop invite link extracts its room code")
	_check(OnlineConfig.invite_link("KWET7") == "voodoocombo://join/KWET7", "desktop invite link opens the native game")
	var decoded := InviteCode.decode(InviteCode.encode("KWET7", "192.168.1.42"))
	_check(decoded.get("room") == "KWET7" and decoded.get("ip") == "192.168.1.42" and int(decoded.get("port", 0)) == GameConfig.NET_PORT, "invite code encodes and decodes a default-port IPv4 address")
	var custom := InviteCode.decode(InviteCode.encode("AB234", "26.4.8.16", 8888))
	_check(custom.get("ip") == "26.4.8.16" and int(custom.get("port", 0)) == 8888, "invite code preserves VPN address and custom port")
	_check(InviteCode.decode("BAD-B2QX4MA").is_empty(), "invite code rejects a room code with the wrong length")
	var candidates := NetworkAddresses.candidates([
		{"name": "vEthernet (WSL)", "addresses": ["172.24.1.2"]},
		{"name": "Ethernet", "addresses": ["192.168.1.42"]},
		{"name": "Tailscale", "addresses": ["100.88.9.3"]}
	])
	_check(candidates.size() == 2 and candidates[0].ip == "100.88.9.3", "VPN addresses rank before LAN and virtual adapters are excluded")

func _test_scoring() -> void:
	_check(Scoring.multiplier(4) == 1 and Scoring.multiplier(5) == 2, "combo x2 threshold")
	_check(Scoring.multiplier(11) == 2 and Scoring.multiplier(12) == 3 and Scoring.multiplier(20) == 3, "combo x3 threshold and cap")
	_check(Scoring.coin_value(0, false, false) == 1, "base coin value")
	_check(Scoring.coin_value(5, false, false) == 2, "combo bonus value")
	_check(Scoring.coin_value(12, false, false) == 3, "high combo value")
	_check(Scoring.coin_value(5, true, false) == 3, "frenzy adds one point")
	_check(Scoring.coin_value(5, false, true) == 3, "ring adds one point")
	_check(Scoring.coin_value(12, true, true) == 5, "maximum coin value is five")
	_check(Scoring.coin_value(99, true, true) <= 5, "coin value never exceeds five")
	_check(Scoring.next_combo(7, 1.49) == 8 and Scoring.next_combo(7, 1.5) == 1, "combo timer")

func _test_drop_limits() -> void:
	_check(Scoring.dropped_coins(2, false, false) == 2, "cannot drop more than held")
	_check(Scoring.dropped_coins(40, false, false) == 10, "normal drop percent")
	_check(Scoring.dropped_coins(40, true, false) == 12, "crown drop cap")
	_check(Scoring.dropped_coins(20, false, true) == 8, "ring drop")

func _test_arena() -> void:
	for arena_id in GameConfig.ARENA_IDS:
		_check(ArenaGen.generate(41, "", arena_id).map_id == arena_id, "explicit arena selection: " + arena_id)
	for seed_value in range(1, 30):
		var arena := ArenaGen.generate(seed_value)
		_check(arena.biome == posmod(seed_value, 4), "biome from seed")
		_check(ArenaGen.is_arena_connected(arena.blocked), "arena connectivity")
		_check(arena.coins.size() == GameConfig.STARTING_COINS, "Voodoo starts with STARTING_COINS coins (in clusters)")
		_check(ArenaGen.generate(seed_value, arena.map_id).map_id != arena.map_id, "random arena avoids the previous map")
		for cell in arena.blocked:
			_check(arena.blocked.has(Vector2i(29 - cell.x, cell.y)), "horizontal obstacle symmetry")
			_check(arena.blocked.has(Vector2i(cell.x, 14 - cell.y)), "vertical obstacle symmetry")
		for i in range(arena.coins.size()):
			for j in range(i + 1, arena.coins.size()):
				_check(arena.coins[i].distance_to(arena.coins[j]) >= 35.0, "coin separation")

func _test_arena_physics() -> void:
	var obstacle: Array[Rect2] = [Rect2(100.0, 100.0, 40.0, 40.0)]
	var start := Vector2(78.0, 89.0)
	var slid := ArenaPhysics.move_circle(start, Vector2(12.0, 12.0), 22.0, obstacle)
	_check(slid.y > start.y and is_equal_approx(slid.x, start.x), "circle slides along obstacle")
	var separated := ArenaPhysics.separate_pair(Vector2(100.0, 100.0), Vector2(100.0, 100.0), 22.0, [])
	_check(separated[0].distance_to(separated[1]) >= 44.0, "overlapping players separate to collision diameter")

func _test_player_foot_collision() -> void:
	var obstacle: Array[Rect2] = [Rect2(100.0, 100.0, 40.0, 40.0)]
	var feet := Vector2(78.0, 100.0)
	for _frame in range(60):
		feet = ArenaPhysics.move_circle(feet, Vector2(2.0, 0.0), GameConfig.PLAYER_FOOT_RADIUS, obstacle)
	_check(feet.x > 80.0 and feet.x <= 86.1, "feet reach the obstacle before stopping")
	_check(feet.distance_to(Vector2(100.0, 100.0)) >= GameConfig.PLAYER_FOOT_RADIUS - 0.1, "feet circle does not penetrate obstacle")

func _test_bot_pathfinding() -> void:
	var blocked: Dictionary = {}
	var map_obstacles: Array[Dictionary] = []
	for y in range(8):
		blocked[Vector2i(5, y)] = true
		map_obstacles.append({"rect": [200, y * 40, 40, 40]})
	var arena := {"blocked": blocked, "obstacles": map_obstacles, "hazards": []}
	var goal := Vector2(300.0, 100.0)
	var path := BotBrain.find_path(Vector2(100.0, 100.0), goal, arena)
	_check(not path.is_empty(), "bot finds route around obstacle")
	var obstacle_rects: Array[Rect2] = []
	for cell in blocked:
		obstacle_rects.append(Rect2(Vector2(cell) * 40.0, Vector2.ONE * 40.0))
	var position := Vector2(100.0, 100.0)
	var path_index := 0
	for _frame in range(300):
		while path_index < path.size() and position.distance_to(path[path_index]) <= GameConfig.BOT_WAYPOINT_RADIUS:
			path_index += 1
		if path_index >= path.size() or position.distance_to(goal) < 28.0:
			break
		var direction: Vector2 = (path[path_index] - position).normalized()
		position = ArenaPhysics.move_circle(position, direction * GameConfig.PLAYER_SPEED / 60.0, GameConfig.PLAYER_RADIUS, obstacle_rects)
	_check(position.distance_to(goal) < 28.0, "bot reaches target behind obstacle within five seconds")

func _test_bot_dash_rate() -> void:
	var players: Array[Dictionary] = [
		{"pos": Vector2(300.0, 300.0), "is_bot": true, "dash_cd": 0.0, "dash_lock": 0.0, "bot_recent_hit": 0.0, "item": "", "stun": 0.0, "invuln": 0.0},
		{"pos": Vector2(330.0, 300.0), "is_bot": true, "dash_cd": 0.0, "dash_lock": 0.0, "bot_recent_hit": 0.0, "item": "", "stun": 0.0, "invuln": 0.0}
	]
	var decision_left := [0.0, 0.0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var dash_count := 0
	var team_dash_left := 0.0
	for _frame in range(600):
		team_dash_left = maxf(0.0, team_dash_left - 1.0 / 60.0)
		for i in range(players.size()):
			players[i].dash_cd = maxf(0.0, players[i].dash_cd - 1.0 / 60.0)
			players[i].bot_recent_hit = maxf(0.0, players[i].bot_recent_hit - 1.0 / 60.0)
			decision_left[i] -= 1.0 / 60.0
			if decision_left[i] <= 0.0 and team_dash_left <= 0.0:
				decision_left[i] = rng.randf_range(GameConfig.BOT_DECISION_MIN_SECONDS, GameConfig.BOT_DECISION_MAX_SECONDS)
				var target := BotBrain.choose_dash_target(players[i], players, i, [], rng)
				if target >= 0:
					dash_count += 1
					players[i].dash_cd = GameConfig.DASH_COOLDOWN
					players[i].bot_recent_hit = GameConfig.BOT_RECENT_HIT_LOCK_SECONDS
					team_dash_left = GameConfig.BOT_TEAM_DASH_INTERVAL
		var separated := ArenaPhysics.separate_pair(players[0].pos, players[1].pos, GameConfig.PLAYER_RADIUS, [])
		players[0].pos = separated[0]
		players[1].pos = separated[1]
	_check(dash_count <= 4, "nearby bots do not spam more than four dashes in ten seconds")
	_check(players[0].pos.distance_to(players[1].pos) >= GameConfig.PLAYER_RADIUS * 2.0, "nearby bots remain separated")

func _test_hazard_rules() -> void:
	_check(HazardRules.spike_state(0.0, 0.0, 2.0, 0.6, 1.0) == "down", "spikes stay down initially")
	_check(HazardRules.spike_state(2.3, 0.0, 2.0, 0.6, 1.0) == "warn", "spikes warn before rising")
	_check(HazardRules.spike_state(3.0, 0.0, 2.0, 0.6, 1.0) == "up", "spikes rise after warning")
	_check(HazardRules.steam_state(0.0, 4.0, 0.6, 0.5) == "warn", "steam starts with warning")
	_check(HazardRules.steam_state(0.7, 4.0, 0.6, 0.5) == "blast", "steam blast follows warning")
	_check(HazardRules.steam_state(1.2, 4.0, 0.6, 0.5) == "idle", "steam blast ends")
	_check(HazardRules.point_segment_distance(Vector2(5.0, 2.0), Vector2.ZERO, Vector2(10.0, 0.0)) == 2.0, "ray point-to-segment distance")
	_check(HazardRules.ray_hits(Vector2(5.0, 2.0), Vector2.ZERO, Vector2(10.0, 0.0), 2.0), "ray segment detects contact")
	_check(not HazardRules.ray_hits(Vector2(5.0, 3.0), Vector2.ZERO, Vector2(10.0, 0.0), 2.0), "ray segment rejects distant points")
	_check(HazardRules.drop_amount(40, 0.25, 3, 12) == 10, "hit drop percentage")
	_check(HazardRules.drop_amount(100, 0.4, 3, 12) == 12, "hit drop upper limit")
	_check(HazardRules.drop_amount(2, 0.25, 3, 12) == 2, "hit drop cannot exceed coins held")
	_check(HazardRules.drop_amount(0, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX) == 0, "trap cannot drop coins when empty")
	_check(HazardRules.drop_amount(1, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX) == 1, "trap drops only the one held coin")
	_check(HazardRules.drop_amount(10, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX) == 2, "trap minimum is two coins")
	_check(HazardRules.drop_amount(40, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX) == 6, "trap drops fifteen percent")
	_check(HazardRules.drop_amount(200, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX) == 10, "trap maximum is ten coins")
	var shielded := HazardRules.resolve_hit({"coins": 10, "score": 10, "item": "cloak", "item_time": 8.0, "invuln": 0.0, "combo": 5, "stun": 0.0, "hits": 0}, 0.25, 3, 12, 0.4)
	_check(shielded.blocked and shielded.victim.coins == 10 and shielded.victim.item == "", "cloak blocks and consumes a hit")
	var invulnerable := HazardRules.resolve_hit({"coins": 10, "item": "", "invuln": 1.0, "combo": 5, "stun": 0.0, "hits": 0}, 0.25, 3, 12, 0.4)
	_check(not invulnerable.applied and invulnerable.victim.coins == 10, "invulnerability blocks hits")
	var struck := HazardRules.resolve_hit({"coins": 40, "score": 40, "item": "", "invuln": 0.0, "combo": 7, "stun": 0.0, "hits": 0}, 0.25, 3, 12, 0.4)
	_check(struck.applied and struck.dropped == 10 and struck.victim.score == 30 and struck.victim.combo == 0 and struck.victim.stun == 0.4, "shared hit applies damage state")

func _test_items() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for place in ["first", "middle", "last"]:
		_check(ItemTable.probabilities_sum(place) == 100, "item probabilities sum to 100: " + place)

func _test_spell_rules() -> void:
	var held := {"item": "boots", "item_time": 0.0}
	_check(SpellRules.can_activate(held) and not SpellRules.is_active(held, "boots"), "picked-up spell waits for activation")
	var active := SpellRules.activate(held)
	_check(is_equal_approx(float(active.item_time), GameConfig.SPELL_BOOTS_SECONDS), "activating boots starts its duration")
	_check(not SpellRules.can_activate(active) and SpellRules.is_active(active, "boots"), "active spell cannot be activated twice")
	_check(SpellRules.duration("pin") == 0.0 and SpellRules.duration("frost") == 0.0, "instant spells have no duration")
	var inactive_cloak := HazardRules.resolve_hit({"coins": 10, "score": 10, "item": "cloak", "item_time": 0.0, "invuln": 0.0, "combo": 1, "stun": 0.0, "hits": 0}, 0.25, 3, 12, 0.4)
	_check(inactive_cloak.applied, "held cloak does not block before activation")

func _test_spell_projectiles() -> void:
	var sim := MatchSim.new()
	sim.setup({"seed":44,"mode":"voodoo","arena_id":"cienaga","players":[{"name":"A","is_bot":false},{"name":"B","is_bot":true}]})
	sim.coins.clear()
	sim.players[0].pos = Vector2(100,300)
	sim.players[0].look_dir = Vector2.RIGHT
	sim.players[0].item = "pin"
	sim.players[1].pos = Vector2(500,300)
	sim.player_hitbox_rects.clear()
	sim._use_spell(0)
	_check(sim.pin_projectiles.size() == 1, "pin spell creates a real projectile")
	var initial: Vector2 = sim.pin_projectiles[0].pos
	sim._update_pin_projectiles(0.1)
	_check(is_equal_approx(sim.pin_projectiles[0].pos.distance_to(initial), GameConfig.SPELL_PIN_SPEED * 0.1), "pin projectile travels at 700 px/s")
	_check((sim.snapshot().pin_projectiles as Array).size() == 1, "active pin projectile is included in the snapshot")
	sim.player_hitbox_rects.append(Rect2(250,250,20,100))
	sim._update_pin_projectiles(0.1)
	_check(sim.pin_projectiles.is_empty(), "pin projectile disappears when it hits an obstacle")

	var sheep_sim := MatchSim.new()
	sheep_sim.setup({"seed":45,"mode":"voodoo","arena_id":"cienaga","players":[{"name":"A","is_bot":false},{"name":"B","is_bot":true}]})
	sheep_sim.players[0].item = "sheep"
	sheep_sim.players[1].coins = 20
	sheep_sim.players[1].score = 20
	sheep_sim._use_spell(0)
	_check(sheep_sim.pending_sheep.size() == 1 and sheep_sim.players[1].item.is_empty(), "sheep curse travels before transforming its target")
	sheep_sim._update_pending_sheep(GameConfig.SPELL_SHEEP_TRAVEL_SECONDS)
	var sheep_snapshot: Dictionary = sheep_sim.snapshot()
	_check(sheep_snapshot.players[1].item == "sheep" and is_equal_approx(float(sheep_snapshot.players[1].item_time), GameConfig.SPELL_SHEEP_SECONDS), "sheep curse is present in the snapshot for three seconds")

func _test_nickname_rules() -> void:
	_check(NicknameRules.is_valid(" Ada ") and NicknameRules.normalize(" Ada ") == "Ada", "nickname trims outside spaces")
	_check(not NicknameRules.is_valid("AB") and not NicknameRules.is_valid("ABCDEFGHIJKLM"), "nickname length is limited to 3-12 characters")

func _test_safe_zone() -> void:
	_check(ZoneRules.safe_rect(GameConfig.ZONE_MAX_STEPS).size == Vector2(GameConfig.ZONE_FINAL_GRID_SIZE) * GameConfig.CELL_SIZE, "safe zone reaches 18 by 9 cells")
	_check(ZoneRules.step_for_remaining(30.0) == 0 and ZoneRules.step_for_remaining(25.0) == GameConfig.VOODOO_ZONE_STEP_SIZE, "the zone closes once, at 25 s")
	var drain := ZoneRules.advance_drain(GameConfig.ZONE_DRAIN_INTERVAL, 3.0, GameConfig.ZONE_DRAIN_INTERVAL)
	_check(int(drain.ticks) == 4, "outside player loses four coins in three seconds")

func _test_ranking() -> void:
	var players: Array[Dictionary] = [{"name": "A", "score": 10, "max_combo": 4}, {"name": "B", "score": 10, "max_combo": 9}]
	_check(MatchRanking.rank(players)[0].name == "B", "combo tie-break")

func _test_match_sim() -> void:
	var config := {
		"seed": 9182,
		"mode": "voodoo",
		"duration": 90.0,
		"players": [
			{"name": "A", "is_bot": true, "pos": Vector2(80.0, 80.0)},
			{"name": "B", "is_bot": true, "pos": Vector2(1120.0, 80.0)},
			{"name": "C", "is_bot": true, "pos": Vector2(80.0, 520.0)},
			{"name": "D", "is_bot": true, "pos": Vector2(1120.0, 520.0)}
		],
		"coins": [Vector2(120.0, 80.0), Vector2(1080.0, 80.0), Vector2(120.0, 520.0), Vector2(1080.0, 520.0)]
	}
	for arena_id in GameConfig.ARENA_IDS:
		config["arena_id"] = arena_id
		var first := _run_match_sim(config)
		var second := _run_match_sim(config)
		_check(first == second, "90-second MatchSim with four bots is deterministic: " + arena_id)
		_check(bool(first["finished"]) and float(first["remaining"]) == 0.0, "MatchSim completes a 90-second round: " + arena_id)

func _run_match_sim(config: Dictionary) -> Dictionary:
	var sim := MatchSim.new()
	sim.setup(config)
	var inputs: Array[Dictionary] = []
	for _frame in range(2700): sim.step(1.0 / 30.0, inputs)
	var result: Dictionary = sim.snapshot()
	result["events"] = sim.pop_events()
	return result

# Fase 17: habilidades por personaje.
func _skill_sim(character_a: String, character_b: String) -> MatchSim:
	var sim := MatchSim.new()
	sim.setup({"seed": 77, "mode": "voodoo", "arena_id": "cripta", "players": [
		{"name": "A", "character": character_a, "is_bot": false},
		{"name": "B", "character": character_b, "is_bot": false}]})
	sim.coins.clear()
	sim.chests.clear()
	sim.arena["hazards"] = []
	sim.hazard_runtime.clear()
	sim.player_hitbox_rects.clear()
	for player in sim.players:
		player.invuln = 0.0
		player.coins = 10
		player.score = 10
	sim.players[0].pos = Vector2(200.0, 200.0)
	sim.players[1].pos = Vector2(420.0, 200.0)
	return sim

# Fase 23: los 8 personajes nuevos y sus habilidades.
func _test_new_characters() -> void:
	var idle: Array[Dictionary] = [{}, {}]
	for character in GameConfig.CHARACTER_IDS:
		_check(SkillRules.kit(character).size() == 2 and SkillRules.KITS.has(character), "every character has two skills: " + character)
		for skill in SkillRules.kit(character): _check(SkillRules.COOLDOWNS.has(skill), "every skill has a cooldown: " + skill)
	# Carámbano: golpea y frena mucho.
	var ice := _skill_sim("bruja", "trol")
	ice.players[0].aim = Vector2(420.0, 200.0)
	ice._use_skill(0, 0)
	for _frame in 20: ice._update_skill_shots(1.0 / 30.0)
	_check(int(ice.players[1].hp) == GameConfig.PLAYER_HEARTS - 1 and float(ice.players[1].slow_mult) <= SkillRules.ICICLE_SLOW + 0.01, "icicle hits and slows")
	# Ventisca: frena al que está dentro y no quita corazones.
	var storm := _skill_sim("bruja", "trol")
	storm.players[0].aim = Vector2(380.0, 200.0)
	storm.players[1].pos = Vector2(380.0, 200.0)
	storm._use_skill(0, 1)
	storm._update_skill_zones(0.1)
	_check(float(storm.players[1].slow_mult) <= SkillRules.BLIZZARD_SLOW + 0.01 and int(storm.players[1].hp) == GameConfig.PLAYER_HEARTS, "blizzard slows without damage")
	# Garfio: trae al rival hacia ti.
	var hook := _skill_sim("pirata", "trol")
	hook.players[0].aim = Vector2(420.0, 200.0)
	hook._use_skill(0, 0)
	for _frame in 12: hook._update_skill_shots(1.0 / 30.0)
	for _frame in 10: hook.step(1.0 / 30.0, idle)
	_check(int(hook.players[1].hp) == GameConfig.PLAYER_HEARTS - 1 and float(hook.players[1].pos.x) < 330.0, "hook hits and pulls the rival closer")
	# Barril: explota al caer.
	var barrel := _skill_sim("pirata", "trol")
	barrel.players[0].aim = Vector2(420.0, 200.0)
	barrel._use_skill(0, 1)
	barrel._update_skill_zones(SkillRules.BARREL_FLIGHT_SECONDS + 0.01)
	_check(int(barrel.players[1].hp) == GameConfig.PLAYER_HEARTS - 1, "barrel explodes on landing")
	# Bandada: tres cuervos en abanico.
	var crows := _skill_sim("calabaza", "trol")
	crows.players[0].aim = Vector2(420.0, 200.0)
	crows._use_skill(0, 0)
	_check(crows.skill_shots.size() == SkillRules.CROWS_COUNT, "crows throws three shots")
	# Calabaza: se arma y estalla al pisarla.
	var pumpkin := _skill_sim("calabaza", "trol")
	pumpkin.players[0].aim = Vector2(330.0, 200.0)
	pumpkin.players[1].pos = Vector2(600.0, 200.0)
	pumpkin._use_skill(0, 1)
	pumpkin._update_skill_zones(SkillRules.PUMPKIN_ARM_SECONDS + 0.05)
	pumpkin.players[1].pos = Vector2(330.0, 200.0)
	pumpkin._update_skill_zones(0.02)
	_check(int(pumpkin.players[1].hp) == GameConfig.PLAYER_HEARTS - 1 and float(pumpkin.players[1].slow_left) > 0.0, "pumpkin trap explodes and slows")
	# Mordisco: roba doblones directamente.
	var bite := _skill_sim("rata", "trol")
	bite.players[1].pos = Vector2(330.0, 200.0)
	bite.players[0].aim = Vector2(330.0, 200.0)
	bite._use_skill(0, 0)
	_check(int(bite.players[0].coins) == 10 + SkillRules.BITE_STEAL and int(bite.players[1].coins) == 10 - SkillRules.BITE_STEAL, "bite steals two coins")
	# Humo: invisible y frena a los de dentro.
	var smoke := _skill_sim("rata", "trol")
	smoke.players[1].pos = Vector2(260.0, 200.0)
	smoke._use_skill(0, 1)
	smoke._update_skill_zones(0.1)
	_check(float(smoke.players[0].invisible_left) > 0.0 and float(smoke.players[1].slow_left) > 0.0, "smoke makes you invisible and slows others")
	# Estocada: golpe largo y estrecho.
	var thrust := _skill_sim("caballero", "trol")
	thrust.players[1].pos = Vector2(300.0, 200.0)
	thrust.players[0].aim = Vector2(400.0, 200.0)
	thrust._use_skill(0, 0)
	_check(int(thrust.players[1].hp) == GameConfig.PLAYER_HEARTS - 1, "thrust hits in a line")
	# Embestida: arrolla al primero que pilla.
	var charge := _skill_sim("caballero", "trol")
	charge.players[1].pos = Vector2(360.0, 200.0)
	charge.players[0].aim = Vector2(420.0, 200.0)
	charge._use_skill(0, 1)
	for _frame in 14: charge.step(1.0 / 30.0, idle)
	_check(int(charge.players[1].hp) == GameConfig.PLAYER_HEARTS - 1 and float(charge.players[0].charge_left) == 0.0, "charge runs over the first rival")
	# Esporas: un corazón al que la cruza (una vez).
	var spores := _skill_sim("seta", "trol")
	spores.players[1].pos = Vector2(380.0, 200.0)
	spores.players[0].aim = Vector2(380.0, 200.0)
	spores._use_skill(0, 0)
	for _frame in 30: spores._update_skill_zones(1.0 / 30.0)
	_check(int(spores.players[1].hp) == GameConfig.PLAYER_HEARTS - 1, "spores take one heart only once")
	# Seta: cura 1 corazón al que le falta.
	var shroom := _skill_sim("seta", "trol")
	shroom.players[0].hp = GameConfig.PLAYER_HEARTS - 1
	shroom.players[0].aim = Vector2(200.0, 200.0)
	shroom._use_skill(0, 1)
	shroom._update_skill_zones(0.02)
	_check(int(shroom.players[0].hp) == GameConfig.PLAYER_HEARTS, "mushroom heals one heart")
	# Mordisco vampírico: si quita un corazón, te cura uno.
	var fang := _skill_sim("vampiro", "trol")
	fang.players[0].hp = GameConfig.PLAYER_HEARTS - 1
	fang.players[1].pos = Vector2(260.0, 200.0)
	fang.players[0].aim = Vector2(300.0, 200.0)
	fang._use_skill(0, 0)
	_check(int(fang.players[1].hp) == GameConfig.PLAYER_HEARTS - 1 and int(fang.players[0].hp) == GameConfig.PLAYER_HEARTS, "vampire bite heals on hit")
	# Murciélagos: viaja y no le dan.
	var bats := _skill_sim("vampiro", "trol")
	bats.players[0].aim = Vector2(400.0, 300.0)
	bats._use_skill(0, 1)
	_check(Vector2(bats.players[0].pos).distance_to(Vector2(200.0, 200.0)) > 150.0 and float(bats.players[0].invuln) > 0.0, "bats travel and give invulnerability")
	# Tridente: atraviesa a todos en línea.
	var trident := MatchSim.new()
	trident.setup({"seed": 77, "mode": "voodoo", "arena_id": "cripta", "players": [
		{"name": "A", "character": "diablo", "is_bot": false}, {"name": "B", "character": "trol", "is_bot": false}, {"name": "C", "character": "gnomo", "is_bot": false}]})
	trident.coins.clear()
	trident.arena["hazards"] = []
	trident.hazard_runtime.clear()
	trident.player_hitbox_rects.clear()
	for player in trident.players: player.invuln = 0.0
	trident.players[0].pos = Vector2(200.0, 200.0)
	trident.players[1].pos = Vector2(320.0, 200.0)
	trident.players[2].pos = Vector2(440.0, 200.0)
	trident.players[0].aim = Vector2(600.0, 200.0)
	trident._use_skill(0, 0)
	for _frame in 24: trident._update_skill_shots(1.0 / 30.0)
	_check(int(trident.players[1].hp) == GameConfig.PLAYER_HEARTS - 1 and int(trident.players[2].hp) == GameConfig.PLAYER_HEARTS - 1, "trident pierces through everyone")
	# Rastro de fuego: corre más y deja fuego que quema.
	var fire := _skill_sim("diablo", "trol")
	fire.players[1].pos = Vector2(300.0, 200.0)
	fire._use_skill(0, 1)
	_check(float(fire.players[0].slow_mult) > 1.0, "fire trail makes you faster")
	var move_right: Array[Dictionary] = [{"move": Vector2.RIGHT}, {}]
	for _frame in 20: fire.step(1.0 / 30.0, move_right)
	var fires := 0
	for zone in fire.skill_zones: if String(zone.kind) == "fire": fires += 1
	_check(fires >= 3, "fire trail leaves fire behind")
	# Lluvia de doblones a mitad de partida (una sola vez) y muñeco de práctica quieto.
	var rain := MatchSim.new()
	rain.setup({"seed": 5, "mode": "voodoo", "arena_id": "cripta", "duration": 90, "players": [{"name": "A", "character": "mago", "is_bot": false}, {"name": "B", "character": "trol", "is_bot": true, "dummy": true}]})
	var coins_before := rain.coins.size()
	var dummy_start: Vector2 = rain.players[1].pos
	var rain_events := 0
	for _frame in int(46.0 * 30.0):
		rain.step(1.0 / 30.0, idle)
		for event in rain.pop_events(): if str(event.get("type", "")) == "midgame_rain": rain_events += 1
	_check(rain_events == 1 and rain.coins.size() >= coins_before, "coin rain happens once at half time")
	_check(Vector2(rain.players[1].pos).distance_to(dummy_start) < 5.0, "the practice dummy stays still")
	print("fase 23: %d personajes, fuegos %d, gancho x=%.0f" % [GameConfig.CHARACTER_IDS.size(), fires, float(hook.players[1].pos.x)])

func _test_skills() -> void:
	# El dash ya no golpea: atravesar a un rival no le quita doblones a nadie.
	var dash_sim := _skill_sim("mago", "trol")
	dash_sim.players[1].pos = Vector2(250.0, 200.0)
	dash_sim.players[0].look_dir = Vector2.RIGHT
	dash_sim._start_dash(0)
	var no_inputs: Array[Dictionary] = [{}, {}]
	for _frame in 12: dash_sim.step(1.0 / 30.0, no_inputs)
	_check(int(dash_sim.players[0].coins) == 10 and int(dash_sim.players[1].coins) == 10, "dash does not take coins from anyone")

	# La bola de brasa del mago golpea y tira doblones.
	var ember_sim := _skill_sim("mago", "trol")
	ember_sim.players[0].aim = Vector2(420.0, 200.0)
	ember_sim._use_skill(0, 0)
	_check(ember_sim.skill_shots.size() == 1, "ember ball is a real projectile")
	for _frame in 20: ember_sim._update_skill_shots(1.0 / 30.0)
	_check(int(ember_sim.players[1].hp) == GameConfig.PLAYER_HEARTS - 1 and int(ember_sim.players[1].coins) == 10, "ember ball hits and takes one heart (fase 19)")
	# Fase 21: el golpe empuja hacia donde iba la bola.
	var before_push: Vector2 = ember_sim.players[1].pos
	for _frame in 12: ember_sim.step(1.0 / 30.0, [{}, {}] as Array[Dictionary])
	_check(float(ember_sim.players[1].pos.x) - before_push.x > SkillRules.EMBER_PUSH * 0.6, "a skill hit pushes the victim (fase 21)")

	# Fase 19: la fosa quita un corazón y deja atrapado.
	var pit_sim := _skill_sim("nigro", "gnomo")
	pit_sim.players[1].pos = Vector2(300.0, 200.0)
	pit_sim.players[0].aim = Vector2(300.0, 200.0)
	pit_sim._use_skill(0, 1)
	pit_sim._update_skill_zones(SkillRules.PIT_WARN_SECONDS + 0.01)
	_check(int(pit_sim.players[1].hp) == GameConfig.PLAYER_HEARTS - 1 and float(pit_sim.players[1].rooted_left) > 0.0, "soul pit takes a heart and roots")

	# Fase 19: tres golpes y mueres, sueltas los doblones, la baja da puntos y vuelves a los 3 s.
	var kill_sim := _skill_sim("mago", "trol")
	for hit in GameConfig.PLAYER_HEARTS:
		kill_sim.players[1].invuln = 0.0
		kill_sim._apply_hit(1, 0, 0.0, 0, 0, 0.0, "skill_ember")
	_check(bool(kill_sim.players[1].ghost) and int(kill_sim.players[1].coins) == 0, "three hits kill and the victim drops every coin")
	_check(int(kill_sim.players[0].kills) == 1 and int(kill_sim.players[0].score) == 10 + GameConfig.KILL_POINTS, "a kill gives KILL_POINTS")
	var dropped_value := 0
	for coin in kill_sim.coins: dropped_value += int(coin.get("value", 0))
	_check(dropped_value == 10 and kill_sim.coins.size() <= GameConfig.DEATH_DROP_MAX_COINS, "the dropped coins are worth exactly what the victim carried")
	var idle: Array[Dictionary] = [{}, {}]
	for _frame in int(GameConfig.RESPAWN_SECONDS * 30.0) + 2: kill_sim.step(1.0 / 30.0, idle)
	_check(not bool(kill_sim.players[1].ghost) and int(kill_sim.players[1].hp) == GameConfig.PLAYER_HEARTS, "the victim respawns with full hearts")

	# Fase 19: en Codicia vuelves junto al cofre de tu equipo.
	var greed_sim := MatchSim.new()
	greed_sim.setup({"seed": 5, "mode": "greed", "arena_id": "cripta", "players": [
		{"name": "A", "character": "mago", "is_bot": false}, {"name": "B", "character": "trol", "is_bot": false},
		{"name": "C", "character": "gnomo", "is_bot": false}, {"name": "D", "character": "nigro", "is_bot": false}]})
	var home: Vector2 = greed_sim.arena.spawns[2]
	greed_sim.players[2].pos = Vector2(600.0, 200.0)
	for hit in GameConfig.PLAYER_HEARTS:
		greed_sim.players[2].invuln = 0.0
		greed_sim._apply_hit(2, 1, 0.0, 0, 0, 0.0, "skill_ember")
	greed_sim._respawn(2)
	_check(Vector2(greed_sim.players[2].pos).distance_to(home) < 1.0, "greed respawns next to your team chest")

	# La llave del gnomo vuelve y trae los doblones que ha tocado.
	var wrench_sim := _skill_sim("gnomo", "trol")
	wrench_sim.players[1].pos = Vector2(200.0, 500.0)
	wrench_sim.coins.append({"pos": Vector2(330.0, 200.0), "owner": -1, "lock": 0.0, "phase": 0.0})
	wrench_sim.players[0].aim = Vector2(600.0, 200.0)
	wrench_sim._use_skill(0, 0)
	for _frame in 120:
		if wrench_sim.skill_shots.is_empty(): break
		wrench_sim._update_skill_shots(1.0 / 30.0)
	_check(wrench_sim.skill_shots.is_empty(), "wrench comes back to the gnome")
	_check(not wrench_sim.coins.is_empty() and Vector2(wrench_sim.coins[0].pos).distance_to(wrench_sim.players[0].pos) < 1.0, "wrench brings the coin it touched back to the gnome")

	# Como mucho 2 minas por gnomo: la tercera quita la más vieja.
	var mine_sim := _skill_sim("gnomo", "trol")
	for attempt in 3:
		mine_sim.players[0].aim = Vector2(260.0 + attempt * 40.0, 300.0)
		mine_sim.players[0].s2_cd = 0.0
		mine_sim._use_skill(0, 1)
	var mines := 0
	for zone in mine_sim.skill_zones:
		if String(zone.kind) == "mine" and int(zone.owner) == 0: mines += 1
	_check(mines == SkillRules.MINE_MAX and SkillRules.MINE_MAX == 2, "a gnome has at most 2 mines")


# Pulido: rozar la esquina de un obstáculo te desliza alrededor; empujar contra el centro de una pared no.
func _test_corner_slide() -> void:
	var box := Rect2(100.0, 100.0, 100.0, 100.0)
	var pos := Vector2(80.0, 95.0)
	for i in 40: pos = ArenaPhysics.move_circle(pos, Vector2(4.6, 0.0), 14.0, [box])
	_check(pos.x > 110.0, "rozando la esquina el muñeco rodea el obstáculo (x=%.1f)" % pos.x)
	var wall := Vector2(80.0, 150.0)
	for i in 20: wall = ArenaPhysics.move_circle(wall, Vector2(4.6, 0.0), 14.0, [box])
	_check(absf(wall.y - 150.0) < 0.01 and wall.x < 100.0, "contra el centro de la pared se queda quieto")
