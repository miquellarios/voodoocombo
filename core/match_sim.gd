class_name MatchSim
extends RefCounted

const OFFSET := Vector2(40, 60)
var mode := "voodoo"
var elapsed := 0.0
var remaining := 90.0
var seed_value := 0
var arena: Dictionary = {}
var safe_zone_step := 0
var safe_zone_warning_step := 0
var chest_fade_alpha: Array[float] = []
var obstacle_rects: Array[Rect2] = []
var player_hitbox_rects: Array[Rect2] = []
var hazard_runtime: Array[Dictionary] = []
var players: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var pin_projectiles: Array[Dictionary] = []
var pending_sheep: Array[Dictionary] = []
var next_pin_id := 1
# Fase 17: proyectiles de las habilidades (bola de brasa, calavera, llave) y efectos en el suelo (mina, fosa, bomba).
var skill_shots: Array[Dictionary] = []
var skill_zones: Array[Dictionary] = []
var next_shot_id := 1
var bots_skill_global_left := 0.0
var chests: Array[Vector2] = []
var opened_chests: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var roll_time := 0.0
var roll_player := -1
var roll_result := ""
var frenzy_notified := false
var midgame_done := false      # fase 23: lluvia de doblones a mitad de partida
var practice := false          # fase 23: campo de práctica (muñeco quieto, sin zona ni eventos)
var bot_level := "normal"      # fase 23: easy, normal o hard
var bots_dash_global_left := 0.0
var events: Array[Dictionary] = []
var current_inputs: Array[Dictionary] = []
var finished := false
var achievements := MatchAchievements.new()
var halfway_recorded := false
var initial_duration := 90.0
var challenges: Array[String] = []
var round_config: Dictionary = {}
var round_number := 1
var round_wait := 0.0
var sudden_death := false
var team_scores: Array[int] = [0,0]

func setup(config: Dictionary) -> void:
	round_config = config.duplicate(true)
	round_number = 1
	round_wait = 0.0
	sudden_death = false
	seed_value = int(config.get("seed", 1))
	rng.seed = seed_value
	mode = str(config.get("mode", "voodoo"))
	arena = ArenaGen.generate(seed_value, str(config.get("previous_arena", "")), str(config.get("arena_id", "")), GameConfig.TEAM_STARTING_COINS if mode == "greed" else GameConfig.STARTING_COINS, 1 if mode == "greed" else GameConfig.COIN_CLUSTER_SIZE)
	team_scores = [0,0]
	obstacle_rects = _get_obstacle_rects(arena.get("obstacles", []))
	player_hitbox_rects = _get_obstacle_hitboxes(arena.get("obstacles", []))
	players.clear()
	coins.clear()
	pin_projectiles.clear()
	pending_sheep.clear()
	next_pin_id = 1
	skill_shots.clear()
	skill_zones.clear()
	next_shot_id = 1
	bots_skill_global_left = 0.0
	chests.clear()
	opened_chests.clear()
	chest_fade_alpha.clear()
	events.clear()
	current_inputs.clear()
	elapsed = 0.0
	remaining = float(config.get("duration", GameConfig.MATCH_SECONDS))
	finished = false
	halfway_recorded = false
	initial_duration = remaining
	frenzy_notified = false
	midgame_done = false
	practice = bool(config.get("practice", false))
	bot_level = str(config.get("bot_level", "normal")) if str(config.get("bot_level", "normal")) in GameConfig.BOT_LEVELS else "normal"
	bots_dash_global_left = 0.0
	roll_time = 0.0
	roll_player = -1
	roll_result = ""
	safe_zone_step = 0
	safe_zone_warning_step = 0
	_initialize_hazard_runtime()
	var roster: Array = config.get("players", [])
	var names: Array = ["Jugador", "Mordisquitos", "Conde Costura", "Dama del Pantano"]
	var characters: Array = ["mago", "trol", "gnomo", "nigro"]
	var sprite_colors: Array = ["coral", "azul", "lima", "hueso"]
	for i in range(mini(4, roster.size())):
		var entry: Dictionary = roster[i]
		names[i] = str(entry.get("name", names[i]))
		characters[i] = str(entry.get("character", characters[i]))
		players.append({"name": names[i], "character": characters[i], "sprite_color": sprite_colors[i], "pos": arena.spawns[i], "vel": Vector2.ZERO, "color": GameConfig.COLORS[i], "shape": GameConfig.SHAPES[i], "coins": 0, "score": 0, "collected": 0, "combo": 0, "max_combo": 0, "last_pickup": -10.0, "dash_left": 0.0, "dash_cd": 0.0, "dash_dir": Vector2.RIGHT, "look_dir": Vector2.RIGHT, "stun": 0.0, "frozen_left": 0.0, "invuln": 0.0, "item": "", "item_time": 0.0, "stolen": 0, "dashes": 0, "sheep": 0, "hits": 0, "is_bot": i > 0, "dash_lock": 0.0, "recoil_left": 0.0, "recoil_dir": Vector2.ZERO, "bump_cd": 0.0, "rooted_left": 0.0, "hazard_cooldowns": {}, "bot_repath_left": 0.0, "bot_path": [], "bot_path_index": 0, "bot_goal": Vector2.ZERO, "bot_stuck_left": 0.0, "bot_stuck_position": arena.spawns[i], "bot_escape_left": 0.0, "bot_escape_direction": Vector2.ZERO, "bot_action_left": 0.5, "bot_dash_target": -1, "bot_recent_hit": 0.0, "bot_ignored_peer": -1, "zone_drain_left": GameConfig.ZONE_DRAIN_INTERVAL})
		players[i].is_bot = bool(entry.get("is_bot", i > 0))
		players[i]["dummy"] = bool(entry.get("dummy", false))
		players[i]["peer_id"] = int(entry.get("peer_id", i + 1))
		players[i]["cosmetics"] = entry.get("cosmetics", {}).duplicate(true)
		players[i]["team"] = clampi(int(entry.get("team", i / 2)),0,1)
		players[i]["deposit_left"] = 0.0
		players[i]["deposited"] = 0
		players[i]["s1_cd"] = 0.0
		players[i]["s2_cd"] = 0.0
		players[i]["aim"] = Vector2(arena.spawns[i]) + Vector2(200, 0)
		players[i]["cast_left"] = 0.0
		players[i]["cast_dir"] = Vector2.RIGHT
		players[i]["slow_left"] = 0.0
		players[i]["slow_mult"] = 1.0
		players[i]["bot_skill_left"] = rng.randf_range(1.2, 2.2)
		players[i]["bot_dodge_left"] = 0.0
		if mode == "greed":
			players[i].sprite_color = ["coral","azul"][players[i].team]
			players[i].color = GameConfig.COLORS[players[i].team]
	for coin_pos in arena.coins:
		coins.append({"pos": coin_pos, "owner": -1, "lock": 0.0, "phase": rng.randf_range(0.0, TAU)})
	achievements.setup(players.size())
	challenges = ChallengeRules.choose(rng, mode)
	for player in players:
		player["medals"] = []
		player["challenges_done"] = []
		player["spells_used"] = 0
		player["pickups"] = 0
		player["challenge_xp"] = 0
		player["lives"] = GameConfig.SURVIVAL_LIVES
		player["ghost"] = false
		player["round_wins"] = 0
		player["life_drain"] = GameConfig.SURVIVAL_DRAIN_SECONDS
		# Fase 19: corazones, bajas y muertes.
		player["hp"] = GameConfig.PLAYER_HEARTS
		player["kills"] = 0
		player["deaths"] = 0
		player["dead_left"] = 0.0
		player["last_attacker"] = -1
		player["last_hit_at"] = -100.0
		player["zone_drain_left"] = GameConfig.ZONE_DAMAGE_SECONDS
	if mode == "survival":
		coins.clear()
		remaining = GameConfig.SURVIVAL_ROUND_SECONDS

func step(delta: float, inputs: Array[Dictionary]) -> void:
	if finished or delta <= 0.0 or players.is_empty(): return
	if round_wait > 0:
		round_wait = maxf(0, round_wait - delta)
		if round_wait == 0: _next_round()
		return
	var event_start := events.size()
	current_inputs = inputs.duplicate(true)
	if not sudden_death: delta = minf(delta, remaining)
	for index in players.size():
		if bool(players[index].ghost) and not bool(players[index].get("disconnected", false)) and float(players[index].get("dead_left", 0.0)) <= 0.0:
			players[index].pos += _input_move(index) * GameConfig.PLAYER_SPEED * GameConfig.SURVIVAL_GHOST_SPEED * delta
			players[index].pos = players[index].pos.clamp(Vector2.ZERO, GameConfig.ARENA_SIZE)
	for index in range(players.size()):
		if bool(players[index].get("disconnected", false)) or bool(players[index].get("ghost", false)): continue
		if bool(players[index].is_bot): continue
		var entry: Dictionary = current_inputs[index] if index < current_inputs.size() else {}
		var aim: Variant = entry.get("aim", null)
		if aim is Vector2 and (aim as Vector2).is_finite(): players[index].aim = (aim as Vector2).clamp(Vector2(-200, -200), GameConfig.ARENA_SIZE + Vector2(200, 200))
		if bool(entry.get("dash", false)): _start_dash(index)
		if bool(entry.get("spell", false)): _use_spell(index)
		if bool(entry.get("skill1", false)): _use_skill(index, 0)
		if bool(entry.get("skill2", false)): _use_skill(index, 1)
	bots_dash_global_left = maxf(0.0, bots_dash_global_left - delta)
	bots_skill_global_left = maxf(0.0, bots_skill_global_left - delta)
	elapsed += delta
	remaining = maxf(0.0, remaining - delta)
	if not midgame_done and not practice and mode == "voodoo" and initial_duration >= 60.0 and remaining <= GameConfig.MIDGAME_EVENT_REMAINING:
		midgame_done = true
		_midgame_rain()
	if not frenzy_notified and mode in ["voodoo","greed"] and remaining <= GameConfig.FRENZY_SECONDS:
		frenzy_notified = true
		events.append({"type": "frenzy_started"})
		_pop(_message("frenzy"), Vector2(640, 150), GameConfig.GOLD)
		_tone(520.0, 0.35)
	var target := GameConfig.FRENZY_COIN_TARGET if remaining <= GameConfig.FRENZY_SECONDS else GameConfig.COIN_RESPAWN_THRESHOLD
	if mode == "voodoo" and int(elapsed / GameConfig.COIN_RESPAWN_INTERVAL) != int((elapsed - delta) / GameConfig.COIN_RESPAWN_INTERVAL) and coins.size() < target: _spawn_coin_cluster(GameConfig.COIN_CLUSTER_SIZE)
	if mode == "greed" and coins.size() < GameConfig.TEAM_RESPAWN_THRESHOLD and int(elapsed / GameConfig.TEAM_RESPAWN_SECONDS) != int((elapsed - delta) / GameConfig.TEAM_RESPAWN_SECONDS): _spawn_coin()
	for coin in coins: coin.lock = maxf(0.0, coin.lock - delta)
	if _uses_hearts(): _update_dead(delta)
	_update_opened_chests(delta)
	var chest_interval := GameConfig.SURVIVAL_CHEST_SECONDS if mode == "survival" else GameConfig.CHEST_SPAWN_SECONDS
	if int(elapsed / chest_interval) != int((elapsed - delta) / chest_interval) and chests.size() < GameConfig.CHEST_MAX:
		chests.append(_random_position_in_safe_zone())
		chest_fade_alpha.append(1.0)
	for index in range(players.size()):
		if bool(players[index].get("disconnected", false)) or bool(players[index].get("ghost", false)): continue
		var frozen_before := float(players[index].get("frozen_left", 0.0))
		players[index].frozen_left = maxf(0.0, frozen_before - delta)
		if frozen_before > 0.0 and players[index].frozen_left <= 0.0:
			events.append({"type":"frost_ended","player":index,"pos":players[index].pos})
		if bool(players[index].is_bot): _update_bot(index, delta)
		else: _update_player(index, delta)
	_update_pin_projectiles(delta)
	_update_special_moves(delta)
	_update_skill_shots(delta)
	_update_skill_zones(delta)
	_update_pending_sheep(delta)
	_update_arena_hazards(delta)
	_separate_players()
	_update_safe_zone(delta)
	_vacuum_coins(delta)
	_update_pickups()
	if mode == "greed": _deposit(delta)
	_update_roll(delta)
	if not halfway_recorded and remaining <= initial_duration * 0.5:
		halfway_recorded = true
		var order := _score_order()
		if not order.is_empty(): players[order.back()]["last_at_half"] = true
	_count_fun_stats(events.slice(event_start))
	events.append_array(achievements.update(players, events.slice(event_start), elapsed))
	for event: Dictionary in events.slice(event_start):
		if event.type == "item_used": players[int(event.player)].spells_used += 1
		if event.type == "coin_taken": players[int(event.player)].pickups += 1
	for index in players.size():
		var completed := ChallengeRules.completed(players[index], challenges)
		for id in completed:
			if not id in players[index].challenges_done: events.append({"type":"challenge","player":index,"challenge":id})
		players[index].challenges_done = completed
		players[index].challenge_xp = ChallengeRules.bonus(completed)
	if mode == "survival": _check_survival_round()
	elif remaining <= 0.000001:
		remaining = 0.0
		_finish_match()

func snapshot() -> Dictionary:
	var result: Dictionary = {}
	for key in ["mode","elapsed","remaining","seed_value","arena","safe_zone_step","safe_zone_warning_step","chest_fade_alpha","obstacle_rects","player_hitbox_rects","hazard_runtime","players","coins","pin_projectiles","skill_shots","skill_zones","pending_sheep","chests","opened_chests","roll_time","roll_player","roll_result","frenzy_notified","bots_dash_global_left"]:
		var value: Variant = get(key)
		result[key] = value.duplicate(true) if value is Array or value is Dictionary else value
	result["finished"] = finished
	result["challenges"] = challenges.duplicate()
	result["round_number"] = round_number
	result["round_wait"] = round_wait
	result["sudden_death"] = sudden_death
	result["team_scores"] = team_scores.duplicate()
	return result

func pop_events() -> Array[Dictionary]:
	var result := events.duplicate(true)
	events.clear()
	return result

func _input_move(index: int) -> Vector2:
	if index >= current_inputs.size(): return Vector2.ZERO
	var move: Variant = current_inputs[index].get("move", Vector2.ZERO)
	return (move as Vector2).limit_length() if move is Vector2 and move.is_finite() else Vector2.ZERO

func disconnect_player(peer_id: int) -> void:
	for player: Dictionary in players:
		if int(player.peer_id) == peer_id:
			events.append({"type": "player_left", "peer_id": peer_id, "pos": player.pos})
			player["disconnected"] = true
			player.pos = Vector2(-10000, -10000)
			player.vel = Vector2.ZERO
	var humans: Array[Dictionary] = []
	for player in players:
		if not bool(player.is_bot) and not bool(player.get("disconnected", false)): humans.append(player)
	if humans.size() == 1:
		_finish_match(int(humans[0].peer_id))

func _finish_match(winner_peer: int = 0) -> void:
	if finished: return
	finished = true
	var active: Array[Dictionary] = players.filter(func(player: Dictionary): return not bool(player.get("disconnected", false)))
	var ranking := MatchRanking.rank(active)
	if mode == "survival":
		ranking.sort_custom(func(a: Dictionary,b: Dictionary): return int(a.round_wins) > int(b.round_wins) if a.round_wins != b.round_wins else int(a.lives) > int(b.lives))
	elif mode == "greed":
		ranking.sort_custom(func(a: Dictionary,b: Dictionary):
			if team_scores[int(a.team)] != team_scores[int(b.team)]: return team_scores[int(a.team)] > team_scores[int(b.team)]
			return int(a.team) < int(b.team) if a.team != b.team else int(a.deposited) > int(b.deposited)
		)
	if winner_peer != 0:
		for index in ranking.size():
			if int(ranking[index].peer_id) == winner_peer:
				var winner: Dictionary = ranking.pop_at(index)
				ranking.push_front(winner)
				break
	events.append({"type": "match_over", "ranking": ranking, "awards": MatchRanking.awards(active)})

func _message(key: String) -> String:
	return "{" + key + "}"

func _pop(text: String, position: Vector2, color: Color, player_index: int = -1) -> void:
	events.append({"type": "text", "text": text, "position": position, "color": color, "player": player_index})

func _tone(frequency: float, duration: float) -> void:
	events.append({"type": "tone", "frequency": frequency, "duration": duration})

func _hit_feedback() -> void:
	events.append({"type": "hit_feedback"})

