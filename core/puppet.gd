class_name Puppet
extends RefCounted

## Fase 20 ("mezcla"): muñecos 3D renderizados por piezas (tools/arte/personajes_piezas.py) y animados aquí,
## en código, como un títere: piernas desde la cadera, brazos desde el hombro, cabeza desde el cuello y el cuerpo
## desde los pies. Así el movimiento es continuo a cualquier velocidad (no hay saltos entre fotogramas) y se
## puede ajustar sin volver a renderizar.

# Fase 21: muñecos 2D planos (tools/arte/personajes2d.py). Los 3D por piezas siguen en assets/characters/piezas.
# Fase 22: los muñecos vudú de las primeras versiones, por piezas (tools/arte/personajes_vudu.py). Son de frente:
# piezas.json trae "view": "front" y su propio "order" (brazos detrás del cuerpo y una pieza head_back).
const FOLDER := "res://assets/characters/piezas2d"
const META_PATH := FOLDER + "/piezas.json"
const ORDER := ["leg_back", "leg_front", "arm_back", "body", "head", "arm_front"]

static var _meta: Dictionary = {}
static var _textures: Dictionary = {}


static func meta() -> Dictionary:
	if _meta.is_empty() and FileAccess.file_exists(META_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
		if parsed is Dictionary: _meta = parsed
	return _meta


static func order() -> Array:
	var custom: Variant = meta().get("order", null)
	return custom if custom is Array and not (custom as Array).is_empty() else ORDER


## Muñecos de frente (fase 22): al andar suben las piernas y se balancean, en vez de girar las piernas de lado.
static func front_view() -> bool:
	return str(meta().get("view", "side")) == "front"


static func character(character_id: String, color: String) -> Dictionary:
	var by_color: Dictionary = meta().get("characters", {}).get(character_id, {})
	if by_color.has(color): return by_color[color]
	return by_color.values()[0] if not by_color.is_empty() else {}


static func texture(character_id: String, color: String) -> Texture2D:
	var key := "%s_%s" % [character_id, color]
	if not _textures.has(key):
		var path := FOLDER + "/%s.png" % key
		_textures[key] = load(path) if ResourceLoader.exists(path) else null
	return _textures[key]


static func available(character_id: String, color: String) -> bool:
	return not character(character_id, color).is_empty() and texture(character_id, color) != null


## Distancia de la parte de arriba de la cabeza a los pies, en píxeles de mundo (negativa: hacia arriba).
static func head_height(character_id: String, color: String, scale: float) -> float:
	var data := character(character_id, color)
	if data.is_empty(): return 0.0
	var top := float(data.parts.get("head", {}).get("corner", [0, data.feet[1]])[1])
	if data.parts.has("head_back"): top = minf(top, float(data.parts.head_back.corner[1]))
	return (top - float(data.feet[1])) * scale


## Pose del títere. Devuelve ángulos (radianes) y desplazamientos (en píxeles del lienzo de las piezas).
## anim: idle, walk, dash, hurt, cast, death, win, sad. phase: ciclo de paso 0..1. speed: 0..1.
static func pose(anim: String, phase: float, speed: float, time: float, anim_time: float) -> Dictionary:
	var p := {
		"root_rot": 0.0, "lift": 0.0, "squash": Vector2.ONE,
		"body_rot": 0.0, "bob": 0.0, "head_rot": 0.0, "head_off": Vector2.ZERO,
		"arm_front": 0.0, "arm_back": 0.0, "leg_front": 0.0, "leg_back": 0.0,
		"leg_front_off": Vector2.ZERO, "leg_back_off": Vector2.ZERO, "alpha": 1.0,
	}
	var breathe := sin(time * 3.0)
	# Parpadea un momento cada ~3,4 s (cada muñeco a su ritmo por el desfase de time).
	p["blink"] = fposmod(time, 3.4) < 0.12 and anim != "death"
	match anim:
		"idle":
			# Fase 21: más vivo quieto (respira, se balancea, mueve la cabeza y los brazos).
			p.squash = Vector2(1.0 - 0.025 * breathe, 1.0 + 0.035 * breathe)
			p.body_rot = 0.03 * sin(time * 1.3)
			p.head_rot = 0.07 * sin(time * 1.7)
			p.head_off = Vector2(0.0, -2.0 * breathe)
			p.arm_front = 0.12 * sin(time * 2.1)
			p.arm_back = -0.12 * sin(time * 2.1 + 0.6)
		"walk" when front_view():
			# Fase 22: de frente, como los muñecos de las primeras versiones pero sin saltos: los pies suben por
			# turnos, el cuerpo bota y se balancea de lado a lado, los brazos se mecen y la cabeza llega tarde.
			var a := phase * TAU
			var s := sin(a)
			var c := cos(a)
			var k := clampf(speed, 0.35, 1.0)
			p.leg_front = 0.12 * s * k
			p.leg_back = 0.12 * s * k
			p.leg_front_off = Vector2(2.0 * s * k, -14.0 * maxf(0.0, c) * k)
			p.leg_back_off = Vector2(2.0 * s * k, -14.0 * maxf(0.0, -c) * k)
			p.bob = 11.0 * absf(c) * k
			p.body_rot = (0.06 + 0.1 * s) * k
			p.arm_front = (-0.25 - 0.45 * s) * k
			p.arm_back = (0.25 - 0.45 * s) * k
			p.head_rot = (-0.06 * s + 0.03 * sin(a * 2.0)) * k
			p.head_off = Vector2(-1.5 * s * k, 3.0 * absf(s) * k)
			p.squash = Vector2(1.0 + 0.06 * absf(s) * k, 1.0 - 0.07 * absf(s) * k)
		"walk":
			var a := phase * TAU
			var s := sin(a)
			var c := cos(a)
			var k := clampf(speed, 0.35, 1.0)
			p.leg_front = 0.6 * s * k
			p.leg_back = -0.6 * s * k
			p.leg_front_off = Vector2(0.0, -10.0 * maxf(0.0, c) * k)
			p.leg_back_off = Vector2(0.0, -10.0 * maxf(0.0, -c) * k)
			p.bob = 9.0 * (1.0 - absf(s)) * k
			p.body_rot = (0.1 + 0.05 * s) * k
			p.arm_front = -0.75 * s * k
			p.arm_back = 0.75 * s * k
			p.head_rot = (-0.08 * sin(a * 2.0) - 0.04) * k
			p.head_off = Vector2(0.0, 2.5 * absf(s) * k)   # la cabeza llega un poco tarde al bote
			p.squash = Vector2(1.0 + 0.05 * absf(s) * k, 1.0 - 0.06 * absf(s) * k)
		"dash" when front_view():
			# Fase 22: de frente, encogido y con los brazos echados atrás (la inclinación la pone quien dibuja).
			var wobble := sin(time * 40.0) * 0.06
			p.body_rot = 0.1
			p.leg_front_off = Vector2(4.0, -9.0)
			p.leg_back_off = Vector2(-2.0, -5.0)
			p.leg_front = 0.3
			p.leg_back = -0.2
			p.arm_front = 1.25 + wobble
			p.arm_back = 1.05 - wobble
			p.head_rot = -0.1
			p.head_off = Vector2(-3.0, 2.0)
			p.lift = 6.0
		"dash":
			var wobble := sin(time * 40.0) * 0.05
			p.body_rot = 0.34
			p.leg_front = 0.75
			p.leg_back = -0.65
			p.leg_front_off = Vector2(0.0, -6.0)
			p.arm_front = 1.15 + wobble
			p.arm_back = 1.0 - wobble
			p.head_rot = -0.12
			p.lift = 5.0
		"hurt":
			var u := clampf(anim_time / 0.35, 0.0, 1.0)
			var jolt := sin(u * PI) * (1.0 - u * 0.4)
			p.body_rot = -0.3 * jolt
			p.head_rot = -0.35 * jolt
			p.head_off = Vector2(-4.0 * jolt, 2.0 * jolt)
			p.arm_front = -2.3 * jolt
			p.arm_back = 2.3 * jolt
			p.leg_front = 0.25 * jolt
			p.leg_back = -0.2 * jolt
			p.squash = Vector2(1.0 + 0.08 * jolt, 1.0 - 0.08 * jolt)
		"cast":
			# Prepara (brazo atrás), golpea hacia delante y vuelve.
			var u := clampf(anim_time / GameConfig.CAST_ANIM_SECONDS, 0.0, 1.0)
			var swing: float
			if u < 0.3: swing = lerpf(0.0, 1.0, ease(u / 0.3, 0.5))
			elif u < 0.6: swing = lerpf(1.0, -2.0, ease((u - 0.3) / 0.3, 0.4))
			else: swing = lerpf(-2.0, 0.0, ease((u - 0.6) / 0.4, 2.0))
			p.arm_front = swing
			p.arm_back = swing * 0.8
			p.body_rot = clampf(-swing * 0.09, -0.12, 0.2)
			p.head_rot = clampf(-swing * 0.05, -0.08, 0.1)
			p.squash = Vector2(1.0 + 0.04 * absf(swing) / 2.0, 1.0 - 0.04 * absf(swing) / 2.0)
		"death":
			var u := clampf(anim_time / GameConfig.DEATH_ANIM_SECONDS, 0.0, 1.0)
			var fall := ease(clampf(u / 0.6, 0.0, 1.0), 0.35)
			p.root_rot = -1.45 * fall
			p.lift = 14.0 * sin(clampf(u / 0.6, 0.0, 1.0) * PI)
			p.arm_front = -2.0 * fall
			p.arm_back = 1.6 * fall
			p.leg_front = 0.4 * fall
			p.head_rot = -0.4 * fall
			p.alpha = clampf(1.0 - (u - 0.7) / 0.3, 0.0, 1.0)
		"sad":
			# Fase 21: el último del podio, cabizbajo (antes era el fotograma de "hurt" de la hoja).
			p.squash = Vector2(1.03 - 0.01 * breathe, 0.95 + 0.015 * breathe)
			p.body_rot = -0.06
			p.head_rot = 0.22 + 0.03 * sin(time * 1.1)
			p.head_off = Vector2(2.0, 5.0)
			p.arm_front = 0.15
			p.arm_back = -0.1
		"win":
			var a := time * 9.0
			var jump := maxf(0.0, sin(a))
			p.lift = 14.0 * jump
			p.squash = Vector2(1.0 - 0.05 * jump + 0.06 * (1.0 - jump), 1.0 + 0.06 * jump - 0.07 * (1.0 - jump))
			p.arm_front = -2.6 + 0.35 * sin(a * 2.0)
			p.arm_back = 2.6 - 0.35 * sin(a * 2.0)
			p.head_rot = 0.12 * sin(a)
			p.leg_front = 0.2 * jump
			p.leg_back = -0.2 * jump
	return p


static func _about(point: Vector2, angle: float) -> Transform2D:
	return Transform2D(0.0, point) * Transform2D(angle, Vector2.ZERO) * Transform2D(0.0, -point)


## Dibuja el títere con los pies en `feet` (coordenadas del lienzo donde se dibuja). facing: 1 derecha, -1
## izquierda (vale cualquier número entre medias: el giro de carta pasa por 0).
static func draw(canvas: CanvasItem, character_id: String, color: String, feet: Vector2, scale: float, facing: float, extra_scale: Vector2, pose_data: Dictionary, tint: Color, root_angle: float = 0.0, base: Transform2D = Transform2D.IDENTITY) -> void:
	var data := character(character_id, color)
	var tex := texture(character_id, color)
	if data.is_empty() or tex == null: return
	var parts: Dictionary = data.parts
	var anchor := Vector2(float(data.feet[0]), float(data.feet[1]))
	var squash: Vector2 = pose_data.squash
	var root := base * Transform2D(root_angle + float(pose_data.root_rot) * signf(facing if absf(facing) > 0.01 else 1.0), Vector2(scale * facing * squash.x * extra_scale.x, scale * squash.y * extra_scale.y), 0.0, feet + Vector2(0.0, -float(pose_data.lift) * scale)) * Transform2D(0.0, -anchor)
	var body := root * _about(anchor, float(pose_data.body_rot)) * Transform2D(0.0, Vector2(0.0, -float(pose_data.bob)))
	var transforms := {
		"leg_back": root * _about(_pivot(parts, "leg_back"), float(pose_data.leg_back)) * Transform2D(0.0, pose_data.leg_back_off),
		"leg_front": root * _about(_pivot(parts, "leg_front"), float(pose_data.leg_front)) * Transform2D(0.0, pose_data.leg_front_off),
		"arm_back": body * _about(_pivot(parts, "arm_back"), float(pose_data.arm_back)),
		"body": body,
		"body_back": body,   # fase 23: colas y capas, detrás de todo, con el cuerpo
		"head": body * _about(_pivot(parts, "head"), float(pose_data.head_rot)) * Transform2D(0.0, pose_data.head_off),
		"head_back": body * _about(_pivot(parts, "head"), float(pose_data.head_rot) * 1.25) * Transform2D(0.0, pose_data.head_off * 1.2),
		"arm_front": body * _about(_pivot(parts, "arm_front"), float(pose_data.arm_front)),
	}
	var color_mod := Color(tint.r, tint.g, tint.b, tint.a * float(pose_data.alpha))
	for part in order():
		if not parts.has(part) or not transforms.has(part): continue
		var info: Dictionary = parts[part]
		if part == "head" and bool(pose_data.get("blink", false)) and parts.has("head_blink"): info = parts["head_blink"]
		var region := Rect2(float(info.region[0]), float(info.region[1]), float(info.region[2]), float(info.region[3]))
		canvas.draw_set_transform_matrix(transforms[part])
		canvas.draw_texture_rect_region(tex, Rect2(Vector2(float(info.corner[0]), float(info.corner[1])), region.size), region, color_mod)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _pivot(parts: Dictionary, part: String) -> Vector2:
	var info: Dictionary = parts.get(part, {})
	if info.is_empty(): return Vector2.ZERO
	return Vector2(float(info.pivot[0]), float(info.pivot[1]))
