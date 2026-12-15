extends Node

var player: AudioStreamPlayer
# Fase 16: varias voces a la vez. Antes había un solo reproductor y cada sonido cortaba al anterior.
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var cache: Dictionary = {}
const MIX_RATE := 22050
var layers: Array[AudioStreamPlayer] = []
var targets := [0.0,0.0,0.0]
var levels := [0.0,0.0,0.0]
var last_second := -1

func _ready() -> void:
	if "--server" in OS.get_cmdline_user_args() or OS.has_feature("dedicated_server") or DisplayServer.get_name() == "headless": return
	player = AudioStreamPlayer.new()
	add_child(player)
	for _index in GameConfig.SFX_VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	for index in 3:
		var layer := AudioStreamPlayer.new()
		layer.stream = _music_loop(index)
		layer.volume_db = -80
		add_child(layer)
		layers.append(layer)
		layer.play()

func _exit_tree() -> void:
	for layer in layers:
		layer.stop()
		layer.stream = null
	if is_instance_valid(player):
		player.stop()
		player.stream = null
	for voice in voices:
		voice.stop()
		voice.stream = null
	cache.clear()

func _music_loop(layer: int) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var count := 44100
	var samples := PackedByteArray()
	samples.resize(count * 2)
	for index in count:
		var t := float(index) / 22050.0
		var beat := fposmod(t, 0.5)
		var value := 0.0
		if layer == 0:
			value = sin(TAU * (55 + 65 * exp(-beat * 25)) * t) * exp(-beat * 14) * 0.2 + sin(TAU * 55 * t) * 0.08
		elif layer == 1:
			value = sin(TAU * 1800 * t) * sin(TAU * 2473 * t) * exp(-fposmod(t,0.125) * 70) * 0.12
		else:
			var note: float = [220.0,261.63,293.66,329.63][int(t / 0.5) % 4]
			value = sin(TAU * note * t) * exp(-beat * 4) * 0.1
		samples.encode_s16(index * 2, int(clampf(value,-1,1) * 32767))
	stream.data = samples
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = count
	return stream

func music(combo: int, frenzy: bool, seconds: float) -> void:
	targets = [1.0, 1.0 if combo >= 5 else 0.0, 1.0 if combo >= 12 else 0.0]
	# Fase 24: los últimos 10 s la música sube un poco más y suena un latido cada segundo.
	var pitch := 1.0
	if frenzy: pitch = 1.25 * pow(2.0, 2.0 / 12.0)
	if seconds <= GameConfig.FINAL_RUSH_SECONDS: pitch = 1.25 * pow(2.0, 4.0 / 12.0)
	for layer in layers: layer.pitch_scale = pitch
	var second := ceili(seconds)
	if second <= GameConfig.FINAL_RUSH_SECONDS and second != last_second and second > 0: play("heartbeat", 1.0 + (10 - second) * 0.03, 1.0)
	last_second = second

func stop_music() -> void:
	targets = [0.0,0.0,0.0]
	levels = [0.0,0.0,0.0]
	for layer in layers: layer.volume_db = -80

func fanfare() -> void:
	play_tone(880,0.3,0.2)

func _process(delta: float) -> void:
	for index in layers.size():
		levels[index] = move_toward(float(levels[index]),float(targets[index]),delta / GameConfig.JUICE_MUSIC_FADE)
		layers[index].volume_db = linear_to_db(maxf(0.0001,float(levels[index]) * Settings.music_volume))

func play_tone(frequency: float = 660.0, duration: float = 0.08, loudness: float = 0.14) -> void:
	if voices.is_empty(): return
	var key := "tone_%d_%d_%d" % [roundi(frequency), roundi(duration * 1000.0), roundi(loudness * 100.0)]
	if not cache.has(key):
		# Seno con un poco de segundo armónico: menos "pitido" que antes.
		cache[key] = _render(duration, func(t: float, i: int, count: int) -> float:
			var env := minf(1.0, float(i) / 180.0) * pow(1.0 - float(i) / count, 1.4)
			return (sin(TAU * frequency * t) + 0.25 * sin(TAU * frequency * 2.0 * t)) * 0.8 * loudness * env)
		if cache.size() > GameConfig.SFX_CACHE_MAX: cache.clear()
	_play_stream(cache[key], 1.0, 1.0)

# Sonidos con nombre (fase 16). pitch sube o baja el tono (1 = normal); volume 0-1.
func play(sound: String, pitch: float = 1.0, volume: float = 1.0) -> void:
	if voices.is_empty(): return
	if not cache.has(sound): cache[sound] = _make(sound)
	_play_stream(cache[sound], pitch, volume)

func _play_stream(stream: AudioStreamWAV, pitch: float, volume: float) -> void:
	var voice := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.stream = stream
	voice.pitch_scale = clampf(pitch, 0.25, 4.0)
	voice.volume_db = linear_to_db(maxf(0.0001, Settings.sfx_volume * volume))
	voice.play()