func _update_player(index: int, delta: float) -> void:
	var player := players[index]
	var direction := _input_move(index)
	if direction.length() < 0.15: direction = Vector2.ZERO
	if direction.length() > 1.0: direction = direction.normalized()
	player.stun = maxf(0.0, player.stun - delta)
	player.invuln = maxf(0.0, player.invuln - delta)
	player.dash_cd = maxf(0.0, player.dash_cd - delta)
	player.dash_lock = maxf(0.0, player.dash_lock - delta)
	player.rooted_left = maxf(0.0, player.rooted_left - delta)
	_tick_skill_timers(player, delta)
	if player.rooted_left > 0.0:
		player.vel = Vector2.ZERO
		return
	player.bump_cd = maxf(0.0, float(player.get("bump_cd", 0.0)) - delta)
	if player.recoil_left > 0.0:
		var recoil_motion: Vector2 = player.recoil_dir * float(player.get("recoil_speed", GameConfig.DASH_CLASH_RECOIL_DISTANCE / GameConfig.DASH_CLASH_RECOIL_SECONDS)) * delta
		player.pos = _move_player(player.pos, recoil_motion)
		player.recoil_left = maxf(0.0, player.recoil_left - delta)
		player.vel = Vector2.ZERO
		return
	var had_timed_item: bool = float(player.item_time) > 0.0
	player.item_time = maxf(0.0, player.item_time - delta)
	if had_timed_item and player.item_time == 0.0:
		if player.item == "sheep": events.append({"type":"sheep_ended","player":index,"pos":player.pos})
		player.item = ""
	if player.stun > 0.0:
		player.vel = Vector2.ZERO
		return
	if direction != Vector2.ZERO:
		player.dash_dir = direction
		if float(player.cast_left) <= 0.0: player.look_dir = direction
	if float(player.get("charge_left", 0.0)) > 0.0: player.dash_dir = player.charge_dir
	var zone_speed := GameConfig.ZONE_SPEED_MULTIPLIER if not ZoneRules.is_inside(player.pos, safe_zone_step) else 1.0
	var speed := GameConfig.PLAYER_SPEED * (1.6 if SpellRules.is_active(player, "boots") else 1.0) * _terrain_speed(player.pos) * zone_speed
	if mode == "greed": speed *= TeamRules.speed(int(player.coins))
	if SpellRules.is_active(player, "sheep"): speed *= 0.6
	if float(player.slow_left) > 0.0: speed *= float(player.slow_mult)
	var motion: Vector2
	if player.dash_left > 0.0:
		player.dash_left = maxf(0.0, player.dash_left - delta)
		motion = player.dash_dir * speed * GameConfig.DASH_MULTIPLIER * delta
		player.vel = player.dash_dir * speed   # sale del dash andando, sin frenazo
	else:
		player.vel = MoveRules.accelerate(player.vel, direction * speed, delta)
		motion = player.vel * delta
	var previous_position: Vector2 = player.pos
	player.pos = _move_player(player.pos, motion)
	if player.dash_left > 0.0 and player.pos.distance_to(previous_position) + 0.1 < motion.length():
		player.dash_left = 0.0
		events.append({"type": "dash_wall", "player": index, "pos": player.pos, "dir": player.dash_dir})
	if SpellRules.is_active(player, "magnet"):
		for coin in coins:
			if player.pos.distance_to(coin.pos) < GameConfig.SPELL_MAGNET_RADIUS:
				coin.pos = coin.pos.move_toward(player.pos, 260.0 * delta)


func _update_bot(index: int, delta: float) -> void:
	var player := players[index]
	player.stun = maxf(0.0, player.stun - delta)
	player.dash_cd = maxf(0.0, player.dash_cd - delta)
	player.invuln = maxf(0.0, player.invuln - delta)
	player.dash_lock = maxf(0.0, player.dash_lock - delta)
	player.bot_recent_hit = maxf(0.0, player.bot_recent_hit - delta)
	player.rooted_left = maxf(0.0, player.rooted_left - delta)
	_tick_skill_timers(player, delta)
	if player.rooted_left > 0.0:
		player.vel = Vector2.ZERO
		return
	player.bump_cd = maxf(0.0, float(player.get("bump_cd", 0.0)) - delta)
	if player.recoil_left > 0.0:
		var recoil_motion: Vector2 = player.recoil_dir * float(player.get("recoil_speed", GameConfig.DASH_CLASH_RECOIL_DISTANCE / GameConfig.DASH_CLASH_RECOIL_SECONDS)) * delta
		player.pos = _move_player(player.pos, recoil_motion)
		player.recoil_left = maxf(0.0, player.recoil_left - delta)
		player.vel = Vector2.ZERO
		return
	var had_timed_item: bool = float(player.item_time) > 0.0
	player.item_time = maxf(0.0, player.item_time - delta)
	if had_timed_item and player.item_time == 0.0:
		if player.item == "sheep": events.append({"type":"sheep_ended","player":index,"pos":player.pos})
		player.item = ""
	if player.stun > 0.0:
		player.vel = Vector2.ZERO
		return
	# Fase 23: el muñeco de práctica se queda quieto (se le puede pegar, empujar y matar; vuelve como todos).
	if bool(player.get("dummy", false)):
		player.vel = Vector2.ZERO
		return
	# Fase 18b: el bot que va muy por delante de todas las personas se para a bailar un momento (se ve en la
	# partida con unas notas). Así una persona nueva puede alcanzarlo sin que el bot parezca tonto.
	if float(player.get("bot_taunt_left", 0.0)) > 0.0:
		player.bot_taunt_left = float(player.bot_taunt_left) - delta
		if _bot_ray_escape(index) != Vector2.ZERO or _bot_spike_escape(index) != Vector2.ZERO: player.bot_taunt_left = 0.0   # fase 19: no baila delante del rayo ni encima de pinchos
		else:
			player.vel = Vector2.ZERO
			return
	var coin_positions: Array[Vector2] = []
	# Pulido (fase 18): los bots no disputan una moneda que una persona tiene claramente más cerca.
	for coin in coins:
		if not _human_owns_coin(coin.pos, player.pos): coin_positions.append(coin.pos)
	if coin_positions.is_empty():
		for coin in coins: coin_positions.append(coin.pos)
	var chest_positions: Array[Vector2] = []
	if player.item.is_empty():
		for chest in chests:
			chest_positions.append(chest)
	var direction := BotBrain.next_direction(player, coin_positions, chest_positions, arena, players, index, delta, elapsed, rng)
	if mode == "greed":
		var goal: Vector2 = player.pos
		var force_goal := false
		var enemy := -1
		var nearest := INF
		for other in players.size():
			if players[other].team == player.team or bool(players[other].get("disconnected",false)): continue
			var distance: float = player.pos.distance_to(players[other].pos)
			if distance < nearest: nearest = distance; enemy = other
		if int(player.coins) >= 6 + index or (player.coins > 0 and nearest < 120):
			goal = GameConfig.TEAM_BASES[int(player.team)]
			force_goal = true
		elif enemy >= 0 and nearest < 160 and int(players[enemy].coins) > int(player.coins):
			goal = players[enemy].pos
			force_goal = true
		else:
			for ally in players:
				if ally != player and ally.team == player.team and int(ally.coins) >= 8:
					goal = ally.pos
					force_goal = true
		if force_goal:
			var goals: Array[Vector2] = [goal]
			direction = BotBrain.next_direction(player,goals,[],arena,players,index,delta,elapsed,rng)
	if mode == "survival":
		var target := -1
		var nearest := INF
		for other in players.size():
			if other == index or bool(players[other].ghost) or bool(players[other].get("disconnected",false)) or float(players[other].invuln) > 0: continue
			var distance: float = player.pos.distance_to(players[other].pos)
			if distance < nearest: nearest = distance; target = other
		if target >= 0:
			var goal: Vector2 = players[target].pos
			if int(player.lives) == 1 and nearest < 150: goal = player.pos + (player.pos - goal).normalized() * 160
			var goals: Array[Vector2] = [goal]
			direction = BotBrain.next_direction(player,goals,chest_positions,arena,players,index,delta,elapsed,rng)
	# Fase 24: los de cuerpo a cuerpo (trol, ratero, caballero, conde) van a por el rival cercano cuando tienen
	# el golpe listo. Antes solo buscaban monedas y casi nunca llegaban a usarlo (2 tajos en 12 partidas).
	if mode == "voodoo":
		var hunt := _bot_hunt_target(index)
		if hunt >= 0:
			var hunt_goals: Array[Vector2] = [Vector2(players[hunt].pos)]
			direction = BotBrain.next_direction(player, hunt_goals, [], arena, players, index, delta, elapsed, rng)
	if not ZoneRules.is_inside(player.pos, safe_zone_step):
		coin_positions = [ZoneRules.safe_rect(safe_zone_step).get_center()]
		chest_positions.clear()
		direction = BotBrain.next_direction(player, coin_positions, chest_positions, arena, players, index, delta, elapsed, rng)
	player.bot_action_left = float(player.bot_action_left) - delta
	if player.bot_action_left <= 0.0:
		player.bot_action_left = rng.randf_range(GameConfig.BOT_DECISION_MIN_SECONDS, GameConfig.BOT_DECISION_MAX_SECONDS)
		if mode == "voodoo" and _bot_far_ahead(index) and player.dash_left <= 0.0 and rng.randf() < _bot_taunt_chance(index):
			player.bot_taunt_left = GameConfig.BOT_TAUNT_SECONDS
			player.vel = Vector2.ZERO
			events.append({"type": "bot_taunt", "player": index, "pos": player.pos})
			return
		_use_spell_for_bot(index)
		# El dash ya no golpea: los bots lo usan para acercarse a los doblones lejanos.
		var dash_chance := GameConfig.BOT_TRAVEL_DASH_CHANCE * (0.4 if _bot_far_ahead(index) else 1.0)
		if player.dash_cd <= 0.0 and direction.length() > 0.5 and rng.randf() < dash_chance and _bot_goal_distance(index) > GameConfig.BOT_TRAVEL_DASH_DISTANCE:
			_bot_dash(index, direction.normalized())
	var ray_escape := _bot_ray_escape(index)
	if ray_escape != Vector2.ZERO: direction = ray_escape
	else: direction = _bot_ray_no_cross(index, direction)
	var spike_escape := _bot_spike_escape(index)
	if spike_escape != Vector2.ZERO: direction = spike_escape
	var steam_escape := _bot_steam_escape(index)
	if steam_escape != Vector2.ZERO: direction = steam_escape
	var barrel_escape := _bot_barrel_escape(index)
	if barrel_escape != Vector2.ZERO: direction = barrel_escape
	var ghost_escape := _bot_ghost_escape(index)
	if ghost_escape != Vector2.ZERO: direction = (direction * 0.3 + ghost_escape).normalized()
	_bot_dodge(index, delta)
	_bot_skills(index, delta)
	if direction.length() > 0.1 and float(player.cast_left) <= 0.0: player.look_dir = direction.normalized()
	var zone_speed := GameConfig.ZONE_SPEED_MULTIPLIER if not ZoneRules.is_inside(player.pos, safe_zone_step) else 1.0
	var speed_scale := (0.6 if SpellRules.is_active(player, "sheep") else (1.6 if SpellRules.is_active(player, "boots") else 1.0)) * _terrain_speed(player.pos) * zone_speed
	if mode == "greed": speed_scale *= TeamRules.speed(int(player.coins))
	if float(player.slow_left) > 0.0: speed_scale *= float(player.slow_mult)
	speed_scale *= _bot_speed_scale(index) * _bot_tuning("speed")
	var motion: Vector2
	if player.dash_left > 0.0:
		player.vel = Vector2(player.dash_dir) * GameConfig.PLAYER_SPEED * speed_scale
		motion = Vector2(player.dash_dir) * GameConfig.PLAYER_SPEED * speed_scale * delta * GameConfig.DASH_MULTIPLIER
	else:
		player.vel = MoveRules.accelerate(player.vel, direction * GameConfig.PLAYER_SPEED * speed_scale, delta)
		motion = player.vel * delta
	var previous_position: Vector2 = player.pos
	player.pos = _move_player(player.pos, motion)
	if player.dash_left > 0.0 and player.pos.distance_to(previous_position) + 0.1 < motion.length():
		player.dash_left = 0.0
		events.append({"type": "dash_wall", "player": index, "pos": player.pos, "dir": player.dash_dir})
	if player.dash_left > 0.0: player.dash_left = maxf(0.0, player.dash_left - delta)
	if SpellRules.is_active(player, "magnet"):
		for coin in coins:
			if player.pos.distance_to(coin.pos) < GameConfig.SPELL_MAGNET_RADIUS:
				coin.pos = coin.pos.move_toward(player.pos, 260.0 * delta)

# Fase 19: si el rayo de la biblioteca le va a pasar por encima, el bot corre por delante del rayo y hacia fuera.
func _bot_ray_escape(index: int) -> Vector2:
	var position: Vector2 = players[index].pos
	var omega := TAU / GameConfig.RAY_PERIOD
	for hazard in arena.get("hazards", []):
		if String(hazard.get("type", "")) != "rayo": continue
		var center := _json_point(hazard.get("center", []))
		var offset := position - center
		if offset.length() > GameConfig.RAY_LENGTH + GameConfig.RAY_HIT_RADIUS: continue
		var beam := elapsed * omega
		# El orbe del centro toca siempre los dos brazos: el bot se aparta en perpendicular al rayo.
		if offset.length() < GameConfig.RAY_HIT_RADIUS + GameConfig.BOT_RAY_CORE_MARGIN:
			var side := Vector2.RIGHT.rotated(beam).orthogonal()
			return side if offset.dot(side) >= 0.0 else -side
		for arm in [beam, beam + PI]:
			var ahead := wrapf(offset.angle() - float(arm), -PI, PI)
			# Margen por el ancho del rayo: cuanto más cerca del centro, más ángulo ocupa.
			var margin := atan2(GameConfig.RAY_HIT_RADIUS + 14.0, offset.length())
			if ahead > -margin * 0.5 and (ahead - margin) / omega < GameConfig.BOT_RAY_ESCAPE_SECONDS:
				var outward := offset.normalized()
				return (outward.rotated(PI / 2.0) + outward * 0.7).normalized()
	return Vector2.ZERO

# Fase 19: justo después de pasar el rayo, el bot no corre detrás de él (lo alcanzaría y le daría).
func _bot_ray_no_cross(index: int, direction: Vector2) -> Vector2:
	var position: Vector2 = players[index].pos
	var omega := TAU / GameConfig.RAY_PERIOD
	for hazard in arena.get("hazards", []):
		if String(hazard.get("type", "")) != "rayo": continue
		var offset := position - _json_point(hazard.get("center", []))
		if offset.length() > GameConfig.RAY_LENGTH + GameConfig.RAY_HIT_RADIUS or offset.length() < 1.0: continue
		var margin := atan2(GameConfig.RAY_HIT_RADIUS + 14.0, offset.length())
		var tangent := offset.normalized().rotated(PI / 2.0)
		for arm in [elapsed * omega, elapsed * omega + PI]:
			var behind := wrapf(float(arm) - offset.angle(), -PI, PI)
			if behind > 0.0 and behind < margin * 3.0 and direction.dot(tangent) > 0.0:
				direction -= tangent * direction.dot(tangent)
	return direction

# Fase 19: si está encima de unos pinchos que avisan (o van a avisar enseguida), sale por el lado más corto.
func _bot_spike_escape(index: int) -> Vector2:
	var position: Vector2 = players[index].pos
	for hazard in arena.get("hazards", []):
		if String(hazard.get("type", "")) != "pinchos": continue
		var down := float(hazard.get("down", GameConfig.SPIKE_DOWN_SECONDS))
		var length := down + float(hazard.get("warn", GameConfig.SPIKE_WARN_SECONDS)) + float(hazard.get("up", GameConfig.SPIKE_UP_SECONDS))
		var cycle := fposmod(elapsed + float(hazard.get("phase", 0.0)), length)
		if cycle < down - GameConfig.BOT_SPIKE_ESCAPE_SECONDS: continue
		var rects: Array[Rect2] = []
		for tile in hazard.get("tiles", []): rects.append(_tile_rect(tile).grow(GameConfig.PLAYER_RADIUS + 10.0))
		if not _point_in_rects(position, rects): continue
		var best := Vector2.ZERO
		var best_distance := INF
		for exit in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var distance := 4.0
			while distance < 160.0 and _point_in_rects(position + exit * distance, rects): distance += 4.0
			if distance < best_distance and not _point_blocked(position + exit * distance):
				best_distance = distance
				best = exit
		return best
	return Vector2.ZERO

# Fase 19: sale de la rejilla de vapor del taller cuando avisa (o va a avisar enseguida).
func _bot_steam_escape(index: int) -> Vector2:
	var soon := HazardRules.steam_state(elapsed + GameConfig.BOT_SPIKE_ESCAPE_SECONDS, GameConfig.STEAM_PERIOD, GameConfig.STEAM_WARN_SECONDS, GameConfig.STEAM_BLAST_SECONDS)
	var now := HazardRules.steam_state(elapsed, GameConfig.STEAM_PERIOD, GameConfig.STEAM_WARN_SECONDS, GameConfig.STEAM_BLAST_SECONDS)
	if now == "idle" and soon == "idle": return Vector2.ZERO
	var position: Vector2 = players[index].pos
	for hazard in arena.get("hazards", []):
		if String(hazard.get("type", "")) != "vapor": continue
		var away := position - _json_point(hazard.get("center", []))
		if away.length() < GameConfig.STEAM_RADIUS + GameConfig.PLAYER_RADIUS:
			return away.normalized() if away.length() > 0.5 else Vector2.DOWN
	return Vector2.ZERO

