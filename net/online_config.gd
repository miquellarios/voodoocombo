class_name OnlineConfig
extends RefCounted

# Dónde está el servidor online y cómo son los enlaces de invitación.
# - En la web se calcula de la propia página: funciona con cualquier dominio.
# - En el .exe se lee de assets/servidor.json (el servidor lo reescribe con su dominio al generar el .zip).
# - Para pruebas: argumento --online-url ws://... o la clave network/online_url de settings.cfg.

static func ws_url() -> String:
	if OS.has_feature("web"):
		var protocol := str(JavaScriptBridge.eval("location.protocol", true))
		var host := str(JavaScriptBridge.eval("location.host", true))
		if not host.is_empty(): return ("wss://" if protocol == "https:" else "ws://") + host + "/ws"
	var args := OS.get_cmdline_user_args()
	var index := args.find("--online-url")
	if index >= 0 and index + 1 < args.size(): return args[index + 1]
	var tree := Engine.get_main_loop() as SceneTree
	var settings := tree.root.get_node_or_null("Settings") if tree != null else null
	if settings != null and not str(settings.get("online_url")).strip_edges().is_empty(): return str(settings.get("online_url")).strip_edges()
	return str(_file().get("ws_url", GameConfig.ONLINE_DEFAULT_WS_URL))

static func web_url() -> String:
	if OS.has_feature("web"):
		var origin := str(JavaScriptBridge.eval("location.origin", true))
		if not origin.is_empty(): return origin
	var socket := ws_url()
	# Si el servidor se ha cambiado a mano (pruebas), el enlace sale del mismo sitio.
	if socket != str(_file().get("ws_url", GameConfig.ONLINE_DEFAULT_WS_URL)):
		return socket.replace("wss://", "https://").replace("ws://", "http://").trim_suffix("/ws")
	return str(_file().get("web_url", GameConfig.ONLINE_DEFAULT_WEB_URL)).trim_suffix("/")

static func invite_link(code: String) -> String:
	if not OS.has_feature("web"):
		return "voodoocombo://join/%s" % code
	return "%s/?sala=%s" % [web_url(), code]

static func invite_message(code: String) -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var i18n := tree.root.get_node_or_null("I18n") if tree != null else null
	var template := str(i18n.call("t", "invite_message")) if i18n != null else "Join my VoodooCombo room: %s"
	return template % invite_link(code)

static func download_url() -> String:
	return web_url() + "/descargar/VoodooCombo-Windows.zip"

# Saca el código de sala de lo que pegue el jugador: el enlace entero, el código solo,
# en minúsculas o con espacios y guiones. Devuelve "" si no hay un código válido.
static func extract_code(text: String) -> String:
	var clean := text.strip_edges()
	var link := RegEx.create_from_string("(?i)(?:[?&]sala=|voodoocombo://join/)([A-Za-z0-9]+)")
	var found := link.search(clean)
	if found != null: clean = found.get_string(1)
	clean = clean.to_upper().replace(" ", "").replace("-", "").replace("_", "")
	if clean.length() < GameConfig.ROOM_CODE_LENGTH: return ""
	clean = clean.substr(0, GameConfig.ROOM_CODE_LENGTH)
	for index in clean.length():
		if not GameConfig.ROOM_ALPHABET.contains(clean[index]): return ""
	return clean

# En la web, lee ?sala=CODIGO de la dirección y lo quita para que recargar no te vuelva a meter.
static func take_invite_from_page() -> String:
	var args := OS.get_cmdline_user_args()
	var code_arg := args.find("--room-code")
	if code_arg >= 0 and code_arg + 1 < args.size():
		var launch_code := extract_code(args[code_arg + 1])
		if not launch_code.is_empty(): return launch_code
	if not OS.has_feature("web"): return ""
	var code := extract_code(str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('sala') || ''", true)))
	if not code.is_empty():
		JavaScriptBridge.eval("history.replaceState(null, '', location.pathname)", true)
	return code

static func _file() -> Dictionary:
	if not FileAccess.file_exists(GameConfig.ONLINE_CONFIG_PATH): return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameConfig.ONLINE_CONFIG_PATH))
	return data if data is Dictionary else {}
