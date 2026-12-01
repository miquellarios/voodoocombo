extends Node

# Pantalla JUGAR (online primero) y, dentro de SIN INTERNET, la de red local de la fase 14.
func _ready() -> void:
	var lobby := OnlineLobby.new()
	get_tree().root.add_child.call_deferred(lobby)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(lobby.link_field != null and lobby.status_label != null)
	assert(lobby.online_state in ["probing", "offline", "online"])
	for control in [lobby.link_field, lobby.status_label]:
		var rect := (control as Control).get_global_rect()
		assert(rect.position.x >= 0.0 and rect.end.x <= 1280.0 and rect.end.y <= 720.0)
	# Lo que se pega se convierte en código: enlace entero, minúsculas, espacios y guiones.
	assert(OnlineConfig.extract_code("https://voodoocombo.duckdns.org/?sala=kwet7") == "KWET7")
	assert(OnlineConfig.extract_code(" kw-et 7 ") == "KWET7")
	assert(OnlineConfig.extract_code("hola") == "")
	lobby._lan_entry()
	await get_tree().process_frame
	assert(lobby.lan_list != null and lobby.invite_field != null)
	assert(lobby.lan_list.position.x >= 630.0 and lobby.lan_list.position.x + lobby.lan_list.size.x <= 1280.0)
	lobby.queue_free()
	print("Online lobby entry UI test passed")
	get_tree().quit()