# Fase 19: huye del barril que tiene la mecha encendida.
func _bot_barrel_escape(index: int) -> Vector2:
	var position: Vector2 = players[index].pos
	var hazards: Array = arena.get("hazards", [])
	for hazard_index in range(mini(hazards.size(), hazard_runtime.size())):
		if String(hazards[hazard_index].get("type", "")) != "barril": continue
		if String(hazard_runtime[hazard_index].get("barrel_state", "")) != "fusing": continue
		var away := position - _json_point(hazards[hazard_index].get("center", []))
		if away.length() < GameConfig.BARREL_RADIUS + GameConfig.PLAYER_RADIUS:
			return away.normalized() if away.length() > 0.5 else Vector2.DOWN
	return Vector2.ZERO

# Fase 19: se aparta del fantasma de la cripta cuando lo tiene encima.
func _bot_ghost_escape(index: int) -> Vector2:
	var position: Vector2 = players[index].pos
	for hazard in arena.get("hazards", []):
		if String(hazard.get("type", "")) != "fantasma": continue
		var away := position - _ghost_position(hazard)
		if away.length() < float(hazard.get("radius", 22.0)) + GameConfig.PLAYER_RADIUS + GameConfig.BOT_GHOST_MARGIN:
			return away.normalized() if away.length() > 0.5 else Vector2.DOWN
	return Vector2.ZERO

func _point_in_rects(point: Vector2, rects: Array[Rect2]) -> bool:
	for rect in rects:
		if rect.has_point(point): return true
	return false

func _point_blocked(point: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, GameConfig.ARENA_SIZE).grow(-GameConfig.PLAYER_RADIUS).has_point(point): return true
	for rect in obstacle_rects:
		if rect.grow(GameConfig.PLAYER_RADIUS).has_point(point): return true
	return false

# Pulido (fase 18): ayudas para que una persona pueda ganar a los bots sin que se vean tontos.
func _human_owns_coin(coin_pos: Vector2, bot_pos: Vector2) -> bool:
	var bot_distance := bot_pos.distance_to(coin_pos)
	for other in players:
		if bool(other.get("is_bot", false)) or bool(other.get("disconnected", false)) or bool(other.get("ghost", false)): continue
		if Vector2(other.pos).distance_to(coin_pos) < bot_distance * GameConfig.BOT_YIELD_RATIO: return true
	return false

func _best_human_score() -> int:
	var best := -1
	for other in players:
		if bool(other.get("is_bot", false)) or bool(other.get("disconnected", false)): continue
		best = maxi(best, int(other.score))
	return best

## Va muy por delante de todas las personas (como en los juegos de karts, afloja).
func _bot_far_ahead(index: int) -> bool:
	var human := _best_human_score()
	if human < 0: return false
	return int(players[index].score) > human + GameConfig.BOT_CATCHUP_MARGIN + int(human * 0.05)

## Cuanto más por delante va, más a menudo se para a bailar (con 40 puntos de más, casi siempre).
func _bot_taunt_chance(index: int) -> float:
	var human := _best_human_score()
	var threshold := human + GameConfig.BOT_CATCHUP_MARGIN + int(human * 0.05)
	return clampf(float(int(players[index].score) - threshold) / GameConfig.BOT_TAUNT_FULL_LEAD, GameConfig.BOT_TAUNT_CHANCE, 0.9)

func _bot_speed_scale(index: int) -> float:
	if _best_human_score() < 0: return 1.0
	return GameConfig.BOT_SPEED_SCALE * (GameConfig.BOT_AHEAD_SPEED_SCALE if _bot_far_ahead(index) else 1.0)


func _start_dash(index: int) -> void:
	if bool(players[index].get("ghost", false)): return
	var player := players[index]
	if player.dash_cd > 0.0 or player.dash_lock > 0.0 or player.stun > 0.0 or SpellRules.is_active(player, "sheep"): return
	player.dash_left = GameConfig.DASH_DURATION
	player.dash_cd = GameConfig.SPELL_BOOTS_DASH_COOLDOWN if SpellRules.is_active(player, "boots") else GameConfig.DASH_COOLDOWN
	if player.vel.length() > 0.1: player.dash_dir = player.vel.normalized()
	# El sonido y el polvo los pone la vista con este evento (antes era un pitido).
	events.append({"type": "dash_started", "player": index, "pos": player.pos, "dir": player.dash_dir})


func _update_pickups() -> void:
	for i in range(players.size()):
		if bool(players[i].get("disconnected", false)) or bool(players[i].get("ghost", false)): continue
		var player := players[i]
		if SpellRules.is_active(player, "sheep"): continue
		for c in range(coins.size() - 1, -1, -1):
			var coin: Dictionary = coins[c]
			if int(coin.get("carried", 0)) != 0: continue
			if player.pos.distance_to(coin.pos) > GameConfig.COIN_PICKUP_RADIUS or (coin.owner == i and coin.lock > 0.0): continue
			var value := 1
			player.combo = Scoring.next_combo(player.combo, elapsed - player.last_pickup)
			player.max_combo = maxi(player.max_combo, player.combo)
			value = Scoring.coin_value(player.combo, remaining <= GameConfig.FRENZY_SECONDS, SpellRules.is_active(player, "ring"))
			if mode == "greed": value = TeamRules.coin_value(remaining <= GameConfig.FRENZY_SECONDS, SpellRules.is_active(player,"ring"))
			if coin.has("value"): value = int(coin.value)
			# Fase 24: los últimos 10 s valen doble los doblones normales (no los que suelta quien muere, que ya
			# llevan dentro todo lo que tenía: doblarlos daba saltos de +100 en un segundo).
			elif mode == "voodoo" and remaining <= GameConfig.FINAL_RUSH_SECONDS: value *= GameConfig.FINAL_RUSH_COIN_MULT
			player.coins += value
			_refresh_score(i)
			player.last_pickup = elapsed
			if player.combo == 12:
				_pop(_message("voodoo_combo"), GameConfig.COMBO_NOTICE_POSITION, GameConfig.EMBER, i)
				_tone(500.0 + player.combo * 14.0, 0.18)
			events.append({"type": "coin_taken", "player": i, "value": value, "combo": player.combo, "pos": coin.pos})
			coins.remove_at(c)
			break
		for chest_i in range(chests.size() - 1, -1, -1):
			if player.item == "" and player.pos.distance_to(chests[chest_i]) < 30.0 and roll_time <= 0.0:
				opened_chests.append({"pos": chests[chest_i], "elapsed": 0.0})
				_start_roll(i)
				chests.remove_at(chest_i)
				chest_fade_alpha.remove_at(chest_i)
				break
		if player.combo > 0 and elapsed - player.last_pickup > GameConfig.COMBO_WINDOW:
			events.append({"type": "combo_lost", "player": i, "combo": player.combo, "pos": player.pos})
			player.combo = 0


# ---------------------------------------------------------------------------------------------
# Fase 17: habilidades de personaje. El dash ya no golpea; ahora se roba con estas habilidades.
# ---------------------------------------------------------------------------------------------

func _tick_skill_timers(player: Dictionary, delta: float) -> void:
	player.s1_cd = maxf(0.0, float(player.get("s1_cd", 0.0)) - delta)
	player.s2_cd = maxf(0.0, float(player.get("s2_cd", 0.0)) - delta)
	player.cast_left = maxf(0.0, float(player.get("cast_left", 0.0)) - delta)
	player.slow_left = maxf(0.0, float(player.get("slow_left", 0.0)) - delta)
	if float(player.slow_left) <= 0.0: player.slow_mult = 1.0

func _aim_point(index: int) -> Vector2:
	var player := players[index]
	var aim: Variant = player.get("aim", null)
	if aim is Vector2: return aim
	return Vector2(player.pos) + Vector2(player.look_dir) * 200.0

func _is_enemy(index: int, other: int) -> bool:
	if index == other or other < 0 or other >= players.size(): return false
	if bool(players[other].get("disconnected", false)) or bool(players[other].get("ghost", false)): return false
	if mode == "greed" and index >= 0 and players[other].team == players[index].team: return false
	return true

func _use_skill(index: int, slot: int) -> void:
	if index < 0 or index >= players.size(): return
	var player := players[index]
	if not SkillRules.can_cast(player, slot): return
	var skill := SkillRules.skill_for(String(player.character), slot)
	var origin: Vector2 = player.pos
	var aim := _aim_point(index)
	var direction := SkillRules.direction(origin, aim, player.look_dir)
	var target := SkillRules.clamp_target(origin, aim, skill)
	player[SkillRules.cooldown_key(slot)] = SkillRules.cooldown(skill)
	player.cast_left = SkillRules.CAST_POSE_SECONDS
	player.cast_dir = direction
	player.look_dir = direction
	events.append({"type": "skill_cast", "player": index, "skill": skill, "slot": slot, "pos": origin, "dir": direction, "target": target})
	match skill:
		"ember": _spawn_shot(index, "ember", direction, SkillRules.EMBER_SPEED)
		"skull": _spawn_shot(index, "skull", direction, SkillRules.SKULL_SPEED)
		"wrench": _spawn_shot(index, "wrench", direction, SkillRules.WRENCH_SPEED)
		"cleave": _cleave(index, direction)
		"roar": _roar(index)
		"blink": _blink(index, target)
		"mine": _place_mine(index, target)
		"pit":
			skill_zones.append({"id": next_shot_id, "kind": "pit", "owner": index, "pos": _clear_point(origin, target), "timer": SkillRules.PIT_WARN_SECONDS, "state": "warn"})
			next_shot_id += 1
		# Fase 23: personajes nuevos.
		"icicle", "hook", "trident": _spawn_shot(index, skill, direction, float(SkillRules.shot_spec(skill).speed))
		"crows":
			for crow in SkillRules.CROWS_COUNT:
				var spread := (crow - (SkillRules.CROWS_COUNT - 1) * 0.5) * SkillRules.CROWS_SPREAD
				_spawn_shot(index, "crow", direction.rotated(spread), float(SkillRules.shot_spec("crow").speed))
		"blizzard": _add_zone(index, "blizzard", _clear_point(origin, target), SkillRules.BLIZZARD_SECONDS)
		"barrel":
			var barrel := _add_zone(index, "barrel", _clear_point(origin, target), SkillRules.BARREL_FLIGHT_SECONDS)
			barrel["from"] = origin
		"pumpkin": _place_trap(index, "pumpkin", target, SkillRules.PUMPKIN_MAX)
		"spores": _add_zone(index, "spores", _clear_point(origin, target), SkillRules.SPORES_SECONDS)["hit"] = []
		"shroom":
			for zone_index in range(skill_zones.size() - 1, -1, -1):
				if String(skill_zones[zone_index].kind) == "shroom" and int(skill_zones[zone_index].owner) == index:
					events.append({"type": "zone_end", "kind": "shroom", "pos": skill_zones[zone_index].pos})
					skill_zones.remove_at(zone_index)
			_add_zone(index, "shroom", _clear_point(origin, target), SkillRules.SHROOM_SECONDS)
		"smoke":
			_add_zone(index, "smoke", origin, SkillRules.SMOKE_SECONDS)
			player.invisible_left = SkillRules.SMOKE_INVISIBLE_SECONDS
		"bite": _bite(index, target)
		"thrust": _thrust(index, direction)
		"charge":
			player.charge_left = SkillRules.CHARGE_SECONDS
			player.charge_dir = direction
			player.dash_dir = direction
			player.dash_left = SkillRules.CHARGE_SECONDS
			events.append({"type": "dash_started", "player": index, "pos": origin, "dir": direction, "charge": true})
		"fang": _fang(index, direction)
		"bats": _bats(index, target)
		"firetrail":
			player.trail_left = SkillRules.FIRETRAIL_SECONDS
			player.trail_last = origin
			player.trail_hits = []
			player.slow_left = SkillRules.FIRETRAIL_SECONDS
			player.slow_mult = SkillRules.FIRETRAIL_SPEED

func _spawn_shot(index: int, kind: String, direction: Vector2, speed: float) -> void:
	var origin: Vector2 = Vector2(players[index].pos) + direction * SkillRules.SPAWN_OFFSET
	skill_shots.append({"id": next_shot_id, "kind": kind, "owner": index, "pos": origin, "dir": direction, "speed": speed, "dist": 0.0, "max": SkillRules.range_of(kind), "phase": "out", "hit": [], "near": []})
	next_shot_id += 1

# Golpe de habilidad: quita una parte de los doblones (más al líder y a quien lleva el anillo).
func _skill_hit(target: int, owner: int, skill: String, direction: Vector2, push: float) -> bool:
	var table: Array = SkillRules.HITS.get(skill, [0.15, 1, 5, 0.25])
	var fraction := float(table[0])
	if SpellRules.is_active(players[target], "ring"): fraction *= GameConfig.RING_HIT_MULTIPLIER
	elif target == _leader_index(): fraction *= GameConfig.CROWN_HIT_MULTIPLIER
	var result := _apply_hit(target, owner, fraction, int(table[1]), int(table[2]), float(table[3]), "skill_" + skill)
	if not bool(result.get("applied", false)): return false
	if push > 0.0 and direction.length_squared() > 0.001: _knockback(target, direction.normalized(), push)
	events.append({"type": "skill_hit", "skill": skill, "owner": owner, "target": target, "pos": players[target].pos, "dir": direction})
	if owner >= 0 and owner < players.size() and bool(players[owner].is_bot):
		players[owner].bot_recent_hit = GameConfig.BOT_RECENT_HIT_LOCK_SECONDS
		players[owner].bot_ignored_peer = target
	return true

func _knockback(target: int, direction: Vector2, distance: float) -> void:
	var seconds := GameConfig.SKILL_KNOCKBACK_SECONDS
	players[target].recoil_dir = direction
	players[target].recoil_left = seconds
	players[target].recoil_speed = distance / seconds
	players[target].dash_left = 0.0

# Mientras dura el dash no te dan las habilidades: es la forma de esquivar.
func _dodging(target: int) -> bool:
	return float(players[target].get("dash_left", 0.0)) > 0.0

func _update_skill_shots(delta: float) -> void:
	for shot_index in range(skill_shots.size() - 1, -1, -1):
		if shot_index >= skill_shots.size(): continue
		var shot: Dictionary = skill_shots[shot_index]
		var owner := int(shot.owner)
		var kind := String(shot.kind)
		if owner < 0 or owner >= players.size() or bool(players[owner].get("disconnected", false)):
			_end_shot(shot_index, Vector2(shot.pos))
			continue
		var start: Vector2 = shot.pos
		var direction: Vector2 = shot.dir
		var speed := float(shot.speed)
		if kind == "skull": direction = _skull_steer(owner, start, direction, delta)
		var finish: Vector2
		var returning := kind == "wrench" and String(shot.phase) == "back"
		if returning:
			var to_owner: Vector2 = Vector2(players[owner].pos) - start
			if to_owner.length() <= speed * delta + 18.0:
				_release_carried(int(shot.id), Vector2(players[owner].pos))
				events.append({"type": "skill_end", "kind": kind, "pos": players[owner].pos, "caught": true, "owner": owner})
				skill_shots.remove_at(shot_index)
				continue
			direction = to_owner.normalized()
			finish = start + direction * speed * delta
		else:
			var step := minf(speed * delta, float(shot.max) - float(shot.dist))
			finish = start + direction * step
			var outside := finish.x <= 0.0 or finish.y <= 0.0 or finish.x >= GameConfig.ARENA_SIZE.x or finish.y >= GameConfig.ARENA_SIZE.y
			if outside or not ArenaPhysics.segment_clear(start, finish, player_hitbox_rects):
				if kind == "wrench":
					shot.phase = "back"
					shot.speed = SkillRules.WRENCH_RETURN_SPEED
					events.append({"type": "skill_bounce", "kind": kind, "pos": start})
					continue
				_end_shot(shot_index, start)
				continue
			shot.dist = float(shot.dist) + step
		shot.dir = direction
		var spec := SkillRules.shot_spec(kind)
		var radius := float(spec.radius)
		_ignite_barrels_on_segment(start, finish, radius)
		var consumed := false
		for target in players.size():
			if not _is_enemy(owner, target): continue
			if int(target) in (shot.hit as Array): continue
			var gap := HazardRules.point_segment_distance(players[target].pos, start, finish)
			if gap > radius:
				if gap <= radius + GameConfig.MEDAL_NEAR_PIXELS and not int(target) in (shot.near as Array):
					(shot.near as Array).append(target)
					events.append({"type": "near_miss", "player": target})
				continue
			if _dodging(target) or float(players[target].invuln) > 0.0:
				if not int(target) in (shot.near as Array):
					(shot.near as Array).append(target)
					if _dodging(target): events.append({"type": "near_miss", "player": target})
				continue
			var push := float(spec.push)
			var landed := _skill_hit(target, owner, kind, direction, push)
			(shot.hit as Array).append(target)
			if landed and kind == "skull":
				players[target].slow_left = SkillRules.SKULL_SLOW_SECONDS
				players[target].slow_mult = SkillRules.SKULL_SLOW
			if landed and kind == "icicle": _slow(target, SkillRules.ICICLE_SLOW, SkillRules.ICICLE_SLOW_SECONDS)
			if landed and kind == "hook":
				# El gancho trae al rival hacia el pirata.
				var to_owner: Vector2 = Vector2(players[owner].pos) - Vector2(players[target].pos)
				var pull := clampf(to_owner.length() - SkillRules.HOOK_KEEP, 0.0, SkillRules.HOOK_PULL_MAX)
				if pull > 1.0: _knockback(target, to_owner.normalized(), pull)
				events.append({"type": "hook_pull", "owner": owner, "target": target, "pos": players[target].pos})
			if not bool(spec.get("pierce", false)):
				consumed = true
				break
		if consumed:
			events.append({"type": "skill_end", "kind": kind, "pos": finish, "owner": owner, "impact": true})
			skill_shots.remove_at(shot_index)
			continue
		shot.pos = finish
		if kind == "wrench":
			_grab_coins_with(shot)
			if String(shot.phase) == "out" and float(shot.dist) >= float(shot.max):
				shot.phase = "back"
				shot.speed = SkillRules.WRENCH_RETURN_SPEED
		elif kind in ["ember", "skull"]:
			if float(shot.dist) >= float(shot.max): _end_shot(shot_index, finish)
		elif float(shot.dist) >= float(shot.max):
			_end_shot(shot_index, finish)

