extends Button

var phase := 0.0
var feedback_tween: Tween

func _ready() -> void:
	# Fase 18b: el ratón encima se lleva el foco. Si no, al cambiar de pantalla con el ratón quieto quedaban
	# dos botones marcados a la vez (el que tenía el foco y el que estaba bajo el ratón).
	mouse_entered.connect(func():
		if focus_mode != Control.FOCUS_NONE and not disabled and not has_focus(): grab_focus()
		else: _feedback(1.05, 700))
	focus_entered.connect(func(): _feedback(1.05, 700))
	mouse_exited.connect(func(): _feedback(1.0, 0))
	focus_exited.connect(func(): _feedback(1.0, 0))
	button_down.connect(func(): _feedback(0.95, 190))
	button_up.connect(func(): _feedback(1.05, 0))

func _feedback(target: float, tone: float) -> void:
	if tone > 0: Sfx.play_tone(tone, 0.035, 0.06)
	if Settings.reduce_motion: return
	if feedback_tween: feedback_tween.kill()
	pivot_offset = size * 0.5
	feedback_tween = create_tween()
	feedback_tween.tween_property(self, "scale", Vector2.ONE * target, 0.1)

var _was_active := false

func _process(delta: float) -> void:
	# Solo se redibuja el botón con foco o ratón encima (antes, todos los botones en cada fotograma).
	var active := has_focus() or is_hovered()
	if active and not Settings.reduce_motion: phase += delta
	if active or _was_active: queue_redraw()
	_was_active = active

func _draw() -> void:
	if not has_focus() and not is_hovered(): return
	# Pulido: el alfiler y la línea son para los botones de texto. Las tarjetas (sin texto) y los botones con fondo
	# ya marcan el foco con su borde, y encima quedaba montado.
	if text.is_empty() or (has_theme_stylebox_override("normal") and get_theme_stylebox("normal") is StyleBoxFlat): return
	var tint := GameConfig.EMBER
	draw_circle(Vector2(12.0, size.y * 0.5), 3.0, tint)
	draw_line(Vector2(12, size.y * 0.5), Vector2(25, size.y * 0.5 + 13), GameConfig.BONE_TEXT, 2)
	draw_line(Vector2(28.0, size.y - 6.0), Vector2(size.x - 28.0, size.y - 6.0), tint, 1.0)
	if Settings.reduce_motion: return
	for index in range(4):
		var progress := fposmod(phase * 0.6 + index * 0.25, 1.0)
		draw_circle(Vector2(24.0 + index * (size.x - 48.0) / 4.0, size.y - 8.0 - progress * 24.0), 1.5, Color(tint, 1.0 - progress))
