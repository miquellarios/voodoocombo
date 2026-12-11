extends SceneTree

# Cuántos golpes recibe una persona que se mueve en círculos contra 3 bots (para ajustar la dificultad).
func _initialize() -> void:
	var total := 0
	for seed in [3, 7, 11, 19]:
		var sim := MatchSim.new()
		sim.setup({"seed": seed, "mode": "voodoo", "players": [
			{"name": "Persona", "character": "mago", "is_bot": false},
			{"name": "B", "character": "trol", "is_bot": true},
			{"name": "C", "character": "gnomo", "is_bot": true},
			{"name": "D", "character": "nigro", "is_bot": true}]})
		var hits := 0
		var t := 0.0
		while not sim.finished:
			t += 1.0 / 30.0
			var inputs: Array[Dictionary] = [{"move": Vector2.from_angle(t * 0.9)}, {}, {}, {}]
			sim.step(1.0 / 30.0, inputs)
			for event in sim.pop_events():
				if str(event.type) == "player_hit" and int(event.get("victim", -1)) == 0: hits += 1
		total += hits
		print("semilla ", seed, ": golpes a la persona = ", hits, " · doblones persona = ", int(sim.players[0].score))
	print("media de golpes a la persona por partida: ", total / 4.0)
	quit()