func _end_shot(shot_index: int, position: Vector2) -> void:
	var shot: Dictionary = skill_shots[shot_index]
	if String(shot.kind) == "wrench": _release_carried(int(shot.id), position)
	events.append({"type": "skill_end", "kind": shot.kind, "pos": position, "owner": int(shot.owner)})
	skill_shots.remove_at(shot_index)

func _skull_steer(owner: int, position: Vector2, direction: Vector2, delta: float) -> Vector2:
	var best := -1
	var best_distance := SkillRules.SKULL_SEEK_RADIUS
	for target in players.size():
		if not _is_enemy(owner, target): continue
		var offset: Vector2 = Vector2(players[target].pos) - position
		var distance := offset.length()
		if distance < best_distance and offset.normalized().dot(direction) > 0.35:
			best = target
			best_distance = distance
	if best < 0: return direction
	var wanted := (Vector2(players[best].pos) - position).normalized()
	var turn := clampf(direction.angle_to(wanted), -SkillRules.SKULL_TURN * delta, SkillRules.SKULL_TURN * delta)
	return direction.rotated(turn)

# La llave del gnomo se lleva los doblones que toca y los suelta a los pies de su dueño al volver.
func _grab_coins_with(shot: Dictionary) -> void:
	var owner := int(shot.owner)
	for coin in coins:
		var carrier := int(coin.get("carried", 0))
		if carrier == int(shot.id):
			coin.pos = Vector2(shot.pos) + Vector2(0, -6)
			continue
		if carrier != 0: continue
		if int(coin.owner) == owner and float(coin.lock) > 0.0: continue
		if Vector2(coin.pos).distance_to(shot.pos) <= SkillRules.WRENCH_COIN_RADIUS:
			coin["carried"] = int(shot.id)
			coin.pos = Vector2(shot.pos) + Vector2(0, -6)
			events.append({"type": "coin_grabbed", "pos": coin.pos, "owner": owner})

func _release_carried(shot_id: int, position: Vector2) -> void:
	for coin in coins:
		if int(coin.get("carried", 0)) == shot_id:
			coin["carried"] = 0
			coin.pos = position
			coin.lock = 0.0

func _ignite_barrels_on_segment(start: Vector2, finish: Vector2, impact_radius: float = 0.0) -> void:
	var hazards: Array = arena.get("hazards", [])
	for hazard_index in range(mini(hazards.size(), hazard_runtime.size())):
		if String(hazards[hazard_index].get("type", "")) != "barril": continue
		var runtime: Dictionary = hazard_runtime[hazard_index]
		if String(runtime.barrel_state) != "idle": continue
		var center := _json_point(hazards[hazard_index].get("center", []))
		if HazardRules.point_segment_distance(center, start, finish) <= GameConfig.BARREL_CONTACT_RADIUS + impact_radius:
			_ignite_barrel(runtime)

func _ignite_barrels_in_radius(position: Vector2, radius: float) -> void:
	var hazards: Array = arena.get("hazards", [])
	for hazard_index in range(mini(hazards.size(), hazard_runtime.size())):
		if String(hazards[hazard_index].get("type", "")) != "barril": continue
		var runtime: Dictionary = hazard_runtime[hazard_index]
		if String(runtime.barrel_state) != "idle": continue
		var center := _json_point(hazards[hazard_index].get("center", []))
		if position.distance_to(center) <= GameConfig.BARREL_CONTACT_RADIUS + radius:
			_ignite_barrel(runtime)

func _ignite_barrels_in_cone(origin: Vector2, direction: Vector2, reach: float, half_angle: float) -> void:
	var hazards: Array = arena.get("hazards", [])
	for hazard_index in range(mini(hazards.size(), hazard_runtime.size())):
		if String(hazards[hazard_index].get("type", "")) != "barril": continue
		var runtime: Dictionary = hazard_runtime[hazard_index]
		if String(runtime.barrel_state) != "idle": continue
		var offset := _json_point(hazards[hazard_index].get("center", [])) - origin
		var distance := offset.length()
		var contact := GameConfig.BARREL_CONTACT_RADIUS
		if distance > reach + contact: continue
		if distance > contact:
			var contact_angle := asin(clampf(contact / distance, 0.0, 1.0))
			if absf(direction.angle_to(offset)) > half_angle + contact_angle: continue
		_ignite_barrel(runtime)

func _ignite_barrel(runtime: Dictionary) -> void:
	runtime.barrel_state = "fusing"
	runtime.barrel_timer = GameConfig.BARREL_FUSE_SECONDS
	_tone(330.0, 0.12)

func _cleave(index: int, direction: Vector2) -> void:
	var origin: Vector2 = players[index].pos
	_ignite_barrels_in_cone(origin, direction, SkillRules.range_of("cleave"), SkillRules.CLEAVE_HALF_ANGLE)
	for target in players.size():
		if not _is_enemy(index, target): continue
		var offset: Vector2 = Vector2(players[target].pos) - origin
		if offset.length() > SkillRules.range_of("cleave") + GameConfig.PLAYER_RADIUS: continue
		if offset.length() > GameConfig.PLAYER_RADIUS and absf(direction.angle_to(offset)) > SkillRules.CLEAVE_HALF_ANGLE: continue
		if _dodging(target):
			events.append({"type": "near_miss", "player": target})
			continue
		_skill_hit(target, index, "cleave", offset.normalized() if offset.length() > 1.0 else direction, SkillRules.CLEAVE_PUSH)

func _roar(index: int) -> void:
	var origin: Vector2 = players[index].pos
	var radius := SkillRules.range_of("roar")
	_ignite_barrels_in_radius(origin, radius)
	for target in players.size():
		if not _is_enemy(index, target) or _dodging(target): continue
		var offset: Vector2 = Vector2(players[target].pos) - origin
		if offset.length() > radius + GameConfig.PLAYER_RADIUS: continue
		if SpellRules.is_active(players[target], "cloak"):
			events.append({"type": "cloak_broken", "player": target, "pos": players[target].pos, "by": "roar"})
			players[target].item = ""
			players[target].item_time = 0.0
			continue
		_knockback(target, offset.normalized() if offset.length() > 1.0 else Vector2.RIGHT, SkillRules.ROAR_PUSH)
		players[target].stun = maxf(float(players[target].stun), SkillRules.ROAR_STUN)
		players[target].slow_left = SkillRules.ROAR_SLOW_SECONDS
		players[target].slow_mult = SkillRules.ROAR_SLOW
		events.append({"type": "skill_hit", "skill": "roar", "owner": index, "target": target, "pos": players[target].pos, "dir": offset.normalized()})
	# El rugido también deshace los proyectiles enemigos que tiene cerca.
	for shot_index in range(skill_shots.size() - 1, -1, -1):
		var shot: Dictionary = skill_shots[shot_index]
		if not _is_enemy(index, int(shot.owner)) or Vector2(shot.pos).distance_to(origin) > radius: continue
		_end_shot(shot_index, Vector2(shot.pos))
	for pin_index in range(pin_projectiles.size() - 1, -1, -1):
		if _is_enemy(index, int(pin_projectiles[pin_index].owner)) and Vector2(pin_projectiles[pin_index].pos).distance_to(origin) <= radius:
			events.append({"type": "spell_projectile_end", "pos": pin_projectiles[pin_index].pos})
			pin_projectiles.remove_at(pin_index)

func _blink(index: int, target: Vector2) -> void:
	var player := players[index]
	var origin: Vector2 = player.pos
	var landing := _clear_point(origin, target)
	player.pos = _move_player(landing, Vector2.ZERO)
	player.invuln = maxf(float(player.invuln), SkillRules.BLINK_INVULN)
	player.dash_left = 0.0
	events.append({"type": "blink", "player": index, "from": origin, "to": player.pos})
	for victim in players.size():
		if not _is_enemy(index, victim) or _dodging(victim): continue
		var offset: Vector2 = Vector2(players[victim].pos) - Vector2(player.pos)
		if offset.length() <= SkillRules.BLINK_BURST_RADIUS + GameConfig.PLAYER_RADIUS:
			_skill_hit(victim, index, "blink", offset.normalized() if offset.length() > 1.0 else Vector2.RIGHT, 110.0)

# Busca el punto libre más cercano al objetivo yendo hacia atrás por la línea desde el jugador.
func _clear_point(origin: Vector2, target: Vector2) -> Vector2:
	var steps := 16
	for step in range(steps + 1):
		var candidate := target.lerp(origin, float(step) / steps)
		if _point_walkable(candidate): return candidate
	return origin

func _point_walkable(point: Vector2) -> bool:
	var margin := GameConfig.PLAYER_RADIUS
	if point.x < margin or point.y < margin or point.x > GameConfig.ARENA_SIZE.x - margin or point.y > GameConfig.ARENA_SIZE.y - margin: return false
	var feet := point + Vector2(0.0, GameConfig.PLAYER_FOOT_OFFSET)
	for rect in player_hitbox_rects:
		if rect.grow(GameConfig.PLAYER_FOOT_RADIUS).has_point(feet): return false
	return true

func _place_mine(index: int, target: Vector2) -> void:
	var owned: Array[int] = []
	for zone_index in skill_zones.size():
		if String(skill_zones[zone_index].kind) == "mine" and int(skill_zones[zone_index].owner) == index: owned.append(zone_index)
	if owned.size() >= SkillRules.MINE_MAX:
		var oldest: Dictionary = skill_zones[owned[0]]
		events.append({"type": "zone_end", "kind": "mine", "pos": oldest.pos})
		skill_zones.remove_at(owned[0])
	skill_zones.append({"id": next_shot_id, "kind": "mine", "owner": index, "pos": _clear_point(players[index].pos, target), "timer": 0.0, "state": "arming"})
	next_shot_id += 1

func _update_skill_zones(delta: float) -> void:
	for zone_index in range(skill_zones.size() - 1, -1, -1):
		if zone_index >= skill_zones.size(): continue
		var zone: Dictionary = skill_zones[zone_index]
		var owner := int(zone.owner)
		var kind := String(zone.kind)
		var position: Vector2 = zone.pos
		zone.timer = float(zone.timer) + (delta if kind in ["mine", "pumpkin"] else -delta)
		match kind:
			"mine":
				if String(zone.state) == "arming" and float(zone.timer) >= SkillRules.MINE_ARM_SECONDS:
					zone.state = "armed"
					events.append({"type": "mine_armed", "pos": position, "owner": owner})
				if float(zone.timer) >= SkillRules.MINE_LIFETIME:
					events.append({"type": "zone_end", "kind": kind, "pos": position})
					skill_zones.remove_at(zone_index)
					continue
				if String(zone.state) != "armed": continue
				var triggered := false
				for target in players.size():
					if _is_enemy(owner, target) and not _dodging(target) and Vector2(players[target].pos).distance_to(position) <= SkillRules.MINE_TRIGGER_RADIUS:
						triggered = true
						break
				if not triggered: continue
				skill_zones.remove_at(zone_index)
				_blast(owner, position, SkillRules.MINE_BLAST_RADIUS, "mine", SkillRules.MINE_PUSH)
			"pit":
				if String(zone.state) == "warn" and float(zone.timer) <= 0.0:
					zone.state = "open"
					zone.timer = SkillRules.PIT_LINGER_SECONDS
					_open_pit(owner, position)
				elif String(zone.state) == "open" and float(zone.timer) <= 0.0:
					skill_zones.remove_at(zone_index)
			"bomb":
				if float(zone.timer) <= 0.0:
					skill_zones.remove_at(zone_index)
					_blast(owner, position, SkillRules.BOMB_RADIUS, "bomb", SkillRules.BOMB_PUSH)
			# Fase 23: zonas de los personajes nuevos.
			"barrel":
				if float(zone.timer) <= 0.0:
					skill_zones.remove_at(zone_index)
					_blast(owner, position, SkillRules.BARREL_RADIUS, "barrel", SkillRules.BARREL_PUSH)
			"pumpkin":
				if String(zone.state) == "arming" and float(zone.timer) >= SkillRules.PUMPKIN_ARM_SECONDS:
					zone.state = "armed"
					events.append({"type": "mine_armed", "pos": position, "owner": owner, "kind": "pumpkin"})
				if float(zone.timer) >= SkillRules.PUMPKIN_LIFETIME:
					events.append({"type": "zone_end", "kind": kind, "pos": position})
					skill_zones.remove_at(zone_index)
					continue
				if String(zone.state) != "armed": continue
				var stepped := false
				for target in players.size():
					if _is_enemy(owner, target) and not _dodging(target) and Vector2(players[target].pos).distance_to(position) <= SkillRules.PUMPKIN_TRIGGER_RADIUS:
						stepped = true
						break
				if not stepped: continue
				skill_zones.remove_at(zone_index)
				_blast(owner, position, SkillRules.PUMPKIN_BLAST_RADIUS, "pumpkin", SkillRules.PUMPKIN_PUSH)
				for target in players.size():
					if _is_enemy(owner, target) and Vector2(players[target].pos).distance_to(position) <= SkillRules.PUMPKIN_BLAST_RADIUS + GameConfig.PLAYER_RADIUS:
						_slow(target, SkillRules.PUMPKIN_SLOW, SkillRules.PUMPKIN_SLOW_SECONDS)
			"blizzard", "smoke":
				if float(zone.timer) <= 0.0:
					events.append({"type": "zone_end", "kind": kind, "pos": position})
					skill_zones.remove_at(zone_index)
					continue
				var zone_radius := SkillRules.BLIZZARD_RADIUS if kind == "blizzard" else SkillRules.SMOKE_RADIUS
				var zone_slow := SkillRules.BLIZZARD_SLOW if kind == "blizzard" else SkillRules.SMOKE_SLOW
				for target in players.size():
					if _is_enemy(owner, target) and Vector2(players[target].pos).distance_to(position) <= zone_radius + GameConfig.PLAYER_RADIUS * 0.5:
						_slow(target, zone_slow, 0.25)
			"spores":
				if float(zone.timer) <= 0.0:
					events.append({"type": "zone_end", "kind": kind, "pos": position})
					skill_zones.remove_at(zone_index)
					continue
				for target in players.size():
					if not _is_enemy(owner, target) or _dodging(target) or int(target) in (zone.hit as Array): continue
					var offset: Vector2 = Vector2(players[target].pos) - position
					if offset.length() > SkillRules.SPORES_RADIUS + GameConfig.PLAYER_RADIUS * 0.5: continue
					_slow(target, SkillRules.SPORES_SLOW, 0.4)
					if _skill_hit(target, owner, "spores", offset.normalized() if offset.length() > 1.0 else Vector2.UP, 0.0): (zone.hit as Array).append(target)
			"fire":
				if float(zone.timer) <= 0.0:
					skill_zones.remove_at(zone_index)
					continue
				if owner < 0 or owner >= players.size(): continue
				var burned: Array = players[owner].get("trail_hits", [])
				for target in players.size():
					if not _is_enemy(owner, target) or _dodging(target) or int(target) in burned: continue
					if Vector2(players[target].pos).distance_to(position) > SkillRules.FIRE_RADIUS + GameConfig.PLAYER_RADIUS * 0.5: continue
					if _skill_hit(target, owner, "fire", Vector2.ZERO, 0.0): burned.append(target)
				players[owner].trail_hits = burned
			"shroom":
				if float(zone.timer) <= 0.0:
					events.append({"type": "zone_end", "kind": kind, "pos": position})
					skill_zones.remove_at(zone_index)
					continue
				# Cualquiera que la pise y le falte un corazón se cura (también los rivales: ojo dónde la plantas).
				for picker in players.size():
					var someone: Dictionary = players[picker]
					if bool(someone.get("ghost", false)) or bool(someone.get("disconnected", false)): continue
					if int(someone.get("hp", GameConfig.PLAYER_HEARTS)) >= GameConfig.PLAYER_HEARTS: continue
					if Vector2(someone.pos).distance_to(position) > SkillRules.SHROOM_PICK_RADIUS + GameConfig.PLAYER_RADIUS * 0.5: continue
					_heal(picker, 1, "shroom")
					skill_zones.remove_at(zone_index)
					break

