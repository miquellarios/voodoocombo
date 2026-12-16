class_name RoomDirectory
extends RefCounted

var rooms: Dictionary = {}
var membership: Dictionary = {}
var attempts: Dictionary = {}
var rng := RandomNumberGenerator.new()
var error := ""
var clock := 0.0

func _init() -> void:
	rng.randomize()

func validate(nick: String, character: String, cosmetics: Dictionary, version: String) -> bool:
	error = ""
	if version != GameConfig.NET_VERSION: error = "version"
	elif not NicknameRules.is_valid(nick) or nick.length() > 12: error = "nickname"
	elif not character in GameConfig.CHARACTER_IDS: error = "character"
	elif var_to_bytes(cosmetics).size() > GameConfig.RPC_MAX_BYTES: error = "cosmetics"
	for index in nick.length():
		if nick.unicode_at(index) < 32 or nick.unicode_at(index) == 127: error = "nickname"
	return error.is_empty()

func create(sender: int, nick: String, character: String, cosmetics: Dictionary, version: String, mode: String = "voodoo", public: bool = false, fixed_code: String = "") -> Dictionary:
	if not validate(nick, character, cosmetics, version): return {}
	if membership.has(sender): error = "already_joined"; return {}
	if rooms.size() >= GameConfig.NET_MAX_ROOMS: error = "server_full"; return {}
	var code := fixed_code
	if not code.is_empty() and rooms.has(code): error = "already_exists"; return {}
	while code.is_empty():
		for index in GameConfig.ROOM_CODE_LENGTH:
			code += GameConfig.ROOM_ALPHABET[rng.randi_range(0, GameConfig.ROOM_ALPHABET.length() - 1)]
		if rooms.has(code): code = ""
	var selected_mode := mode if GameConfig.MODES.has(mode) else "voodoo"
	rooms[code] = {"code": code, "players": [], "host": sender, "mode": selected_mode, "duration": 90, "phase": "lobby", "empty_since": clock, "arena_id": "", "bots": 0, "public": public, "public_since": clock}
	return _insert(sender, code, nick, character, cosmetics)

func join(sender: int, code: String, nick: String, character: String, cosmetics: Dictionary, version: String) -> Dictionary:
	error = ""
	var recent: Array = attempts.get(sender, [])
	recent = recent.filter(func(time: float): return clock - time < GameConfig.ROOM_ATTEMPT_WINDOW)
	attempts[sender] = recent
	if recent.size() >= GameConfig.ROOM_ATTEMPTS: error = "rate"; return {}
	recent.append(clock)
	if not validate(nick, character, cosmetics, version): return {}
	if membership.has(sender): error = "already_joined"; return {}
	if code.length() != GameConfig.ROOM_CODE_LENGTH or not rooms.has(code): error = "missing"; return {}
	var room: Dictionary = rooms[code]
	if room.phase != "lobby": error = "started"; return {}
	if room.players.size() >= GameConfig.ROOM_CAPACITY: error = "full"; return {}
	return _insert(sender, code, nick, character, cosmetics)

# Partida rápida: la sala pública de ese modo que más lleva esperando, en lobby y con hueco; si no hay, una nueva.
# Las salas de CREAR SALA son privadas: aquí no salen.
func quick(sender: int, nick: String, character: String, cosmetics: Dictionary, version: String, mode: String) -> Dictionary:
	if not validate(nick, character, cosmetics, version): return {}
	if membership.has(sender): error = "already_joined"; return {}
	var selected_mode := mode if GameConfig.MODES.has(mode) else "voodoo"
	var best := ""
	for code: String in rooms:
		var room: Dictionary = rooms[code]
		if not bool(room.get("public", false)) or room.mode != selected_mode or room.phase != "lobby": continue
		if room.players.is_empty() or room.players.size() >= GameConfig.ROOM_CAPACITY: continue
		if best.is_empty() or float(room.public_since) < float(rooms[best].public_since): best = code
	if best.is_empty(): return create(sender, nick, character, cosmetics, version, selected_mode, true)
	return _insert(sender, best, nick, character, cosmetics)

# Una sala pública arranca sola: con 4 humanos, a los 30 s si hay al menos 2, o si alguien pide empezar con bots.
func public_should_start(room: Dictionary) -> bool:
	if not bool(room.get("public", false)) or room.phase != "lobby" or room.players.is_empty(): return false
	var humans: int = room.players.size()
	if humans >= GameConfig.ROOM_CAPACITY: return true
	if bool(room.get("start_now", false)): return true
	return humans >= 2 and clock - float(room.public_since) >= GameConfig.QUICK_AUTOSTART_SECONDS

func start_public(room: Dictionary) -> void:
	room.erase("start_now")
	room.bots = GameConfig.ROOM_CAPACITY - room.players.size()
	if room.mode == "greed": room.bots = 4 - room.players.size()
	for player: Dictionary in room.players: player.ready = true

func _insert(sender: int, code: String, nick: String, character: String, cosmetics: Dictionary) -> Dictionary:
	var room: Dictionary = rooms[code]
	room.players.append({"peer_id": sender, "name": nick.strip_edges(), "character": character, "cosmetics": cosmetics.duplicate(true), "ready": false, "is_bot": false})
	membership[sender] = code
	room.bots = mini(int(room.bots), GameConfig.ROOM_CAPACITY - room.players.size())
	return room

func leave(sender: int) -> Dictionary:
	var room := for_peer(sender)
	membership.erase(sender)
	if room.is_empty(): return {}
	for index in range(room.players.size() - 1, -1, -1):
		if room.players[index].peer_id == sender: room.players.remove_at(index)
	if room.players.is_empty(): room.empty_since = clock
	elif room.host == sender: room.host = room.players[0].peer_id
	return room

func for_peer(sender: int) -> Dictionary:
	return rooms.get(membership.get(sender, ""), {})

func public_state(room: Dictionary) -> Dictionary:
	var result := {}
	for key in ["code", "players", "host", "mode", "duration", "phase", "arena_id", "bots"]:
		result[key] = room[key]
	result["public"] = bool(room.get("public", false))
	result["public_wait"] = clock - float(room.get("public_since", clock))
	if room.has("vote"): result["vote_state"] = room.vote.snapshot()
	if room.phase == "loading" and room.has("sim"): result["initial"] = room.sim.snapshot()
	return result.duplicate(true)

func step(delta: float) -> Array[String]:
	clock += delta
	var expired: Array[String] = []
	for code: String in rooms.keys():
		var room: Dictionary = rooms[code]
		if room.players.is_empty() and clock - float(room.empty_since) >= GameConfig.ROOM_EMPTY_SECONDS:
			expired.append(code)
			rooms.erase(code)
	return expired
