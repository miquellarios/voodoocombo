extends SceneTree
# Fase 17: reparto de puntos por personaje y por posición de salida en 12 partidas solo con bots (para equilibrar).
func _initialize() -> void:
	var orders := [["mago","trol","gnomo","nigro"],["trol","mago","nigro","gnomo"],["gnomo","nigro","mago","trol"],["nigro","gnomo","trol","mago"]]
	var totals := {}
	for order in orders:
		for seed in [3, 11, 21]:
			var sim := MatchSim.new()
			var roster: Array = []
			for c in order: roster.append({"name": c, "character": c, "is_bot": true})
			sim.setup({"seed": seed, "mode": "voodoo", "players": roster})
			var steps := 0
			while not sim.finished and steps < 30 * 200:
				var inputs: Array[Dictionary] = [{}, {}, {}, {}]
				sim.step(1.0 / 30.0, inputs)
				steps += 1
				sim.pop_events()
			for i in 4:
				var key := "%s@%d" % [sim.players[i].character, i]
				totals[sim.players[i].character] = int(totals.get(sim.players[i].character, 0)) + int(sim.players[i].score)
				totals["idx%d" % i] = int(totals.get("idx%d" % i, 0)) + int(sim.players[i].score)
	print(totals)
	quit()