func _blast(owner: int, position: Vector2, radius: float, kind: String, push: float) -> void:
	events.append({"type": "blast", "kind": kind, "pos": position, "radius": radius, "owner": owner})
	_ignite_barrels_in_radius(position, radius)
	for target in players.size():
		if not _is_enemy(owner, target) or _dodging(target): continue
		var offset: Vector2 = Vector2(players[target].pos) - position
		if offset.length() > radius + GameConfig.PLAYER_RADIUS * 0.5: continue
		_skill_hit(target, owner, kind, offset.normalized() if offset.length() > 1.0 else Vector2.UP, push)

# Fase 23 ------------------------------------------------------------------------------------------

func _add_zone(owner: int, kind: String, position: Vector2, timer: float) -> Dictionary:
	var zone := {"id": next_shot_id, "kind": kind, "owner": owner, "pos": position, "timer": timer, "state": "on"}
	next_shot_id += 1
	skill_zones.append(zone)
	return zone

func _place_trap(index: int, kind: String, target: Vector2, limit: int) -> void:
	var owned: Array[int] = []
	for zone_index in skill_zones.size():
		if String(skill_zones[zone_index].kind) == kind and int(skill_zones[zone_index].owner) == index: owned.append(zone_index)
	if owned.size() >= limit:
		events.append({"type": "zone_end", "kind": kind, "pos": skill_zones[owned[0]].pos})
		skill_zones.remove_at(owned[0])
	skill_zones.append({"id": next_shot_id, "kind": kind, "owner": index, "pos": _clear_point(players[index].pos, target), "timer": 0.0, "state": "arming"})
	next_shot_id += 1

func _slow(target: int, multiplier: float, seconds: float) -> void:
	# Si ya va más frenado, se queda como está; si va igual, dura lo que más quede; si no, el nuevo frenazo.
	var player := players[target]
	var left := float(player.get("slow_left", 0.0))
	var current := float(player.get("slow_mult", 1.0)) if left > 0.0 else 1.0
	if current < multiplier: return
	player.slow_left = maxf(left, seconds) if is_equal_approx(current, multiplier) else seconds
	player.slow_mult = multiplier

func _heal(index: int, amount: int, source: String) -> void:
	if not _uses_hearts(): return
	var player := players[index]
	var before := int(player.get("hp", GameConfig.PLAYER_HEARTS))
	player.hp = mini(GameConfig.PLAYER_HEARTS, before + amount)
	if int(player.hp) > before:
		_refresh_score(index)
		events.append({"type": "heal", "player": index, "pos": player.pos, "by": source, "hp": int(player.hp)})

# Mordisco de la rata: salto corto y le quita doblones al que pilla al caer (directamente, sin tirarlos al suelo).
func _bite(index: int, target: Vector2) -> void:
	var player := players[index]
	var origin: Vector2 = player.pos
	var landing := _clear_point(origin, target)
	player.pos = _move_player(landing, Vector2.ZERO)
	_ignite_barrels_on_segment(origin, player.pos, GameConfig.PLAYER_RADIUS)
	player.invuln = maxf(float(player.invuln), 0.15)
	player.dash_left = 0.0
	events.append({"type": "bite_jump", "player": index, "from": origin, "to": player.pos})
	var best := -1
	var best_distance := SkillRules.BITE_RADIUS + GameConfig.PLAYER_RADIUS
	for victim in players.size():
		if not _is_enemy(index, victim) or _dodging(victim) or float(players[victim].invuln) > 0.0: continue
		var distance: float = Vector2(players[victim].pos).distance_to(player.pos)
		if distance < best_distance:
			best = victim
			best_distance = distance
	if best < 0: return
	var amount := mini(SkillRules.BITE_STEAL, int(players[best].coins))
	var offset: Vector2 = Vector2(players[best].pos) - Vector2(player.pos)
	_knockback(best, offset.normalized() if offset.length() > 1.0 else Vector2.RIGHT, SkillRules.BITE_PUSH)
	players[best].stun = maxf(float(players[best].stun), 0.15)
	if amount > 0:
		players[best].coins = int(players[best].coins) - amount
		player.coins = int(player.coins) + amount
		player.stolen = int(player.get("stolen", 0)) + amount
		_refresh_score(best)
		_refresh_score(index)
	events.append({"type": "bite_steal", "owner": index, "target": best, "amount": amount, "pos": players[best].pos})

# Estocada del caballero: golpe estrecho y largo delante, empuja mucho.
func _thrust(index: int, direction: Vector2) -> void:
	var origin: Vector2 = players[index].pos
	_ignite_barrels_on_segment(origin, origin + direction * SkillRules.range_of("thrust"), SkillRules.THRUST_HALF_WIDTH + GameConfig.PLAYER_RADIUS * 0.5)
	for target in players.size():
		if not _is_enemy(index, target): continue
		var offset: Vector2 = Vector2(players[target].pos) - origin
		var along := offset.dot(direction)
		var across := absf(offset.cross(direction))
		if along < -GameConfig.PLAYER_RADIUS or along > SkillRules.range_of("thrust") + GameConfig.PLAYER_RADIUS: continue
		if across > SkillRules.THRUST_HALF_WIDTH + GameConfig.PLAYER_RADIUS * 0.5: continue
		if _dodging(target):
			events.append({"type": "near_miss", "player": target})
			continue
		_skill_hit(target, index, "thrust", direction, SkillRules.THRUST_PUSH)

# Mordisco del vampiro: golpe corto delante; si quita un corazón, el vampiro recupera uno.
func _fang(index: int, direction: Vector2) -> void:
	var origin: Vector2 = players[index].pos
	_ignite_barrels_in_cone(origin, direction, SkillRules.range_of("fang"), SkillRules.FANG_HALF_ANGLE)
	var landed := false
	for target in players.size():
		if not _is_enemy(index, target): continue
		var offset: Vector2 = Vector2(players[target].pos) - origin
		if offset.length() > SkillRules.range_of("fang") + GameConfig.PLAYER_RADIUS: continue
		if offset.length() > GameConfig.PLAYER_RADIUS and absf(direction.angle_to(offset)) > SkillRules.FANG_HALF_ANGLE: continue
		if _dodging(target):
			events.append({"type": "near_miss", "player": target})
			continue
		if _skill_hit(target, index, "fang", offset.normalized() if offset.length() > 1.0 else direction, SkillRules.FANG_PUSH): landed = true
	if landed: _heal(index, 1, "fang")

# Murciélagos del vampiro: vuela a donde apuntas (atraviesa lo que haya) y no le dan durante un momento.
func _bats(index: int, target: Vector2) -> void:
	var player := players[index]
	var origin: Vector2 = player.pos
	player.pos = _move_player(_clear_point(origin, target), Vector2.ZERO)
	player.invuln = maxf(float(player.invuln), SkillRules.BATS_INVULN)
	player.dash_left = 0.0
	events.append({"type": "bats", "player": index, "from": origin, "to": player.pos})

# Embestida del caballero (va como un dash largo en línea recta) y rastro de fuego del diablillo.
func _update_special_moves(delta: float) -> void:
	for index in players.size():
		var player := players[index]
		player.invisible_left = maxf(0.0, float(player.get("invisible_left", 0.0)) - delta)
		if float(player.get("charge_left", 0.0)) > 0.0:
			player.charge_left = maxf(0.0, float(player.charge_left) - delta)
			if float(player.dash_left) <= 0.0: player.charge_left = 0.0
			for target in players.size():
				if not _is_enemy(index, target) or _dodging(target): continue
				if Vector2(players[target].pos).distance_to(player.pos) > SkillRules.CHARGE_CONTACT + GameConfig.PLAYER_RADIUS: continue
				if _skill_hit(target, index, "charge", Vector2(player.charge_dir), SkillRules.CHARGE_PUSH):
					players[target].stun = maxf(float(players[target].stun), SkillRules.CHARGE_STUN)
				player.charge_left = 0.0
				player.dash_left = 0.0
				break
		if float(player.get("trail_left", 0.0)) > 0.0:
			player.trail_left = maxf(0.0, float(player.trail_left) - delta)
			var last: Vector2 = player.get("trail_last", player.pos)
			if Vector2(player.pos).distance_to(last) >= SkillRules.FIRE_SPACING:
				_add_zone(index, "fire", player.pos, SkillRules.FIRE_SECONDS)
				player.trail_last = player.pos

# La fosa no tira los doblones al suelo: se los lleva directamente el nigromante.
func _open_pit(owner: int, position: Vector2) -> void:
	events.append({"type": "pit_open", "pos": position, "owner": owner, "radius": SkillRules.PIT_RADIUS})
	for target in players.size():
		if not _is_enemy(owner, target) or _dodging(target): continue
		if Vector2(players[target].pos).distance_to(position) > SkillRules.PIT_RADIUS + GameConfig.PLAYER_RADIUS * 0.5: continue
		var result := _apply_hit(target, owner, 0.0, SkillRules.PIT_STEAL, SkillRules.PIT_STEAL, 0.0, "skill_pit", mode == "survival")
		if bool(result.get("applied", false)):
			players[target].rooted_left = SkillRules.PIT_ROOT_SECONDS
			events.append({"type": "skill_hit", "skill": "pit", "owner": owner, "target": target, "pos": players[target].pos, "dir": Vector2.ZERO, "stolen": int(result.dropped)})

func _vacuum_coins(delta: float) -> void:
	for coin in coins:
		if int(coin.get("carried", 0)) != 0: continue
		var best := -1
		var best_distance := GameConfig.COIN_VACUUM_RADIUS
		for index in players.size():
			var player := players[index]
			if bool(player.get("disconnected", false)) or bool(player.get("ghost", false)) or SpellRules.is_active(player, "sheep"): continue
			if int(coin.owner) == index and float(coin.lock) > 0.0: continue
			var distance: float = Vector2(player.pos).distance_to(coin.pos)
			if distance < best_distance:
				best = index
				best_distance = distance
		if best >= 0:
			var pull := lerpf(GameConfig.COIN_VACUUM_SPEED * 2.2, GameConfig.COIN_VACUUM_SPEED, best_distance / GameConfig.COIN_VACUUM_RADIUS)
			coin.pos = Vector2(coin.pos).move_toward(players[best].pos, pull * delta)

# Bots ---------------------------------------------------------------------------------------

func _bot_goal_distance(index: int) -> float:
	var goal: Variant = players[index].get("bot_goal", Vector2.ZERO)
	if goal is Vector2 and goal != Vector2.ZERO: return Vector2(players[index].pos).distance_to(goal)
	return 0.0

func _bot_dash(index: int, direction: Vector2) -> void:
	var player := players[index]
	if player.dash_cd > 0.0 or player.dash_lock > 0.0 or SpellRules.is_active(player, "sheep"): return
	player.dash_dir = direction
	player.dash_left = GameConfig.DASH_DURATION
	player.dash_cd = GameConfig.SPELL_BOOTS_DASH_COOLDOWN if SpellRules.is_active(player, "boots") else GameConfig.DASH_COOLDOWN
	events.append({"type": "dash_started", "player": index, "pos": player.pos, "dir": direction})

# Si le viene un proyectil de cara, a veces lo esquiva con el dash hacia un lado.
func _bot_dodge(index: int, delta: float) -> void:
	var player := players[index]
	player.bot_dodge_left = maxf(0.0, float(player.get("bot_dodge_left", 0.0)) - delta)
	if float(player.bot_dodge_left) > 0.0 or player.dash_cd > 0.0: return
	for shot in skill_shots:
		if not _is_enemy(int(shot.owner), index) or String(shot.phase) == "back": continue
		var offset: Vector2 = Vector2(player.pos) - Vector2(shot.pos)
		if offset.length() > GameConfig.BOT_DODGE_DISTANCE or offset.normalized().dot(shot.dir) < 0.92: continue
		player.bot_dodge_left = GameConfig.BOT_DODGE_THINK_SECONDS
		if rng.randf() < minf(0.95, GameConfig.BOT_DODGE_CHANCE * _bot_tuning("dodge")):
			var side := Vector2(shot.dir).orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
			_bot_dash(index, side)
		return

func _bot_skills(index: int, delta: float) -> void:
	var player := players[index]
	player.bot_skill_left = float(player.bot_skill_left) - delta
	if float(player.bot_skill_left) > 0.0 or bots_skill_global_left > 0.0: return
	player.bot_skill_left = rng.randf_range(GameConfig.BOT_SKILL_MIN_SECONDS, GameConfig.BOT_SKILL_MAX_SECONDS) * _bot_tuning("wait")
	# Los primeros segundos los bots no disparan: el jugador tiene tiempo de situarse.
	if elapsed < GameConfig.BOT_SKILL_GRACE_SECONDS: return
	for slot in [1, 0]:
		if not SkillRules.can_cast(player, slot): continue
		var skill := SkillRules.skill_for(String(player.character), slot)
		var aim: Variant = _bot_skill_aim(index, skill)
		if aim == null: continue
		player.aim = aim
		_use_skill(index, slot)
		bots_skill_global_left = GameConfig.BOT_SKILL_GLOBAL_SECONDS
		return

const MELEE_SKILLS := ["cleave", "roar", "bite", "thrust", "charge", "fang"]

## Fase 24: rival al que perseguir para pegarle de cerca, o -1.
func _bot_hunt_target(index: int) -> int:
	var player := players[index]
	if elapsed < GameConfig.BOT_SKILL_GRACE_SECONDS or _bot_far_ahead(index): return -1
	var ready := false
	for slot in 2:
		if SkillRules.skill_for(String(player.character), slot) in MELEE_SKILLS and SkillRules.can_cast(player, slot): ready = true
	if not ready: return -1
	var best := -1
	var best_distance := GameConfig.BOT_HUNT_RADIUS
	for target in players.size():
		if not _is_enemy(index, target) or bool(players[target].get("ghost", false)) or float(players[target].invuln) > 0.0: continue
		if float(players[target].get("invisible_left", 0.0)) > 0.0: continue
		var human := not bool(players[target].get("is_bot", false))
		if human and (elapsed < float(players[target].get("bot_spare_until", -1.0)) or int(players[target].coins) < GameConfig.BOT_HUNT_HUMAN_COINS * (1 if bot_level == "hard" else 2)): continue
		if not human and int(players[target].coins) < 2: continue
		var distance: float = Vector2(player.pos).distance_to(players[target].pos)
		if distance < best_distance:
			best = target
			best_distance = distance
	return best

