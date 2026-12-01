extends Node

# La escala de interfaz se quitó: comprueba que Ajustes cabe entero en 1280×720
# y que ya no hay fila de escala.
func _ready() -> void:
	var view := (load("res://scenes/settings/settings_view.gd") as Script).new() as CanvasLayer
	get_tree().root.add_child.call_deferred(view)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(view.transform == Transform2D.IDENTITY, "Settings layer must not be scaled")
	var overflow: Array[String] = []
	var pending: Array[Node] = [view]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is Label and (current as Label).text == I18n.t("settings_ui_scale"):
			overflow.append("UI scale row still present")
		if current is Control and current != view and not current is ColorRect and current.is_visible_in_tree():
			var rect := (current as Control).get_global_rect()
			if rect.position.x < -1.0 or rect.position.y < -1.0 or rect.end.x > GameConfig.VIEWPORT_WIDTH + 1.0 or rect.end.y > GameConfig.VIEWPORT_HEIGHT + 1.0:
				overflow.append("%s %s" % [current.name, rect])
		for child in current.get_children(): pending.append(child)
	assert(overflow.is_empty(), "Settings controls overflow: " + str(overflow))
	view.queue_free()
	print("Settings fit 1280x720 without UI scale")
	get_tree().quit()
