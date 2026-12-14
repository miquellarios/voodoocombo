extends SceneTree

# Fase 20: la predicción del cliente en red mueve igual que el servidor (arrancar, frenar, girar).
# Sin lag: cada tick el cliente predice, el servidor aplica la misma entrada y, cada snapshot, el cliente
# reconcilia. Mide cuánto se separa lo que ve el jugador de lo que dice el servidor.
func _initialize() -> void:
	var sim := MatchSim.new()
	sim.setup({"seed": 3, "mode": "voodoo", "arena_id": "cripta", "players": [
		{"name": "A", "character": "mago", "is_bot": false, "peer_id": 1},
		{"name": "B", "character": "trol", "is_bot": false, "peer_id": 2}]})
	sim.arena["hazards"] = []
	sim.hazard_runtime.clear()
	sim.coins.clear()
	sim.players[0].pos = Vector2(600, 220)
	sim.players[1].pos = Vector2(1100, 560)
	var client := ClientMatch.new()
	client.setup(sim.snapshot(), 1)
	var dt := GameConfig.NET_TICK
	var pattern := [[Vector2.RIGHT, 0.5], [Vector2.ZERO, 0.3], [Vector2.UP, 0.4], [Vector2(-1, 1).normalized(), 0.6], [Vector2.LEFT, 0.2], [Vector2.RIGHT, 0.3], [Vector2.ZERO, 0.4]]
	var max_error := 0.0
	var snapshot_left := 0.0
	for step in pattern:
		var ticks := int(float(step[1]) / dt)
		for _tick in ticks:
			var move: Vector2 = step[0]
			client.predict(move, dt, false)
			sim.step(dt, [{"move": move, "seq": client.seq}, {}])
			snapshot_left -= dt
			if snapshot_left <= 0.0:
				snapshot_left += GameConfig.NET_SNAPSHOT_TICK
				client.receive(SnapshotCodec.prepare(sim.snapshot(), {1: client.seq}))
			max_error = maxf(max_error, client.predicted.distance_to(sim.players[0].pos))
	print("PREDICCION error maximo %.2f px" % max_error)
	print("PREDICCION " + ("OK" if max_error < 3.0 else "MAL"))
	quit()
