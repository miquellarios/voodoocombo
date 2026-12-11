extends Control

# Fase 17: ranura de habilidad del HUD. Icono, barrido oscuro mientras recarga, segundos que faltan
# y un destello cuando vuelve a estar lista. La tecla va debajo (Clic izq. / Clic der. o RB / LB).

var icon: Texture2D
var key_text := ""
var cooldown_total := 1.0
var cooldown_left := 0.0
var blocked := false
var _ready_flash := 0.0
var _press_pop := 0.0
var _was_cooling := false
var _font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeBuilder.font("Oswald-Bold.woff2")

func set_state(left: float, total: float, is_blocked: bool) -> void:
	if left > cooldown_left + 0.2: _press_pop = 1.0
	cooldown_left = left
	cooldown_total = maxf(0.01, total)
	blocked = is_blocked
	if _was_cooling and left <= 0.0: _ready_flash = 1.0
	_was_cooling = left > 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if _ready_flash > 0.0 or _press_pop > 0.0:
		_ready_flash = maxf(0.0, _ready_flash - delta * 2.6)
		_press_pop = maxf(0.0, _press_pop - delta * 5.0)
		queue_redraw()

func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.x * 0.5)
	var radius := size.x * 0.5 - 3.0
	var pop := 1.0 - 0.08 * _press_pop if not Settings.reduce_motion else 1.0
	draw_circle(center, radius * pop, Color("1b1229", 0.92))
	var ready := cooldown_left <= 0.0 and not blocked
	draw_arc(center, radius * pop, 0.0, TAU, 48, GameConfig.EMBER if ready else Color("4a3170"), 2.5, true)
	if icon != null:
		var icon_size := Vector2.ONE * radius * 1.45 * pop
		draw_texture_rect(icon, Rect2(center - icon_size * 0.5, icon_size), false, Color(1, 1, 1, 1.0 if ready else 0.55))
	if cooldown_left > 0.05:
		var fraction := clampf(cooldown_left / cooldown_total, 0.0, 1.0)
		var points := PackedVector2Array([center])
		var steps := 40
		for step in range(steps + 1):
			var angle := -PI * 0.5 + TAU * fraction * float(step) / steps
			points.append(center + Vector2.from_angle(angle) * (radius - 1.0))
		if points.size() >= 3: draw_colored_polygon(points, Color(0.04, 0.02, 0.08, 0.62))
		var seconds := ("%.1f" % cooldown_left) if cooldown_left < 1.0 else str(ceili(cooldown_left))
		var font := _font if _font != null else ThemeDB.fallback_font
		var font_size := roundi(radius * 0.78)
		var text_pos := center + Vector2(-radius, font_size * 0.36)
		draw_string_outline(font, text_pos, seconds, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size, 5, Color("0b0713"))
		draw_string(font, text_pos, seconds, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size, GameConfig.BONE_TEXT)
	if _ready_flash > 0.0:
		draw_arc(center, radius + 4.0 * (1.0 - _ready_flash), 0.0, TAU, 48, Color(GameConfig.EMBER, _ready_flash), 4.0 * _ready_flash + 1.0, true)
	if not key_text.is_empty():
		var font := _font if _font != null else ThemeDB.fallback_font
		var label_pos := Vector2(0.0, size.y - 2.0)
		draw_string_outline(font, label_pos, key_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, 4, Color("0b0713"))
		draw_string(font, label_pos, key_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, GameConfig.BONE_TEXT if ready else Color("b8a9d1"))
