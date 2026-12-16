extends CanvasLayer

signal closed

var email_field: LineEdit
var password_field: LineEdit
var identity: Label
var status: Label
var actions: VBoxContainer
var confirmation: HBoxContainer
var confirm_action := ""
var working := false

func _ready() -> void:
	layer = 90
	Settings.scale_canvas_layer(self)
	var backdrop := ColorRect.new()
	backdrop.color = Color("110b1b", 0.94)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("241838")
	style.border_color = GameConfig.EMBER
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 22
	style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(560, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	backdrop.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var title := Label.new()
	title.text = I18n.t("account_title")
	title.add_theme_font_size_override("font_size", 30)
	column.add_child(title)
	identity = Label.new()
	column.add_child(identity)
	var hint := Label.new()
	hint.text = I18n.t("account_hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	email_field = LineEdit.new()
	email_field.placeholder_text = I18n.t("account_email")
	email_field.max_length = 254
	column.add_child(email_field)
	password_field = LineEdit.new()
	password_field.placeholder_text = I18n.t("account_password")
	password_field.secret = true
	password_field.max_length = 256
	column.add_child(password_field)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	column.add_child(actions)
	confirmation = HBoxContainer.new()
	column.add_child(confirmation)
	confirmation.visible = false
	_refresh_actions()
	if not email_field.visible: (actions.get_child(0) as Button).grab_focus()

func _add_action(parent: Control, key: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = I18n.t(key)
	button.custom_minimum_size.y = 36
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _refresh_actions() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	for child in confirmation.get_children():
		confirmation.remove_child(child)
		child.queue_free()
	confirmation.visible = false
	var registered := not FirebaseAccount.email.is_empty()
	identity.text = FirebaseAccount.email if registered else I18n.t("account_guest")
	email_field.visible = not registered
	password_field.visible = not registered
	if not registered:
		_add_action(actions, "account_login", func(): _ask("login"))
		_add_action(actions, "account_register", func(): _run("register"))
		if FirebaseAccount.uid.is_empty():
			_add_action(actions, "account_guest_start", func(): _run("guest"))
		else:
			_add_action(actions, "account_sync", func(): _run("sync"))
	else:
		_add_action(actions, "account_sync", func(): _run("sync"))
	if not FirebaseAccount.uid.is_empty():
		_add_action(actions, "account_logout", func(): _ask("logout"))
	_add_action(actions, "account_back", _close)

func _valid_credentials() -> bool:
	var address := email_field.text.strip_edges()
	if not address.contains("@") or not address.get_slice("@", 1).contains(".") or password_field.text.length() < 6:
		status.text = I18n.t("account_invalid")
		return false
	return true

func _ask(action: String) -> void:
	if working: return
	if action == "login" and not _valid_credentials(): return
	confirm_action = action
	status.text = I18n.t("account_confirm_login" if action == "login" else "account_confirm_logout")
	actions.visible = false
	confirmation.visible = true
	if confirmation.get_child_count() == 0:
		_add_action(confirmation, "account_confirm", func(): _run(confirm_action))
		_add_action(confirmation, "account_cancel", _cancel_confirmation)

func _cancel_confirmation() -> void:
	confirmation.visible = false
	actions.visible = true
	status.text = ""

func _run(action: String) -> void:
	if working: return
	if action == "register" and not _valid_credentials(): return
	working = true
	actions.visible = false
	confirmation.visible = false
	email_field.editable = false
	password_field.editable = false
	status.text = I18n.t("account_wait")
	var result: Dictionary
	match action:
		"login": result = await FirebaseAccount.sign_in(email_field.text.strip_edges(), password_field.text)
		"register": result = await FirebaseAccount.register(email_field.text.strip_edges(), password_field.text)
		"guest": result = await FirebaseAccount.start_guest()
		"logout": result = FirebaseAccount.sign_out()
		"sync": result = await FirebaseAccount.sync_now()
	working = false
	email_field.editable = true
	password_field.editable = true
	if result.ok:
		password_field.clear()
		status.text = I18n.t("account_sync_pending" if FirebaseAccount.dirty else "account_ok")
	else:
		var error := str(result.get("error", ""))
		if error == "NETWORK": status.text = I18n.t("account_network")
		elif error.begins_with("EMAIL_EXISTS"): status.text = I18n.t("account_exists")
		elif error.begins_with("INVALID_LOGIN_CREDENTIALS") or error.begins_with("INVALID_PASSWORD") or error.begins_with("EMAIL_NOT_FOUND"):
			status.text = I18n.t("account_credentials")
		elif error.begins_with("WEAK_PASSWORD") or error.begins_with("INVALID_EMAIL"): status.text = I18n.t("account_invalid")
		else: status.text = I18n.t("account_error")
	actions.visible = true
	_refresh_actions()

func _close() -> void:
	if working: return
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()
