extends SceneTree

# Fase 19: cuántas veces mueren los bots (y por qué) en cada arena, con 4 bots solos. Sirve para ver si una trampa
# (sobre todo el rayo de la biblioteca) mata demasiado.
func _initialize() -> void:
	for arena in ["cripta", "cienaga", "taller", "biblioteca"]:
		var deaths := 0
		var trap_hits := 0
		var skill_hits := 0
		var games := 0
		var by := {}
		for seed in [5, 13, 21, 34]:
			var sim := MatchSim.new()
			sim.setup({"seed": seed, "mode": "voodoo", "arena_id": arena, "players": [
				{"name": "A", "character": "mago", "is_bot": true}, {"name": "B", "character": "trol", "is_bot": true},
				{"name": "C", "character": "gnomo", "is_bot": true}, {"name": "D", "character": "nigro", "is_bot": true}]})
			var idle: Array[Dictionary] = [{}, {}, {}, {}]
			while not sim.finished:
				sim.step(1.0 / 60.0, idle)
				for event in sim.pop_events():
					if str(event.type) == "player_hit":
						if int(event.get("attacker", -1)) >= 0: skill_hits += 1
						else:
							trap_hits += 1
							by[str(event.get("by", "?"))] = int(by.get(str(event.get("by", "?")), 0)) + 1
			for p in sim.players: deaths += int(p.get("deaths", 0))
			games += 1
		print("%-10s por partida: muertes %.1f · golpes de trampa/zona %.1f · golpes de habilidad %.1f" % [arena, deaths / float(games), trap_hits / float(games), skill_hits / float(games)])
		print("           trampas: ", by)
	quit()
