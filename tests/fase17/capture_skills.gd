extends SceneTree

# Captura de prueba de la fase 17: juega unos segundos con cada personaje lanzando habilidades a los bots.
var out_dir := ""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	out_dir = OS.get_environment("CAPTURE_DIR")
	if out_dir.is_empty(): out_dir = "/tmp/capturas"
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var only := OS.get_environment("CAPTURE_CHAR")
	for character in ["mago", "trol", "gnomo", "nigro"]:
		if not only.is_empty() and character != only: continue
		await _play(character)
	quit(0)

func _play(character: String) -> void:
	var profile: Node = root.get_node("Profile")
	profile.nick = "Miquel"
	profile.character = character
	var game := load("res://scenes/main/main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	var roster: Array = [
		{"name": "Miquel", "character": character, "is_bot": false},
		{"name": "Mordisquitos", "character": "trol" if character != "trol" else "mago", "is_bot": true},
		{"name": "Conde Costura", "character": "gnomo" if character != "gnomo" else "mago", "is_bot": true},
		{"name": "Dama del Pantano", "character": "nigro" if character != "nigro" else "mago", "is_bot": true}]
	game.call("_begin_match", "", {"players": roster, "seed": 7})
	await process_frame
	game.call("_start_countdown")
	game.countdown = 0.05
	var shots := [1.2, 2.4, 3.6, 5.0, 6.4]
	var shot_index := 0
	var cast_at := 0.6
	var slot := 0
	var t := 0.0
	while t < 7.0:
		await process_frame
		t += 1.0 / 30.0
		if game.state != "playing": continue
		var me: Dictionary = game.players[0]
		var target := -1
		var best := INF
		for i in range(1, game.players.size()):
			var d: float = Vector2(me.pos).distance_to(game.players[i].pos)
			if d < best: best = d; target = i
		if target >= 0:
			var aim: Vector2 = game.players[target].pos
			if character == "mago" and slot == 1: aim = Vector2(me.pos) + (aim - Vector2(me.pos)).normalized() * 180.0
			root.get_viewport().warp_mouse(aim + game.OFFSET)
			# andar un poco hacia el rival para que haya acción
			Input.action_release("move_right")
			Input.action_release("move_left")
			if absf(aim.x - me.pos.x) > 160: Input.action_press("move_right" if aim.x > me.pos.x else "move_left")
		if t >= cast_at:
			if slot == 0: game.pending_skill1 = true
			else: game.pending_skill2 = true
			slot = 1 - slot
			cast_at += 0.7
		if shot_index < shots.size() and t >= shots[shot_index]:
			await RenderingServer.frame_post_draw
			var path := "%s/%s_%d.png" % [out_dir, character, shot_index]
			root.get_viewport().get_texture().get_image().save_png(path)
			shot_index += 1
	Input.action_release("move_right")
	Input.action_release("move_left")
	game.queue_free()
	await process_frame
