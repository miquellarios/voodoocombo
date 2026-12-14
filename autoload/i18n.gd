extends Node

var language := "es"
var strings := {
	"es": {"play": "JUGAR", "voodoo": "VOODOO COMBO", "combo": "¡Combo!", "voodoo_combo": "¡VOODOO COMBO!", "settings": "AJUSTES", "history": "HISTORIAL", "how": "Recoge doblones · Encadena combos · Golpea con tus habilidades", "ready": "¡YA!", "again": "¡OTRA!", "menu": "MENÚ", "main_menu": "MENÚ PRINCIPAL", "winner": "GANADOR", "move": "MOVER", "spell": "HECHIZO", "you": "TÚ", "player": "J", "characters": "PERSONAJES", "exit": "SALIR", "time_up": "¡TIEMPO!", "choose_arena": "ELIGE ARENA", "random_arena": "ALEATORIA", "arena_cienaga": "Ciénaga Embrujada", "arena_cripta": "Cripta de Huesos", "arena_taller": "Taller Gnómico", "arena_biblioteca": "Biblioteca Arcana", "spell_magnet": "Imán de Mithril", "spell_boots": "Botas de Montaraz", "spell_cloak": "Capa Élfica", "spell_pin": "Alfiler Vudú", "spell_frost": "Nova de Escarcha", "spell_sheep": "Maldición Ovina", "spell_ring": "Anillo de Poder", "spell_desc_magnet": "Atrae doblones durante 5 s", "spell_desc_boots": "Velocidad y dash mejorados durante 4 s", "spell_desc_cloak": "Bloquea el siguiente golpe durante 8 s", "spell_desc_pin": "Lanza un alfiler hacia el rival", "spell_desc_frost": "Congela a los rivales cercanos", "spell_desc_sheep": "Convierte al líder en oveja", "spell_desc_ring": "Dobla el valor de los doblones durante 6 s", "trap_root": "¡Atrapado!", "trap_zap": "¡Zas!", "trap_ghost": "¡Buuu!", "trap_mud": "¡Lodo!", "trap_steam": "¡Vapor!", "trap_barrel": "¡Pum!", "trap_portal": "¡Portal!", "trap_ray": "¡Rayo!", "trap_blocked": "¡Bloqueado!"},
	"ca": {"play": "JUGAR", "voodoo": "VOODOO COMBO", "combo": "Combo!", "voodoo_combo": "VOODOO COMBO!", "settings": "AJUSTOS", "history": "HISTORIAL", "how": "Recull doblons · Encadena combos · Colpeja amb les teves habilitats", "ready": "JA!", "again": "UNA ALTRA!", "menu": "MENÚ", "main_menu": "MENÚ PRINCIPAL", "winner": "GUANYADOR", "move": "MOU-TE", "spell": "ENCANTERI", "you": "TU", "player": "J", "characters": "PERSONATGES", "exit": "SORTIR", "time_up": "TEMPS!", "choose_arena": "TRIA L'ARENA", "random_arena": "ALEATÒRIA", "arena_cienaga": "Pantà Embruixat", "arena_cripta": "Cripta d'Ossos", "arena_taller": "Taller Gnòmic", "arena_biblioteca": "Biblioteca Arcana", "spell_magnet": "Imant de Mithril", "spell_boots": "Botes de Muntaner", "spell_cloak": "Capa Èlfica", "spell_pin": "Agulla Vudú", "spell_frost": "Nova de Gel", "spell_sheep": "Maledicció Ovina", "spell_ring": "Anell de Poder", "spell_desc_magnet": "Atreu doblons durant 5 s", "spell_desc_boots": "Velocitat i dash millorats durant 4 s", "spell_desc_cloak": "Bloqueja el cop següent durant 8 s", "spell_desc_pin": "Llança una agulla cap al rival", "spell_desc_frost": "Congela els rivals propers", "spell_desc_sheep": "Converteix el líder en ovella", "spell_desc_ring": "Dobla el valor dels doblons durant 6 s", "trap_root": "Atrapat!", "trap_zap": "Zas!", "trap_ghost": "Buuu!", "trap_mud": "Fang!", "trap_steam": "Vapor!", "trap_barrel": "Pum!", "trap_portal": "Portal!", "trap_ray": "Llamp!", "trap_blocked": "Bloquejat!"},
	"en": {"play": "PLAY", "voodoo": "VOODOO COMBO", "combo": "Combo!", "voodoo_combo": "VOODOO COMBO!", "settings": "SETTINGS", "history": "HISTORY", "how": "Collect coins · Chain combos · Hit with your skills", "ready": "GO!", "again": "AGAIN!", "menu": "MENU", "main_menu": "MAIN MENU", "winner": "WINNER", "move": "MOVE", "spell": "SPELL", "you": "YOU", "player": "P", "characters": "CHARACTERS", "exit": "EXIT", "time_up": "TIME!", "choose_arena": "CHOOSE ARENA", "random_arena": "RANDOM", "arena_cienaga": "Haunted Swamp", "arena_cripta": "Bone Crypt", "arena_taller": "Gnome Workshop", "arena_biblioteca": "Arcane Library", "spell_magnet": "Mithril Magnet", "spell_boots": "Ranger Boots", "spell_cloak": "Elven Cloak", "spell_pin": "Voodoo Pin", "spell_frost": "Frost Nova", "spell_sheep": "Sheep Curse", "spell_ring": "Ring of Power", "spell_desc_magnet": "Attracts coins for 5 s", "spell_desc_boots": "Boosts speed and dash for 4 s", "spell_desc_cloak": "Blocks the next hit for 8 s", "spell_desc_pin": "Fires a pin at a rival", "spell_desc_frost": "Freezes nearby rivals", "spell_desc_sheep": "Turns the leader into a sheep", "spell_desc_ring": "Doubles coin value for 6 s", "trap_root": "Trapped!", "trap_zap": "Zap!", "trap_ghost": "Boo!", "trap_mud": "Mud!", "trap_steam": "Steam!", "trap_barrel": "Boom!", "trap_portal": "Portal!", "trap_ray": "Zap!", "trap_blocked": "Blocked!"}
}