# Devuelve el punto al que apuntaría el bot, o null si esa habilidad no le sirve ahora.
func _bot_skill_aim(index: int, skill: String) -> Variant:
	var player := players[index]
	var origin: Vector2 = player.pos
	var best := -1
	var best_distance := INF
	for target in players.size():
		if not _is_enemy(index, target) or float(players[target].invuln) > 0.0: continue
		if float(players[target].get("invisible_left", 0.0)) > 0.0: continue   # fase 23: en el humo no se le ve
		if not bool(players[target].get("is_bot", false)) and elapsed < float(players[target].get("bot_spare_until", -1.0)): continue
		# Fase 18: pegar al que no lleva doblones no le quita nada (salvo en Último en Pie, donde quita vidas):
		# los bots ya no machacan al que acaba de empezar o lo ha perdido todo.
		if mode != "survival" and int(players[target].coins) <= 0: continue
		var distance := origin.distance_to(players[target].pos)
		if distance < best_distance:
			best = target
			best_distance = distance
	var error := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * GameConfig.BOT_AIM_ERROR * _bot_tuning("aim")
	# Fase 23: las de curarse y las que salen de uno mismo.
	if skill == "shroom":
		if int(player.get("hp", GameConfig.PLAYER_HEARTS)) < GameConfig.PLAYER_HEARTS and rng.randf() < 0.7: return origin + Vector2(player.look_dir) * 30.0
		return null
	if skill == "firetrail":
		var trail_goal: Variant = player.get("bot_goal", Vector2.ZERO)
		if (best >= 0 and best_distance < 220.0) or (trail_goal is Vector2 and trail_goal != Vector2.ZERO and origin.distance_to(trail_goal) > 200.0):
			return origin if rng.randf() < 0.6 else null
		return null
	if skill == "smoke":
		if best >= 0 and best_distance < 170.0 and int(player.coins) >= 3: return origin
		for shot in skill_shots:
			if _is_enemy(int(shot.owner), index) and origin.distance_to(shot.pos) < 140.0: return origin
		return null
	if skill == "blink" or skill == "bats":
		var goal: Variant = player.get("bot_goal", Vector2.ZERO)
		if goal is Vector2 and goal != Vector2.ZERO and origin.distance_to(goal) > 170.0 and rng.randf() < 0.5: return goal
		if best >= 0 and best_distance < 80.0 and int(player.coins) >= 6: return origin + (origin - Vector2(players[best].pos)).normalized() * 200.0
		return null
	if best < 0: return null
	var enemy: Dictionary = players[best]
	# Contra personas, los bots fallan más y no disparan siempre que pueden (pegaban demasiado).
	if not bool(enemy.get("is_bot", false)):
		if skill != "roar" and rng.randf() > minf(0.95, GameConfig.BOT_FIRE_CHANCE_VS_HUMAN * _bot_tuning("fire")): return null
		error *= GameConfig.BOT_AIM_ERROR_VS_HUMAN_MULT
	var enemy_pos: Vector2 = enemy.pos
	var enemy_vel: Vector2 = enemy.get("vel", Vector2.ZERO)
	match skill:
		"ember", "skull", "wrench":
			var speed := SkillRules.EMBER_SPEED if skill == "ember" else (SkillRules.SKULL_SPEED if skill == "skull" else SkillRules.WRENCH_SPEED)
			if best_distance > SkillRules.range_of(skill) * 0.85: return null
			if not ArenaPhysics.segment_clear(origin, enemy_pos, player_hitbox_rects): return null
			return enemy_pos + enemy_vel * (best_distance / speed) * GameConfig.BOT_AIM_LEAD + error
		"cleave":
			if best_distance > SkillRules.range_of("cleave") + GameConfig.PLAYER_RADIUS: return null
			return enemy_pos
		"roar":
			if best_distance <= SkillRules.range_of("roar") * 0.8 and int(enemy.coins) > 0: return enemy_pos
			for shot in skill_shots:
				if _is_enemy(int(shot.owner), index) and origin.distance_to(shot.pos) < 120.0: return origin
			return null
		"mine":
			if best_distance > SkillRules.range_of("mine"): return null
			return enemy_pos + enemy_vel * 0.45 + error
		"pit":
			if best_distance > SkillRules.range_of("pit"): return null
			return enemy_pos + enemy_vel * SkillRules.PIT_WARN_SECONDS * GameConfig.BOT_AIM_LEAD + error * 1.5
		"icicle", "hook", "trident", "crows":
			var shot_speed := float(SkillRules.shot_spec("crow" if skill == "crows" else skill).speed)
			if best_distance > SkillRules.range_of(skill) * 0.85: return null
			if skill == "hook" and best_distance < 110.0: return null
			if not ArenaPhysics.segment_clear(origin, enemy_pos, player_hitbox_rects): return null
			return enemy_pos + enemy_vel * (best_distance / shot_speed) * GameConfig.BOT_AIM_LEAD + error
		"blizzard", "spores", "barrel":
			if best_distance > SkillRules.range_of(skill): return null
			var flight := SkillRules.BARREL_FLIGHT_SECONDS if skill == "barrel" else 0.3
			return enemy_pos + enemy_vel * flight * GameConfig.BOT_AIM_LEAD + error * 1.2
		"pumpkin":
			if best_distance > SkillRules.range_of("pumpkin"): return null
			return enemy_pos + enemy_vel * 0.45 + error
		"bite":
			if best_distance > SkillRules.range_of("bite") + 30.0 or int(enemy.coins) <= 0: return null
			return enemy_pos
		"thrust", "fang":
			if best_distance > SkillRules.range_of(skill) + GameConfig.PLAYER_RADIUS: return null
			return enemy_pos
		"charge":
			if best_distance < 90.0 or best_distance > SkillRules.range_of("charge"): return null
			if not ArenaPhysics.segment_clear(origin, enemy_pos, player_hitbox_rects): return null
			return enemy_pos + enemy_vel * 0.2
	return null


func _update_safe_zone(delta: float) -> void:
	if mode == "greed" or practice: return
	if mode == "survival":
		safe_zone_step = GameConfig.SURVIVAL_ZONE_STEPS if sudden_death else mini(GameConfig.SURVIVAL_ZONE_STEPS, int(elapsed / GameConfig.SURVIVAL_ZONE_SECONDS))
		for index in players.size():
			var player: Dictionary = players[index]
			if player.ghost or bool(player.get("disconnected", false)): continue
			if ZoneRules.is_inside(player.pos, safe_zone_step): player.life_drain = GameConfig.SURVIVAL_DRAIN_SECONDS
			else:
				player.life_drain -= delta
				if player.life_drain <= 0:
					player.life_drain = GameConfig.SURVIVAL_DRAIN_SECONDS
					_apply_hit(index,-1,0,0,0,0)
		return
	var thresholds: Array = GameConfig.VOODOO_ZONE_TIMES
	for step_index in range(thresholds.size()):
		var step := (step_index + 1) * GameConfig.VOODOO_ZONE_STEP_SIZE
		var threshold := float(thresholds[step_index])
		if safe_zone_warning_step < step and remaining <= threshold + GameConfig.ZONE_WARNING_SECONDS:
			safe_zone_warning_step = step
			_pop(_message("zone_warning"), GameConfig.ZONE_WARNING_POSITION, GameConfig.ZONE_WARNING_COLOR)
			_tone(GameConfig.ZONE_WARNING_TONE_HZ, GameConfig.ZONE_WARNING_TONE_SECONDS)
		if safe_zone_step < step and remaining <= threshold:
			safe_zone_step = step
			events.append({"type": "zone_step", "step": step})
	var safe_rect := ZoneRules.safe_rect(safe_zone_step)
	for coin in coins:
		if int(coin.get("carried", 0)) != 0: continue
		if not safe_rect.has_point(coin.pos):
			coin.pos = _random_position_in_safe_zone()
			coin.fade_left = GameConfig.ZONE_COIN_FADE_SECONDS
			coin.fade_alpha = 0.0
		elif float(coin.get("fade_left", 0.0)) > 0.0:
			coin.fade_left = maxf(0.0, float(coin.fade_left) - delta)
			coin.fade_alpha = 1.0 - float(coin.fade_left) / GameConfig.ZONE_COIN_FADE_SECONDS
	for chest_index in range(chests.size()):
		if not safe_rect.has_point(chests[chest_index]):
			chests[chest_index] = _random_position_in_safe_zone()
			chest_fade_alpha[chest_index] = 0.0
		elif chest_fade_alpha[chest_index] < 1.0:
			chest_fade_alpha[chest_index] = minf(1.0, chest_fade_alpha[chest_index] + delta / GameConfig.ZONE_COIN_FADE_SECONDS)
	for index in range(players.size()):
		if bool(players[index].get("disconnected", false)) or bool(players[index].get("ghost", false)): continue
		var player: Dictionary = players[index]
		if safe_rect.has_point(player.pos):
			player.zone_drain_left = GameConfig.ZONE_DAMAGE_SECONDS
			continue
		# Fase 19: fuera de la zona se pierde vida (antes, doblones): un corazón cada ZONE_DAMAGE_SECONDS.
		var drain := ZoneRules.advance_drain(float(player.zone_drain_left), delta, GameConfig.ZONE_DAMAGE_SECONDS)
		player.zone_drain_left = float(drain.remaining)
		for _tick in range(int(drain.ticks)):
			if bool(player.get("ghost", false)): break
			player.invuln = 0.0
			_apply_hit(index, -1, 0.0, 0, 0, 0.0, "zone_hurt")

func _random_position_in_safe_zone() -> Vector2:
	var safe_rect := ZoneRules.safe_rect(safe_zone_step)
	var margin := GameConfig.ZONE_PICKUP_MARGIN
	for _attempt in range(GameConfig.ZONE_RANDOM_ATTEMPTS):
		var candidate := Vector2(rng.randf_range(safe_rect.position.x + margin, safe_rect.end.x - margin), rng.randf_range(safe_rect.position.y + margin, safe_rect.end.y - margin))
		if not _coin_position_is_clear(candidate): continue
		var near_coin := false
		for coin in coins:
			if candidate.distance_to(coin.pos) < GameConfig.ZONE_COIN_SEPARATION:
				near_coin = true
				break
		if not near_coin: return candidate
	return safe_rect.get_center()


func _apply_hit(victim_index: int, attacker_index: int, fraction: float, minimum: int, maximum: int, stun_seconds: float, text_key: String = "trap_zap", steal_direct: bool = false) -> Dictionary:
	if bool(players[victim_index].get("ghost", false)): return {"applied":false,"blocked":false}
	if mode == "greed" and attacker_index >= 0 and players[victim_index].team == players[attacker_index].team: return {"applied":false,"blocked":false}
	# Fase 19: en Voodoo Combo y Codicia los golpes ya no tiran doblones: quitan un corazón. Al quedarte sin
	# corazones mueres, sueltas todos los doblones y vuelves al rato (_kill y _respawn).
	var uses_hearts := _uses_hearts()
	if uses_hearts:
		fraction = 0.0
		minimum = 0
		maximum = 0
	var previous_combo := int(players[victim_index].combo)
	var result := HazardRules.resolve_hit(players[victim_index], fraction, minimum, maximum, stun_seconds)
	if result.blocked:
		events.append({"type":"cloak_broken","player":victim_index,"pos":players[victim_index].pos,"by":text_key})
		_pop(_message("trap_blocked"), players[victim_index].pos + OFFSET, Color("7fe7ff"), victim_index)
		_tone(720.0, 0.08)
		return result
	if not result.applied:
		return result
	players[victim_index] = result.victim
	if uses_hearts:
		players[victim_index].hp = maxi(0, int(players[victim_index].get("hp", GameConfig.PLAYER_HEARTS)) - 1)
		_refresh_score(victim_index)
		if attacker_index >= 0 and attacker_index != victim_index: players[victim_index].last_attacker = attacker_index
	if mode == "survival":
		players[victim_index].lives = maxi(0, int(players[victim_index].lives) - 1)
		if players[victim_index].lives == 0:
			players[victim_index].ghost = true
			players[victim_index].dash_left = 0.0
			events.append({"type":"eliminated","player":victim_index,"pos":players[victim_index].pos})
	if previous_combo > 0: events.append({"type": "combo_lost", "player": victim_index, "combo": previous_combo, "pos": players[victim_index].pos})
	var dropped := int(result.dropped)
	events.append({"type": "player_hit", "victim": victim_index, "attacker": attacker_index, "dropped": dropped, "direct": steal_direct, "hp": int(players[victim_index].get("hp", 0)), "by": text_key})
	# Pulido (fase 18): tras un golpe, los bots dejan respirar a la persona unos segundos.
	if not bool(players[victim_index].get("is_bot", false)): players[victim_index].bot_spare_until = elapsed + GameConfig.BOT_SPARE_HUMAN_SECONDS
	if steal_direct and attacker_index >= 0:
		players[attacker_index].coins += dropped
		_refresh_score(attacker_index)
	else:
		_drop_coins(victim_index, dropped)
	if attacker_index >= 0:
		players[attacker_index].stolen += dropped
		players[attacker_index].dashes += 1
	_hit_feedback()
	# Fase 17: solo un número corto sobre el que pierde ("-3"); el nombre de la trampa ya se ve en el dibujo.
	if dropped > 0: _pop("-%d" % dropped, players[victim_index].pos + OFFSET, GameConfig.LOSS_TEXT, victim_index)
	if uses_hearts and int(players[victim_index].hp) <= 0:
		# Si te remata una trampa o la zona poco después de que alguien te diera, la baja es suya.
		var killer := attacker_index
		if killer < 0 and int(players[victim_index].get("last_attacker", -1)) >= 0 and elapsed - float(players[victim_index].get("last_hit_at", -100.0)) < GameConfig.KILL_ASSIST_SECONDS:
			killer = int(players[victim_index].last_attacker)
		_kill(victim_index, killer)
	elif uses_hearts and attacker_index >= 0:
		players[victim_index].last_hit_at = elapsed
	return result

## Fase 19: Voodoo Combo y Codicia usan corazones; Último en Pie sigue con sus costuras y rondas.
func _uses_hearts() -> bool:
	return mode != "survival"

## Puntos: doblones que llevas más los puntos por cada baja (en Codicia cuenta lo guardado en el cofre).
func _refresh_score(index: int) -> void:
	var player: Dictionary = players[index]
	player.score = int(player.coins) + (int(player.get("kills", 0)) * GameConfig.KILL_POINTS if mode == "voodoo" else 0)

func _kill(victim_index: int, killer_index: int) -> void:
	var victim: Dictionary = players[victim_index]
	var carried := int(victim.coins)
	victim.coins = 0
	victim.combo = 0
	victim.deaths = int(victim.get("deaths", 0)) + 1
	_refresh_score(victim_index)
	_drop_coins(victim_index, carried, carried)
	if killer_index >= 0 and killer_index != victim_index and killer_index < players.size():
		players[killer_index].kills = int(players[killer_index].get("kills", 0)) + 1
		players[killer_index].stolen += carried
		_refresh_score(killer_index)
	victim.ghost = true
	victim.dead_left = GameConfig.RESPAWN_SECONDS
	victim.vel = Vector2.ZERO
	victim.dash_left = 0.0
	victim.recoil_left = 0.0
	victim.rooted_left = 0.0
	victim.slow_left = 0.0
	victim.stun = 0.0
	victim.last_attacker = -1
	events.append({"type": "player_killed", "victim": victim_index, "attacker": killer_index, "pos": victim.pos, "coins": carried})
	_tone(180.0, 0.25)

func _update_dead(delta: float) -> void:
	for index in players.size():
		var player: Dictionary = players[index]
		if float(player.get("dead_left", 0.0)) <= 0.0 or bool(player.get("disconnected", false)): continue
		player.dead_left = maxf(0.0, float(player.dead_left) - delta)
		if player.dead_left <= 0.0: _respawn(index)

## Vuelve en el sitio de salida que quede dentro de la zona y más lejos de los rivales vivos.
func _respawn(index: int) -> void:
	var player: Dictionary = players[index]
	var candidates: Array[Vector2] = []
	var safe_rect := ZoneRules.safe_rect(safe_zone_step) if mode == "voodoo" else Rect2(Vector2.ZERO, GameConfig.ARENA_SIZE)
	if mode == "greed":
		# En Codicia vuelves junto al cofre de tu equipo (tu salida de siempre).
		candidates.append(Vector2(arena.spawns[index % arena.spawns.size()]))
	else:
		for spawn: Vector2 in arena.spawns:
			if safe_rect.has_point(spawn): candidates.append(spawn)
		for _attempt in 6: candidates.append(_random_position_in_safe_zone() if mode == "voodoo" else _random_position())
	var best: Vector2 = candidates[0]
	var best_score := -INF
	for candidate in candidates:
		var nearest := 2000.0
		for other in players.size():
			if other == index or bool(players[other].get("ghost", false)) or not _is_enemy(index, other): continue
			nearest = minf(nearest, candidate.distance_to(players[other].pos))
		if nearest > best_score:
			best_score = nearest
			best = candidate
	player.pos = best
	player.ghost = false
	player.hp = GameConfig.PLAYER_HEARTS
	player.invuln = GameConfig.RESPAWN_INVULN_SECONDS
	player.zone_drain_left = GameConfig.ZONE_DAMAGE_SECONDS
	events.append({"type": "respawned", "player": index, "pos": best})


## total_value >= 0 (fase 19, al morir): se sueltan como mucho DEATH_DROP_MAX_COINS doblones que valen entre todos
## lo que llevabas. Quien los recoge se lleva ese valor tal cual, sin multiplicar por su combo (si no, los
## doblones se multiplicaban de muerte en muerte).
func _drop_coins(victim_index: int, count: int, total_value: int = -1) -> void:
	if count <= 0:
		return
	var values: Array[int] = []
	if total_value >= 0:
		count = mini(count, GameConfig.DEATH_DROP_MAX_COINS)
		for coin_index in count: values.append(total_value / count + (1 if coin_index < total_value % count else 0))
	for coin_index in range(count):
		var base_angle := rng.randf_range(0.0, TAU)
		var distance := rng.randf_range(GameConfig.DROPPED_COIN_MIN_DISTANCE, GameConfig.DROPPED_COIN_MAX_DISTANCE)
		var position: Vector2 = players[victim_index].pos + Vector2.RIGHT.rotated(base_angle) * distance
		for _attempt in range(8):
			if _coin_position_is_clear(position):
				break
			base_angle += PI / 4.0
			position = players[victim_index].pos + Vector2.RIGHT.rotated(base_angle) * distance
		if not _coin_position_is_clear(position):
			position = _random_position()
		var coin := {"pos": position, "owner": victim_index, "lock": GameConfig.DROPPED_COIN_LOCK_SECONDS, "phase": rng.randf_range(0.0, TAU)}
		if not values.is_empty(): coin["value"] = values[coin_index]
		coins.append(coin)


