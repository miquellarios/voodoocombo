extends SceneTree
## Fase 24: partidas completas de 4 bots con los 12 personajes en las 4 arenas, buscando errores y cosas raras.
func _init() -> void:
	var arenas := ["cripta", "pantano", "taller", "biblioteca"]
	var chars: Array = GameConfig.CHARACTER_IDS
	var problems := 0
	var total_kills := 0
	var skill_uses := {}
	var rounds := 0
	for arena in arenas:
		for group in 3:
			var setup_players: Array = []
			for slot in 4:
				setup_players.append({"name": "B%d" % slot, "character": chars[(group * 4 + slot) % chars.size()], "is_bot": true})
			var sim := MatchSim.new()
			sim.setup({"seed": 1000 + rounds, "mode": "voodoo", "arena_id": arena, "players": setup_players})
			var inputs: Array[Dictionary] = [{}, {}, {}, {}]
			var t := 0.0
			while sim.remaining > 0.0 and t < 100.0:
				sim.step(1.0 / 60.0, inputs)
				t += 1.0 / 60.0
				for event in sim.pop_events():
					if str(event.type) == "skill_cast": skill_uses[str(event.skill)] = int(skill_uses.get(str(event.skill), 0)) + 1
					if str(event.type) == "player_killed": total_kills += 1
				for player in sim.players:
					var p: Vector2 = player.pos
					if is_nan(p.x) or is_nan(p.y) or p.x < -50 or p.y < -50 or p.x > GameConfig.ARENA_SIZE.x + 50 or p.y > GameConfig.ARENA_SIZE.y + 50:
						print("PROBLEMA fuera de la arena: ", arena, " ", player.character, " ", p)
						problems += 1
						player.pos = GameConfig.ARENA_SIZE * 0.5
					if int(player.coins) < 0 or int(player.hp) < 0 or int(player.hp) > GameConfig.PLAYER_HEARTS:
						print("PROBLEMA valores: ", arena, " ", player.character, " coins=", player.coins, " hp=", player.hp)
						problems += 1
			var scores := []
			for player in sim.players: scores.append("%s:%d(k%d)" % [player.character, player.score, player.kills])
			print(arena, " g", group, " ", scores, " zonas=", sim.skill_zones.size(), " tiros=", sim.skill_shots.size())
			rounds += 1
	var unused := []
	for character in chars:
		for skill in SkillRules.kit(character):
			if not skill_uses.has(skill): unused.append(skill)
	print("bajas=", total_kills, " habilidades sin usar por los bots=", unused)
	print("usos=", skill_uses)
	print("PROBLEMAS=", problems)
	quit()