func _make(sound: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sound)
	match sound:
		"heartbeat":
			# Fase 24: latido "pum-pum" de los últimos 10 s.
			return _render(0.42, func(t: float, i: int, count: int) -> float:
				var a := exp(-t * 30.0) * sin(TAU * lerpf(70.0, 45.0, minf(1.0, t * 8.0)) * t)
				var t2 := t - 0.2
				var b := exp(-t2 * 34.0) * sin(TAU * lerpf(62.0, 40.0, minf(1.0, t2 * 8.0)) * t2) * 0.8 if t2 > 0.0 else 0.0
				return (a + b) * 0.75)
		"stuffing":
			# Fase 24: la baja. Golpe sordo con un "puf" de tela que se rompe.
			var last := [0.0]
			return _render(0.5, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				last[0] = lerpf(last[0], rng.randf_range(-1.0, 1.0), lerpf(0.5, 0.05, p))
				var thump := sin(TAU * lerpf(120.0, 38.0, minf(1.0, t * 6.0)) * t) * exp(-t * 9.0)
				return (thump * 0.7 + last[0] * exp(-t * 7.0) * 0.5) * minf(1.0, float(i) / 30.0))
		"announce":
			# Fase 24: golpe del anunciador. Acorde que sube con un bombo grave debajo.
			return _render(0.7, func(t: float, i: int, count: int) -> float:
				var env := minf(1.0, float(i) / 60.0) * exp(-t * 4.5)
				var chord := sin(TAU * 220.0 * t) * 0.35 + sin(TAU * 329.6 * t) * 0.28 + sin(TAU * 440.0 * t * (1.0 + 0.02 * t)) * 0.22
				var kick := sin(TAU * lerpf(140.0, 45.0, minf(1.0, t * 7.0)) * t) * exp(-t * 10.0)
				return (chord * env + kick * 0.6) * 0.55)
		"portal":
			# Fase 24: vuelves de la tumba. Barrido que sube.
			return _render(0.45, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				var freq := lerpf(220.0, 880.0, p * p)
				return sin(TAU * freq * t + sin(TAU * 7.0 * t) * 2.0) * sin(p * PI) * 0.22)
		"coin":
			# "cling": dos notas brillantes que se apagan rápido.
			return _render(0.16, func(t: float, i: int, count: int) -> float:
				var env := exp(-t * 26.0) * minf(1.0, float(i) / 40.0)
				return (sin(TAU * 1318.5 * t) * 0.6 + sin(TAU * 1975.5 * t) * 0.35 + sin(TAU * 2637.0 * t) * 0.12) * env * 0.32)
		"coin_spawn":
			return _render(0.07, func(t: float, i: int, count: int) -> float:
				var freq := lerpf(900.0, 1500.0, float(i) / count)
				return sin(TAU * freq * t) * exp(-t * 40.0) * 0.16)
		"whoosh":
			# Ruido que barre: el aire del dash.
			var last := [0.0]
			return _render(0.2, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				var cutoff := lerpf(0.08, 0.35, sin(p * PI))
				last[0] = lerpf(last[0], rng.randf_range(-1.0, 1.0), cutoff)
				return last[0] * sin(p * PI) * 0.55)
		"bump":
			# "boing" corto: tono que baja.
			return _render(0.16, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				var freq := lerpf(330.0, 150.0, p) * (1.0 + 0.04 * sin(TAU * 18.0 * t))
				return sin(TAU * freq * t) * (1.0 - p) * minf(1.0, float(i) / 60.0) * 0.42)
		"thud":
			# Golpe seco contra una pared.
			var low := [0.0]
			return _render(0.14, func(t: float, i: int, count: int) -> float:
				low[0] = lerpf(low[0], rng.randf_range(-1.0, 1.0), 0.12)
				return (sin(TAU * 85.0 * t) * 0.7 + low[0] * 0.6) * exp(-t * 30.0) * 0.6)
		"clang":
			return _render(0.3, func(t: float, i: int, count: int) -> float:
				return (sin(TAU * 523.0 * t) + 0.6 * sin(TAU * 784.0 * t) + 0.4 * sin(TAU * 1187.0 * t)) * exp(-t * 11.0) * minf(1.0, float(i) / 30.0) * 0.22)
		"hit":
			var crunch := [0.0]
			return _render(0.22, func(t: float, i: int, count: int) -> float:
				crunch[0] = lerpf(crunch[0], rng.randf_range(-1.0, 1.0), 0.4)
				var freq := lerpf(260.0, 90.0, float(i) / count)
				return (sin(TAU * freq * t) * 0.6 + crunch[0] * 0.5 * exp(-t * 25.0)) * exp(-t * 9.0) * 0.5)
		"tick":
			return _render(0.09, func(t: float, i: int, count: int) -> float:
				return (sin(TAU * 660.0 * t) + 0.3 * sin(TAU * 1320.0 * t)) * exp(-t * 30.0) * minf(1.0, float(i) / 30.0) * 0.35)
		"go":
			return _render(0.45, func(t: float, i: int, count: int) -> float:
				var env := exp(-t * 5.0) * minf(1.0, float(i) / 60.0)
				return (sin(TAU * 523.3 * t) + sin(TAU * 659.3 * t) + sin(TAU * 784.0 * t) + 0.5 * sin(TAU * 1046.5 * t)) * env * 0.14)
		"step":
			var soft := [0.0]
			return _render(0.05, func(t: float, i: int, count: int) -> float:
				soft[0] = lerpf(soft[0], rng.randf_range(-1.0, 1.0), 0.2)
				return soft[0] * exp(-t * 70.0) * 0.12)
		# Fase 17: sonidos de las habilidades.
		"fire":
			# Bola de brasa: soplido que sube y chisporroteo.
			var air := [0.0]
			return _render(0.28, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				air[0] = lerpf(air[0], rng.randf_range(-1.0, 1.0), lerpf(0.15, 0.45, p))
				var crackle := (rng.randf_range(-1.0, 1.0) if rng.randf() < 0.02 else 0.0) * 0.8
				return (air[0] * 0.6 + crackle + sin(TAU * lerpf(180.0, 420.0, p) * t) * 0.18) * sin(p * PI) * minf(1.0, float(i) / 80.0) * 0.6)
		"swing":
			# Hachazo: barrido de aire muy rápido.
			var swish := [0.0]
			return _render(0.16, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				swish[0] = lerpf(swish[0], rng.randf_range(-1.0, 1.0), lerpf(0.5, 0.1, p))
				return swish[0] * pow(sin(p * PI), 0.6) * 0.7)
		"roar":
			# Rugido: graves con vibrato y ruido.
			var growl := [0.0]
			return _render(0.55, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				growl[0] = lerpf(growl[0], rng.randf_range(-1.0, 1.0), 0.08)
				var freq := lerpf(120.0, 70.0, p) * (1.0 + 0.08 * sin(TAU * 26.0 * t))
				var tone := sin(TAU * freq * t) + 0.5 * sin(TAU * freq * 2.03 * t) + 0.3 * signf(sin(TAU * freq * 0.5 * t))
				return (tone * 0.32 + growl[0] * 0.5) * minf(1.0, float(i) / 400.0) * pow(1.0 - p, 1.2) * 0.65)
		"throw":
			# Llave o calavera saliendo: silbido corto que sube.
			return _render(0.18, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				return sin(TAU * lerpf(500.0, 1100.0, p) * t) * sin(p * PI) * 0.18 + rng.randf_range(-1.0, 1.0) * sin(p * PI) * 0.12)
		"click":
			# Mina colocada / armada: clic metálico.
			return _render(0.08, func(t: float, i: int, count: int) -> float:
				return (sin(TAU * 2400.0 * t) * 0.5 + sin(TAU * 3700.0 * t) * 0.3) * exp(-t * 80.0) * 0.4)
		"boom":
			# Explosión: golpe grave y ruido que se apaga.
			var rumble := [0.0]
			return _render(0.6, func(t: float, i: int, count: int) -> float:
				rumble[0] = lerpf(rumble[0], rng.randf_range(-1.0, 1.0), lerpf(0.5, 0.05, float(i) / count))
				return (sin(TAU * lerpf(90.0, 40.0, float(i) / count) * t) * 0.8 * exp(-t * 7.0) + rumble[0] * exp(-t * 5.0)) * minf(1.0, float(i) / 30.0) * 0.7)
		"hiss":
			# Calavera: soplo hueco con un tono fantasmal.
			var breath := [0.0]
			return _render(0.3, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				breath[0] = lerpf(breath[0], rng.randf_range(-1.0, 1.0), 0.25)
				return (breath[0] * 0.35 + sin(TAU * (330.0 + 40.0 * sin(TAU * 7.0 * t)) * t) * 0.22) * sin(p * PI) * 0.7)
		"rumble":
			# Fosa de almas: temblor grave que crece.
			var deep := [0.0]
			return _render(0.5, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				deep[0] = lerpf(deep[0], rng.randf_range(-1.0, 1.0), 0.05)
				return (deep[0] * 0.9 + sin(TAU * 55.0 * t) * 0.4) * p * (1.0 - p) * 3.2 * 0.5)
		"poof":
			# Salto de llama: "fuuf" corto.
			var puff := [0.0]
			return _render(0.2, func(t: float, i: int, count: int) -> float:
				var p := float(i) / count
				puff[0] = lerpf(puff[0], rng.randf_range(-1.0, 1.0), 0.3)
				return (puff[0] * 0.7 + sin(TAU * lerpf(900.0, 300.0, p) * t) * 0.2) * exp(-t * 14.0) * minf(1.0, float(i) / 40.0) * 0.7)
	return _render(0.05, func(_t: float, _i: int, _count: int) -> float: return 0.0)

func _render(duration: float, generator: Callable) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	var count := maxi(1, int(MIX_RATE * duration))
	var samples := PackedByteArray()
	samples.resize(count * 2)
	for i in range(count):
		var value := clampf(float(generator.call(float(i) / MIX_RATE, i, count)), -1.0, 1.0)
		samples.encode_s16(i * 2, int(value * 32767.0))
	stream.data = samples
	return stream