func _initialize_hazard_runtime() -> void:
	hazard_runtime.clear()
	for hazard in arena.get("hazards", []):
		hazard_runtime.append({"roots_state": "idle", "roots_timer": GameConfig.ROOTS_PERIOD, "roots_position": Vector2.ZERO, "player_cooldowns": [0.0, 0.0, 0.0, 0.0], "last_steam_cycle": -1, "barrel_state": "idle", "barrel_timer": 0.0})


func _update_arena_hazards(delta: float) -> void:
	if players.is_empty():
		return
	var hazards: Array = arena.get("hazards", [])
	for hazard_index in range(hazards.size()):
		var hazard: Dictionary = hazards[hazard_index]
		var runtime: Dictionary = hazard_runtime[hazard_index]
		var kind := String(hazard.get("type", ""))
		match kind:
			"lodo":
				pass
			"raices":
				_update_roots(runtime, delta)
			"pinchos":
				_update_spikes(hazard)
			"fantasma":
				_update_ghost(hazard, runtime, delta)
			"cinta":
				_update_conveyor(hazard, delta)
			"vapor":
				_update_steam(hazard, runtime, delta)
			"barril":
				_update_barrel(hazard, runtime, delta)
			"portal":
				_update_portal(hazard, runtime, delta)
			"rayo":
				_update_ray(hazard)


func _update_roots(runtime: Dictionary, delta: float) -> void:
	runtime.roots_timer = float(runtime.roots_timer) - delta
	var roots_state := String(runtime.roots_state)
	if roots_state == "idle" and runtime.roots_timer <= 0.0:
		runtime.roots_position = _random_position()
		runtime.roots_state = "warn"
		runtime.roots_timer = GameConfig.ROOTS_WARN_SECONDS
	elif roots_state == "warn" and runtime.roots_timer <= 0.0:
		runtime.roots_state = "active"
		runtime.roots_timer = GameConfig.ROOTS_ACTIVE_SECONDS
	elif roots_state == "active" and runtime.roots_timer <= 0.0:
		runtime.roots_state = "idle"
		runtime.roots_timer = GameConfig.ROOTS_PERIOD
	if String(runtime.roots_state) != "active":
		return
	for player_index in range(players.size()):
		if bool(players[player_index].get("disconnected", false)) or bool(players[player_index].get("ghost", false)): continue
		if players[player_index].rooted_left > 0.0 or players[player_index].pos.distance_to(runtime.roots_position) > GameConfig.ROOTS_RADIUS:
			continue
		var result := _apply_hit(player_index, -1, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX, 0.0, "trap_root")
		if result.applied:
			players[player_index].rooted_left = GameConfig.ROOTED_SECONDS


func _update_spikes(hazard: Dictionary) -> void:
	var current_state := HazardRules.spike_state(elapsed, float(hazard.get("phase", 0.0)), float(hazard.get("down", GameConfig.SPIKE_DOWN_SECONDS)), float(hazard.get("warn", GameConfig.SPIKE_WARN_SECONDS)), float(hazard.get("up", GameConfig.SPIKE_UP_SECONDS)))
	if current_state != "up":
		return
	for player_index in range(players.size()):
		if bool(players[player_index].get("disconnected", false)) or bool(players[player_index].get("ghost", false)): continue
		for tile in hazard.get("tiles", []):
			var rect := _tile_rect(tile).grow(GameConfig.PLAYER_RADIUS)
			if rect.has_point(players[player_index].pos):
				_apply_hit(player_index, -1, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX, GameConfig.HIT_STUN_SECONDS, "trap_zap")
				break


func _update_ghost(hazard: Dictionary, runtime: Dictionary, delta: float) -> void:
	var ghost_pos := _ghost_position(hazard)
	var cooldowns: Array = runtime.player_cooldowns
	for index in range(players.size()):
		if bool(players[index].get("disconnected", false)) or bool(players[index].get("ghost", false)): continue
		cooldowns[index] = maxf(0.0, float(cooldowns[index]) - delta)
		if cooldowns[index] <= 0.0 and players[index].pos.distance_to(ghost_pos) <= GameConfig.PLAYER_RADIUS + GameConfig.GHOST_RADIUS:
			_apply_hit(index, -1, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX, GameConfig.GHOST_STUN_SECONDS, "trap_ghost")
			cooldowns[index] = GameConfig.GHOST_IGNORE_SECONDS
	runtime.player_cooldowns = cooldowns


func _update_conveyor(hazard: Dictionary, delta: float) -> void:
	var direction := _json_point(hazard.get("dir", [1.0, 0.0])).normalized()
	var motion := direction * GameConfig.CONVEYOR_SPEED * delta
	for tile in hazard.get("tiles", []):
		var rect := _tile_rect(tile)
		for player_index in range(players.size()):
			if bool(players[player_index].get("disconnected", false)) or bool(players[player_index].get("ghost", false)): continue
			if rect.has_point(players[player_index].pos):
				players[player_index].pos = _move_player(players[player_index].pos, motion)
		for coin in coins:
			if rect.has_point(coin.pos):
				coin.pos += motion


func _update_steam(hazard: Dictionary, runtime: Dictionary, _delta: float) -> void:
	var state_now := HazardRules.steam_state(elapsed, GameConfig.STEAM_PERIOD, GameConfig.STEAM_WARN_SECONDS, GameConfig.STEAM_BLAST_SECONDS)
	if state_now != "blast":
		return
	var cycle := floori(elapsed / GameConfig.STEAM_PERIOD)
	if int(runtime.last_steam_cycle) == cycle:
		return
	runtime.last_steam_cycle = cycle
	var center := _json_point(hazard.get("center", []))
	for player_index in range(players.size()):
		if bool(players[player_index].get("disconnected", false)) or bool(players[player_index].get("ghost", false)): continue
		var offset: Vector2 = players[player_index].pos - center
		if offset.length() > GameConfig.STEAM_RADIUS:
			continue
		var direction := offset.normalized() if offset.length() > 0.01 else Vector2.UP
		var result := _apply_hit(player_index, -1, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX, GameConfig.STEAM_STUN_SECONDS, "trap_steam")
		if result.applied:
			players[player_index].pos = _move_player(players[player_index].pos, direction * GameConfig.STEAM_PUSH_DISTANCE)


func _update_barrel(hazard: Dictionary, runtime: Dictionary, delta: float) -> void:
	var center := _json_point(hazard.get("center", []))
	var state_now := String(runtime.barrel_state)
	if state_now == "idle":
		for player_index in range(players.size()):
			if bool(players[player_index].get("disconnected", false)) or bool(players[player_index].get("ghost", false)): continue
			if players[player_index].dash_left > 0.0 and players[player_index].pos.distance_to(center) <= GameConfig.BARREL_CONTACT_RADIUS + GameConfig.PLAYER_RADIUS:
				_ignite_barrel(runtime)
				break
	elif state_now == "fusing":
		runtime.barrel_timer = float(runtime.barrel_timer) - delta
		if runtime.barrel_timer <= 0.0:
			runtime.barrel_state = "exploding"
			runtime.barrel_timer = GameConfig.BARREL_EXPLOSION_SECONDS
			_explode_barrel(center)
	elif state_now == "exploding":
		runtime.barrel_timer = float(runtime.barrel_timer) - delta
		if runtime.barrel_timer <= 0.0:
			runtime.barrel_state = "hidden"
			runtime.barrel_timer = GameConfig.BARREL_RESPAWN_SECONDS
	elif state_now == "hidden":
		runtime.barrel_timer = float(runtime.barrel_timer) - delta
		if runtime.barrel_timer <= 0.0:
			runtime.barrel_state = "idle"


func _explode_barrel(center: Vector2) -> void:
	for player_index in range(players.size()):
		if bool(players[player_index].get("disconnected", false)) or bool(players[player_index].get("ghost", false)): continue
		var offset: Vector2 = players[player_index].pos - center
		if offset.length() > GameConfig.BARREL_RADIUS:
			continue
		var direction := offset.normalized() if offset.length() > 0.01 else Vector2.UP
		var result := _apply_hit(player_index, -1, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX, 0.0, "trap_barrel")
		if result.applied:
			players[player_index].pos = _move_player(players[player_index].pos, direction * GameConfig.BARREL_PUSH_DISTANCE)


func _update_portal(hazard: Dictionary, runtime: Dictionary, delta: float) -> void:
	var cooldowns: Array = runtime.player_cooldowns
	for index in range(players.size()):
		if bool(players[index].get("disconnected", false)) or bool(players[index].get("ghost", false)): continue
		cooldowns[index] = maxf(0.0, float(cooldowns[index]) - delta)
		if cooldowns[index] > 0.0:
			continue
		var a := _json_point(hazard.get("a", []))
		var b := _json_point(hazard.get("b", []))
		var source := a
		var destination := b
		if players[index].pos.distance_to(a) > GameConfig.PORTAL_RADIUS:
			if players[index].pos.distance_to(b) > GameConfig.PORTAL_RADIUS:
				continue
			source = b
			destination = a
		var direction: Vector2 = players[index].vel.normalized()
		if direction == Vector2.ZERO:
			direction = (destination - source).normalized()
		players[index].pos = _move_player(destination + direction * GameConfig.PORTAL_EXIT_DISTANCE, Vector2.ZERO)
		cooldowns[index] = GameConfig.PORTAL_COOLDOWN_SECONDS
		_pop(_message("trap_portal"), players[index].pos + OFFSET, Color("7fe7ff"), index)
		_tone(760.0, 0.1)
	runtime.player_cooldowns = cooldowns


func _update_ray(hazard: Dictionary) -> void:
	var center := _json_point(hazard.get("center", []))
	var direction := Vector2.RIGHT.rotated(elapsed * TAU / GameConfig.RAY_PERIOD)
	var ends := [center + direction * GameConfig.RAY_LENGTH, center - direction * GameConfig.RAY_LENGTH]
	for player_index in range(players.size()):
		if bool(players[player_index].get("disconnected", false)) or bool(players[player_index].get("ghost", false)): continue
		var hit := false
		for endpoint in ends:
			if HazardRules.ray_hits(players[player_index].pos, center, endpoint, GameConfig.RAY_HIT_RADIUS):
				hit = true
				break
		if hit and elapsed - float(players[player_index].get("ray_hit_at", -100.0)) >= GameConfig.RAY_HIT_COOLDOWN:
			var outcome := _apply_hit(player_index, -1, GameConfig.TRAP_DROP_PCT, GameConfig.TRAP_DROP_MIN, GameConfig.TRAP_DROP_MAX, GameConfig.HIT_STUN_SECONDS, "trap_ray")
			if bool(outcome.get("applied", false)): players[player_index]["ray_hit_at"] = elapsed


func _start_roll(index: int) -> void:
	roll_player = index
	var order := _score_order()
	var place := order.find(index)
	var player_position := "first" if place == 0 else ("last" if place == order.size() - 1 else "middle")
	roll_result = ItemTable.roll(player_position, rng)
	roll_time = 0.8
	_tone(420.0, 0.12)


func _update_opened_chests(delta: float) -> void:
	for index in range(opened_chests.size() - 1, -1, -1):
		opened_chests[index].elapsed = float(opened_chests[index].elapsed) + delta
		if opened_chests[index].elapsed >= GameConfig.CHEST_OPEN_SECONDS:
			opened_chests.remove_at(index)


func _update_roll(delta: float) -> void:
	if roll_time <= 0.0: return
	roll_time -= delta
	if roll_time <= 0.0 and roll_player >= 0:
		players[roll_player].item = roll_result
		players[roll_player].item_time = 0.0
		events.append({"type": "item_rolled", "player": roll_player, "item": roll_result})
		_tone(880.0, 0.16)


func _use_spell_for_bot(index: int) -> void:
	var player: Dictionary = players[index]
	if not SpellRules.can_activate(player): return
	var item := String(player.item)
	if SpellRules.duration(item) > 0.0 and item != "sheep":
		var useful := item in ["cloak", "boots", "ring"]
		if item == "magnet":
			for coin in coins:
				if player.pos.distance_to(coin.pos) <= GameConfig.SPELL_MAGNET_RADIUS: useful = true; break
		if useful:
			if mode == "survival" and item == "ring": _use_spell(index)
			else:
				player.item_time = SpellRules.duration(item)
				events.append({"type":"item_used","player":index,"item":item})
	elif _spell_is_useful(index, item):
		_cast_instant_spell(index)


func _spell_is_useful(index: int, item: String) -> bool:
	var player: Dictionary = players[index]
	if item == "frost":
		for j in range(players.size()):
			if bool(players[j].get("disconnected", false)) or bool(players[j].get("ghost", false)): continue
			if j != index and player.pos.distance_to(players[j].pos) <= GameConfig.SPELL_FROST_RADIUS: return true
	if item == "sheep": return _leader_index() != index
	if item == "pin":
		for j in range(players.size()):
			if bool(players[j].get("disconnected", false)) or bool(players[j].get("ghost", false)): continue
			if j != index and player.pos.distance_to(players[j].pos) <= GameConfig.SPELL_PIN_RANGE: return true
	if item == "bomb":
		for j in range(players.size()):
			if _is_enemy(index, j) and player.pos.distance_to(players[j].pos) <= SkillRules.range_of("bomb") + SkillRules.BOMB_RADIUS * 0.5: return true
	if item == "gold_rain": return true
	return false


func _cast_instant_spell(index: int) -> void:
	var player: Dictionary = players[index]
	var item := String(player.item)
	var cast_event := {"type": "item_used", "player": index, "item": item}
	if item == "sheep": cast_event["target"] = _spell_target(index)
	if item == "frost": cast_event["targets"] = _spell_targets_in_radius(index, GameConfig.SPELL_FROST_RADIUS)
	events.append(cast_event)
	match item:
		"frost":
			for j in range(players.size()):
				if bool(players[j].get("disconnected", false)) or bool(players[j].get("ghost", false)): continue
				if j == index or (mode == "greed" and players[j].team == player.team) or player.pos.distance_to(players[j].pos) > GameConfig.SPELL_FROST_RADIUS: continue
				if SpellRules.is_active(players[j], "cloak"):
					events.append({"type":"cloak_broken","player":j,"pos":players[j].pos,"by":"frost"})
					players[j].item = ""
					players[j].item_time = 0.0
				else:
					players[j].stun = GameConfig.SPELL_FROST_SECONDS
					players[j].frozen_left = GameConfig.SPELL_FROST_SECONDS
		"sheep":
			var leader := _spell_target(index)
			if leader != index:
				pending_sheep.append({"owner":index,"target":leader,"time":GameConfig.SPELL_SHEEP_TRAVEL_SECONDS})
		"pin":
			var aim: Vector2 = SkillRules.direction(player.pos, _aim_point(index), player.look_dir)
			if bool(player.get("is_bot", false)):
				var nearest := -1
				var nearest_distance := GameConfig.SPELL_PIN_RANGE
				for j in players.size():
					if j == index or bool(players[j].get("disconnected", false)) or bool(players[j].get("ghost", false)): continue
					if mode == "greed" and players[j].team == player.team: continue
					var distance: float = player.pos.distance_to(players[j].pos)
					if distance < nearest_distance: nearest = j; nearest_distance = distance
				if nearest >= 0: aim = player.pos.direction_to(players[nearest].pos)
			_fire_pin(index, aim)
		"bomb":
			var target := _aim_point(index)
			if bool(player.get("is_bot", false)):
				var victim := -1
				var victim_distance := INF
				for j in players.size():
					if _is_enemy(index, j) and player.pos.distance_to(players[j].pos) < victim_distance:
						victim = j
						victim_distance = player.pos.distance_to(players[j].pos)
				if victim >= 0: target = Vector2(players[victim].pos) + Vector2(players[victim].get("vel", Vector2.ZERO)) * SkillRules.BOMB_FLIGHT_SECONDS * 0.7
			target = SkillRules.clamp_target(player.pos, target, "bomb")
			skill_zones.append({"id": next_shot_id, "kind": "bomb", "owner": index, "pos": target, "from": player.pos, "timer": SkillRules.BOMB_FLIGHT_SECONDS, "state": "flying"})
			next_shot_id += 1
			cast_event["target"] = target
		"gold_rain":
			_gold_rain(index)
	player.item = ""
	player.item_time = 0.0
	_tone(720.0, 0.2)

# Lluvia de oro: caen unos cuantos doblones alrededor de quien la lanza (hay que recogerlos rápido).
# Fase 23: a mitad de partida llueven doblones por toda la arena (dentro de la zona), para que no decaiga.
func _midgame_rain() -> void:
	events.append({"type": "midgame_rain"})
	_pop(_message("midgame_rain"), Vector2(640, 150), GameConfig.GOLD)
	for order in GameConfig.MIDGAME_RAIN_COINS:
		var position := _random_position_in_safe_zone()
		coins.append({"pos": position, "owner": -1, "lock": 0.0, "phase": rng.randf_range(0.0, TAU)})
		events.append({"type": "coin_spawned", "pos": position, "order": order})

