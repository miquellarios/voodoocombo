extends SceneTree

# Puntos al final de partida: una "persona" que va a la moneda más cercana (con un poco de retraso y sin
# esquivar) contra 3 bots, en las 4 arenas. Sirve para ajustar los bots y que una persona pueda ganar.
# Con "-- novato": una persona nueva, que tarda más en reaccionar, apunta peor y a ratos se queda parada.
func _initialize() -> void:
	var novice := "novato" in OS.get_cmdline_user_args()
	# Fase 19: con "-- luchador" la persona además dispara la bola de fuego al rival más cercano (apuntando regular).
	var fighter := "luchador" in OS.get_cmdline_user_args()
	var arenas := ["cripta", "cienaga", "taller", "biblioteca"]
	var human_total := 0
	var bot_total := 0
	var human_wins := 0
	var best_bot_total := 0
	var games := 0
	var total_bot_hits := 0
	var total_trap_hits := 0
	for arena in arenas:
		for seed in [5, 13, 21, 34]:
			var sim := MatchSim.new()
			sim.setup({"seed": seed, "mode": "voodoo", "arena_id": arena, "players": [
				{"name": "Persona", "character": "mago", "is_bot": false},
				{"name": "B", "character": "trol", "is_bot": true},
				{"name": "C", "character": "gnomo", "is_bot": true},
				{"name": "D", "character": "nigro", "is_bot": true}]})
			var dt := 1.0 / 60.0
			var think := 0.0
			var move := Vector2.ZERO
			var hits_by_bots := 0
			var hits_by_traps := 0
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			while not sim.finished:
				think -= dt
				if think <= 0.0:
					think = rng.randf_range(0.45, 0.8) if novice else rng.randf_range(0.18, 0.32)   # una persona reacciona cada 0,2-0,3 s
					var me: Vector2 = sim.players[0].pos
					var best := Vector2.ZERO
					var best_d := INF
					for coin in sim.coins:
						var d: float = me.distance_to(coin.pos)
						if d < best_d: best_d = d; best = coin.pos
					move = (best - me).normalized() if best_d < INF else Vector2.ZERO
					move = move.rotated(rng.randf_range(-0.6, 0.6) if novice else rng.randf_range(-0.25, 0.25))
					if novice and rng.randf() < 0.15: move = Vector2.ZERO
				var mine: Dictionary = {"move": move}
				if fighter and float(sim.players[0].get("s1_cd", 0.0)) <= 0.0 and rng.randf() < 0.05:
					var me2: Vector2 = sim.players[0].pos
					var target := Vector2.INF
					for other in range(1, 4):
						if bool(sim.players[other].get("ghost", false)): continue
						if me2.distance_to(sim.players[other].pos) < 320.0 and (target == Vector2.INF or me2.distance_to(sim.players[other].pos) < me2.distance_to(target)): target = sim.players[other].pos
					if target != Vector2.INF:
						mine["aim"] = target + Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
						mine["skill1"] = true
				var inputs: Array[Dictionary] = [mine, {}, {}, {}]
				sim.step(dt, inputs)
				for event in sim.pop_events():
					if str(event.type) == "player_hit" and int(event.get("victim", -1)) == 0:
						if int(event.get("attacker", -1)) >= 0: hits_by_bots += 1
						else: hits_by_traps += 1
			var scores := []
			for p in sim.players: scores.append(int(p.score))
			var best_bot: int = max(scores[1], max(scores[2], scores[3]))
			human_total += scores[0]
			best_bot_total += best_bot
			bot_total += scores[1] + scores[2] + scores[3]
			if scores[0] > best_bot: human_wins += 1
			games += 1
			print("%-10s semilla %2d  persona %4d  bots %s" % [arena, seed, scores[0], str(scores.slice(1))])
			print("      golpes a la persona: de bots %d, de trampas %d · muertes persona %d · bajas bots %s" % [hits_by_bots, hits_by_traps, int(sim.players[0].get("deaths", 0)), str([int(sim.players[1].get("kills", 0)), int(sim.players[2].get("kills", 0)), int(sim.players[3].get("kills", 0))])])
			total_bot_hits += hits_by_bots
			total_trap_hits += hits_by_traps
	print("mejor bot de media %.0f" % [best_bot_total / float(games)])
	print("media persona %.0f · media bot %.0f · partidas ganadas por la persona: %d/%d" % [human_total / float(games), bot_total / float(games * 3), human_wins, games])
	print("golpes a la persona por partida: de bots %.1f, de trampas %.1f" % [total_bot_hits / float(games), total_trap_hits / float(games)])
	quit()
