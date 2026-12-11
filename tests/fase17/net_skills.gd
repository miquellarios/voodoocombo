extends SceneTree

# Fase 17: dos clientes de verdad usan sus habilidades por la red (WebSocket o ENet).
# A = nigromante (calavera y fosa), B = gnomo (llave y minas). Se acercan, se apuntan y lanzan.
# Uso (ver tools/test-skills-network.sh): godot --headless --path . --script res://tests/fase17/net_skills.gd -- A|B [ws://...]

var net: Node
var role := ""
var room: Dictionary = {}
var elapsed := 0.0
var ready_sent := false
var vote_sent := false
var sequence := 0
var input_clock := 0.0
var skill_clock := 0.0
var next_slot := 0
var my_pos := Vector2.ZERO
var rival_pos := Vector2.ZERO
var counts := {"cast": 0, "hit": 0, "shots": 0, "mines": 0, "pits": 0, "snapshots": 0}
var code_path := "res://.godot-tmp/test-skills-code.txt"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	role = OS.get_cmdline_user_args()[0]
	net = root.get_node("Net")
	net.connected.connect(func():
		if role == "A": net.create_room.rpc_id(1, "Necro", "nigro", {}, GameConfig.NET_VERSION, "voodoo")
		else: net.join_room.rpc_id(1, FileAccess.get_file_as_string(code_path).strip_edges(), "Gnomo", "gnomo", {}, GameConfig.NET_VERSION)
	)
	net.room_changed.connect(_room)
	net.events_received.connect(_events)
	net.snapshot_received.connect(_snapshot)
	net.room_failed.connect(func(reason: String): push_error(reason); quit(1))
	var target := "127.0.0.1"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("ws://"): target = argument
	if role == "B":
		while not FileAccess.file_exists(code_path): await create_timer(0.1).timeout
	assert(net.join_server(target, 17777) == OK)

func _room(value: Dictionary) -> void:
	room = value
	if role == "A" and room.has("code"):
		var file := FileAccess.open(code_path, FileAccess.WRITE)
		file.store_string(str(room.code))
	if room.phase == "voting" and not vote_sent:
		vote_sent = true
		net.lobby_action.rpc_id(1, "vote", {"arena": "cripta"})

func _snapshot(snapshot: Dictionary) -> void:
	counts.snapshots += 1
	var me := net.multiplayer.get_unique_id()
	for index in (snapshot.players as Array).size():
		var player: Dictionary = snapshot.players[index]
		var mine := index < (room.get("players", []) as Array).size() and int(room.players[index].peer_id) == me
		if mine: my_pos = player.pos
		else: rival_pos = player.pos
	if not (snapshot.get("skill_shots", []) as Array).is_empty(): counts.shots += 1
	for zone: Dictionary in snapshot.get("skill_zones", []):
		if String(zone.get("kind", "")) == "mine": counts.mines += 1
		if String(zone.get("kind", "")) == "pit": counts.pits += 1

func _events(events: Array) -> void:
	for event: Dictionary in events:
		var type := String(event.get("type", ""))
		if type == "skill_cast": counts.cast += 1
		if type == "skill_hit": counts.hit += 1
		if type == "match_over":
			var ok: bool = counts.cast > 0 and counts.shots > 0 and counts.mines > 0 and counts.pits > 0 and counts.hit > 0
			print("%s %s %s" % ["NETSKILLS PASS" if ok else "NETSKILLS FAIL", role, str(counts)])
			net.leave_server()
			quit(0 if ok else 1)

func _process(delta: float) -> bool:
	elapsed += delta
	if elapsed > 60.0:
		push_error("timeout " + role + " " + str(counts))
		quit(1)
	if room.is_empty(): return false
	if room.phase == "lobby" and not ready_sent and (room.players as Array).size() >= 2 and elapsed > 2.0:
		ready_sent = true
		net.lobby_action.rpc_id(1, "ready")
	if room.phase == "playing":
		input_clock += delta
		skill_clock += delta
		var move := Vector2.ZERO
		if my_pos != Vector2.ZERO and rival_pos != Vector2.ZERO and my_pos.distance_to(rival_pos) > 170.0:
			move = (rival_pos - my_pos).normalized()
		if input_clock >= GameConfig.NET_TICK:
			input_clock -= GameConfig.NET_TICK
			sequence += 1
			net.submit_input.rpc_id(1, sequence, move, false, false)
		if skill_clock >= 0.45 and rival_pos != Vector2.ZERO:
			skill_clock = 0.0
			sequence += 1
			net.intent.rpc_id(1, sequence, "skill%d" % (next_slot + 1), rival_pos)
			next_slot = 1 - next_slot
	return false