# Fase 23: contadores para los premios divertidos del podio.
func _count_fun_stats(step_events: Array) -> void:
	for event: Dictionary in step_events:
		match str(event.get("type", "")):
			"near_miss":
				var dodger := int(event.get("player", -1))
				if dodger >= 0 and dodger < players.size(): players[dodger].dodges = int(players[dodger].get("dodges", 0)) + 1
			"skill_hit":
				var hitter := int(event.get("owner", -1))
				if hitter >= 0 and hitter < players.size(): players[hitter].hits_dealt = int(players[hitter].get("hits_dealt", 0)) + 1
			"heal":
				var healer := int(event.get("player", -1))
				if healer >= 0 and healer < players.size(): players[healer].healed = int(players[healer].get("healed", 0)) + 1

func _bot_tuning(key: String) -> float:
	return float(GameConfig.BOT_LEVEL_TUNING.get(bot_level, GameConfig.BOT_LEVEL_TUNING["normal"]).get(key, 1.0))

func _gold_rain(index: int) -> void:
	var center: Vector2 = players[index].pos
	var start_angle := rng.randf_range(0.0, TAU)
	for order in SkillRules.GOLD_RAIN_COINS:
		var angle := start_angle + TAU * order / SkillRules.GOLD_RAIN_COINS
		var position := center + Vector2.from_angle(angle) * rng.randf_range(SkillRules.GOLD_RAIN_MIN, SkillRules.GOLD_RAIN_MAX)
		if not _coin_position_is_clear(position): position = _random_position_in_safe_zone()
		coins.append({"pos": position, "owner": -1, "lock": 0.0, "phase": rng.randf_range(0.0, TAU)})
		events.append({"type": "coin_spawned", "pos": position, "order": order})

func _spell_targets_in_radius(index: int, radius: float) -> Array[int]:
	var result: Array[int] = []
	for target in players.size():
		if target == index or bool(players[target].get("disconnected", false)) or bool(players[target].get("ghost", false)): continue
		if mode == "greed" and players[target].team == players[index].team: continue
		if players[index].pos.distance_to(players[target].pos) <= radius: result.append(target)
	return result

func _fire_pin(index: int, direction: Vector2) -> void:
	if direction.length_squared() < 0.001: direction = Vector2.RIGHT
	direction = direction.normalized()
	pin_projectiles.append({"id":next_pin_id,"owner":index,"pos":players[index].pos + direction * GameConfig.SPELL_PIN_SPAWN_OFFSET,"direction":direction,"distance":0.0})
	next_pin_id += 1

func _update_pin_projectiles(delta: float) -> void:
	for projectile_index in range(pin_projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = pin_projectiles[projectile_index]
		var start: Vector2 = projectile.pos
		var direction: Vector2 = projectile.direction
		var step_distance := minf(GameConfig.SPELL_PIN_SPEED * delta, GameConfig.SPELL_PIN_RANGE - float(projectile.distance))
		var finish := start + direction * step_distance
		var remove := finish.x <= 0.0 or finish.y <= 0.0 or finish.x >= GameConfig.ARENA_SIZE.x or finish.y >= GameConfig.ARENA_SIZE.y
		if not remove and not ArenaPhysics.segment_clear(start, finish, player_hitbox_rects): remove = true
		if not remove:
			_ignite_barrels_on_segment(start, finish, GameConfig.SPELL_PIN_HIT_RADIUS)
			for target in players.size():
				if target == int(projectile.owner) or bool(players[target].get("disconnected", false)) or bool(players[target].get("ghost", false)): continue
				if mode == "greed" and players[target].team == players[int(projectile.owner)].team: continue
				var segment := finish - start
				var ratio := clampf((players[target].pos - start).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
				if players[target].pos.distance_to(start + segment * ratio) > GameConfig.SPELL_PIN_HIT_RADIUS: continue
				var outcome := _apply_hit(target, int(projectile.owner), GameConfig.HIT_DROP_FRACTION, GameConfig.HIT_DROP_MIN, GameConfig.HIT_DROP_MAX, GameConfig.HIT_STUN_SECONDS)
				if bool(outcome.get("applied", false)):
					players[target].pos = _move_player(players[target].pos, direction * GameConfig.SPELL_PIN_PUSH_DISTANCE)
				events.append({"type":"spell_projectile_impact","pos":finish,"target":target,"owner":int(projectile.owner)})
				remove = true
				break
		if remove:
			events.append({"type":"spell_projectile_end","pos":finish})
			pin_projectiles.remove_at(projectile_index)
		else:
			projectile.pos = finish
			projectile.distance = float(projectile.distance) + step_distance
			if float(projectile.distance) >= GameConfig.SPELL_PIN_RANGE:
				events.append({"type":"spell_projectile_end","pos":finish})
				pin_projectiles.remove_at(projectile_index)

func _update_pending_sheep(delta: float) -> void:
	for index in range(pending_sheep.size() - 1, -1, -1):
		var curse: Dictionary = pending_sheep[index]
		curse.time = maxf(0.0, float(curse.time) - delta)
		if float(curse.time) > 0.0: continue
		var target := int(curse.target)
		if target >= 0 and target < players.size() and not bool(players[target].get("disconnected", false)) and not bool(players[target].get("ghost", false)):
			if SpellRules.is_active(players[target], "cloak"):
				events.append({"type":"cloak_broken","player":target,"pos":players[target].pos,"by":"sheep"})
				players[target].item = ""
				players[target].item_time = 0.0
			else:
				players[target].item = "sheep"
				players[target].item_time = GameConfig.SPELL_SHEEP_SECONDS
				players[target].sheep += 1
				events.append({"type":"sheep_transformed","player":target,"owner":int(curse.owner),"pos":players[target].pos})
		pending_sheep.remove_at(index)


func _use_spell(index: int) -> void:
	if players.is_empty() or index >= players.size() or not SpellRules.can_activate(players[index]): return
	if bool(players[index].get("ghost", false)): return
	var item := String(players[index].item)
	if mode == "survival" and item == "ring":
		players[index].lives = mini(GameConfig.SURVIVAL_LIVES, int(players[index].lives) + 1)
		players[index].item = ""
		events.append({"type":"item_used","player":index,"item":"stitch"})
		return
	if SpellRules.duration(item) > 0.0 and item != "sheep":
		events.append({"type": "item_used", "player": index, "item": item})
		players[index] = SpellRules.activate(players[index])
		_tone(720.0, 0.2)
	elif item in ["pin", "bomb", "gold_rain", "frost"] or _spell_is_useful(index, item):
		# Fase 17: los hechizos que se apuntan salen siempre (antes no salían si no había nadie cerca).
		_cast_instant_spell(index)

func _json_point(value: Variant) -> Vector2:
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO


func _tile_rect(tile: Variant) -> Rect2:
	var values: Variant = tile if tile is Array else String(tile).split(" ", false)
	if values.size() < 4:
		return Rect2()
	return Rect2(Vector2(float(values[0]), float(values[1])), Vector2(float(values[2]), float(values[3])))


func _terrain_speed(position: Vector2) -> float:
	var speed_multiplier := 1.0
	for hazard in arena.get("hazards", []):
		if String(hazard.get("type", "")) != "lodo":
			continue
		var center := _json_point(hazard.get("center", []))
		var radius: Variant = hazard.get("radius", [0.0, 0.0])
		if radius is Array and radius.size() >= 2:
			var normalized := (position - center) / Vector2(float(radius[0]), float(radius[1]))
			if normalized.length_squared() <= 1.0:
				speed_multiplier = minf(speed_multiplier, float(hazard.get("speed_mult", 0.6)))
	return speed_multiplier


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


func _coin_position_is_clear(position: Vector2) -> bool:
	if position.x < 16.0 or position.x > GameConfig.ARENA_SIZE.x - 16.0 or position.y < 16.0 or position.y > GameConfig.ARENA_SIZE.y - 16.0:
		return false
	for obstacle in obstacle_rects:
		var closest := Vector2(clampf(position.x, obstacle.position.x, obstacle.end.x), clampf(position.y, obstacle.position.y, obstacle.end.y))
		if closest.distance_to(position) < 16.0:
			return false
	return true


func _random_position() -> Vector2:
	for _attempt in range(100):
		var candidate := Vector2(rng.randf_range(60, 1140), rng.randf_range(60, 540))
		var clear := true
		for cell in arena.get("blocked", {}):
			var rect := Rect2(Vector2(cell) * 40.0, Vector2.ONE * 40.0).grow(18.0)
			if rect.has_point(candidate):
				clear = false
				break
		if clear:
			for coin in coins:
				if candidate.distance_to(coin.pos) < 35.0:
					clear = false
					break
		if clear:
			return candidate
	return Vector2(600.0, 300.0)


func _get_obstacle_rects(obstacles: Array) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for obstacle in obstacles:
		var values: Array = obstacle.get("rect", [])
		if values.size() >= 4:
			rects.append(Rect2(Vector2(float(values[0]), float(values[1])), Vector2(float(values[2]), float(values[3]))))
	return rects


func _get_obstacle_hitboxes(obstacles: Array) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for obstacle in obstacles:
		var values: Array = obstacle.get("hitbox", obstacle.get("rect", []))
		if values.size() >= 4:
			rects.append(Rect2(Vector2(float(values[0]), float(values[1])), Vector2(float(values[2]), float(values[3]))))
	return rects


func _move_player(position: Vector2, motion: Vector2) -> Vector2:
	var feet := position + Vector2(0.0, GameConfig.PLAYER_FOOT_OFFSET)
	var moved_feet := ArenaPhysics.move_circle(feet, motion, GameConfig.PLAYER_FOOT_RADIUS, player_hitbox_rects)
	var center := moved_feet - Vector2(0.0, GameConfig.PLAYER_FOOT_OFFSET)
	return Vector2(clampf(center.x, GameConfig.PLAYER_RADIUS, GameConfig.ARENA_SIZE.x - GameConfig.PLAYER_RADIUS), clampf(center.y, GameConfig.PLAYER_RADIUS, GameConfig.ARENA_SIZE.y - GameConfig.PLAYER_RADIUS))


func _separate_players() -> void:
	for first_index in range(players.size()):
		if bool(players[first_index].get("disconnected", false)) or bool(players[first_index].get("ghost", false)): continue
		for second_index in range(first_index + 1, players.size()):
			if bool(players[second_index].get("disconnected", false)) or bool(players[second_index].get("ghost", false)): continue
			_check_bump(first_index, second_index)
			var separated := ArenaPhysics.separate_pair(players[first_index].pos, players[second_index].pos, GameConfig.PLAYER_RADIUS, obstacle_rects)
			players[first_index].pos = separated[0]
			players[second_index].pos = separated[1]


# Dos muñecos que se chocan andando rebotan un poco (sin perder doblones): se nota el golpe y suena.
func _check_bump(first_index: int, second_index: int) -> void:
	var a := players[first_index]
	var b := players[second_index]
	var offset: Vector2 = Vector2(b.pos) - Vector2(a.pos)
	if offset.length() > GameConfig.PLAYER_RADIUS * 2.0: return
	if a.dash_left > 0.0 or b.dash_left > 0.0 or a.recoil_left > 0.0 or b.recoil_left > 0.0: return
	if float(a.get("bump_cd", 0.0)) > 0.0 or float(b.get("bump_cd", 0.0)) > 0.0: return
	if mode == "greed" and a.get("team") == b.get("team"): return
	var normal := offset.normalized() if offset.length() > 0.01 else Vector2.RIGHT
	var closing: float = (Vector2(a.vel) - Vector2(b.vel)).dot(normal)
	if closing < GameConfig.PLAYER_BUMP_MIN_SPEED: return
	for pair: Array in [[a, -normal], [b, normal]]:
		var player: Dictionary = pair[0]
		player.recoil_dir = pair[1]
		player.recoil_left = GameConfig.PLAYER_BUMP_SECONDS
		player.recoil_speed = GameConfig.PLAYER_BUMP_DISTANCE / GameConfig.PLAYER_BUMP_SECONDS
		player.bump_cd = GameConfig.PLAYER_BUMP_COOLDOWN
	events.append({"type": "player_bump", "a": first_index, "b": second_index, "pos": (Vector2(a.pos) + Vector2(b.pos)) * 0.5})

# Los doblones nuevos salen en racimo dentro de la zona segura; si no cabe ninguno, sueltos.
func _spawn_coin_cluster(count: int) -> void:
	var safe_rect := ZoneRules.safe_rect(safe_zone_step).grow(-GameConfig.ZONE_PICKUP_MARGIN)
	for _attempt in range(GameConfig.COIN_CLUSTER_ATTEMPTS):
		var center := Vector2(rng.randf_range(safe_rect.position.x, safe_rect.end.x), rng.randf_range(safe_rect.position.y, safe_rect.end.y))
		var group: Array[Vector2] = []
		for offset in ArenaGen.cluster_offsets(rng.randf_range(0.0, TAU), count):
			var candidate := center + offset
			if not safe_rect.has_point(candidate) or not _coin_position_is_clear(candidate): break
			var near := false
			for coin in coins:
				if candidate.distance_to(coin.pos) < GameConfig.ZONE_COIN_SEPARATION: near = true
			for other in group:
				if candidate.distance_to(other) < GameConfig.ZONE_COIN_SEPARATION: near = true
			if near: break
			group.append(candidate)
		if group.size() == count:
			for order in group.size():
				coins.append({"pos": group[order], "owner": -1, "lock": 0.0, "phase": rng.randf_range(0.0, TAU)})
				events.append({"type": "coin_spawned", "pos": group[order], "order": order})
			return
	for _index in count: _spawn_coin()

func _spawn_coin() -> void:
	coins.append({"pos": _random_position_in_safe_zone(), "owner": -1, "lock": 0.0, "phase": rng.randf_range(0.0, TAU)})
	events.append({"type": "coin_spawned", "pos": coins.back().pos})


func _leader_index() -> int:
	if players.is_empty(): return -1
	var best := -1
	for i in range(players.size()):
		if bool(players[i].get("disconnected", false)) or bool(players[i].get("ghost", false)): continue
		if best < 0 or (int(players[i].lives) > int(players[best].lives) if mode == "survival" else players[i].score > players[best].score): best = i
	return best


func _score_order() -> Array[int]:
	var indices: Array[int] = []
	for i in range(players.size()): indices.append(i)
	indices.sort_custom(func(a: int, b: int) -> bool: return players[a].score > players[b].score)
	return indices
func _check_survival_round() -> void:
	var alive: Array[int] = []
	for index in players.size():
		if not bool(players[index].ghost) and not bool(players[index].get("disconnected",false)): alive.append(index)
	if alive.size() <= 1:
		_finish_round(alive[0] if alive.size() == 1 else -1)
	elif remaining <= 0:
		var maximum := 0
		for index in alive: maximum = maxi(maximum,int(players[index].lives))
		var leaders: Array[int] = []
		for index in alive:
			if int(players[index].lives) == maximum: leaders.append(index)
		if leaders.size() == 1: _finish_round(leaders[0])
		else: sudden_death = true

func _spell_target(caster: int) -> int:
	var best := caster
	var maximum := -1
	for index in players.size():
		if index == caster or bool(players[index].ghost) or bool(players[index].get("disconnected",false)): continue
		if mode == "greed" and players[index].team == players[caster].team: continue
		var value := int(players[index].lives) if mode == "survival" else int(players[index].coins)
		if value > maximum: maximum = value; best = index
	return best

func _deposit(delta: float) -> void:
	for index in players.size():
		var player: Dictionary = players[index]
		if bool(player.get("disconnected",false)) or int(player.coins) <= 0: continue
		var base: Vector2 = GameConfig.TEAM_BASES[int(player.team)]
		if player.pos.distance_to(base) > GameConfig.TEAM_DEPOSIT_RADIUS:
			player.deposit_left = 0.0
			continue
		player.deposit_left -= delta
		while player.deposit_left <= 0 and player.coins > 0:
			player.deposit_left += GameConfig.TEAM_DEPOSIT_SECONDS
			player.coins -= 1
			_refresh_score(index)
			player.deposited += 1
			team_scores[int(player.team)] += 1
			events.append({"type":"deposit","player":index,"team":player.team,"pos":player.pos,"base":base,"value":1})

func _finish_round(winner: int) -> void:
	if round_wait > 0 or finished: return
	if winner >= 0:
		players[winner].round_wins += 1
		if int(players[winner].round_wins) >= GameConfig.SURVIVAL_ROUND_WINS:
			_finish_match()
			return
	round_wait = GameConfig.SURVIVAL_BREAK_SECONDS
	events.append({"type":"round_over","winner":winner,"next_round":round_number + 1})

func _next_round() -> void:
	var old_players := players.duplicate(true)
	var next_config := round_config.duplicate(true)
	next_config.seed = rng.randi()
	next_config["arena_id"] = ""
	next_config["previous_arena"] = arena.map_id
	var number := round_number + 1
	setup(next_config)
	round_number = number
	for index in players.size():
		players[index].round_wins = old_players[index].round_wins
		players[index].medals = old_players[index].medals
		players[index]["disconnected"] = old_players[index].get("disconnected",false)
	events.append({"type":"round_started","snapshot":snapshot()})

