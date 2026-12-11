class_name CharacterAnim
extends RefCounted

# Fase 18: los muñecos se ven desde arriba y miran hacia donde van. Cada animación tiene tres direcciones
# (abajo, lado y arriba; la izquierda es el lado en espejo). Aquí está todo lo que hace falta para dibujarlos,
# para no repetir filas y fotogramas a mano en la partida, el menú, la sala, el podio y la taquilla.

static var _metadata: Dictionary = {}

## characters.json, leído una vez.
static func metadata() -> Dictionary:
	if _metadata.is_empty():
		var file := FileAccess.open("res://assets/characters/characters.json", FileAccess.READ)
		if file:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary: _metadata = parsed
	return _metadata

static func animation(meta: Dictionary, anim: String) -> Dictionary:
	return meta.get("animations", {}).get(anim, {"row": 0, "frames": 1, "fps": 1})

static func row(meta: Dictionary, anim: String, direction: String = "down") -> int:
	var data := animation(meta, anim)
	var dirs: Dictionary = data.get("dirs", {})
	return int(dirs.get(direction, data.get("row", 0)))

static func frames(meta: Dictionary, anim: String) -> int:
	return maxi(1, int(animation(meta, anim).get("frames", 1)))

static func fps(meta: Dictionary, anim: String) -> float:
	return float(animation(meta, anim).get("fps", 8))

static func frame_at(meta: Dictionary, anim: String, time: float) -> int:
	var data := animation(meta, anim)
	var count := frames(meta, anim)
	var index := floori(time * fps(meta, anim))
	return posmod(index, count) if bool(data.get("loop", true)) else mini(index, count - 1)

## Fila de los pies en la hoja (punto que va en la posición del jugador).
static func feet_y(meta: Dictionary) -> float:
	var origin: Dictionary = meta.get("origin", {})
	return float(origin.get("y_feet", origin.get("y", 237)))

static func feet_x(meta: Dictionary) -> float:
	return float(meta.get("origin", {}).get("x", int(meta.get("frame_w", 224)) / 2))

## Datos de las hojas de la partida (vistas desde arriba).
static func match_metadata() -> Dictionary:
	return metadata().get("cenital", metadata())

static func frame_size(meta: Dictionary) -> Vector2:
	return Vector2(int(meta.get("frame_w", 224)), int(meta.get("frame_h", 256)))

## Dirección del muñeco según hacia dónde mira. Con histéresis: al ir en diagonal no cambia de dirección
## en cada fotograma (solo cuando un eje gana claramente al otro).
static func direction_for(facing: Vector2, previous: String) -> String:
	if facing.length() < 0.01: return previous
	var horizontal := absf(facing.x)
	var vertical := absf(facing.y)
	var keep := 1.25
	if previous == "side" and horizontal * keep >= vertical: return "side"
	if previous in ["down", "up"] and vertical * keep >= horizontal: return "down" if facing.y > 0.0 else "up"
	if vertical > horizontal: return "down" if facing.y > 0.0 else "up"
	return "side"