func _init() -> void:
	var online: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/online_strings.json"))
	if online is Dictionary:
		for locale: String in online: strings[locale].merge(online[locale], true)
	strings.es.merge({
		"settings_music": "Volumen de música",
		"settings_sfx": "Volumen de efectos",
		"history_medals": "Medallas conseguidas: %d",
		"settings_reduce_motion": "Reducir movimiento",
		"settings_yes": "Sí",
		"settings_no": "No",
		"settings_ui_scale": "Escala UI",
		"settings_language": "Idioma",
		"settings_display_mode": "Pantalla",
		"settings_windowed": "Ventana",
		"settings_fullscreen": "Pantalla completa",
		"settings_window_size": "Tamaño de ventana",
		"settings_tab_game": "PARTIDA",
		"settings_tab_display": "PANTALLA",
		"settings_tab_sound": "SONIDO",
		"settings_tab_online": "ONLINE",
		"pause": "PAUSA",
		"continue": "CONTINUAR",
		"host_here": "CREAR SALA EN ESTE PC",
		"host_ip": "IP del anfitrión",
		"host_ip_none": "IP local no disponible",
		"hosting_ip": "Estás alojando · Tu IP: %s",
		"copy_ip": "COPIAR IP",
		"network_help": "¿Jugar desde otra casa?",
		"network_help_text": "En la misma red o wifi no hace falta configurar nada.\n\nDesde casas distintas: todos podéis entrar en la misma VPN gratuita (Radmin VPN, ZeroTier o Tailscale) y usar la IP que os da. Como alternativa, el anfitrión abre el puerto UDP 7777 de su router hacia su PC.\n\nLa primera vez, permite el juego en el firewall de Windows para redes privadas.",
		"connect_failed_detail": "No se ha podido conectar a %s. ¿Está abierto el juego del anfitrión y el puerto UDP %d?",
		"host_start_failed": "No se pudo iniciar el servidor en este PC.",
		"version_mismatch_detail": "Tu versión %s · Servidor %s",
		"settings_reduce_flashes": "Reducir destellos",
		"settings_vibration": "Vibración del mando",
		"settings_server": "Servidor",
		"settings_address": "Dirección IP",
		"settings_port": "Puerto",
		"settings_language_es": "ESPAÑOL",
		"settings_language_ca": "CATALÀ",
		"settings_language_en": "ENGLISH",
		"settings_local": "ESTE PC",
		"settings_lan": "RED LOCAL",
		"settings_oracle": "ORACLE",
		"settings_help_controls": "Izquierda / derecha o pulsa las flechas para cambiar. Arriba / abajo cambia de fila.",
		"settings_unsaved_hint": "Los cambios se guardan automáticamente.",
		"zone_warning": "¡LA NIEBLA SE CIERRA!",
		"frenzy": "¡FRENESÍ!",
		"name_title": "¿Cómo te llamas?",
		"name_hint": "De 3 a 12 caracteres",
		"name_save": "GUARDAR",
		"name_invalid": "Escribe un nombre de 3 a 12 caracteres.",
		"name_edit": "CAMBIAR NOMBRE",
		"loading_controls": "WASD / flechas mover · Espacio dash · E hechizo · 1–4 emotes",
		"loading_player": "Eres el Jugador",
		"loading_skip": "Pulsa Espacio para empezar",
		"loading_traps_title": "TRAMPAS",
		"locker_slot": "HUECO",
		"loading_challenges_title": "RETOS",
		"loading_tip_title": "CONSEJO",
		"loading_trap_lodo": "Lodo · reduce tu velocidad mientras lo cruzas.",
		"loading_trap_raices": "Raíces · avisan y atrapan; quitan el 15 % (mín. 2, máx. 10).",
		"loading_trap_pinchos": "Pinchos · avisan antes de subir; quitan el 15 % (mín. 2, máx. 10).",
		"loading_trap_fantasma": "Fantasma · aturde y quita el 15 % (mín. 2, máx. 10).",
		"loading_trap_cinta": "Cinta · te empuja en la dirección de las flechas.",
		"loading_trap_vapor": "Vapor · avisa, empuja y quita el 15 % (mín. 2, máx. 10).",
		"loading_trap_barril": "Barril · explota tras un dash; quita el 15 % (mín. 2, máx. 10).",
		"loading_trap_portal": "Portal · te teletransporta a su pareja.",
		"loading_trap_rayo": "Rayo · evita el haz; quita el 15 % (mín. 2, máx. 10).",
		"loading_tip_1": "El combo se pierde si pasan 1,5 s sin recoger un doblón.",
		"loading_tip_2": "Con la corona sueltas más doblones cuando te golpean.",
		"loading_tip_3": "Los doblones que sueltas no se pueden recoger durante un momento.",
		"loading_tip_4": "Si ya llevas un hechizo, no podrás abrir otro cofre.",
		"loading_tip_5": "El Anillo añade un punto al valor de cada doblón.",
		"loading_tip_6": "En Frenesí, cada doblón vale un punto extra.",
		"loading_tip_7": "Usa el dash para golpear y robar doblones.",
		"loading_tip_8": "Las raíces avisan antes de atrapar a quien se acerque.",
		"loading_tip_9": "Los portales emparejados te transportan al instante.",
		"loading_tip_10": "Recoge los doblones cerca del centro antes de que acabe la partida."
	}, true)
	strings.ca.merge({"settings_music": "Volum de música", "settings_sfx": "Volum d'efectes", "history_medals": "Medalles aconseguides: %d"}, true)
	strings.en.merge({"settings_music": "Music volume", "settings_sfx": "Effects volume", "history_medals": "Medals earned: %d"}, true)
	strings.es.merge({"name_placeholder": "Tu nombre"}, true)
	strings.ca.merge({"name_placeholder": "El teu nom"}, true)
	strings.en.merge({"name_placeholder": "Your name"}, true)
	# Fase 19: muertes.
	strings.es.merge({"ko": "¡KO!", "kill_feed": "%s eliminó a %s", "kill_feed_self": "%s cayó", "you_died": "TE HAN ELIMINADO", "respawn_in": "Vuelves en %d", "zone_hurt": "¡La niebla quema!"}, true)
	strings.ca.merge({"ko": "KO!", "kill_feed": "%s ha eliminat %s", "kill_feed_self": "%s ha caigut", "you_died": "T'HAN ELIMINAT", "respawn_in": "Tornes en %d", "zone_hurt": "La boira crema!"}, true)
	strings.en.merge({"ko": "KO!", "kill_feed": "%s took out %s", "kill_feed_self": "%s fell", "you_died": "YOU WERE TAKEN OUT", "respawn_in": "Back in %d", "zone_hurt": "The fog burns!"}, true)
	# Fase 19: resultados de Codicia por equipos.
	strings.es.merge({"team_wins_0": "¡GANA EL EQUIPO CORAL!", "team_wins_1": "¡GANA EL EQUIPO AZUL!", "team_draw": "¡EMPATE!", "team_result": "Coral %d · %d Azul"}, true)
	strings.ca.merge({"team_wins_0": "GUANYA L'EQUIP CORALL!", "team_wins_1": "GUANYA L'EQUIP BLAU!", "team_draw": "EMPAT!", "team_result": "Corall %d · %d Blau"}, true)
	strings.en.merge({"team_wins_0": "CORAL TEAM WINS!", "team_wins_1": "BLUE TEAM WINS!", "team_draw": "DRAW!", "team_result": "Coral %d · %d Blue"}, true)
	# Fase 18b: lo que dice el bot que va muy por delante cuando se para a bailar.
	strings.es.merge({"bot_taunt": "¡Olé!"}, true)
	strings.ca.merge({"bot_taunt": "Olé!"}, true)
	strings.en.merge({"bot_taunt": "Olé!"}, true)
	strings.es.merge({"medal_primera_sangre": "¡Primera sangre!", "medal_venganza": "¡Venganza!", "medal_remontada": "¡Remontada!", "medal_robo_maestro": "¡Robo maestro!", "medal_racha": "¡En racha!", "medal_por_los_pelos": "¡Por los pelos!", "medal_intocable": "¡Intocable!", "medal_rey_combo": "¡Rey del combo!"}, true)
	strings.ca.merge({"medal_primera_sangre": "Primera sang!", "medal_venganza": "Venjança!", "medal_remontada": "Remuntada!", "medal_robo_maestro": "Robatori mestre!", "medal_racha": "En ratxa!", "medal_por_los_pelos": "Pels pèls!", "medal_intocable": "Intocable!", "medal_rey_combo": "Rei del combo!"}, true)
	strings.en.merge({"medal_primera_sangre": "First blood!", "medal_venganza": "Revenge!", "medal_remontada": "Comeback!", "medal_robo_maestro": "Master thief!", "medal_racha": "On a streak!", "medal_por_los_pelos": "Close call!", "medal_intocable": "Untouchable!", "medal_rey_combo": "Combo king!"}, true)
	strings.es.merge({"menu_controls": "WASD mover · Clic habilidades · Espacio dash · E hechizo", "history_empty": "Aún no hay partidas guardadas"}, true)
	strings.ca.merge({"menu_controls": "WASD moure · Clic habilitats · Espai dash · E encanteri", "history_empty": "Encara no hi ha partides desades"}, true)
	strings.en.merge({"menu_controls": "WASD move · Click skills · Space dash · E spell", "history_empty": "No saved matches yet"}, true)
	strings.ca.merge({
		"settings_tab_game": "PARTIDA",
		"settings_tab_display": "PANTALLA",
		"settings_tab_sound": "SO",
		"settings_tab_online": "ONLINE",
		"pause": "PAUSA",
		"continue": "CONTINUAR",
		"host_here": "CREA UNA SALA EN AQUEST PC",
		"host_ip": "IP de l'amfitrió",
		"host_ip_none": "IP local no disponible",
		"hosting_ip": "Estàs allotjant · La teva IP: %s",
		"copy_ip": "COPIA LA IP",
		"network_help": "Jugar des d'una altra casa?",
		"network_help_text": "A la mateixa xarxa o wifi no cal configurar res.\n\nDes de cases diferents: entreu a la mateixa VPN gratuïta (Radmin VPN, ZeroTier o Tailscale) i feu servir la IP que us dona. Com a alternativa, l'amfitrió obre el port UDP 7777 del seu router cap al PC.\n\nLa primera vegada, permet el joc al tallafoc de Windows per a xarxes privades.",
		"connect_failed_detail": "No s'ha pogut connectar a %s. El joc de l'amfitrió és obert i el port UDP %d també?",
		"host_start_failed": "No s'ha pogut iniciar el servidor en aquest PC.",
		"version_mismatch_detail": "La teva versió %s · Servidor %s",
		"settings_reduce_flashes": "Reduir flaixos",
		"settings_vibration": "Vibració del comandament",
		"settings_server": "Servidor",
		"settings_address": "Adreça IP",
		"settings_port": "Port",
		"settings_language_es": "ESPAÑOL",
		"settings_language_ca": "CATALÀ",
		"settings_language_en": "ENGLISH",
		"settings_local": "AQUEST PC",
		"settings_lan": "XARXA LOCAL",
		"settings_oracle": "ORACLE",
		"settings_help_controls": "Esquerra / dreta o prem les fletxes per canviar. Amunt / avall canvia de fila.",
		"settings_unsaved_hint": "Els canvis es desen automàticament.",
		"settings_reduce_motion": "Reduir moviment",
		"settings_yes": "Sí",
		"settings_no": "No",
		"settings_ui_scale": "Escala UI",
		"settings_language": "Idioma",
		"settings_display_mode": "Pantalla",
		"settings_windowed": "Finestra",
		"settings_fullscreen": "Pantalla completa",
		"settings_window_size": "Mida de la finestra",
		"zone_warning": "LA BOIRA ES TANCA!",
		"frenzy": "FRENESÍ!",
		"name_title": "Com et dius?",
		"name_hint": "De 3 a 12 caràcters",
		"name_save": "DESAR",
		"name_invalid": "Escriu un nom de 3 a 12 caràcters.",
		"name_edit": "CANVIAR NOM",
		"loading_controls": "WASD / fletxes moure · Espai dash · E encanteri · 1–4 emotes",
		"loading_player": "Ets el Jugador",
		"loading_skip": "Prem Espai per començar",
		"loading_traps_title": "TRAMPES",
		"locker_slot": "BUC",
		"loading_challenges_title": "REPTES",
		"loading_tip_title": "CONSELL",
		"loading_trap_lodo": "Fang · redueix la velocitat mentre el travesses.",
		"loading_trap_raices": "Arrels · avisen i atrapen; treuen el 15 % (mín. 2, màx. 10).",
		"loading_trap_pinchos": "Punxes · avisen abans de pujar; treuen el 15 % (mín. 2, màx. 10).",
		"loading_trap_fantasma": "Fantasma · atordeix i treu el 15 % (mín. 2, màx. 10).",
		"loading_trap_cinta": "Cinta · t'empeny en la direcció de les fletxes.",
		"loading_trap_vapor": "Vapor · avisa, empeny i treu el 15 % (mín. 2, màx. 10).",
		"loading_trap_barril": "Barril · explota després d'un dash; treu el 15 % (mín. 2, màx. 10).",
		"loading_trap_portal": "Portal · et teletransporta a la seva parella.",
		"loading_trap_rayo": "Llamp · evita el feix; treu el 15 % (mín. 2, màx. 10).",
		"loading_tip_1": "El combo es perd si passen 1,5 s sense recollir un dobló.",
		"loading_tip_2": "Amb la corona deixes anar més doblons quan et colpegen.",
		"loading_tip_3": "No pots recollir els doblons que deixes anar durant un instant.",
		"loading_tip_4": "Si ja tens un encanteri, no podràs obrir cap altre cofre.",
		"loading_tip_5": "L'Anell afegeix un punt al valor de cada dobló.",
		"loading_tip_6": "En Frenesí, cada dobló val un punt extra.",
		"loading_tip_7": "Fes servir el dash per colpejar i robar doblons.",
		"loading_tip_8": "Les arrels avisen abans d'atrapar qui s'acosti.",
		"loading_tip_9": "Els portals aparellats et transporten a l'instant.",
		"loading_tip_10": "Recull els doblons prop del centre abans que s'acabi la partida."
	}, true)
	strings.en.merge({
		"settings_tab_game": "GAME",
		"settings_tab_display": "DISPLAY",
		"settings_tab_sound": "SOUND",
		"settings_tab_online": "ONLINE",
		"pause": "PAUSED",
		"continue": "CONTINUE",
		"host_here": "HOST A ROOM ON THIS PC",
		"host_ip": "Host IP address",
		"host_ip_none": "Local IP unavailable",
		"hosting_ip": "Hosting · Your IP: %s",
		"copy_ip": "COPY IP",
		"network_help": "Playing from another home?",
		"network_help_text": "On the same network or Wi-Fi, no setup is needed.\n\nFrom different homes: join the same free gaming VPN (Radmin VPN, ZeroTier, or Tailscale) and use the IP it gives you. Alternatively, the host can forward UDP port 7777 on their router to their PC.\n\nThe first time, allow the game through Windows Firewall on private networks.",
		"connect_failed_detail": "Could not connect to %s. Is the host's game open and UDP port %d available?",
		"host_start_failed": "Could not start the server on this PC.",
		"version_mismatch_detail": "Your version %s · Server %s",
		"settings_reduce_flashes": "Reduce flashes",
		"settings_vibration": "Controller vibration",
		"settings_server": "Server",
		"settings_address": "IP address",
		"settings_port": "Port",
		"settings_language_es": "ESPAÑOL",
		"settings_language_ca": "CATALÀ",
		"settings_language_en": "ENGLISH",
		"settings_local": "THIS PC",
		"settings_lan": "LOCAL NETWORK",
		"settings_oracle": "ORACLE",
		"settings_help_controls": "Left / right or click arrows to change. Up / down moves between rows.",
		"settings_unsaved_hint": "Changes are saved automatically.",
		"settings_reduce_motion": "Reduce motion",
		"settings_yes": "On",
		"settings_no": "Off",
		"settings_ui_scale": "UI scale",
		"settings_language": "Language",
		"settings_display_mode": "Display",
		"settings_windowed": "Windowed",
		"settings_fullscreen": "Fullscreen",
		"settings_window_size": "Window size",
		"zone_warning": "THE FOG IS CLOSING!",
		"frenzy": "FRENZY!",
		"name_title": "What's your name?",
		"name_hint": "3 to 12 characters",
		"name_save": "SAVE",
		"name_invalid": "Enter a name with 3 to 12 characters.",
		"name_edit": "CHANGE NAME",
		"loading_controls": "WASD / arrows move · Space dash · E spell · 1–4 emotes",
		"loading_player": "You are Player",
		"loading_skip": "Press Space to start",
		"loading_traps_title": "TRAPS",
		"locker_slot": "SLOT",
		"loading_challenges_title": "CHALLENGES",
		"loading_tip_title": "TIP",
		"loading_trap_lodo": "Mud · slows you while you cross it.",
		"loading_trap_raices": "Roots · warn and trap; remove 15% (min 2, max 10).",
		"loading_trap_pinchos": "Spikes · warn before rising; remove 15% (min 2, max 10).",
		"loading_trap_fantasma": "Ghost · stuns and removes 15% (min 2, max 10).",
		"loading_trap_cinta": "Conveyor · pushes you in the arrow direction.",
		"loading_trap_vapor": "Steam · warns, pushes and removes 15% (min 2, max 10).",
		"loading_trap_barril": "Barrel · explodes after a dash; removes 15% (min 2, max 10).",
		"loading_trap_portal": "Portal · teleports you to its pair.",
		"loading_trap_rayo": "Ray · avoid its beam; removes 15% (min 2, max 10).",
		"loading_tip_1": "Your combo resets after 1.5 s without collecting a coin.",
		"loading_tip_2": "The crown makes you drop more coins when hit.",
		"loading_tip_3": "Dropped coins are locked briefly before anyone can pick them up.",
		"loading_tip_4": "You cannot open another chest while holding a spell.",
		"loading_tip_5": "The Ring adds one point to every coin.",
		"loading_tip_6": "During Frenzy, every coin is worth one extra point.",
		"loading_tip_7": "Dash into rivals to hit them and steal coins.",
		"loading_tip_8": "Roots warn before trapping nearby players.",
		"loading_tip_9": "Paired portals teleport you instantly.",
		"loading_tip_10": "Collect coins near the center before the match ends."
	}, true)

	strings.es.merge({"winner_named": "¡GANA %s!", "unlock_new": "¡Nuevo!", "characters": "TAQUILLA", "locker_character": "Personaje", "locker_frame": "Marco", "locker_trail": "Estela", "locker_emotes": "Emotes", "locker_select": "ELEGIR", "locker_equipped": "EQUIPADO", "unlock_level": "Nivel %d", "cosmetic_madera": "Marco de madera", "cosmetic_hueso": "Marco de hueso", "cosmetic_calavera": "Marco calavera", "cosmetic_plata": "Marco de plata", "cosmetic_oro": "Marco de oro", "cosmetic_almas": "Marco de almas", "cosmetic_color": "Estela de color", "cosmetic_escarcha": "Estela de escarcha", "cosmetic_llanto": "Llanto", "cosmetic_pulgar": "Pulgar arriba", "cosmetic_fuego": "Fuego", "cosmetic_risa": "Risa", "cosmetic_enfado": "Enfado", "cosmetic_gg": "GG", "cosmetic_corazon": "Corazón"}, true)
	strings.ca.merge({"winner_named": "GUANYA %s!", "unlock_new": "Nou!", "characters": "ARMARI", "locker_character": "Personatge", "locker_frame": "Marc", "locker_trail": "Estela", "locker_emotes": "Emotes", "locker_select": "TRIA", "locker_equipped": "EQUIPAT", "unlock_level": "Nivell %d", "cosmetic_madera": "Marc de fusta", "cosmetic_hueso": "Marc d'os", "cosmetic_calavera": "Marc calavera", "cosmetic_plata": "Marc de plata", "cosmetic_oro": "Marc d'or", "cosmetic_almas": "Marc d'ànimes", "cosmetic_color": "Estela de color", "cosmetic_escarcha": "Estela de gebre", "cosmetic_llanto": "Plor", "cosmetic_pulgar": "Polze amunt", "cosmetic_fuego": "Foc", "cosmetic_risa": "Riure", "cosmetic_enfado": "Enuig", "cosmetic_gg": "GG", "cosmetic_corazon": "Cor"}, true)
	strings.en.merge({"winner_named": "%s WINS!", "unlock_new": "NEW!", "characters": "LOCKER", "locker_character": "Character", "locker_frame": "Frame", "locker_trail": "Trail", "locker_emotes": "Emotes", "locker_select": "SELECT", "locker_equipped": "EQUIPPED", "unlock_level": "Level %d", "cosmetic_madera": "Wood frame", "cosmetic_hueso": "Bone frame", "cosmetic_calavera": "Skull frame", "cosmetic_plata": "Silver frame", "cosmetic_oro": "Gold frame", "cosmetic_almas": "Soul frame", "cosmetic_color": "Color trail", "cosmetic_escarcha": "Frost trail", "cosmetic_llanto": "Cry", "cosmetic_pulgar": "Thumbs up", "cosmetic_fuego": "Fire", "cosmetic_risa": "Laugh", "cosmetic_enfado": "Anger", "cosmetic_gg": "GG", "cosmetic_corazon": "Heart"}, true)
	strings.es.merge({"character_mago": "Ember", "character_trol": "Tusk", "character_gnomo": "Sprocket", "character_nigro": "Hex", "character_role_mago": "Mago del fuego", "character_role_trol": "Trol del pantano", "character_role_gnomo": "Gnomo inventor", "character_role_nigro": "Nigromante", "profile_name_empty": "Tu nombre"}, true)
	strings.ca.merge({"character_mago": "Ember", "character_trol": "Tusk", "character_gnomo": "Sprocket", "character_nigro": "Hex", "character_role_mago": "Mag del foc", "character_role_trol": "Trol del pantà", "character_role_gnomo": "Gnom inventor", "character_role_nigro": "Nigromant", "profile_name_empty": "El teu nom"}, true)
	strings.en.merge({"character_mago": "Ember", "character_trol": "Tusk", "character_gnomo": "Sprocket", "character_nigro": "Hex", "character_role_mago": "Fire mage", "character_role_trol": "Swamp troll", "character_role_gnomo": "Inventor gnome", "character_role_nigro": "Necromancer", "profile_name_empty": "Your name"}, true)
	strings.es.merge({"trail_color": "Estela de color", "trail_oro": "Estela dorada", "trail_escarcha": "Estela de escarcha", "trail_almas": "Estela de almas"}, true)
	strings.ca.merge({"trail_color": "Estela de color", "trail_oro": "Estela daurada", "trail_escarcha": "Estela de gebre", "trail_almas": "Estela d'ànimes"}, true)
	strings.en.merge({"trail_color": "Color trail", "trail_oro": "Golden trail", "trail_escarcha": "Frost trail", "trail_almas": "Soul trail"}, true)
	strings.es.merge({"press_spell": "Pulsa"}, true)
	strings.ca.merge({"press_spell": "Prem"}, true)
	strings.en.merge({"press_spell": "Press"}, true)
	strings.es.merge({"connection_unstable": "Conexión inestable"}, true)
	strings.ca.merge({"connection_unstable": "Connexió inestable"}, true)
	strings.en.merge({"connection_unstable": "Unstable connection"}, true)
	# Fase 17: habilidades de personaje, hechizos nuevos y controles con ratón.
	strings.es.merge({
		"how": "Recoge doblones · Encadena combos · Roba con tus habilidades",
		"key_skill_1": "CLIC IZQ", "key_skill_2": "CLIC DER", "key_skill_1_pad": "RB", "key_skill_2_pad": "LB",
		"skills_title": "TUS HABILIDADES", "locker_skills_title": "HABILIDADES",
		"skill_ember": "Bola de brasa", "skill_blink": "Salto de llama", "skill_cleave": "Hachazo", "skill_roar": "Rugido",
		"skill_wrench": "Llave bumerán", "skill_mine": "Mina de muelle", "skill_skull": "Calavera errante", "skill_pit": "Fosa de almas",
		"skill_desc_ember": "Bola de fuego en línea recta: tira doblones al que toca.",
		"skill_desc_blink": "Saltas a donde apuntas y quemas al que esté al lado.",
		"skill_desc_cleave": "Golpe en abanico delante de ti: tira muchos doblones.",
		"skill_desc_roar": "Empuja y frena a los de alrededor y deshace sus proyectiles.",
		"skill_desc_wrench": "Va y vuelve: golpea a todos los que cruza y te trae los doblones que toca.",
		"skill_desc_mine": "Mina en el suelo que explota al pasar un rival (máximo 2).",
		"skill_desc_skull": "Persigue un poco al rival, le tira doblones y lo frena.",
		"skill_desc_pit": "Abre una fosa: atrapa a los de dentro y te llevas 2 doblones de cada uno.",
		"spell_bomb": "Bomba de Brea", "spell_gold_rain": "Lluvia de Oro",
		"spell_desc_bomb": "Lánzala a donde apuntes: explota al caer",
		"spell_desc_gold_rain": "Caen 5 doblones a tu alrededor",
		"spell_desc_pin": "Dispara un alfiler hacia donde apuntas",
		"loading_controls": "WASD mover · Clic izq. / der. habilidades · Espacio esquivar · E hechizo",
		"loading_tip_7": "El dash ya no golpea: úsalo para esquivar, mientras dura no te dan.",
		"loading_tip_10": "Apunta con el ratón: las habilidades salen hacia la mira.",
	}, true)
	strings.ca.merge({
		"how": "Recull doblons · Encadena combos · Roba amb les teves habilitats",
		"key_skill_1": "CLIC ESQ", "key_skill_2": "CLIC DRT", "key_skill_1_pad": "RB", "key_skill_2_pad": "LB",
		"skills_title": "LES TEVES HABILITATS", "locker_skills_title": "HABILITATS",
		"skill_ember": "Bola de brasa", "skill_blink": "Salt de flama", "skill_cleave": "Destralada", "skill_roar": "Rugit",
		"skill_wrench": "Clau bumerang", "skill_mine": "Mina de molla", "skill_skull": "Calavera errant", "skill_pit": "Fossa d'ànimes",
		"skill_desc_ember": "Bola de foc en línia recta: fa caure doblons a qui toca.",
		"skill_desc_blink": "Saltes on apuntes i cremes qui tinguis al costat.",
		"skill_desc_cleave": "Cop en ventall davant teu: fa caure molts doblons.",
		"skill_desc_roar": "Empeny i frena els del voltant i desfà els seus projectils.",
		"skill_desc_wrench": "Va i torna: colpeja tothom que creua i et porta els doblons que toca.",
		"skill_desc_mine": "Mina a terra que esclata quan passa un rival (màxim 2).",
		"skill_desc_skull": "Persegueix una mica el rival, li fa caure doblons i el frena.",
		"skill_desc_pit": "Obre una fossa: atrapa els de dins i t'emportes 2 doblons de cadascú.",
		"spell_bomb": "Bomba de Brea", "spell_gold_rain": "Pluja d'Or",
		"spell_desc_bomb": "Llança-la on apuntes: esclata en caure",
		"spell_desc_gold_rain": "Cauen 5 doblons al teu voltant",
		"spell_desc_pin": "Dispara una agulla cap on apuntes",
		"loading_controls": "WASD moure · Clic esq. / dret habilitats · Espai esquivar · E encanteri",
		"loading_tip_7": "El dash ja no colpeja: fes-lo servir per esquivar, mentre dura no et toquen.",
		"loading_tip_10": "Apunta amb el ratolí: les habilitats surten cap a la mira.",
	}, true)
	strings.en.merge({
		"how": "Collect coins · Chain combos · Steal with your skills",
		"key_skill_1": "L-CLICK", "key_skill_2": "R-CLICK", "key_skill_1_pad": "RB", "key_skill_2_pad": "LB",
		"skills_title": "YOUR SKILLS", "locker_skills_title": "SKILLS",
		"skill_ember": "Ember Bolt", "skill_blink": "Flame Leap", "skill_cleave": "Cleave", "skill_roar": "Roar",
		"skill_wrench": "Boomerang Wrench", "skill_mine": "Spring Mine", "skill_skull": "Wandering Skull", "skill_pit": "Soul Pit",
		"skill_desc_ember": "A straight fireball: knocks coins off whoever it hits.",
		"skill_desc_blink": "Leap to where you aim and burn anyone next to you.",
		"skill_desc_cleave": "A wide swing in front of you: knocks off lots of coins.",
		"skill_desc_roar": "Pushes and slows nearby rivals and cancels their projectiles.",
		"skill_desc_wrench": "Goes and comes back: hits everyone it crosses and brings back the coins it touches.",
		"skill_desc_mine": "A ground mine that blows up when a rival steps on it (2 max).",
		"skill_desc_skull": "Slightly chases a rival, knocks off coins and slows them.",
		"skill_desc_pit": "Opens a pit: traps those inside and you take 2 coins from each.",
		"spell_bomb": "Tar Bomb", "spell_gold_rain": "Gold Rain",
		"spell_desc_bomb": "Throw it where you aim: it blows up on landing",
		"spell_desc_gold_rain": "5 coins rain down around you",
		"spell_desc_pin": "Shoots a pin where you aim",
		"loading_controls": "WASD move · L / R click skills · Space dodge · E spell",
		"loading_tip_7": "The dash no longer hits: use it to dodge, you can't be hit while dashing.",
		"loading_tip_10": "Aim with the mouse: skills fly towards the reticle.",
	}, true)

	# Fase 19: tres corazones. Los golpes quitan vida; al morir sueltas los doblones y vuelves a los 3 s.
	strings.es.merge({
		"how": "Recoge doblones · Pelea con tus habilidades · Elimina para robarlo todo",
		"rules_voodoo": "3 corazones\nElimina y roba sus doblones\nGana con más puntos",
		"skill_desc_ember": "Bola de fuego en línea recta: quita un corazón al que toca.",
		"skill_desc_blink": "Saltas a donde apuntas y quemas al que esté al lado.",
		"skill_desc_cleave": "Golpe en abanico delante de ti: quita un corazón a todos.",
		"skill_desc_wrench": "Va y vuelve: golpea a todos los que cruza y te trae los doblones del suelo.",
		"skill_desc_skull": "Persigue un poco al rival, le quita un corazón y lo frena.",
		"skill_desc_pit": "Abre una fosa: atrapa a los de dentro y les quita un corazón.",
		"loading_trap_raices": "Raíces · avisan, atrapan y quitan un corazón.",
		"loading_trap_pinchos": "Pinchos · avisan antes de subir; quitan un corazón.",
		"loading_trap_fantasma": "Fantasma · aturde y quita un corazón.",
		"loading_trap_vapor": "Vapor · avisa, empuja y quita un corazón.",
		"loading_trap_barril": "Barril · explota tras un dash; quita un corazón.",
		"loading_trap_rayo": "Rayo · evita el haz; quita un corazón.",
		"loading_tip_2": "Tienes 3 corazones. Al perderlos sueltas todos tus doblones y vuelves a los 3 s.",
		"loading_tip_3": "Cada eliminación vale 5 puntos y te deja sus doblones en el suelo.",
		"loading_tip_6": "Fuera de la zona la niebla quema: un corazón cada 2,5 s.",
	}, true)
	strings.ca.merge({
		"how": "Recull doblons · Lluita amb les habilitats · Elimina per robar-ho tot",
		"rules_voodoo": "3 cors\nElimina i roba els seus doblons\nGuanya amb més punts",
		"skill_desc_ember": "Bola de foc en línia recta: treu un cor a qui toca.",
		"skill_desc_cleave": "Cop en ventall davant teu: treu un cor a tothom.",
		"skill_desc_wrench": "Va i torna: colpeja tothom que creua i et porta els doblons de terra.",
		"skill_desc_skull": "Persegueix una mica el rival, li treu un cor i el frena.",
		"skill_desc_pit": "Obre una fossa: atrapa els de dins i els treu un cor.",
		"loading_trap_raices": "Arrels · avisen, atrapen i treuen un cor.",
		"loading_trap_pinchos": "Punxes · avisen abans de pujar; treuen un cor.",
		"loading_trap_fantasma": "Fantasma · atordeix i treu un cor.",
		"loading_trap_vapor": "Vapor · avisa, empeny i treu un cor.",
		"loading_trap_barril": "Barril · explota després d'un dash; treu un cor.",
		"loading_trap_rayo": "Llamp · evita el feix; treu un cor.",
		"loading_tip_2": "Tens 3 cors. Si els perds deixes anar els doblons i tornes als 3 s.",
		"loading_tip_3": "Cada eliminació val 5 punts i et deixa els seus doblons a terra.",
		"loading_tip_6": "Fora de la zona la boira crema: un cor cada 2,5 s.",
	}, true)
	strings.en.merge({
		"how": "Grab coins · Fight with your skills · Take rivals out to steal it all",
		"rules_voodoo": "3 hearts\nTake rivals out, steal their coins\nMost points wins",
		"skill_desc_ember": "A fireball in a straight line: takes a heart from whoever it hits.",
		"skill_desc_cleave": "A wide swing in front of you: takes a heart from everyone.",
		"skill_desc_wrench": "Goes and comes back: hits everyone it crosses and brings back coins from the floor.",
		"skill_desc_skull": "Slightly chases a rival, takes a heart and slows them.",
		"skill_desc_pit": "Opens a pit: traps those inside and takes a heart.",
		"loading_trap_raices": "Roots · warn, trap and take a heart.",
		"loading_trap_pinchos": "Spikes · warn before rising; take a heart.",
		"loading_trap_fantasma": "Ghost · stuns and takes a heart.",
		"loading_trap_vapor": "Steam · warns, pushes and takes a heart.",
		"loading_trap_barril": "Barrel · explodes after a dash; takes a heart.",
		"loading_trap_rayo": "Ray · avoid the beam; takes a heart.",
		"loading_tip_2": "You have 3 hearts. Lose them and you drop all your coins and come back in 3 s.",
		"loading_tip_3": "Each takedown is worth 5 points and leaves their coins on the floor.",
		"loading_tip_6": "Outside the zone the fog burns: one heart every 2.5 s.",
	}, true)

func t(key: String) -> String:
	return str(strings.get(language, strings.es).get(key, key))

func set_language(value: String) -> void:
	if strings.has(value):
		language = value
