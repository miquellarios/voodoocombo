extends SceneTree

func _initialize() -> void:
	for mode in ["voodoo", "survival", "greed"]:
		for seed in [3, 11]:
			var sim := MatchSim.new()
			var roster: Array = [
				{"name": "A", "character": "mago", "is_bot": true},
				{"name": "B", "character": "trol", "is_bot": true},
				{"name": "C", "character": "gnomo", "is_bot": true},
				{"name": "D", "character": "nigro", "is_bot": true}]
			sim.setup({"seed": seed, "mode": mode, "players": roster})
			var counts := {}
			var steps := 0
			var max_shots := 0
			var max_coins := 0
			while not sim.finished and steps < 30 * 200:
				var inputs: Array[Dictionary] = []
				for i in 4: inputs.append({})
				sim.step(1.0 / 30.0, inputs)
				steps += 1
				max_shots = maxi(max_shots, sim.skill_shots.size())
				max_coins = maxi(max_coins, sim.coins.size())
				for event in sim.pop_events():
					var key := str(event.type)
					if key in ["skill_cast", "skill_hit"]: key += ":" + str(event.skill)
					counts[key] = int(counts.get(key, 0)) + 1
			var scores := []
			for p in sim.players: scores.append("%s=%d(st%d,h%d)" % [p.character, int(p.score), int(p.stolen), int(p.hits)])
			print(mode, " seed ", seed, " t=", snappedf(sim.elapsed, 0.1), " ", scores, " maxshots=", max_shots, " maxcoins=", max_coins)
			var keys := counts.keys()
			keys.sort()
			var line := ""
			for k in keys:
				if str(k).begins_with("skill") or k in ["player_hit", "coin_taken", "dash_started", "near_miss", "blast", "pit_open", "item_used", "coin_grabbed", "blink"]: line += "%s:%d " % [k, counts[k]]
			print("   ", line)
	quit()
