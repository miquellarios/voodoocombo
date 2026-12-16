extends CanvasLayer

signal closed

var email_field: LineEdit
var password_field: LineEdit
var identity: Label
var hint: Label
var google_button: Button
var email_separator: HBoxContainer
var status: Label
var actions: VBoxContainer
var confirmation: HBoxContainer
var confirm_action := ""
var working := false

func _ready() -> void:
	layer = 90
	Settings.scale_canvas_layer(self)
	var backdrop := ColorRect.new()
	backdrop.color = Color("100a18", 0.94)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 630)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-270, -315)
	panel.size = Vector2(540, 630)
	var panel_style := _style(Color("241838"), Color("ff682b"), 18)
	panel_style.set_border_width_all(2)
	panel_style.shadow_color = Color(0, 0, 0, 0.48)
	panel_style.shadow_size = 24
	panel_style.shadow_offset = Vector2(0, 12)
	panel.add_theme_stylebox_override("panel", panel_style)
	backdrop.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	column.add_child(header)
	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(48, 48)
	seal.add_theme_stylebox_override("panel", _style(Color("ff682b"), Color("ff9a54"), 14))
	header.add_child(seal)
	var seal_mark := Label.new()
	seal_mark.text = "V"
	seal_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal_mark.add_theme_font_override("font", ThemeBuilder.title_font(25))
	seal_mark.add_theme_color_override("font_color", Color("241838"))
	seal.add_child(seal_mark)
	var heading := VBoxContainer.new()
	heading.add_theme_constant_override("separation", 0)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var title := Label.new()
	title.text = I18n.t("account_title")
	title.add_theme_font_override("font", ThemeBuilder.title_font(27))
	title.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	heading.add_child(title)
	var subtitle := Label.new()
	subtitle.text = I18n.t("account_subtitle")
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)
	heading.add_child(subtitle)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.tooltip_text = I18n.t("account_close")
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_stylebox_override("normal", _style(Color("302342"), Color("5d496f"), 10))
	close_button.add_theme_stylebox_override("hover", _style(Color("3b2b50"), Color("ffd18d"), 10))
	close_button.add_theme_stylebox_override("pressed", _style(Color("1a1225"), GameConfig.EMBER, 10))
	close_button.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	close_button.add_theme_font_size_override("font_size", 27)
	close_button.pressed.connect(_close)
	header.add_child(close_button)

	var identity_card := PanelContainer.new()
	identity_card.add_theme_stylebox_override("panel", _style(Color("1a1225"), Color("493657"), 10))
	column.add_child(identity_card)
	identity = Label.new()
	identity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity.add_theme_font_size_override("font_size", 17)
	identity_card.add_child(identity)

	hint = Label.new()
	hint.text = I18n.t("account_hint")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color("c4b8cc"))
	column.add_child(hint)

	google_button = Button.new()
	google_button.custom_minimum_size.y = 50
	google_button.add_theme_stylebox_override("normal", _style(Color("f5f0e8"), Color("ffffff"), 11))
	google_button.add_theme_stylebox_override("hover", _style(Color("ffffff"), Color("ffb16e"), 11))
	google_button.add_theme_stylebox_override("pressed", _style(Color("ded6ca"), Color("ff682b"), 11))
	google_button.add_theme_color_override("font_color", Color("241838"))
	google_button.add_theme_color_override("font_hover_color", Color("241838"))
	google_button.add_theme_color_override("font_pressed_color", Color("241838"))
	google_button.text = "G    " + I18n.t("account_google")
	google_button.add_theme_font_size_override("font_size", 18)
	google_button.pressed.connect(func(): _run("google"))
	column.add_child(google_button)

	email_separator = HBoxContainer.new()
	email_separator.add_theme_constant_override("separation", 10)
	column.add_child(email_separator)
	var left_rule := HSeparator.new()
	left_rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_rule.add_theme_color_override("separator", Color("564564"))
	email_separator.add_child(left_rule)
	var divider_label := Label.new()
	divider_label.text = I18n.t("account_or_email")
	divider_label.add_theme_font_size_override("font_size", 12)
	divider_label.add_theme_color_override("font_color", GameConfig.LOADING_MUTED_TEXT)
	email_separator.add_child(divider_label)
	var right_rule := HSeparator.new()
	right_rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_rule.add_theme_color_override("separator", Color("564564"))
	email_separator.add_child(right_rule)

	email_field = LineEdit.new()
	email_field.placeholder_text = I18n.t("account_email")
	email_field.max_length = 254
	email_field.custom_minimum_size.y = 46
	_style_field(email_field)
	column.add_child(email_field)
	password_field = LineEdit.new()
	password_field.placeholder_text = I18n.t("account_password")
	password_field.secret = true
	password_field.max_length = 256
	password_field.custom_minimum_size.y = 46
	_style_field(password_field)
	column.add_child(password_field)

	actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	column.add_child(actions)
	status = Label.new()
	status.custom_minimum_size.y = 38
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 15)
	status.add_theme_color_override("font_color", Color("ffd18d"))
	column.add_child(status)
	confirmation = HBoxContainer.new()
	confirmation.add_theme_constant_override("separation", 10)
	column.add_child(confirmation)
	confirmation.visible = false

	_refresh_actions()
	if not email_field.visible:
		var first_row := actions.get_child(0) as HBoxContainer
		if first_row != null and first_row.get_child_count() > 0:
			(first_row.get_child(0) as Button).grab_focus()
	else:
		email_field.grab_focus()

func _style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

func _style_field(field: LineEdit) -> void:
	field.add_theme_stylebox_override("normal", _style(Color("170f23"), Color("514163"), 9))
	field.add_theme_stylebox_override("focus", _style(Color("170f23"), Color("ff682b"), 9))
	field.add_theme_color_override("font_color", GameConfig.BONE_TEXT)
	field.add_theme_color_override("font_placeholder_color", Color("9c8da8"))
	field.add_theme_color_override("caret_color", GameConfig.EMBER)

func _button(parent: Control, key: String, callback: Callable, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = I18n.t(key)
	button.custom_minimum_size = Vector2(0, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var normal_bg := Color("ff682b") if primary else Color("302342")
	var normal_border := Color("ff965b") if primary else Color("5d496f")
	button.add_theme_stylebox_override("normal", _style(normal_bg, normal_border, 10))
	button.add_theme_stylebox_override("hover", _style(Color("ff7a42") if primary else Color("3b2b50"), Color("ffd18d"), 10))
	button.add_theme_stylebox_override("pressed", _style(Color("d95522") if primary else Color("1a1225"), GameConfig.EMBER, 10))
	button.add_theme_color_override("font_color", GameConfig.BONE_TEXT if not primary else Color("241838"))
	button.add_theme_color_override("font_hover_color", GameConfig.BONE_TEXT if not primary else Color("241838"))
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _action_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	actions.add_child(row)
	return row

func _refresh_actions() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	for child in confirmation.get_children():
		confirmation.remove_child(child)
		child.queue_free()
	confirmation.visible = false
	var registered := not FirebaseAccount.email.is_empty()
	identity.text = (I18n.t("account_connected") + "  ·  " + FirebaseAccount.email) if registered else I18n.t("account_guest")
	hint.text = I18n.t("account_connected_hint") if registered else I18n.t("account_hint")
	google_button.visible = not registered
	email_separator.visible = not registered
	email_field.visible = not registered
	password_field.visible = not registered
	if not registered:
		var auth_row := _action_row()
		_button(auth_row, "account_login", func(): _ask("login"), true)
		_button(auth_row, "account_register", func(): _run("register"))
		var account_row := _action_row()
		if FirebaseAccount.uid.is_empty():
			_button(account_row, "account_guest_start", func(): _run("guest"), true)
		else:
			_button(account_row, "account_sync", func(): _run("sync"))
			_button(account_row, "account_logout", func(): _ask("logout"))
		_button(account_row, "account_back", _close)
	else:
		var account_row := _action_row()
		_button(account_row, "account_sync", func(): _run("sync"), true)
		_button(account_row, "account_logout", func(): _ask("logout"))
		_button(account_row, "account_back", _close)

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
		_button(confirmation, "account_confirm", func(): _run(confirm_action), true)
		_button(confirmation, "account_cancel", _cancel_confirmation)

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
	status.text = I18n.t("account_google_wait" if action == "google" else "account_wait")
	var result: Dictionary
	match action:
		"login": result = await FirebaseAccount.sign_in(email_field.text.strip_edges(), password_field.text)
		"register": result = await FirebaseAccount.register(email_field.text.strip_edges(), password_field.text)
		"google": result = await FirebaseAccount.sign_in_with_google()
		"guest": result = await FirebaseAccount.start_guest()
		"logout": result = FirebaseAccount.sign_out()
		"sync": result = await FirebaseAccount.sync_now()
	working = false
	email_field.editable = true
	password_field.editable = true
	if result.ok:
		password_field.clear()
		if action == "google":
			status.text = I18n.t("account_google_success")
		else:
			status.text = I18n.t("account_sync_pending" if FirebaseAccount.dirty else "account_ok")
	else:
		var error := str(result.get("error", ""))
		if error == "NETWORK": status.text = I18n.t("account_network")
		elif error == "GOOGLE_NOT_CONFIGURED": status.text = I18n.t("account_google_not_configured")
		elif error == "GOOGLE_CANCELLED": status.text = I18n.t("account_google_cancelled")
		elif error == "GOOGLE_TIMEOUT": status.text = I18n.t("account_google_timeout")
		elif error == "FEDERATED_USER_ID_ALREADY_LINKED": status.text = I18n.t("account_google_conflict")
		elif error.begins_with("EMAIL_EXISTS"): status.text = I18n.t("account_exists")
		elif error.begins_with("INVALID_LOGIN_CREDENTIALS") or error.begins_with("INVALID_PASSWORD") or error.begins_with("EMAIL_NOT_FOUND"):
			status.text = I18n.t("account_credentials")
		elif error.begins_with("WEAK_PASSWORD") or error.begins_with("INVALID_EMAIL"): status.text = I18n.t("account_invalid")
		else:
			if action == "google":
				var diagnostic := error
				var detail := str(result.get("detail", "")).strip_edges()
				if not detail.is_empty(): diagnostic += ": " + detail
				var http_status := int(result.get("http_status", 0))
				if http_status > 0: diagnostic += " (HTTP %d)" % http_status
				status.text = I18n.t("account_google_error") + "\n[" + diagnostic + "]"
			else:
				status.text = I18n.t("account_google_error" if error == "OPERATION_NOT_ALLOWED" else "account_error")
	_refresh_actions()

func _close() -> void:
	if working: return
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()
