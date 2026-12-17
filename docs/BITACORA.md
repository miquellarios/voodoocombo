# Bitácora de desarrollo

## Registro de Codex

## Registro de Codex (0.26.7: retirada del modo LAN, 17/12/2026)

- Publicados solo los modos contra bots y online con Photon; retirada la entrada y la pantalla de partidas «En clase».
- Actualizadas las versiones del juego y del lanzador a `0.26.7`. El protocolo Photon se mantiene, ya que el cambio solo afecta a los modos ofrecidos en el menú.

## Registro de Codex (retirada de red local del menú, 17/12/2026)

- Retirada la entrada «SIN INTERNET (EN CLASE)», su pantalla de alojamiento/descubrimiento LAN y los enlaces antiguos de esa modalidad. JUGAR conserva solo contra bots y el online con Photon.
- Actualizadas las instrucciones de juego y los mensajes del estado del servidor para que no ofrezcan partidas locales.

## Registro de Codex (0.26.6: icono y portada, 16/12/2026)

- Añadida una portada horizontal con los muñecos vudú para la página principal de GitHub.
- Publicada la configuración de icono de Windows del proyecto en una compilación nueva: icono del `.exe`, barra de tareas y lanzador; la pantalla de arranque también usa el arte de VoodooCombo en vez del logo de Godot.
- Actualizadas las versiones del juego y del lanzador a `0.26.6`. La versión de protocolo Photon se mantiene, porque este cambio solo afecta a la identidad visual.

## Registro de Codex (0.26.5: taquilla, invitaciones y emotes, 16/12/2026)

- Las tarjetas de personaje se seleccionan al pulsarlas y muestran solo el retrato y el nombre; el borde marca cuál está equipado.
- Unificado el panel de invitación de las salas multijugador. Permite copiar el código y el enlace; se retiró el bloque anterior con información de red duplicada.
- Corregida la rueda de emotes del lobby: sus botones reciben los clics, los iconos usan atlas incluidos explícitamente y el emote aparece al instante en el jugador local mientras se comunica a la sala.
- Actualizadas las versiones del juego, el protocolo Photon y el lanzador a `0.26.5`.

### Photon Fusion — SDK local y adaptador inicial (16/12/2026)
- Localizado y extraído el SDK oficial 3.0.0 Preview Build 684 en `addons/fusion/`. La licencia incluida identifica Fusion como propietario; el SDK queda fuera de Git y cada checkout debe instalarlo desde Photon.
- Configurado Fusion en modo Client-Server, región `eu`, versión de aplicación y App ID proporcionado. Añadido `PhotonSession` para conexión de invitado y operaciones base de crear/entrar a salas privadas de hasta cuatro jugadores con códigos de cinco caracteres.
- Godot 4.7.2 carga la extensión Windows; la suite `tests/run_tests.gd` pasó. Al cerrar el proceso headless Fusion registra `Capture not registered: 'fusion'`; no impidió el arranque ni los tests.
- Límite del bloque: el lobby y el tráfico real de juego siguen usando `Net`/Godot RPC. No se ha comprobado una conexión con Photon ni una partida entre dos hogares; `docs/PHOTON-SDK.md` detalla el siguiente bloque para migrar RPC y `MatchSim` al anfitrión local.
- Humanos: abrir el proyecto con el SDK oficial en `addons/fusion/`; después probar creación/entrada de sala desde dos PCs y comprobar región, código, rol anfitrión e inicio de partida antes de distribuir un nuevo `.exe`.

### Firebase — cuentas con correo y contraseña
- Habilitado el proveedor de correo y contraseña junto al acceso anónimo. Añadida la pantalla Cuenta al menú y el cliente de Firebase para registro, inicio y cierre de sesión, renovación de tokens y sincronización de perfiles.
- El registro vincula el invitado a su cuenta conservando el UID. El inicio de sesión guarda una copia local antes de cargar el perfil remoto. El cierre de sesión crea un perfil de invitado nuevo tras guardar una copia local.
- Las reglas permiten eliminar el perfil propio. La prueba en vivo con Godot 4.7.2 pasó para la creación de invitado, vinculación con la cuenta de correo, inicio de sesión, renovación de sesión, escritura, lectura y eliminación del perfil temporal. También pasaron la suite principal y el arranque headless.
- Humanos: revisar visualmente la pantalla en Windows y web; probar el mismo correo desde dos dispositivos, reinicio con sesión guardada, cierre de sesión y sincronización tras perder la conexión.

### Firebase — configuración de invitados
- Creado el proyecto `voodoocombo-aaaa17fc` y habilitado Authentication anónima. Firestore está en Madrid (`europe-southwest1`), edición Standard y nivel gratuito. No se activó facturación.
- Añadidos `firebase.json`, `.firebaserc` y reglas para que cada invitado consulte y actualice únicamente su perfil. El esquema y el despliegue están descritos en `docs/FIREBASE-INVITADOS.md`.
- El primer despliegue creó automáticamente una base en `nam5`. Se eliminó esa base recién creada, sin perfiles escritos, y se recreó en Madrid. Se comprobó la ubicación mediante Firebase CLI.
- Firebase compiló y aceptó las reglas. Una prueba REST con un invitado temporal confirmó 404 para su documento aún inexistente, 403 para otro UID y 403 sin autenticación. Se eliminó el invitado de prueba.
- Pendiente integrar la sesión y la sincronización en Godot. Los humanos deberán probar la persistencia tras reiniciar y el comportamiento sin conexión cuando se implemente esa integración.

### Fase 14b — cola de entrada y snapshots de un paquete
- El servidor encola hasta seis entradas por jugador, aplica una por tick y dos cuando hay más de tres acumuladas; repite la última dirección hasta 0,25 s y el `ack` solo avanza cuando esa secuencia se aplica. Dash y hechizo conservan su intención fiable.
- Los snapshots comprimen los campos visibles de jugadores, excluyen campos internos y refrescan doblones al cambiar o cada segundo. Ping usa el canal 3 no fiable; la interpolación se adapta entre 100 y 160 ms por jitter, la corrección usa 0,2/0,1 s y los dashes solo saltan por encima de 96 px. La predicción incluye cinta y lodo. El HUD señala pérdida de snapshots superior al 5 %.
- Godot 4.7.2 pasó cola/timeout, codec y prueba de red de tres procesos con 30 s de movimiento, 0–60 ms de jitter y 5 % de snapshots omitidos: error medio reconciliado 1,11 px (30/600 omitidos). Cuatro arenas y cuatro jugadores dieron 841–847 B comprimidos; el servidor registró un máximo de 947 B en la partida ENet.
- La prueba multiproceso existente llegó a completar la partida y todos los clientes imprimieron `MATCH PASS`; su script no aporta un código de salida legible en este entorno y el endpoint HTTP no pudo enlazar el puerto 8080. La prueba específica 14b evita ese puerto y sí concluyó.
- Humanos: jugar con dos PCs en wifi y repetir con VPN; validar continuidad del movimiento, interpolación, indicador de ping/pérdida y que la cinta mueve al jugador predicho.

### Fase 14a — cierre del bucle de racha y textos acotados
- Copiada la fuente de verdad de fase 14 a `AGENTS.md` y archivados el enunciado, sus capturas de referencia y la imagen de conexión online.
- `_finish_pickup_streak()` ahora guarda y reinicia su estado antes de crear UI, calcula el destino con coordenadas de `Control`, limita las etiquetas del HUD a 12 y vacía la racha al acabar la partida. El marcador actualiza el valor local aunque la racha siga activa. `Fx` también recorta su cola a 12 textos y se avisa una sola vez si el árbol de nodos crece más de 500 durante la partida.
- `tests/test_local_match.gd` ejercita 90 segundos con recogidas locales, controla que el HUD no añada más de 40 hijos en 30 segundos, comprueba que marcador y jugador coinciden y estresa el límite de textos. Godot 4.7.2 pasó la prueba sin `SCRIPT ERROR`.
- Humanos: repetir una partida de 90 s contra tres bots recogiendo doblones; comprobar que el marcador local avanza mientras el contador de racha sigue visible y que el juego no acumula textos ni se ralentiza.

### Fase 13g — Selector de modo visible
- Añadida una pantalla de tres tarjetas ilustradas antes de crear una sala online o una partida contra bots; unirse por código sigue entrando directamente. El modo elegido viaja en la solicitud de sala y se conserva en el directorio local.
- El lobby muestra la tarjeta del modo y deja cambiarla al anfitrión; los invitados ven que debe elegir el anfitrión. La práctica local ya no muestra código ni botón de copiar. Se ampliaron las costuras del marcador a 28 px y las que aparecen sobre los personajes a 18 px.
- Pasaron `tests/test_lobby_view.gd`, `tests/test_rooms.gd` y `tests/run_tests.gd` con Godot 4.7.2. La prueba ENet de varios procesos no se pudo completar dentro del aislamiento local en el intento previo; se repetirá con permiso de sockets locales. No se validó visualmente esta pantalla mediante captura.
- Humanos: probar las tres tarjetas con ratón, teclado y mando; crear partidas de bots y salas online en cada modo; verificar cambio de modo solo por el anfitrión, entrada directa por código y legibilidad de las costuras.

### Fase 13h — Carga y podio
- Recompuesta la carga: miniatura grande, trampas en columna, personaje/consejo/retos abajo, reglas del modo elegido y barra de carga con relleno brasa. La barra de XP del podio también tiene estilos propios y oculta el porcentaje automático.
- Las placas pasan debajo de los bloques, el cuarto personaje y su placa se colocan a la derecha y los botones comparten una fila inferior con 40 px de margen. Pasaron la suite core, `test_local_match.gd` y `test_full_modes.gd`.
- No pude verificar el aspecto con captura gráfica en modo headless; queda revisión visual humana en las resoluciones previstas.
- Humanos: revisar la carga de los tres modos en los cuatro mapas, barra de progreso y retos; revisar podio con 2, 3 y 4 jugadores, que el ordinal permanezca visible y que placa, medallas y botones no se solapen.

### Fase 13i — Auditoría general y snapshots
- El texto de controles del menú y el aviso de historial vacío ahora pasan por I18n en español, catalán e inglés; el historial muestra el nombre localizado del modo y detecta correctamente cero partidas. Los títulos, contador y marco de voto usan hueso/brasa en lugar de dorado de interfaz.
- Medidos snapshots reales preparados para red con cuatro jugadores en las cuatro arenas. El máximo fue 1.526 B comprimidos (Biblioteca), por debajo de 1,5 KiB/1.536 B. `SnapshotCodec` omite campos de servidor y empaqueta estados visuales activos de raíces/barril; el cliente los restaura al formato de dibujo.
- Godot 4.7.2 escaneó el proyecto sin errores de scripts. Pasaron la suite core, integración local, partidas completas en los tres modos, medición de snapshots y prueba ENet de cuatro clientes más un quinto rechazado en VoodooCombo, Último en Pie y Codicia; los clientes coinciden en resultados y `/results` anuncia el modo correcto.
- Humanos: abrir Historial sin partidas y con resultados de cada modo en es/ca/en; revisar la paleta hueso/brasa y validar trampas de raíces/barril sincronizadas entre clientes durante una partida real.

### Fase 13a — Ajustes y accesibilidad
- Reemplazada la pantalla antigua por `scenes/settings/settings_view.gd`, con pestañas de partida, pantalla, sonido y online. Las opciones persistentes usan flechas clicables, foco, campos numéricos/servidor y controles de audio; el tamaño de ventana queda inactivo en pantalla completa. Ajustes se abre también desde pausa.
- Incorporadas las referencias y assets de fase 13, y actualizado el `AGENTS.md` de raíz según el paquete entregado. La escala de ajustes adapta controles y tipografía; el contenido de opciones puede desplazarse verticalmente a escalas altas para conservar el área de lectura.
- Añadidas pruebas de persistencia de escala al subir y bajar, y de que accesibilidad no cambia el idioma. `tests/run_tests.gd` pasa en Godot 4.7.2. Capturas de las cuatro pestañas a 1280×720 y 1920×1080, con escalas 75 %, 100 % y 130 %, en `docs/capturas/fase-13/`.
- Pruebas humanas pendientes: ratón, teclado y mando a 75 % y 150 %; probar ventana/pantalla completa, audio y el retorno desde pausa. No se ha probado todavía el tamaño de ventana en un monitor real.

### Fase 13b — Servidor local y ejecutable de prueba
- Añadido «Crear sala en este PC»: inicia el servidor dedicado desde el ejecutable, reintenta la conexión local hasta 5 s y termina el proceso al cerrar o abandonar. La pantalla de conexión admite IP y código de sala, recuerda la IP, muestra la IPv4 privada al anfitrión, permite copiarla y explica cómo conectar desde otra casa. Se muestran las versiones del cliente y servidor cuando no coinciden, y el menú indica v0.13.0.
- Actualizados `NET_VERSION`, versión del proyecto y preset de Windows a 0.13.0, manteniendo los presets Linux existentes. Exportado `build/VoodooCombo.exe` con Godot 4.7.2; paquete `build/VoodooCombo-v0.13.0-Windows.zip` de 53,6 MB (PCK incrustado), con LEEME, servidor.bat y licencia. `build/` queda ignorado y los binarios antiguos se retiran del índice. No se pudo publicar un GitHub Release porque `gh` no está instalado ni hay un cliente de publicación disponible en este entorno; el ZIP queda local.
- La regresión completa de lógica pasa. Prueba local autorizada de loopback inicia el servidor, conecta un cliente y verifica que el proceso muere al salir. El ejecutable exportado arranca en modo headless. No se ha podido comprobar entre dos PCs ni verificar el firewall/NAT.
- Pruebas humanas: probar alojar y unirse por IP/código desde dos PCs en la misma wifi; repetir desde redes distintas con VPN, cerrar el anfitrión durante una partida y comprobar el aviso de desconexión.

### Fase 13c — Taquilla y cosméticos
- Reorganizada la taquilla en dos columnas: personaje animado, marco y estela equipados a la izquierda; tarjetas enfocables para personaje, marco y estela a la derecha. El foco y el ratón previsualizan el objeto; las tarjetas muestran selección y nivel de desbloqueo. La pestaña social ahora usa ocho ranuras en rueda y una cuadrícula, sin `OptionButton`. Los textos nuevos de personajes y estelas pasan por I18n en es/ca/en.
- Añadidas constantes de disposición/tamaño a `GameConfig`. Capturas de las cuatro pestañas en 1280×720 y 1920×1080, con 75 %, 100 % y 130 %, en `docs/capturas/fase-13/`. Revisadas visualmente varias esquinas de resolución/escala: tarjetas y nombres quedan separados; la cuadrícula de emotes continúa con scroll.
- La regresión principal pasa y una prueba temporal recorrió las cuatro pestañas sin desplegables. Esa prueba de reconstrucción repetida terminó con avisos de RIDs `CanvasItem`; dos cambios de pestaña aislados no los reprodujeron. Queda como prueba humana cambiar varias veces de pestaña en una sola sesión.
- Pruebas humanas: recorrer PERSONAJE, MARCO, ESTELA y EMOTES con ratón, foco/teclado y mando; previsualizar bloqueados, equipar uno disponible, configurar las ocho ranuras y revisar la taquilla a 75 % y 150 %.

### Fase 13d — Menos ruido visual en partida
- Quitados los textos repetidos por cada doblón y los nombres al abrir cofres; los avisos de combo y golpes ahora se atribuyen al jugador afectado. El jugador local ve una racha acumulada (+N) que aumenta de tamaño y vuela a su marcador al terminar.
- Limitados los textos flotantes a tres a la vez, con separación vertical mínima; los banners de Frenesí, Voodoo Combo y niebla se encolan. Sobre el muñeco local quedan la flecha, la forma y el aro; los nombres rivales solo aparecen al inicio y al ganar la corona. El marcador fija tu ficha a la izquierda, reduce el tamaño de números rivales, anima el reordenamiento y oculta las cifras individuales en Codicia.
- El escaneo de scripts de Godot 4.7 y `tests/run_tests.gd` pasan. La captura automática de este bloque no se pudo obtener con el renderer headless (no ofrece textura de pantalla); queda pendiente la revisión gráfica y la prueba de 20 s con cuatro bots.
- Pruebas humanas: jugar 20 s con cuatro bots y comprobar que nunca aparecen más de tres textos, que no se pisan, que la racha vuela al marcador, que los avisos grandes esperan su turno y que las fichas se reordenan bien en Codicia y VoodooCombo.

### Fase 13e — Ranura y tarjeta del hechizo
- La ranura vacía ya no muestra «HECHIZO» ni una tecla accionable. Al guardar un hechizo muestra el nombre, la tecla correcta y un pulso suave; los efectos de duración tienen un aro que se vacía sin contador decimal. La tarjeta de adquisición lleva icono de 64 px, título Cinzel en brasa, descripción Oswald en hueso y tecla E/B con texto localizado.
- Añadidas las cadenas «Pulsa / Prem / Press» y constantes de dimensión, pulso y aro. Godot 4.7 escanea los scripts y `tests/run_tests.gd` pasa; queda pendiente revisar la legibilidad de la tarjeta al 75 % y 130 % en ventana real.
- Humanos: recoger cada hechizo, comprobar la tarjeta, teclado y mando; activar los cuatro hechizos de duración y confirmar el vaciado del aro, la ranura vacía y el ajuste «Reducir movimiento».

### Fase 13f — Efectos visibles de los hechizos
- Añadida la secuencia de lanzamiento (runas, icono ascendente, sonido por hechizo y flash local accesible), auras de Imán/Botas/Capa/Anillo, fantasma de Botas, onda y estado congelado de Escarcha, arco y transformación de Oveja con humo, y cristales al romperse la Capa o terminar Escarcha.
- El Alfiler ahora es un proyectil autoritativo de 700 px/s y 900 px de alcance, con colisión contra hitboxes de obstáculos, bordes y rivales. `pin_projectiles` y las maldiciones ovinas en viaje forman parte del snapshot; Oveja tarda 0,6 s y luego convierte al líder durante 3 s. Se corrigió además el uso de Oveja, que se confundía con un hechizo de duración del lanzador.
- Tests nuevos comprueban creación, velocidad, snapshot y desaparición del Alfiler ante un obstáculo, así como el viaje y duración de Oveja. Escaneo de Godot 4.7, suite completa y prueba de integración local con HUD/aro pasan.
- Humanos: probar los siete hechizos en local y red, fijarse en proyectil y obstáculos, objetivo de Oveja, congelación, bloqueo de Capa, y los ajustes de reducir movimiento/destellos. La captura visual del bloque queda pendiente porque el renderer headless no permite extraer imágenes.

## Registro humano

Lo rellenáis vosotros después de cada fase. Son las preguntas que hace el profesorado.

| Fecha | Fase | Prompt (resumen) | ¿Funcionó a la primera? | Qué reformulamos y por qué | Qué investigamos por nuestra cuenta | ⭐ |
|---|---|---|---|---|---|---|
| | | | | | | |

## Momentos clave ⭐ (para la presentación)

-

## Registro de Codex

> Codex añade aquí una entrada por fase. Solo hechos reales: no se inventan problemas.

### Fase 9a — Movimiento y colisiones (13/11/2026)
- Qué se ha hecho: Añadida `ArenaPhysics` para desplazar círculos por ejes, deslizarse por obstáculos y separar jugadores sin atravesar la geometría. Jugador y bots usan la misma resolución de movimiento y el dash se detiene al chocar. Añadidas pruebas de deslizamiento y separación.
- Decisiones: Las colisiones se calculan con los rectángulos exactos de `arenas.json`; el radio de jugador viene de `GameConfig`.
- Problemas encontrados y cómo se resolvieron: Godot no registró la nueva clase global en la primera ejecución directa de tests; el escaneo headless del editor actualizó la caché de clases y después los tests pasaron.
- Qué tienen que probar los humanos: Moverse en diagonal contra los cuatro lados de varios obstáculos, cruzar esquinas y dejar dos personajes superpuestos para confirmar que se deslizan/separan y que el dash se corta contra los muros.

### Fase 9b — Rutas y antiatasco de bots (13/11/2026)
- Qué se ha hecho: Los bots buscan monedas y cofres con AStarGrid2D, recalculan la ruta cada 0,3 s, evitan casillas de pinchos activas, encarecen barriles y rayos, reparten objetivos entre bots y prueban una dirección de escape al detectar un atasco.
- Decisiones: Se inflan las celdas sólidas con el radio del jugador para que la ruta sea físicamente transitable, no solo libre en el centro de cada casilla.
- Problemas encontrados y cómo se resolvieron: El primer test tomó un camino que rozaba una esquina y el círculo no podía seguirlo; al incluir la huella de colisión en la cuadrícula, el bot llega al objetivo en menos de cinco segundos.
- Qué tienen que probar los humanos: Dejar bots en esquinas y alrededor de muros durante dos minutos y revisar que no se atasquen, que elijan cofres sin hechizo y que eviten pinchos, barriles y rayos.

### Fase 9c — Dash de bots y choques (13/11/2026)
- Qué se ha hecho: Los bots evalúan ataques cada 0,4–0,6 s, solo contra rivales visibles, cercanos, vulnerables y con dash disponible. Tras un golpe se bloquean 2,5 s; hay una pausa compartida entre bots para evitar cadenas. Dos dashes que chocan rebotan 70 px y bloquean el dash 0,3 s. El dash también se corta al chocar con un muro.
- Decisiones: Se prioriza el control de spam con una espera común de 2,5 s entre dashes de bots, manteniendo además el porcentaje de acierto del 30 % en cada decisión.
- Problemas encontrados y cómo se resolvieron: El test inicial superó el límite de cuatro dashes en diez segundos; una pausa compartida entre bots eliminó esa ráfaga y el test pasó.
- Qué tienen que probar los humanos: Dejar dos bots cerca durante diez segundos sin monedas próximas, observar choques entre dashes y confirmar que ninguno se queda haciendo dash repetidamente ni queda dentro del otro.

### Fase 9d — Trampas y golpes comunes (13/11/2026)
- Qué se ha hecho: Conectados los efectos del lodo, raíces, pinchos, fantasma, cintas, vapor, barriles, portales y rayo. Los golpes usan un cálculo común con doblones en abanico, combo perdido, aturdimiento, invulnerabilidad y bloqueo por Capa Élfica. Actualizadas las reglas en `AGENTS.md` y `assets/arenas/ARENAS.md`.
- Decisiones: Las trampas periódicas consultan `elapsed`; raíces y barriles usan estado de partida. Los efectos corren en la simulación local actual porque aún no hay una simulación de partida autoritativa integrada.
- Problemas encontrados y cómo se resolvieron: Godot detectó inferencias ambiguas en dos vectores; se declararon como `Vector2`. Los tests de reglas y el arranque headless de la escena pasaron.
- Qué tienen que probar los humanos: Probar cada trampa de las cuatro arenas, observar sus avisos/daños/caídas de doblones y repetir con Capa Élfica e invulnerabilidad activas.

### Fase 9e — Texturas de objetos y hechizos (13/11/2026)
- Qué se ha hecho: Integrados `assets/items/`; los doblones giran con desfases y bote sobre su sombra, los cofres tienen reposo y apertura animados, y los iconos de hechizo aparecen en la ranura y en la ruleta.
- Decisiones: Los tamaños, fps, escalas y tiras se leen desde `items.json`; la apertura dura 0,25 s y deja la ruleta del hechizo en sus 0,8 s existentes.
- Problemas encontrados y cómo se resolvieron: Los sprites no estaban aún en el proyecto; se copiaron desde el paquete de fase 9 y Godot los importó correctamente. Arranque headless y tests core pasaron.
- Qué tienen que probar los humanos: Recoger doblones, abrir cofres de cada arena, comprobar que los iconos de hechizo coinciden con el objeto ganado y que sus animaciones se distinguen sin solaparse.

Formato de cada entrada:

```
### Fase N — <título> (<fecha>)
- Qué se ha hecho:
- Decisiones:
- Problemas encontrados y cómo se resolvieron:
- Qué tienen que probar los humanos:
```

### Fase 0 — Plan (10/11/2026)
- Qué se ha hecho: Preparado el kit (`AGENTS.md` y `docs/`) en la raíz y revisado `project.godot` junto con el plan y los prompts. Detectada la configuración de Godot 4.7 (`config/features` contiene `4.7`). No se ha escrito código.
- Decisiones: Seguir las fases en orden. Compatibility cumple AGENTS.md; Clásico se resuelve como inventario que puede cambiar al recibir un golpe; cuatro espejos de dos patrones producen ocho obstáculos. Orden: Fase 1 lógica pura; Fase 2 partida local; Fase 3 red; Fase 4 feedback; Fase 5 estética; Fase 6 progresión; Fase 7 accesibilidad; Fase 8 entrega.
- Problemas encontrados y cómo se resolvieron: El directorio de trabajo no contiene `.git`, así que no se pudo hacer el commit solicitado. La discrepancia entre Forward Plus y Compatibility se resolvió usando Compatibility.
- Riesgos y ambigüedades: La autoridad del servidor combinada con movimiento local requiere validación tolerante a latencia y recogidas atómicas; anfitrión debe compartir eventos sin duplicarlos. El lobby y la partida en red siguen pendientes de integración.
- Qué tienen que probar los humanos: Confirmar que el proyecto abre en Godot 4.7 y revisar ambas reglas de juego.

### Fase 1 — Lógica base (10/11/2026)
- Qué se ha hecho: Añadidos `core/game_config.gd`, `arena_gen.gd`, `scoring.gd`, `item_table.gd`, `ranking.gd` y `tests/run_tests.gd`. El generador produce ocho obstáculos en patrones espejo; el objetivo Clásico usa el inventario actual y las probabilidades se renormalizan al excluir el Anillo.
- Decisiones: Los patrones espejo se cuentan como ocho obstáculos. En Clásico los doblones robados cambian el marcador.
- Problemas encontrados y cómo se resolvieron: Al principio no se encontró Godot en PATH; después se localizó Godot 4.7.2 y se ejecutó el runner completo.
- Qué tienen que probar los humanos: Ejecutar `godot --headless --path . --script res://tests/run_tests.gd` en el PC del proyecto y revisar las distancias en pantalla.

### Fase 2 — Partida local (10/11/2026)
- Qué se ha hecho: Añadida escena principal dibujada por código, movimiento, bots, colisiones básicas, monedas, combo, robo con dash, cofres, ruleta, hechizos, corona, cuenta atrás, dos modos y pantalla de resultados con revancha.
- Decisiones: Los bots completan la partida local; el jugador local ocupa la primera ranura.
- Problemas encontrados y cómo se resolvieron: La escena arrancó en Godot 4.7.2 sin errores de parser ni runtime. No se pudo controlar el juego manualmente desde la integración usada.
- Qué tienen que probar los humanos: Jugar ambos modos, comprobar colisiones con obstáculos y recoger monedas soltadas tras un golpe.

### Fase 3 — Red (10/11/2026, parcial)
- Qué se ha hecho: Añadidos autoloads ENet, descubrimiento UDP y endpoint TCP con `/status`, `/results` y `/`.
- Decisiones: Se dejaron las entradas del endpoint en JSON simple.
- Problemas encontrados y cómo se resolvieron: El lobby, la sincronización de posiciones, la simulación autoritativa compartida y la revancha por red no quedaron integrados; el proceso dedicado solo abre transporte/endpoints.
- Qué tienen que probar los humanos: Importar el proyecto, verificar puertos 7777/7778/8080 y terminar la integración de snapshots/eventos antes de presentar multijugador.

### Fase 4 — Feedback (10/11/2026, parcial)
- Qué se ha hecho: Añadidos tonos sintetizados, mensajes flotantes, sonido de recogida, golpes y aviso de Frenesí.
- Decisiones: Se usó síntesis de tonos sin recursos de audio externos.
- Problemas encontrados y cómo se resolvieron: No se implementó el conjunto completo de música, cámara lenta, partículas y secuencias de victoria.
- Qué tienen que probar los humanos: Revisar niveles de sonido y movimiento reducido en el juego.

### Fase 5 — Estética (10/11/2026, parcial)
- Qué se ha hecho: Añadida paleta de cuatro biomas, escenario procedural, personajes de color con símbolos, doblones, cofres y tema de controles.
- Decisiones: El renderizador se cambió a GL Compatibility para cumplir AGENTS.md; se usa la fuente integrada de Godot porque el kit no incluye Lilita One ni Baloo 2.
- Problemas encontrados y cómo se resolvieron: El menú, lobby jugable, ilustración final de personaje y decoración específica por bioma quedaron simplificados.
- Qué tienen que probar los humanos: Revisar visibilidad, escala del HUD y legibilidad a resolución objetivo.

### Fase 6 — Perfil y progresión (10/11/2026, parcial)
- Qué se ha hecho: Añadidos perfil persistente, XP, niveles, personalización básica, historial de partidas y podio de texto.
- Decisiones: Los registros locales viven en `user://matches/` y el perfil en `user://profile.cfg`.
- Problemas encontrados y cómo se resolvieron: No se implementaron desbloqueos por nivel ni animaciones del podio.
- Qué tienen que probar los humanos: Completar partidas, reiniciar el juego y revisar perfil e historial.

### Fase 7 — Accesibilidad (10/11/2026, parcial)
- Qué se ha hecho: Añadidos controles de teclado y mando para movimiento, dash y hechizo; ajustes persistentes para reducir movimiento, escala UI e idioma es/ca/en.
- Decisiones: Se conserva foco de teclado en botones y se usan símbolos además de colores.
- Problemas encontrados y cómo se resolvieron: La cobertura de traducciones y navegación completa por mando no pudo verificarse sin ejecutar Godot.
- Qué tienen que probar los humanos: Probar los menús solo con mando/teclado y las tres opciones de idioma y escala.

### Fase 8 — Entrega (10/11/2026, parcial)
- Qué se ha hecho: Añadidos README, preset de exportación de Windows y paquete `VoodooCombo 0.1`. No se hizo commit por instrucción del usuario.
- Decisiones: Se documenta explícitamente que multijugador y endpoint dedicado no equivalen aún a una partida en red terminada.
- Problemas encontrados y cómo se resolvieron: La exportación oficial no pudo usar las plantillas de Windows que faltan; el paquete de runtime alternativo se generó y se probó en modo headless. La red aún no se probó entre equipos.
- Qué tienen que probar los humanos: Ejecutar el paquete Windows y terminar la conexión de la simulación de red antes de dar la entrega por lista.

### Revisión y build 0.1 (10/11/2026)
- Qué se ha hecho: Corregido el inventario de Clásico para que el dash pueda robar y modificar el marcador; corregidos los bots que quedaban aturdidos permanentemente y la dirección/velocidad de su dash; las reposiciones de cofres/monedas evitan obstáculos y monedas cercanas; BFS ahora exige conectividad completa; los obstáculos miden de 1 a 3 casillas. Configurados nombre y versión 0.1.
- Decisiones: Las plantillas oficiales de exportación Windows no están instaladas. El paquete local usa un lanzador pequeño, el runtime Godot 4.7.2 y el PCK; deben permanecer juntos en `build/`.
- Problemas encontrados y cómo se resolvieron: La exportación Windows oficial falló por ausencia de `windows_debug_x86_64.exe` y `windows_release_x86_64.exe`; se produjo y probó el paquete de runtime alternativo. La suite core y el arranque headless del runtime pasan.
- Qué tienen que probar los humanos: Ejecutar `build/VoodooCombo-0.1.exe` en Windows, confirmar el menú y jugar una partida de cada modo. Para una exportación autocontenida estándar, instalar las plantillas de exportación de Godot 4.7.2 y usar `export_presets.cfg`.

### Revisión — Integración del paquete de personajes y arenas (13/11/2026)
- Qué se ha hecho: Copiados al proyecto los recursos y guías de `VoodooCombo-pack-companero`; `ArenaGen` ahora carga `arenas.json`, elige entre las cuatro arenas sin repetir la anterior, usa sus salidas/obstáculos y coloca doblones evitando trampas fijas. La partida dibuja los fondos, sprites de personajes con animaciones básicas y sprites de trampas periódicas. Actualizados `build/VoodooCombo-0.1.pck` y `build/VoodooCombo-0.1-Windows.zip`.
- Decisiones: Se conservaron los datos y los nombres de archivos originales del paquete. El generador acepta los arrays que trae `arenas.json` y el formato de texto documentado en `ARENAS.md`; la selección de salidas y sus asignaciones usa la semilla.
- Problemas encontrados y cómo se resolvieron: Godot no podía escribir su configuración en las rutas de usuario del entorno; al redirigir `APPDATA`, `LOCALAPPDATA` y las carpetas temporales a `.godot-appdata/` y `.godot-tmp/`, se generó un PCK válido. La suite core pasó y el PCK actualizado arranca en modo headless.
- Qué tienen que probar los humanos: Abrir `build/VoodooCombo-0.1.exe` y confirmar las cuatro arenas, el encaje de los fondos, escala/animación de los personajes, colisiones y ubicación de doblones. Las imágenes de las trampas están integradas; sus efectos de juego aún no están conectados.

### Fase 9f — HUD ilustrado (13/11/2026)
- Qué se ha hecho: Sustituido el marcador de texto por cuatro fichas con panel 9-slice, retrato, nombre, forma, puntuación animada y corona del líder; el reloj ahora muestra minutos y segundos, y la ranura inferior usa los gráficos de hechizos del kit. El HUD se dibuja en una capa superior y conserva el escalado de interfaz.
- Decisiones: Se muestran las cuatro fichas para mantener ubicaciones estables aunque haya menos jugadores; las fichas vacías se ocultan. La ficha local indica «TÚ» según el idioma.
- Problemas encontrados y cómo se resolvieron: Ninguno durante la compilación de scripts y las pruebas headless.
- Qué tienen que probar los humanos: Revisar el HUD en ventana 1280×720 y con escala 100/125/150 %, comprobar corona y puntos durante una partida y verificar los iconos de hechizos.

### Fase 9g — Menú y cierre de partida (13/11/2026)
- Qué se ha hecho: Sustituido el menú provisional por el fondo, logo y botones 9-slice del kit; añadidas entradas escalonadas, sonidos de foco/selección, navegación por personajes Brasa/Colmillo/Tuerca/Cripta con vista idle y guardado en el perfil. El final muestra «¡TIEMPO!» durante un segundo, luego presenta retratos, puntuación y premios sobre fondo limpio; la revancha o el menú principal responden al foco inicial, el resultado vuelve al menú tras 10 s y el cierre desde resultados o pausa limpia el estado de partida. Integradas las fuentes New Rocker, Lilita One y Baloo 2 del repositorio destino, y actualizados PCK y ZIP.
- Decisiones: Se conserva el runtime de consola que usa el lanzador en el ZIP y se omite el ejecutable GUI de 181 MB, que el lanzador no utiliza. El tema asigna New Rocker a botones, Lilita One a títulos y cifras, y Baloo 2 al texto general.
- Problemas encontrados y cómo se resolvieron: El escaneo de Godot sigue avisando de un segundo `project.godot` dentro de `voodoocombo/`; se deja fuera de los commits porque es un proyecto anidado ajeno al checkout activo. La primera comprobación tras integrar las fuentes encontró que Godot no infería como entero la altura del podio; se tipó explícitamente y las comprobaciones posteriores quedaron limpias.
- Qué tienen que probar los humanos: Navegar el menú solo con teclado y solo con mando; elegir cada personaje y reiniciar para verificar el perfil; jugar tres partidas seguidas y comprobar que tras el resultado o al salir de pausa vuelve un menú limpio; probar todas las trampas en las cuatro arenas, el HUD a escalas 100/125/150 % y los bots contra muros/esquinas durante dos minutos.

### Fase 10a — Puntos y reposición (17/11/2026)
- Qué se ha hecho: Combo x1/x2/x3 con umbrales 5 y 12; Frenesí y Anillo añaden un punto cada uno, hasta 5. VoodooCombo empieza con 30 monedas y repone bajo 12 a ritmo de 1/s, hasta 18 en Frenesí; Clásico conserva 50 y no repone. Actualizados la generación y los tests de ambos modos.
- Decisiones: `ArenaGen.generate()` recibe un indicador de modo y un `arena_id` opcional preparado para la selección de mapas del bloque 10f.
- Problemas encontrados y cómo se resolvieron: Ninguno; pasaron los tests core y el smoke test del proyecto.
- Qué tienen que probar los humanos: Confirmar que una partida VoodooCombo termina normalmente entre 60 y 150 puntos, que Clásico sigue empezando con 50 y que el Frenesí no permite superar 5 puntos por doblón.

### Fase 10b — Daño porcentual de trampas (17/11/2026)
- Qué se ha hecho: Las raíces, pinchos, fantasma, vapor, barril y rayo usan el mismo `apply_hit`: quitan 15 % de doblones, con mínimo 2 y máximo 10, sueltan las monedas en abanico con bloqueo de recogida 0,6 s y conservan aturdimiento/empuje. Los golpes de dash entre jugadores mantienen sus porcentajes. Actualizados `AGENTS.md`, `ARENAS.md` y tests de límites.
- Decisiones: El redondeo porcentual sigue usando techo, igual que los golpes de dash; el resultado nunca supera las monedas que lleva el jugador.
- Problemas encontrados y cómo se resolvieron: Ninguno; Godot cargó los scripts y pasó la suite core.
- Qué tienen que probar los humanos: En cada trampa, comprobar pérdidas de 15 % (0, 1, 10, 40 y 200 monedas: 0, 1, 2, 6 y 10), abanico, bloqueo de 0,6 s y diferencias con el dash de otro jugador.

### Fase 10c — Activación de hechizos (17/11/2026)
- Qué se ha hecho: Los cofres guardan el hechizo y E/B activa la ranura. Los efectos temporales empiezan al activarlos; los instantáneos requieren un objetivo. Los bots activan efectos útiles durante sus decisiones. Añadidos el aro de la ranura, el brillo, las teclas E/B y una tarjeta con nombre y descripción traducidos.
- Decisiones: Capa, botas, imán y anillo duran 8/4/5/6 s desde la activación; oveja conserva sus 3 s y los instantáneos se consumen al lanzarse.
- Problemas encontrados y cómo se resolvieron: Ninguno en los tests core; la carga headless del editor y los tests pasan.
- Qué tienen que probar los humanos: Abrir cofres, guardar varios tipos de hechizo, activar con E y B, comprobar duración/caducidad, escudo y resultados contra rivales; verificar que la tarjeta desaparece a los 2 s y que los bots usan hechizos con sentido.

### Fase 10d — Colisión con la huella visible (17/11/2026)
- Qué se ha hecho: El movimiento y los empujes de jugadores usan el campo `hitbox` de los obstáculos y un círculo en los pies de radio 14 px, 12 px bajo el centro. Se mantienen el rectángulo de rejilla/monedas y el radio de 22 px para separación entre jugadores.
- Decisiones: Se deja la geometría de bordes de arena en el radio de jugador y se usa el radio de pies solo frente a objetos.
- Problemas encontrados y cómo se resolvieron: Ninguno; suite core y carga del editor pasan.
- Qué tienen que probar los humanos: Caminar despacio contra troncos y otros obstáculos de las cuatro arenas; comprobar que el sprite llega a la huella visible, que no atraviesa el objeto y que la separación de jugadores sigue funcionando.

### Fase 10e — Alineación de rayo y cintas (17/11/2026)
- Qué se ha hecho: El rayo ahora dibuja sus brazos desde `center + OFFSET`, alineados con el centro usado para el daño. Las cintas voltean el sprite cuando `dir.x` es negativo y dibujan rodillos en los extremos; el empuje ya usa la dirección `dir` del JSON. Revisada la referencia visual de las cuatro arenas.
- Decisiones: No cambié las posiciones del JSON porque coinciden con la imagen de referencia.
- Problemas encontrados y cómo se resolvieron: Ninguno; carga headless del editor y suite core pasan.
- Qué tienen que probar los humanos: Confirmar que el daño del rayo coincide con el haz visible en Biblioteca y que ambas cintas del Taller muestran flechas y rodillos en la dirección del empuje.

### Fase 10f — Elección de arena (17/11/2026)
- Qué se ha hecho: Tras seleccionar VoodooCombo o Clásico se muestran cuatro tarjetas con miniatura, nombre traducido e iconos de trampas, además de ALEATORIA. Ratón, foco de teclado/mando y Esc funcionan. Se guarda la selección preferida y la última arena en el perfil; `ArenaGen` aplica la seleccionada o elige aleatoriamente evitando la anterior.
- Decisiones: La opción aleatoria se conserva como preferencia, y la última arena concreta se guarda por separado para no repetirla.
- Problemas encontrados y cómo se resolvieron: Ninguno; se copiaron las miniaturas e iconos del kit y pasan tests de selección explícita y aleatoria.
- Qué tienen que probar los humanos: Elegir las cuatro tarjetas y aleatoria en ambos modos, volver con Esc, verificar los iconos, y reiniciar para confirmar que recuerda la preferencia y que aleatoria no repite el mapa anterior.

### Fase 10g — Pantalla de carga (17/11/2026)
- Qué se ha hecho: Entre la elección y la cuenta atrás se muestran durante 15 s el nombre y la miniatura de la arena, sus trampas con icono y efecto, los controles, el personaje/nombre/J1, un consejo que cambia cada 4 s y una barra de progreso. En práctica aparece Espacio para saltar desde el segundo 5.
- Decisiones: La partida y las monedas se preparan antes de abrir la carga; saltar solo evita la espera y siempre conserva la cuenta atrás 3-2-1.
- Problemas encontrados y cómo se resolvieron: Ninguno; el manifiesto `carga.json`, carga headless del editor, tests core y smoke test pasan.
- Qué tienen que probar los humanos: Comprobar la carga de 15 s, el cambio de consejos, iconos/textos según cada arena y el salto con Espacio a partir de 5 s; verificarlo en ambos modos.

### Fase 10h — Nombre e identidad del jugador (17/11/2026)
- Qué se ha hecho: En un perfil sin nick aparece el diálogo inicial; valida 3–12 caracteres y recorta espacios externos. PERSONAJES permite cambiarlo. En partida cada muñeco lleva su nick contorneado; el local añade «TÚ», su color, una flecha y un aro bajo los pies. Los bots conservan sus nombres propios.
- Decisiones: La validación vive en `NicknameRules` para poder probarla como lógica pura. El nick se guarda en el mismo `Profile` que se usa para el marcador.
- Problemas encontrados y cómo se resolvieron: La primera versión del test intentó acceder al autoload `Profile` desde el test `SceneTree` y no compiló; se extrajo la regla a `NicknameRules` y los tests core pasan.
- Qué tienen que probar los humanos: Crear un perfil nuevo, probar nombres de 2, 3 y 13 caracteres y espacios externos; cambiar el nick desde PERSONAJES y comprobar sobre la arena colores, contornos, flecha, aro y nombres de bots.

### Fase 10i — Textos flotantes legibles (17/11/2026)
- Qué se ha hecho: Los doblones usan Lilita One de 30/36 px con contorno de 6 px; avisos de combo y trampas usan New Rocker de 44/64 px con contorno de 8 px. Duran 1,2/1,6 s, suben 40 px y se desvanecen al final. Los avisos de combo aparecen centrados arriba y el jugador local muestra multiplicador y racha en un círculo.
- Decisiones: El color de «+N» sigue el nivel de combo (blanco, naranja, rosa); reducir movimiento elimina el ascenso y el pop.
- Problemas encontrados y cómo se resolvieron: Ninguno; suite core, smoke y carga headless pasan.
- Qué tienen que probar los humanos: Recoger doblones con multiplicadores x1/x2/x3, confirmar tamaños/colores/contorno/duración, y activar avisos de trampa y combos con «Reducir movimiento» encendido y apagado.

### Fase 10j — Cierre de la zona segura (17/11/2026)
- Qué se ha hecho: La zona se encoge según el reloj de cada modo y termina en 18×9 casillas. Tres segundos antes se anuncia con borde morado y sonido. Fuera, los jugadores van al 70 % y pierden un doblón cada 0,75 s; monedas y cofres exteriores se reubican dentro con fundido. Los bots que quedan fuera buscan volver al centro. La niebla usa la textura del kit y se detiene con Reducir movimiento.
- Decisiones: Las reapariciones nuevas de cofres y monedas también usan la zona actual. Se usa `ZoneRules` para la geometría y el temporizador de pérdida.
- Problemas encontrados y cómo se resolvieron: La primera prueba de escena reveló un `return` no válido dentro del fragment shader; se cambió por una rama `if/else`. La escena real pudo crear el HUD y aplicar el tercer paso sin error de shader.
- Qué tienen que probar los humanos: Probar los tres avisos y encogimientos en ambos modos, medir 18×9 al final, dejar un jugador fuera 3 s (4 doblones menos), y comprobar reubicación de cofres/monedas, movimiento de niebla y bots que regresan.

### Fase 10k — Ventana ajustable (17/11/2026)
- Qué se ha hecho: El lienzo continúa en 1280×720; la ventana abre a 1920×1080, se puede redimensionar y usa `canvas_items` con aspecto `keep`. AJUSTES permite ventana/pantalla completa y los tres tamaños previstos. F11 alterna pantalla completa; se guardan ambas opciones.
- Decisiones: Al cambiar resolución en pantalla completa se actualiza la preferencia guardada; se aplica al volver a modo ventana.
- Problemas encontrados y cómo se resolvieron: Ninguno; carga del editor, tests core y arranque headless pasan.
- Qué tienen que probar los humanos: Abrir a 1920×1080, redimensionar, probar los tres tamaños, alternar pantalla completa desde AJUSTES y F11 y reiniciar para comprobar persistencia y proporciones.

### Fase 10l — Podio, emotes y taquilla (17/11/2026)
- Qué se ha hecho: Se rediseñaron los resultados con el fondo y podio del kit, personajes animados que entran en orden, corona y placas de nombre/puntuación. Se añadieron emotes temporales con teclas 1–4 y cruceta, una barra visual y reacciones aleatorias de bots. La taquilla agrupa personaje, marcos, estelas y emotes equipables; los desbloqueos se derivan del nivel, se guardan las selecciones y los marcos aparecen en el HUD. La XP sigue persistiendo, pero ya no se muestra en menú ni resultados; el retorno automático es a los 15 s.
- Decisiones: El nivel empieza en 1; los desbloqueos múltiples de una partida se condensan en una tarjeta con el primer objeto de la lista. El marco de calavera usa el marco de hueso del kit con un símbolo de calavera superpuesto porque el kit no incluye un PNG separado. Los umbrales, espera, tamaños y tiempos de emote están en `GameConfig`.
- Problemas encontrados y cómo se resolvieron: La primera sonda de resultados encontró un tween de respiración del logo que seguía activo al cerrar la escena; ahora se detiene al limpiar la interfaz. La sonda de podio y emote pasó después del cambio. La carga del editor y la suite core también pasan; el editor aún avisa de la carpeta de proyecto anidada `voodoocombo/` y el arranque headless termina con el aviso previo de instancias ObjectDB.
- Qué tienen que probar los humanos: Completar una partida y comprobar orden/animación del podio, monedas y puntuaciones, corona, 15 s sin entrada, volver a activar el temporizador con una tecla y usar ¡Otra!. Probar emotes 1–4 y cruceta, duración de 2 s, enfriamiento de 1 s y emotes de bots. En TAQUILLA, equipar personaje/marco/estela y exactamente cuatro emotes; comprobar marcos bloqueados, niveles, desbloqueos, marco en HUD y estelas al hacer dash. Confirmar que XP no aparece en menú/resultados y se conserva al reiniciar.

### Fase 11a — Letra y color Brasa minimal (documentos revisados)
- Qué se ha hecho: Incorporados desde fases-11-12.zip los dos planes y sus versiones de AGENTS. Activada la versión de fase 11. Tema Cinzel/Oswald con reserva de fuente, espaciado de títulos/botones, logo Brasa, botones de texto con foco visible, punto, línea y brasas. Textos flotantes con tweens en Fx: rebote, giro, caída/temblor de pérdidas, carteles con línea y pulsos; marcador que cuenta y distingue las pérdidas. Retiradas las fuentes antiguas del proyecto activo.
- Decisiones: Se sigue el orden del ZIP: tipografía es 11a y extracción de MatchSim es 11b. La fase 12 conserva su AGENTS dentro de docs hasta que llegue su turno.
- Problemas encontrados: La primera edición del tema se dividió en dos operaciones por una limitación del editor de parches. La carga posterior del editor y las pruebas core pasan. Persiste el aviso previo de un proyecto anidado y ObjectDB al salir en headless.
- Qué deben probar los humanos: Menú con ratón, teclado y mando; textos de ganancia/pérdida, carteles y marcador a escalas 100/125/150%; repetir con Reducir movimiento. La revisión headless no certifica el acabado visual.

### Fase 11b — Simulación compartida y vista local
- Qué se ha hecho: Sustituido el prototipo incompleto de MatchSim por la extracción de las reglas que ejecutaba main.gd: movimiento y bots, cofres, ruleta, hechizos, golpes, trampas, reposición, combo, reloj, zona y resultado. MatchSim es RefCounted, recibe inputs y genera snapshots y eventos; main consume esos datos a 30 Hz y conserva UI, entrada, audio, efectos y persistencia. La simulación no utiliza nodos, Input, Settings, Fx, Sfx ni otros autoloads.
- Decisiones: Se conserva el comportamiento previo al separar responsabilidades. Los textos de eventos contienen claves que traduce la vista. El snapshot hace copia profunda para impedir que la vista cambie la simulación. La carga y cuenta atrás siguen siendo estados de presentación previos al primer tick.
- Problemas encontrados: Python del PATH era un acceso de WindowsApps no ejecutable; se realizó la extracción con las herramientas de edición disponibles. La prueba de integración muestra el aviso de ObjectDB al cerrar; no aparecen errores de ejecución en la partida.
- Verificación: Dos simulaciones de 90 s con cuatro bots por arena comparan estado y eventos. Test de escena local comprueba que la vista avanza MatchSim y que modificar un snapshot no modifica el modelo.
- Qué deben probar los humanos: Una partida de VoodooCombo y Clásico en cada arena; cofres y siete hechizos, trampas, combos, zona, pausa, podio y revancha. Comparar la sensación con la fase 10 antes de probar la red.

### Fase 11c — Arranque dedicado
- Boot decide entre vista y servidor antes de cargar las texturas; Sfx no crea audio en el servidor. Net conserva todas las RPC y la conexión ENet (32 peers); server_main dispone del reloj de 30 Hz para las salas.
- API contrastada con la documentación oficial Godot 4.7 de ENet y multijugador de alto nivel. Logs fechados de conexión y desconexión.
- Verificación: importación headless y servidor UDP 17777 con dos procesos cliente de tests/test_network_client.gd; ambos completan ping/pong y salen correctamente.
- Humanos: arrancar con --headless -- --server --port 7777 y comprobar conexiones desde el segundo PC. Las salas se implementan en 11d.

### Fase 11d — Salas con código
- RoomDirectory gestiona códigos únicos, ocho salas, aforo de cuatro, migración del anfitrión, bloqueo al empezar, caducidad vacía y cinco intentos/minuto. Net usa siempre el remitente real de ENet.
- Tests: test_rooms.gd comprueba aforo, versión, códigos inexistentes, límite, migración y caducidad. Importación headless sin errores.
- La prueba ENet de 11c necesitó ejecutar servidor y clientes juntos fuera del aislamiento de red; dos rondas ping/pong verificadas. La prueba completa con cuatro clientes queda integrada con 11g.
- Humanos: comprobar los mensajes de error y copiar el código en el lobby que incorpora 11e.

### Fase 11e — Lobby de mazmorra y rueda social
- Añadidos entrada online, crear/unirse, práctica con tres bots, estrados con jugador local en segundo lugar, anfitrión, listo, bots, modos y copia de código. Fondo del pack con antorchas, polvo, niebla y araña; animación desactivable.
- Rueda de ocho ranuras en Q/Y, accesos 1–4, cuatro bailes, dieciséis emotes y seis gritos propios. La taquilla permite asignar ranuras según nivel; el servidor limita mensajes sociales a uno por segundo.
- I18n es/ca/en para la UI nueva. Test de lobby: cuatro personajes, segundo estrado y ocho botones; pasó. El primer test usó carga anticipada incompatible con autoloads bajo --script; corregido con carga diferida. Persisten dos avisos ObjectDB al salir del test.
- Humanos: comprobar composición, foco con mando, rueda mantenida, gritos y bailes entre clientes. El paso de listo a votación se conecta en 11f.

### Fase 11f — Votación compartida
- ArenaVote cuenta votos durante diez segundos, permite cambiarlos, programa votos de bots y genera una secuencia horaria reproducible para empates o ausencia de votos. El último salto coincide con el ganador.
- Vista de cuatro cuadrantes con assets y posiciones del JSON, premisas traducidas, retratos, marco iluminado y crecimiento del ganador. El servidor publica la misma votación; práctica usa la misma clase y conserva semilla y roster hasta MatchSim.
- Tests test_vote.gd y test_lobby_view.gd: empate 2–2, nadie vota, voto inválido, determinismo y recorrido lobby→votación→carga; pasan.
- Humanos: comparar ruleta en cuatro pantallas y comprobar navegación de cuadrantes con mando. Las conexiones de carga a partida se completan en 11g.

### Fase 11g — Partida autoritativa en red
- Entradas 30 Hz con secuencia, movimiento finito limitado a uno, caducidad de entrada y deduplicación de dash/hechizo fiable. Simulación servidor 30 Hz y snapshots 20 Hz; compresión y fragmentos de 1000 bytes evitan exceder la MTU. Se reenvía el estado de doblones para recuperarse de pérdidas.
- ClientMatch predice movimiento con ArenaPhysics, aplica umbrales 8/64 px e interpola rivales con 100 ms. Vista identifica al jugador real, muestra ping y usa eventos y resultado del servidor.
- Test tools/test-network.ps1 con servidor y cinco procesos: cuatro entran, votan 2–2, comparten baile, envían movimiento de longitud 5 y reciben idéntico ranking; quinto rechazado. Sin errores en los logs. Test de vista online y regresión local también pasan.
- Problemas corregidos durante la prueba: colisión con Node._input, paquete mayor que MTU y avisos ENet por relay al desconectar simultáneamente; relay desactivado, pues todos hablan con el servidor.
- Humanos: jugar con latencia y pérdida reales, comprobar correcciones de posición, dash y hechizos. La prueba automatizada usa una partida de tres segundos; la simulación de noventa segundos está cubierta por los tests core.

### Fase 11h — Desconexiones, resultados y revancha
- Una desconexión elimina al muñeco de movimiento, colisiones, trampas y clasificación. Con dos humanos continúa; el último humano gana aunque el jugador que se marchó tuviera más puntos. Evento visual de salida y mensaje al perder el servidor.
- El servidor guarda JSON por sala, publica resultados y estado HTTP. Revancha devuelve a la misma sala con todos no listos; podio online conserva la sala y comparte emotes.
- Corregida una sangría en los bucles de hechizos durante la integración. Tests de desconexión, vista local y vista online pasan; prueba real de cuatro clientes más quinto rechazado también pasa con el mismo ranking y sin errores de red. El test de vista sigue mostrando dos instancias ObjectDB al terminar.
- Humanos: comprobar abandono durante carga, partida y podio; pulsar Otra en dos clientes; verificar /results y cierre del servidor durante una partida.

### Fase 11i — Preparación del despliegue
- Presets Windows, Linux ARM64 y x86_64 dedicados; scripts de arranque, servicio systemd y guía Oracle/LAN. Ajustes de servidor editables y persistentes, sin inventar una IP Oracle.
- Documentación oficial de Godot 4.7 y Always Free consultada. El despliegue externo corresponde a los humanos; no se han creado recursos. No hay plantillas de exportación instaladas en las rutas comprobadas; los presets quedan preparados y la exportación binaria pendiente de disponer de ellas.
- Test de vista online pasa. Humanos: instalar plantillas coincidentes, exportar, probar en Linux y desde dos redes; seguir docs/DESPLIEGUE.md y verificar cuota gratuita.

### Fase 11j — Validación y límites
- RPC con lista cerrada, esquema de tipos, límite de tamaño/frecuencia, movimientos finitos y cosméticos existentes y desbloqueados según XP calculada por el servidor. El perfil local no autoriza cosméticos online: sin cuentas autenticadas, la progresión online se conserva durante la conexión; no se confía en una XP enviada por el cliente.
- Test de esquemas y cosméticos pasa; prueba ENet de cinco procesos pasa sin errores. Se mantienen remitentes reales y autoridad de servidor en todos los eventos.
- Humanos: probar nombres de control, versión diferente, cosméticos bloqueados y spam desde un cliente de desarrollo; verificar que otros jugadores continúan.

### Fase 12a — Golpes y recogida
- Actualizadas instrucciones a fase 12. Fx gestiona parón visual proporcional, chispas, aplastamiento y vibración; la simulación no se detiene. Sacudida amortiguada y zoom corto en golpes fuertes. Ajustes persistentes de destellos y mando.
- Regresión local pasa. Humanos: comprobar intensidad con mando y reducir movimiento/destellos; verificar que el servidor no ralentiza durante golpes.

### Fase 12b — Doblones al marcador
- Arcos de recogida y robo hacia las fichas con tic al llegar; tono de recogida por semitonos, limitado a doce pasos. Reducir movimiento sustituye los vuelos por una señal breve en destino.
- Humanos: comprobar vuelos simultáneos, correspondencia de fichas en clientes distintos y conteo animado del marcador.

### Fase 12c — Medidor de combo
- Anillo de tiempo, aura x3 y destellos regulables. Pérdida autoritativa de combo con fragmentos y aviso del combo conseguido.
- Corregido un tipo no inferible en el ángulo de partículas. Regresión local pasa; humanos: verificar duración de 1,5 s y accesibilidad.

### Fase 12d — Medallas autoritativas
- Detector puro de medallas, eventos fiables, insignias junto al marcador, recuento de perfil y marcas en podio. Las condiciones se calculan en MatchSim; eventos de cada tick se procesan una sola vez.
- Test de primera sangre, robo maestro, venganza, intocable y dos picos x3 pasa. Humanos: provocar cada medalla y comparar en red, especialmente rozar un dash y remontar.

### Fase 12e — Música por capas
- Tres bucles sintetizados (tambor/bajo, percusión, melodía), mezcla gradual de medio segundo por combo, aceleración y tono de Frenesí, tambor final y silencio antes de fanfarria. Regresión local pasa.
- Humanos: escuchar bucles y transiciones sin cortes y verificar volumen de música independiente de efectos.

### Fase 12f — Tensión y final
- Latido y cuenta atrás central al final, suavizado visual en finales ajustados, confeti y zoom del ganador con pausa previa al podio. La simulación registra quién iba último a mitad para anunciar remontada.
- Humanos: empate cercano en los últimos cinco segundos y remontada desde último; comprobar que los relojes de red siguen sincronizados.

### Fase 12g — Progreso y retos
- Tres retos por semilla, completados en servidor, con bonus de XP sin duplicados. Avisos, pantalla de carga y barra animada de XP con nivel y sonido; desbloqueos sociales y botón Equipar. Tests de selección, condiciones y XP pasan; regresión local pasa.
- Humanos: cumplir tres retos, subir nivel y equipar el desbloqueo; comparar bonus entre clientes.

### Fase 12h — Menús
- Botones con sonido, escala al enfocar y aplastamiento al pulsar; alfiler dibujado, telón de tela al cambiar de pantalla y latido del logo cada cuatro segundos. Reducir movimiento deja los controles estáticos.
- Regresión local pasa. Humanos: recorrer menús con ratón, teclado y mando y comprobar legibilidad de transiciones.

### Fase 12i — Retirada de Clásico
- Retirados selector, constantes, ramas de puntuación, generación y objetos, textos y tests específicos del modo Clásico. La entrada principal usa siempre lobby y votación.
- Humanos: comprobar que no queda opción Clásico y que el modo VoodooCombo conserva sus reglas.

### Fase 12j — Último en Pie
- Tres costuras, fantasma sin colisión ni acciones, daño común, Costura Extra, zona de cinco pasos y muerte súbita, rondas con nueva arena y victoria al ganar dos. Bots persiguen rivales y huyen con una costura; vista recibe rondas por eventos fiables.
- Test de tres impactos, cambio de arena, dos rondas ganadas y zona mínima pasa. Corregida llamada antigua del test local tras retirar Clásico y ubicación de predicción de fantasmas; regresión local pasa.
- Humanos: partida completa en las cuatro arenas, empates a tiempo, espectador fantasma y cambio de arena en red.

### Fase 12k — Codicia 2v2
- Equipos de dos, cuarenta doblones, valor sin multiplicador, carga que frena/agranda, depósito progresivo protegido, caída de toda la carga y bloqueo de daño aliado. Bots regresan al cofre y protegen al compañero; hechizos eligen rivales.
- Tests de cofre correcto, banco protegido, daño aliado y velocidad x0,6 pasan; regresión local pasa. Humanos: equipo contra equipo en red, comprobar anillo/Frenesí y robar antes de depositar.

### Fase 12l — Selección y explicación de modos
- Selector de tres modos y duración, tarjetas de reglas traducidas, equipos visibles/cambiables por anfitrión, instrucciones en carga y objetivo al empezar ronda. Los huecos de Codicia se completan con bots.
- Pruebas de lobby y vista online pasan. Humanos: recorrer los tres modos, cambiar equipos y jugar una partida local y otra en red por modo; comprobar desconexión entre rondas.

### Revisión final de fase 12 — interfaz, regresión y paquete
- Corregidos los tamaños de las texturas de menú, votación, HUD y podio; se limpian vuelos y textos al cambiar de partida. El marcador del podio ahora muestra monedas y medallas, y la pantalla de resultados enseña el nivel y el progreso de XP.
- Último en Pie usa las costuras del asset en las fichas. Codicia pinta los retratos y marcadores de cada equipo con su color y separa los dos totales. Los bots usan nombres propios. Ajustes incluye deslizadores persistentes para música y efectos.
- Votación cubre el lobby, recorta las cuatro cartas y enseña medallón, trampas y retratos de voto. El historial muestra el total de medallas del perfil.
- Godot 4.7: `tests/run_tests.gd` pasa sin avisos de instancias filtradas; `test_full_modes.gd` completa VoodooCombo, tres rondas de Último en Pie y Codicia. La prueba ENet con cuatro clientes y un quinto rechazado pasa en los tres modos; los cuatro clientes coinciden en el resultado y `/results` indica el modo correcto. Capturas gráficas de menú, ajustes, lobby, votación, los tres modos y podio sin errores.
- Primer intento de la prueba ENet desde el aislamiento local agotó el tiempo al no poder conectar los procesos; repetida con permiso para sockets locales pasa en los tres modos.
- Humanos: abrir el paquete Windows 0.1; probar ajustes de audio, resolución y controles; perder costuras hasta ser fantasma; jugar Codicia con dos equipos y confirmar color, carga, cofre y marcador; revisar retratos de voto y medallas del podio; probar Otra y Menú principal en dos clientes.

### Revisión de cierre — fase 12
- Auditoría de 12a–12l contra `docs/codex/fase-12/FASE-12.md`. Corregido el arranque de Sfx en modo headless para no crear reproductores de audio en las pruebas; Godot ya no informa instancias de audio retenidas al salir. Añadidos los UID de tests y los metadatos de importación que el escaneo limpio de Godot genera.
- Repetidos los tests de lógica, retos, desconexión, modos completos, lobby, partida local, medallas, reglas de sala/RPC, supervivencia, equipos, votación y vuelta ENet. `tools/test-network.ps1` pasa en los tres modos: cuatro clientes coinciden, el quinto se rechaza y `/results` refleja el modo. El paquete Windows actualizado se extrae y arranca con su lanzador.
- Pendiente de prueba humana: comprobar la ventana y mandos en Windows, revisar el feedback visual/sonoro con los ajustes de accesibilidad y jugar los tres modos con personas en redes distintas. El despliegue de Oracle y la exportación Linux dedicada requieren las plantillas oficiales de Godot y configuración humana; no se ha creado ninguna VM.

### Fase 13j — cierre y entrega
- Actualizado AGENTS.md con selector de modos, carga/podio, codec de snapshots y el objetivo de tamaño. Capturas gráficas 1920×1080 guardadas para menú, selector de modo, carga de Codicia y podio; inspección visual del selector confirma jerarquía, foco y textos legibles. Las capturas previas de taquilla y ajustes siguen en esta carpeta.
- Godot 4.7.2: suite core y pruebas dirigidas de retos, vista cliente/local, desconexión, modos completos, lobby, medallas, salas, RPC, snapshots (máx. 1.526 B comprimidos), supervivencia, equipos y votación pasan. Host local, ping y prueba ENet de 4 jugadores más rechazo del quinto pasan; VoodooCombo, Último en Pie y Codicia sincronizan el resultado.
- Instaladas las plantillas oficiales Windows x86_64 de Godot 4.7.2. Reexportado build/VoodooCombo.exe (0.13.0) y recreado build/VoodooCombo-v0.13.0-Windows.zip (53.6 MB); ejecutable y paquete quedan fuera de Git. No se publicó un release de GitHub.
- Humanos: probar filas de ajustes con ratón/teclado/mando al 75 % y 150 %; alojar/unirse desde dos PCs; recorrer las cuatro pestañas de taquilla; partida con cuatro bots y máximo tres textos; lanzar los siete hechizos; acceder a los tres modos; revisar carga y podio con 2, 3 y 4 jugadores.

### Fase 14c — Conexión por invitación y LAN
- La pantalla online ahora muestra crear partida y unirse en columnas. Añadidos códigos `SALA-DIRECCIÓN[:puerto]` con IPv4 base32, orden de adaptadores VPN/LAN que descarta Hyper-V/VirtualBox/VMware/WSL, invitaciones copiables, pegado de portapapeles, selección de red, salas LAN y entrada por solo código mediante consulta broadcast. Si hay UPnP, el mapeo UDP se consulta en segundo plano y se elimina al salir; al fallar, se ofrece ayuda dentro del juego. La IP manual permanece en AJUSTES → ONLINE. El servidor anuncia las salas, versiones, anfitrión, modo y capacidad. Añadidos aviso previo del firewall y botón Oracle condicional.
- `tests/run_tests.gd`, `tests/online_lobby_test.tscn` y arranque headless de Godot 4.7.2 pasan. La ida y vuelta cubre LAN, VPN y puerto personalizado; el test de UI comprueba la lista e invitación. La revisión de captura con renderer headless no es posible porque ese renderer no crea textura de ventana; queda captura visual para verificación humana.
- Humanos: en dos PCs de la misma Wi-Fi comprobar lista y entrada con un clic; repetir con los cinco caracteres y con una invitación completa; verificar adaptador elegido, ventana de firewall, funcionamiento y limpieza UPnP, y mensajes de versión/conexión.

### Fase 14d — Registros y recuperación tras cierre
- Activado el registro en `user://logs/godot.log`. `SessionLog` prepara la carpeta, crea y limpia `running.lock` al cerrar normalmente, y detecta el archivo sobrante para mostrar un aviso con botón para abrir la carpeta. El log del servidor alojado usa `servidor.log`; el lanzador de servidor crea la ruta antes de arrancar. `config/name` queda estable como VoodooCombo y se migran ajustes, perfil e historial de partidas desde la carpeta anterior `VoodooCombo 0.13.0`.
- Godot 4.7.2 pasó la suite core y lobby; una ejecución limpia creó `godot.log` sin errores y retiró `running.lock`. La prueba de recuperación sembró un lock previo y lo detectó. La prueba de servidor alojado confirmó `servidor.log` al iniciar en el puerto alternativo 47888.
- Humanos: forzar cierre desde el Administrador de tareas y confirmar el aviso de siguiente arranque; abrir la carpeta desde AJUSTES → ONLINE; revisar que `godot.log` y `servidor.log` reciben errores después de exportar.

### Fase 14e — Escala global de la interfaz
- La escala se aplica con una transformación centrada a las capas CanvasLayer del HUD, menús, Ajustes y Fx; la escena 2D de la arena queda fuera. Quitados los multiplicadores de tamaño de letra dispersos. Ajustes usa Cinzel en título y pestañas, Oswald en filas, y foco brasa en la fila sin rectángulo blanco. Los extremos 75 % y 150 % desactivan su flecha; el cambio de escala conserva la misma fila y actualiza su valor sin reconstruir la página.
- Pruebas Godot 4.7.2: extremos, estado de flechas, misma instancia de fila, lobby, logs y suite core pasan; el escaneo headless del editor no reporta errores. La captura de ventana no quedó guardada desde este entorno; queda inspección visual humana.
- Humanos: comprobar menú, lobby, HUD, podio y ajustes al 75 %, 100 % y 150 % en ventana 1920×1080, incluyendo puntero y mando; confirmar que la arena mantiene su tamaño y ningún control queda fuera.

### Fase 14f — Marcador
- Número, nombre, retrato, marco, corona y costuras ahora son hijos de la misma tarjeta y solo se desliza la tarjeta al cambiar el orden. Las tarjetas inactivas se ocultan. En Codicia se bajan las fichas para dejar arriba los cofres coral y azul y sus totales grandes, a ambos lados del reloj.
- Añadida prueba headless de HUD con 2, 3 y 4 jugadores: verifica los padres, visibilidad, asignación de puntos y distribución de los totales de Codicia. Godot 4.7.2 pasa sin errores.
- Humanos: revisar en partida la clasificación que cambia, especialmente al final; confirmar que los totales quedan legibles junto al reloj y que las costuras se ven a 28 px.

### Fase 14g — Podio
- Subido y reducido el bloque del podio para despejar el pie de pantalla. Las placas se separan de los puestos dibujados dentro de cada bloque; la cuarta posición tiene espacio propio a la derecha. Ambos botones comparten una fila de 40 px a 80 px del borde inferior.
- Prueba headless Godot 4.7.2 verifica que puestos, placas y botones no se cruzan con 2, 3 y 4 jugadores. No se pudo guardar captura gráfica en este entorno headless.
- Humanos: revisar visualmente las placas debajo de cada puesto, el cuarto personaje a la derecha y la fila inferior en ventanas 1280×720 y 1920×1080.

### Fase 14h — Detalles de interfaz y alojamiento
- La ayuda de conexión ahora es un modal propio con fondo oscuro, fuentes y colores del juego, texto ajustable y botón VOLVER. ELIGE MODO y JUGAR ONLINE tienen una placa de contraste. Codicia muestra un rótulo por pareja y deja el cambio de equipo en un botón separado.
- La rueda del lobby usa iconos; la rueda de taquilla ocupa 360×360 px con iconos de 56 px. La colección se muestra en dos columnas con barra de desplazamiento siempre visible. El emote calavera tiene nombre propio. Imán, capa y anillo tienen escala +25 % y opacidad 85 %. Alojar desde el editor añade `--path` con la ruta del proyecto.
- Godot 4.7.2: suite core, pruebas de sala online, ayuda/modal, argumentos de proceso del servidor, escala, marcador y podio pasan. La inspección visual mediante captura no está disponible en este entorno headless.
- Humanos: revisar ayuda, títulos, equipos, taquilla y los tres efectos de hechizo; desde el editor comprobar que CREAR SALA aloja el servidor en el proyecto abierto.

### Fase 14i — Versión y entrega
- Actualizados el número de versión visible, los metadatos del proyecto y el preset Windows a 0.14.0. El README ya describe los tres modos y la red actual. Se integraron primero los cuatro commits remotos que faltaban en `main` y se exportó desde el árbol ya integrado. `build/VoodooCombo-v0.14.0-Windows.zip` (53,7 MB) contiene `VoodooCombo.exe`, `LEEME.txt` y `servidor.bat`; se extrajo y el ejecutable arrancó/cerró en headless sin errores. El ejecutable sin versión `build/VoodooCombo.exe` estaba bloqueado por Windows al intentar sustituirlo; el archivo 0.14.0 está disponible en el ZIP y como `build/VoodooCombo-v0.14.0.exe`.
- Publicados `main`, el tag `v0.14.0` y el release con el ZIP adjunto: https://github.com/miquellarios/voodoocombo/releases/tag/v0.14.0.
- Pruebas reales con dos PCs, pendientes en este entorno: (1) misma wifi y entrada desde lista — pendiente; (2) entrada con cinco caracteres — pendiente; (3) otra casa con UPnP o ayuda — pendiente; (4) Radmin/Tailscale — pendiente; (5) partida online de 90 s y ausencia de errores — pendiente; (6) memoria tras tres partidas — pendiente; (7) salida del anfitrión y vuelta del cliente al menú — pendiente. Se necesita ejecutarlas con los equipos y redes físicos.
- Humanos: realizar los siete puntos anteriores y anotar el resultado de cada uno; probar también menú, HUD, lobby, podio y taquilla en una ventana de Windows.

## Registro de Claude (fase 16: arreglos y online por enlace)

> A partir de aquí programa Claude directamente, a petición de Miquel ("Claude arregla y prueba"). Codex no sube nada mientras tanto.

### Movimiento suave
- **Problema:** la simulación va a 30 Hz y la pantalla a 60/144 Hz sin interpolar, así que los muñecos avanzaban a saltos ("se ve super lageado"). Medido con una traza: la x de un bot repetía valor 1 de cada 2 fotogramas.
- **Arreglo:** en local se dibuja interpolando entre el paso anterior y el actual de la simulación; online, la predicción propia también se interpola. Si un muñeco salta más de 80 px (portal, reaparición) no se interpola.

### Interfaz
- **Escala de interfaz quitada:** las pantallas tienen posiciones fijas para 1280×720 y la ventana ya se adapta sola; la escala lo descuadraba todo y a 150 % no se podía volver. Siempre 100 %.
- **Carga:** mapa grande a la izquierda, trampas con nombre y descripción, retos, consejo grande y barra a lo ancho. Las reglas del modo ya no pisan el título. La barra medía 27 px en vez de 8 porque se le daba tamaño antes de entrar en el árbol.
- **Podio:** placas, nombres y botones colocados sobre la imagen real del podio.
- **Partida:** los nombres de los rivales no se salen de la pantalla ni se meten bajo el marcador; la tarjeta del marcador se vuelve translúcida si un muñeco pasa por debajo.
- **Taquilla:** rueda de emotes con aro y huecos redondos; los iconos ya no salen estirados.
- **Historial:** una fila por partida con fecha corta, modo, ganador y tu puesto.

### Fase 15a — WebSocket
- `--server --ws [--bind 127.0.0.1] [--port 7780]` escucha WebSocket; sin `--ws` sigue ENet en UDP 7777 (clase y "Alojar en mi PC"). `Net.join_server()` usa WebSocket si el destino empieza por `ws://` o `wss://`.
- `tools/test-network.sh [modo] [ws]`: la prueba de 4 clientes + 1 rechazado en Linux. Pasa con WebSocket (voodoo, greed) y con ENet (survival).

### Fase 15b-15e — Servidor, pantalla JUGAR, INVITAR, partida rápida
- `assets/servidor.json` dice dónde está el servidor para el `.exe`. En la web se calcula de la página. Para pruebas: `--online-url ws://…` o AJUSTES → ONLINE → "Servidor online (avanzado)". El servidor de Oracle reescribe `servidor.json` con su dominio al generar el `.zip` de Windows (`deploy/actualizar.sh`).
- **Pantalla JUGAR nueva** (online primero): estado del servidor con ping, CREAR SALA, PARTIDA RÁPIDA, campo para enlace o código, CONTRA BOTS, SIN INTERNET (la pantalla de la fase 14, intacta) y MENÚ.
- **Lobby online:** SALA + código grande + INVITAR, que copia "¡Te reto a VoodooCombo! … https://<dominio>/?sala=CODIGO". En el móvil abre además el menú de compartir.
- **Enlace en la web:** `?sala=CODIGO` te mete en la sala al arrancar (pide el nombre si es la primera vez) y se quita de la dirección.
- **Partida rápida:** `quick(modo)` te mete en la sala pública de ese modo que más lleva esperando; si no hay, crea una. Empieza sola con 4 humanos, a los 30 s con 2 o más (rellena con bots) o con EMPEZAR CON BOTS (aparece a los 10 s si estás solo). Las salas de CREAR SALA no salen en partida rápida.
- **Errores** en una línea: sala que no existe (con botón CREAR MI SALA), ya empezada, llena, versión distinta (en el `.exe`, botón para descargar la nueva).

### Fase 15g — Versión web
- Preset "Web" sin hilos. Primera pantalla "Pulsa cualquier tecla o haz clic" (el navegador no deja sonar el audio antes). Sin SALIR ni tamaño de ventana ni opciones de red local; enlace "Descargar para Windows".
- **Bug encontrado:** el parpadeo de "Pulsa…" era un tween infinito del nodo principal; al borrar la pantalla daba vueltas sin fin y en el navegador congelaba la página. Ahora va ligado al texto.

### Pruebas hechas por Claude
- Servidor `--ws` + dos juegos de escritorio con capturas: crear sala → INVITAR copia el mensaje → el segundo pega el enlace y entra → votación → partida online completa (ping ~50 ms en local, snapshot máximo 855 B).
- Web exportada + Caddy local (`:8099`, `/ws` → 7780) + Chromium: pulsa para jugar → nombre → menú → JUGAR.

### Pendiente
- **15f, reconexión automática:** no está hecha. Si se corta la conexión, se vuelve al menú como antes.
- **Controles táctiles:** no hay. El enlace hay que abrirlo en un ordenador (con WhatsApp Web, por ejemplo).
- **Servidor de Oracle:** lo tienen que crear los humanos (`docs/SERVIDOR-ONLINE.md`). Hasta entonces, el estado sale en rojo "Servidor en mantenimiento" y se puede jugar contra bots o sin internet.

### Fase 16 — pulido (04/12/2026)

Miquel pidió "más nítido, más pulido, más fluido, menos monedas y más dopamina", con permiso para quitar cosas. Eligió: quitar la partida rápida, muñecos +20 % y suelo limpio, y un marcador más simple.

- **Menos monedas, más ritmo:** 16 al empezar en racimos de 4; si quedan menos de 8, sale otro racimo cada 1,6 s. Velocidad 275 px/s (antes 260) y dash cada 1,2 s (antes 1,5). En una partida de 4 bots hay de media 9-11 monedas en el mapa (antes 12-30) y se cogen 300-350.
- **Choques:** dos muñecos que se chocan andando rebotan un poco (estrellas, "boing", temblor si eres tú). El dash contra una pared hace polvo, "pum" y se aplasta el muñeco.
- **Animación:** muñecos +20 % con sombra, balanceo al andar y respiración parados; polvo al andar y en el dash; anillo dorado al coger moneda; monedas que caen con rebote; corona dibujada sobre la cabeza de cada personaje (antes era un emoji).
- **Sonido:** varias voces a la vez (antes cada sonido cortaba al anterior, y se oían dobles pitidos) y sonidos nuevos: moneda, dash, choque, pared, golpe, cuenta atrás.
- **Cuenta atrás nueva** y arreglado el "1" que se quedaba encima de "¡TIEMPO!".
- **Pantallas:** marcador con solo retrato, nombre y puntos; JUGAR sin partida rápida y con el estado del servidor legible; lobby con la duración junto al modo y la ayuda de la rueda abajo; votación con el nombre en Cinzel y margen (el marco tapaba la primera letra); carga con el nombre del personaje ("Brasa", no "Mago").
- **Arte:** suelo de las 4 arenas más limpio y miniaturas regeneradas; ranura del hechizo en hueso en vez de dorado.
- **Nitidez:** mipmaps y filtro `Linear Mipmap` para que los sprites no "chisporroteen" al reducirse.

**Pruebas:** `run_tests.gd`, las 5 pruebas de escena de interfaz y `tools/test-network.sh` (voodoo ws, greed enet, survival ws) en verde; capturas a 1280×720 y 1920×1080.

**Qué tienen que probar los humanos:** que el ritmo con menos monedas os guste (los números están en `GameConfig`: `STARTING_COINS`, `COIN_RESPAWN_*`, `COIN_CLUSTER_*`); que el "boing" de los choques no canse; y cómo suena todo con altavoces de verdad.

## Registro de Claude (fase 17: habilidades, personajes 3D y entrega)

Rama `fase-17-habilidades`. El detalle de lo que se hizo y por qué está en `docs/fase-17/ESTADO.md`. Aquí va el resumen para quien siga.

**Jugabilidad (lo que pidió Miquel el 09/12: "no se disfruta, caos de monedas, que el dash no quite vida")**
- Cada personaje tiene dos habilidades apuntadas con el ratón (`core/skill_rules.gd`). Los hechizos salen solo de los cofres.
- El dash ya no golpea: sirve para moverse y esquivar.
- Cofres cada 5 s (hasta 3) y dos hechizos nuevos: Bomba de Brea y Lluvia de Oro.
- Monedas: un pequeño imán y los efectos grandes solo para las tuyas.

**Personajes:**
- En 3D con Blender por código (`tools/arte/personajes3d.py`, Cycles, 32 muestras), con las mismas hojas de 224×256 que antes.
- Retratos del marcador sacados de las hojas con `tools/arte/retratos3d.py`, con el encuadre ajustado a cada cara.
- Nombres en inglés: Ember, Tusk, Sprocket y Hex.
- Arreglos al revisar el render: el sombrero del mago se salía del frame al saltar en el podio (ahora es un 12 % más bajo y salta menos) y los colmillos del trol parecían lágrimas (ahora salen de una boca, más abajo).
- En el juego van a escala 0,48 con el ancla en `(112, 184)`: son más estrechos que los 2D y así se leen mejor sin tapar más.
- El reto "Acierta 3 dashes" ya no se podía cumplir; ahora es "Acierta 3 golpes" (cuenta cualquier golpe de habilidad o hechizo).

**Bots:**
- Pegaban demasiado. Ahora piensan cada 0,7-1,4 s y tienen 36 px de error. La calavera gira más despacio: 1,6 rad/s.
- No disparan los 4 primeros segundos.
- Contra personas solo disparan el 60 % de las veces y apuntan un 35 % peor.
- Con `tests/fase17/human_probe.gd`, una persona que no esquiva pasa de 18,5 a 11 golpes por partida.

**Pantallas:**
- "TUS HABILIDADES" en la pantalla de carga y "HABILIDADES" en la taquilla, con icono, tecla y una frase.
- Las fichas del marcador ya no pasan por encima del reloj al cambiar de lado: suben fuera de la pantalla y bajan en su sitio.

**Pruebas:**
- `run_tests.gd`, con las nuevas de habilidades:
  - el dash no quita doblones;
  - la bola de brasa golpea;
  - la fosa roba 2;
  - la llave trae la moneda;
  - máximo 2 minas.
- `tools/test-network.sh` (voodoo ws, greed enet, survival ws).
- `tools/test-skills-network.sh` en ws y en enet: dos clientes reales se lanzan calavera, fosa, llave y minas por la red, y los proyectiles, minas, fosas y golpes llegan a los dos.

**Sin hacer:** la reconexión automática (15f). No hay nada a medias en el código que haya que esconder: si se cae la conexión, se vuelve al menú como antes.

## Registro de Claude (fase 18: pulido, 11/12/2026)

Miquel probó el .exe de la fase 17 y lo vio "súper verde, injugable": controles torpes, habilidades confusas, cosas encima de otras, nada nítido y tirones. Rama `fase-18-pulido`, versión 0.18.0.

**Tirones y rendimiento** (medido con un perfilador hecho a mano, sin pantalla):
- El marcador reaplicaba colores y tamaños de letra a todas sus etiquetas en cada fotograma, y Godot recomponía el texto: 4,4 ms por fotograma. Ahora solo cambia lo que cambia. El código de la partida pasa de 4,9 ms a 0,6 ms por fotograma.
- El parón y el temblor de golpe saltaban en cada golpe entre cualquier pareja (70-80 por partida, también bot contra bot). Ahora solo cuando el golpe va contigo, y el parón congela también la simulación (antes, al acabar, todo pegaba un salto).
- Los botones sin foco ya no se redibujan en cada fotograma.

**Controles:**
- En local la simulación va a 60 pasos por segundo (antes 30, con interpolación): la mitad de retraso entre la tecla y el muñeco, y monedas y proyectiles sin saltos. Todo en `MatchSim` usa el tiempo real, así que el equilibrio no cambia. En red sigue a 30.
- Rozar la esquina de un obstáculo te desliza alrededor en vez de dejarte clavado, si basta con apartarse 10 px o menos (`ArenaPhysics.move_circle`, con test).

**Nitidez y ventana:**
- Pantalla completa por defecto (también una vez para quien ya tenía ajustes guardados). Antes abría una ventana de 1920×1080 que no cabía en una pantalla de 1920×1080. En ventana, nunca más grande que la pantalla, y centrada.
- Filtro de texturas lineal sin mipmaps: los muñecos se ven más nítidos (comparado en captura).

**Habilidades que se entienden:**
- Al apuntar, cada habilidad enseña su forma: trayectoria, cono del hachazo, radio del rugido, destino del salto, mina y fosa.
- Al empezar la partida, un panel encima de los botones con el nombre y qué hace cada una; se va a los 9 s y se aparta si pasas por debajo.
- El globo de combo solo sale cuando multiplica (antes ponía "x1").
- Medallas dentro de su tarjeta del marcador, con su nombre si son tuyas.

**Interfaz:**
- Menú principal: fondo regenerado sin los muñecos 2D (`export_ui.py`, función `menu_background` sin `draw_hero`) y los cuatro 3D animados en las peanas. La ayuda de controles ya no pisa las velas y menciona las habilidades.
- JUGAR: Contra bots, Sin internet y Menú son botones con fondo, por encima de las velas; Contra bots es el principal.
- Sala: cada muñeco de pie en su peana (antes flotaban), nombre sobre la cabeza y peana en verde cuando está listo.
- Pausa con la arena oscurecida detrás. Avisos grandes centrados.
- Títulos en Cinzel; el alfiler de foco solo en botones de texto.
- Taquilla: la estela, como brillo a los pies y muestras con forma de estela.
- Nombres de rivales que no se pisan y formas de cada jugador en su color.

**Animaciones:** cada muñeco con su desfase (antes los cuatro se movían a la vez) y sin el bote extra por código, que chocaba con el del andar 3D.

**Pruebas:** `run_tests.gd`, `test-network.sh voodoo ws`, `test-skills-network.sh ws` y capturas a 1920×1080 de todas las pantallas y de las cuatro arenas.

## Registro de Claude (fase 18b: arreglos tras probar en el PC de Miquel, 11/12/2026)

Miquel probó la 0.18 y dijo que era injugable: no entraba nunca en partida, los muñecos no se veían bien y quería
verlos desde arriba, mirando recto y con animación suave. Claude jugó en su PC (control de pantalla) y en capturas.

**No entraba en partida (arreglado y subido a `main` antes, f0d411f):** al abrir JUGAR se busca el servidor online.
Si no responde, el aviso de "no hay conexión" borraba también la sala local, y al pulsar ¡LISTO! contra bots te
devolvía a JUGAR. Ahora ese aviso no toca la sala local (`online_lobby.gd`, `_error`).

**Muñecos vistos desde arriba en la partida:**
- Hojas nuevas en `assets/characters/cenital/`, de `tools/arte/personajes3d_cenital.py` (mismos muñecos 3D, cámara a 38°;
  a 55° el sombrero del mago le tapaba la cara). Tres direcciones (abajo, lado y arriba; la izquierda es el lado en espejo),
  andar con 12 fotogramas a 16 por segundo, y para que no sean 16 renders: un render gris con máscara y se tiñe en 4 colores.
  `recortar_cenital.py` recorta los fotogramas (224×216) y las hojas van sin mipmaps (no se usan) para gastar menos memoria.
- `core/character_anim.gd`: fila, fotograma y dirección de cada animación (con margen para que en diagonal no parpadee).
  El muñeco mira hacia donde va; parado, hacia donde apuntas. Solo se inclina al ir de lado.
- En menú, sala, podio y taquilla siguen las hojas de 3/4, que de frente se ven mejor.

**Fallos arreglados:**
- Salía "EL JUEGO SE CERRÓ LA ÚLTIMA VEZ" sin haberse cerrado mal (el candado no se borraba al cerrar con la X).
  Comprobado en su PC: al salir, el candado desaparece.
- Aviso de cierre: el título tocaba el borde y sobraba medio panel. Al cerrarlo, el foco vuelve al menú.
- Sala: las flechas para cambiar de modo eran diminutas y parecían una coma; ahora son botones redondos (solo para quien manda).
- Cartas de modo: fuera el tooltip que tapaba las reglas.
- Marcador: al cambiar de puesto, las tarjetas se cruzaban por encima; ahora se dan la vuelta y aparecen en su sitio.
- Codicia 2v2: las tarjetas iban en una segunda fila tapando la parte de arriba de la arena (y los portales). Ahora van en la
  misma fila, más estrechas, cada equipo en su lado junto a su marcador.
- Votación: borde en brasa en vez del marco dorado (regla "sin dorado") y el nombre de la arena cabe en el círculo.
- Pantalla de carga: los consejos largos ocupaban dos líneas y tapaban los controles.
- Último en Pie no tiene doblones: los retos de robar, combo y recoger eran imposibles. Allí solo salen hechizos y golpes.
- Tarjeta de cosmético nuevo en resultados: el nombre tapaba el marco.
- Taquilla: flechas de la vista previa redondas y grandes.
- Con el ratón quieto al cambiar de pantalla quedaban dos botones marcados; ahora el ratón se lleva el foco.
- Globo de combo al lado del cuerpo (tapaba el sombrero visto desde arriba).
- Rayo de la Biblioteca algo más lento (10 s por vuelta) y con un poco menos de alcance de golpe.

**Bots (Miquel sacó 42 puntos contra 461 en su partida):**
- Van al 84 % de la velocidad, ceden la moneda que una persona tiene más cerca, fallan más contra personas, la dejan
  respirar 5 s después de golpearla y no pegan a quien no lleva doblones (salvo en Último en Pie).
- El bot que va por delante de la mejor persona se para a bailar a ratos ("¡Olé!" y animación de victoria): cuanto más
  ventaja, más baila. Así no se escapa y no parece tonto.
- Medido con `tests/fase18/score_probe.gd` (16 partidas): una persona que juega bien gana ~la mitad (6-8 de 16, media
  ~200 contra ~150 de los bots) y una novata (`-- novato`) queda a ~30 puntos del mejor bot.

**F3** enseña los FPS. En el PC de Miquel (Radeon 860M, en ventana): 60 FPS en menú, sala, votación y partida.

**Pruebas:** `run_tests.gd`, `test-network.sh` (voodoo, survival y greed por WebSocket), `test-skills-network.sh ws`
(el script esperaba 1,5 s al servidor y a veces no llegaba: ahora 3 s), capturas de todas las pantallas y partidas
en su PC de los tres modos.

**Pendiente / ideas:** el dash de lado del mago roza el borde del fotograma en un par de fotogramas (casi no se ve);
la victoria desde arriba solo mira a cámara.

## Registro de Claude (fase 19: más pelea, vida y mapas en 3D, 11-18/12/2026)

Miquel, tras probar la 0.18.2: "sigue verde: más animaciones, mapas más inmersivos, muchas menos monedas y más
de pegarse; que tengan vida, que pierdan vida, estén un rato sin aparecer y se queden sin monedas si les matan;
habilidades con mejor diseño; no puede ser muñecos 3D y el mapa como un dibujo". Decidió (preguntado): 3 corazones,
gana quien tenga más doblones + puntos por baja, las trampas quitan un corazón, y primero el combate.

**Combate (`core/match_sim.gd`):**
- Tres corazones (`PLAYER_HEARTS`). Cada golpe de habilidad, trampa o la niebla de la zona quita uno; los golpes ya
  no tiran doblones. Al llegar a cero (`_kill`): sueltas todos los doblones (como mucho 10 monedas que valen entre
  todas exactamente lo que llevabas, y quien las coge no las multiplica por su combo; si no, los doblones se
  multiplicaban de muerte en muerte y la partida se colgaba con cientos de monedas), desapareces 3 s y vuelves
  (`_respawn`) en la salida más lejos de los rivales, con 1,5 s sin que te puedan dar.
- Puntos = doblones + 5 por baja (`KILL_POINTS`). Si te remata una trampa o la zona hasta 4 s después de que alguien
  te diera, la baja es suya.
- Muchas menos monedas: 8 al empezar (antes 16), aparecen de 4 en 4 cada 3 s cuando quedan pocas.
- Fuera de la zona se pierde un corazón cada 2,5 s (antes, doblones).
- Codicia también usa corazones; Último en Pie sigue con costuras y rondas.
- En red, el muerto no se mueve en la predicción del cliente (`net/client_match.gd`).

**Pantalla (`scenes/main/main.gd`):** corazones sobre cada muñeco (el que se pierde da un saltito), "¡KO!" con
estallido de luz, aviso arriba de quién eliminó a quién, "TE HAN ELIMINADO · Vuelves en 3" si caes tú, lápida con
cuenta atrás y un alma que sube, y anillo de luz al volver. En resultados, "3 KO" debajo del nombre.

**Mapas en 3D (`tools/arte/arenas3d.py`):** las cuatro arenas montadas en Blender por código con la misma cámara que
los muñecos (38°), renderizadas con Cycles a `assets/arenas/<arena>/fondo3d.png`. La profundidad del suelo se estira
para que cada punto caiga en el mismo píxel que en el juego (vista desde arriba). Losas, tierra, tablones o parqué
con relieve, muros, braseros, velas, niebla baja, charcos, huesos, setas que brillan, juncos, bancos de trabajo,
estanterías con libros... Una segunda pasada (`objetos3d.png` + `.json`) guarda solo los obstáculos: el juego los
vuelve a pintar encima de un muñeco que pasa por detrás, así lo tapan como en 3D.

**Zona (`assets/ui/safe_zone_fog.gdshader`):** niebla en dos capas que se mueven, borde que respira y brilla como
una pared de magia (suave mientras no se cierra), cierre progresivo en vez de saltos, y viñeta roja que late si estás
fuera.

**Habilidades:** capa de luz con mezcla aditiva (`GlowLayer`): bolas de fuego con núcleo blanco y estela de llamas,
calaveras con estela de almas, chispas de la llave, destellos al golpear, ondas del rugido, estallidos de minas,
almas que suben de la fosa y fogonazos del salto de llama.

**Animaciones:** dos filas nuevas en las hojas cenitales (`personajes3d_cenital.py --append cast,death`): lanzar
(prepara, golpea y vuelve, en las 3 direcciones) y caer al morir.

**Arreglos y repasos (14/12):**
- Miniaturas de la votación y la carga sacadas del propio juego sin muñecos (`debug_hide_actors`), así coinciden con
  la arena 3D.
- El aviso de "hechizo nuevo" salía vacío (los textos se buscaban en el sitio equivocado); arreglado, y la ficha de
  habilidades se oculta mientras está el aviso.
- Los bots solo bailan en Voodoo Combo (en Codicia no tenía sentido).
- Biblioteca más clara (parqué, alfombra, globos terráqueos y estanterías en los muros) y dentro de la arena solo
  queda decoración plana o pequeña: algo alto sin choque engañaba (parecía que tapaba y se atravesaba). En el taller,
  los bancos y lámparas van pegados a los muros por lo mismo.
- En Codicia vuelves junto al cofre de tu equipo, no en cualquier sitio.

**Trampas y bots (14/12, probado en el PC de Miquel):** con corazones, las trampas mataban más que los golpes.
`tests/fase19/ray_probe.gd` (4 bots solos, 4 semillas por arena) lo mide:
- El rayo giraba cada 10 s, pero los bots esquivaban uno que giraba cada 8 s (leían el `period` del json): ahora usan
  `GameConfig.RAY_PERIOD`. Además el rayo gira más despacio (14 s), solo quita un corazón por pasada
  (`RAY_HIT_COOLDOWN`), y los bots se apartan del orbe del centro, corren por delante del rayo cuando les va a llegar
  y no lo persiguen justo después de que pase. Golpes de rayo por partida: 25 → 14.
- Pinchos: el bot los evitaba solo por el centro de la casilla y el pincho te da en cuanto lo toca el cuerpo; ahora
  cuestan casi como una pared mientras avisan o están arriba, y si está encima sale por el lado más corto. 32 → 4.
- Fantasma y vapor: el bot se aparta. Fantasma 8 → 1,5; vapor 11 → 1.
- Ningún bot baila delante del rayo ni encima de pinchos.
- Codicia en el taller se atascaba (un equipo llegaba al final con 30-40 doblones sin guardar): con muchos doblones
  vas más lento que la cinta y el bot andaba contra ella; además el barril quieto tapaba con un círculo de 110 el
  camino a la base. Ahora los bots rodean las cintas, solo evitan tocar el barril y huyen de él si tiene la mecha
  encendida.
- Resultados de Codicia: "¡GANA EL EQUIPO AZUL!" con el marcador de equipos, y el número de cada uno es lo que ha
  guardado (antes salía "gana" una persona y lo que llevaba encima).
- Persona novata que además dispara (`score_probe.gd -- novato luchador`): media 53 frente al mejor bot 57, gana 6 de 16.

**Pruebas:** `tests/run_tests.gd` (corazones, bajas, monedas que suelta el muerto, vuelta, fosa, Codicia),
`tools/test-network.sh voodoo|survival|greed ws` y `tools/test-skills-network.sh ws`.

## Registro de Claude (fase 20: sensación de juego, 14/12/2026)

Miquel, tras la 0.19.2: "que tenga mejor sensación de juego, que no sea tan caótico, que se sienta mejor
moviéndote; mejores animaciones de habilidades, de los muñecos al moverse y al esquivar, mejores dibujos de las
habilidades, y textos que no distraigan".

**Menos caos (`scenes/main/main.gd`, `core/game_config.gd`):**
- El marcador ya no se reordena cuando cambian los puntos: tú a la izquierda y los demás en su sitio; quién va
  primero lo dice la corona.
- Fuera textos que distraían: el "¡Olé!" de los bots, los nombres que salían cada vez que cambiaba el líder, el
  anillo de combo de los rivales. El "¡KO!" grande solo si la baja va contigo; las demás, un destello pequeño.
- Medallas y retos van debajo del reloj (`NOTICE_TOAST_POSITION`), no encima del muñeco. Textos flotantes más
  pequeños (monedas 24, avisos 30, avisos grandes 40 en vez de 64) y como mucho 5 a la vez.
- Aviso de bajas arriba a la derecha, más pequeño y de 2 líneas. Ficha de habilidades del principio, 6 s.
- Guías de apuntado más discretas. Rugido con dos ondas finas; salto de llama y explosiones con menos destello.
- Los bots lanzan habilidades con menos frecuencia (1,3-2,6 s; 0,8 s entre bots): menos proyectiles a la vez.
- Arreglado un error al lanzar un hechizo sin objetivo (`int(null)` en `_spawn_spell_effect`).

**Moverse (`core/move_rules.gd`):** arrancar y frenar ya no son instantáneos (0,08 s y 0,06 s): el muñeco tiene
algo de peso y los giros salen redondos. Lo usan la simulación (personas y bots) y la predicción del cliente en red;
`tests/fase20/prediction_probe.gd` comprueba que no se separan (0,02 px).

**Animación de los muñecos (en código, sobre las hojas):** se estira al arrancar y se aplasta al frenar, gira como
una carta al darse la vuelta, pellizco al cambiar de dibujo (frente/lado/espalda), las piernas van al ritmo de lo
que avanza (no patina), tiembla un momento al recibir un golpe y parpadea a medias. Al esquivar (dash) se estira
hacia donde va y deja tres siluetas de su color.

**Habilidades en 3D (`tools/arte/proyectiles3d.py`):** bola de brasa, calavera con almas, llave, bomba y mina
renderizadas en Blender (192 px por fotograma) en vez de los dibujos planos; el juego las dibuja al mismo tamaño.

**Segunda tanda (14/12, tras probar la 0.20.0).** Miquel: "los muñecos en 2D o una mezcla, no me convence el
movimiento; los otros modos van muy mal: bórralos de momento y que el único que haya funcione de manera óptima;
mejores animaciones de habilidades y de los hechizos de los cofres; que al coger un hechizo no tape la pantalla".
Eligió (preguntado) la **mezcla**.

- **Muñecos por piezas (`tools/arte/personajes_piezas.py`, `core/puppet.gd`):** los muñecos 3D de
  `personajes3d.py`, de 3/4 como en los menús (24°), renderizados pieza a pieza (pierna de atrás y de delante,
  brazo de atrás y de delante, cuerpo y cabeza) a `assets/characters/piezas/`, con el pivote de cada pieza
  (cadera, hombro, cuello, pies) en `piezas.json`. El juego los monta como un títere y los anima en código:
  respirar, andar (pasos al ritmo de lo que avanzan, brazos opuestos, balanceo e inclinación), esquivar
  (estirado, piernas abiertas, brazos atrás y siluetas), golpe (sacudida), lanzar (prepara, golpea con el brazo
  del bastón o la llave y vuelve), morir (cae de lado y se desvanece) y bailar. Miran a la derecha o a la
  izquierda y giran como una carta. Las hojas cenitales siguen en el repo por si acaso; los menús usan las de 3/4.
- **Solo Voodoo Combo:** `GameConfig.MODES = ["voodoo"]`; Último en Pie y Codicia siguen en el código
  (`MODES_GUARDADOS`) para recuperarlos. Con un modo, CONTRA BOTS / CREAR SALA van directos a la sala, sin
  pantalla de elegir modo ni flechas en la sala.
- **Aviso de hechizo nuevo:** pastilla pequeña (310×46) justo encima del hueco del hechizo, 1,8 s, en vez del panel
  de 360×112 que tapaba la esquina izquierda de la arena.
- **Hechizos:** al lanzarlos, anillo de su color e icono pequeño que sube por encima de la cabeza (antes una runa y
  un icono grandes); la capa es un anillo fino que gira (antes una burbuja que tapaba al muñeco); la escarcha, una
  onda fina que se abre (antes un dibujo grande con pinchos); hielo más transparente; botas con dos siluetas al
  correr; el alfiler deja estela; destellos en la capa de luz al lanzar cualquiera.
- Oclusión de obstáculos con los pies de verdad (a veces tapaban a un muñeco que estaba delante).


## Registro de Claude (fase 21: claridad y muñecos 2D, 15/12/2026)

Miquel (tras la 0.21.0): "siento que el juego está muy caótico y lioso; si eso cambia el diseño de los personajes,
que sea más smooth todo y se sienta súper bien jugar; animaciones y dibujos de las habilidades mejores; hazme
preguntas". Respuestas: cámara "flow como en League of Legends", animaciones menos estáticas, retos y medallas al
final, zona solo al final, 2 habilidades pero más claras, muñecos 2D plano tipo dibujo (estilo con contorno), golpes
que empujan, marcador mínimo, 3 bots como ahora y mapas más limpios. Versión 0.22.0, rama `fase-20-sensacion`.

- **Muñecos 2D con contorno (`tools/arte/personajes2d.py`):** Ember, Tusk, Sprocket y Hex dibujados con Cairo por
  piezas (las mismas del títere de la fase 20) en `assets/characters/piezas2d/`. Parpadean (pieza `head_blink`),
  respiran y se balancean quietos, y al andar mueven más brazos y piernas, botan y la cabeza llega un poco tarde.
  Se ven igual en todas partes: partida, menú, sala, taquilla y podio (`core/puppet_view.gd`); el último del podio
  sale cabizbajo (pose `sad`). Retratos del marcador y de la votación hechos con las mismas cabezas.
- **Cámara que sigue al jugador** (zoom 1,35, suavizada y un poco adelantada hacia donde apuntas, sin salirse de la
  arena). Flechas en el borde con el color de cada rival que no se ve (y un punto si es el líder). Los textos,
  chispas, monedas que vuelan y la niebla de la zona se convierten a pantalla (`_ws`). Ajustes → Pantalla →
  Cámara: "Sigue al jugador" o "Fija (toda la arena)".
- **Marcador mínimo:** tu tarjeta grande a la izquierda; las de los rivales, pequeñas y algo apagadas a la derecha.
- **Habilidades más claras:** proyectiles más lentos y más grandes (bola de brasa 540 px/s, calavera 400, llave
  480; radios 26-30), con más recarga, y una franja en el suelo del color de quien la lanza que marca por dónde va
  a pasar. Proyectiles redibujados en 2D con contorno (`tools/arte/proyectiles2d.py`). Tajo en media luna con
  líneas de velocidad, rugido con onda y polvo, explosiones de dibujo animado (destello, humo con contorno), nube
  al saltar y estallido al llegar.
- **Golpes que empujan:** bola de brasa, calavera, llave, tajo, rugido, mina, bomba y salto de llama empujan a quien
  tocan (`SkillRules.*_PUSH`).
- **Zona una sola vez**, a los 25 s, cerrando dos pasos de golpe (`VOODOO_ZONE_TIMES`, `VOODOO_ZONE_STEP_SIZE`).
- **Retos y medallas al final:** ya no salen avisos en mitad de la partida; los resultados enseñan los retos (los
  hechos en brasa) y las medallas en cada placa.
- **Arenas más limpias:** `CLEAN_FACTOR = 0.3` en `tools/arte/arenas3d.py` y sin círculos de runas; las cuatro
  arenas vueltas a renderizar.

Pruebas: `tests/run_tests.gd`, `tests/fase20/prediction_probe.gd` (0,02 px), `tools/test-network.sh voodoo ws`,
`tools/test-skills-network.sh ws` y capturas de partida, menú, taquilla y podio con xvfb.

## Registro de Claude (fase 22: los muñecos de siempre y mejor sensación, 15/12/2026)

A Joel no le convencían los muñecos 2D de la 0.22 ("muy simples y muy infantiles") ni los 3D; prefería los de las
primeras versiones. Probé dos propuestas más (vudú más alto y detallado, y héroes ilustrados,
`tools/arte/personajes2d_detalle.py`) y tampoco convencieron. Miquel: "lo que más valoro es una buena animación,
una buena sensación al recibir, al lanzar habilidades y al moverse". Versión 0.23.0, rama `fase-20-sensacion`.

- **Vuelven los muñecos vudú de las primeras versiones**, con el mismo dibujo (`heroes.py`), pero por piezas
  (`tools/arte/personajes_vudu.py`) y animados en código por `core/puppet.gd`, sin los saltos de las hojas de 6-8
  fotogramas. Son de frente: `piezas.json` trae `"order"` (brazos detrás del cuerpo, pieza `head_back`) y
  `"view": "front"` (andar con los pies que suben por turnos y el cuerpo que se balancea; pose de dash de frente).
  Se ven igual en partida, menú, sala, taquilla, podio y retratos.
- **Dash con impacto:** estirón en la dirección del dash que se va soltando, inclinación, estela de siluetas de su
  color en las posiciones reales de las últimas centésimas, líneas de velocidad, más polvo y un anillo al salir,
  aterrizaje con aplastón que rebota y polvo a los lados, y tirón de cámara si eres tú.
- **Lanzar:** retroceso al soltar la habilidad, se inclina hacia donde apunta (y un poco al revés al preparar) y la
  cámara retrocede un poco.
- **Recibir:** destello blanco (el muñeco se pinta otra vez muy aclarado), se inclina hacia donde le empujan con un
  rebote, tiembla y la cámara da un tirón (más el temblor si eres tú).
- **Correr:** inclinación suavizada hacia donde vas y un estirón pequeño con la velocidad.
- Todo en `GameConfig.FEEL_*` y `CAMERA_KICK_*`; "Reducir movimiento" lo apaga y "Reducir destellos" quita el
  destello.

Pruebas: `tests/run_tests.gd`, `tests/fase20/prediction_probe.gd`, `tools/test-network.sh voodoo ws`,
`tools/test-skills-network.sh ws` y vídeo de partida (normal y a media velocidad), menú, sala y podio.

## Registro de Claude (fase 23: personajes nuevos y pulido, 15/12/2026)

Miquel: "añade muchos más personajes con diferentes habilidades y hazme propuestas para pulir el juego". Eligió los
8 personajes de la propuesta de `tools/arte/modular.py` y todas las mejoras propuestas. Fusionado a `main` el mismo
día para que Joel pueda trabajar en el online (Photon y Firebase). Versión 0.24.0, "casi la versión final".

- **8 personajes nuevos** (12 en total, `GameConfig.CHARACTER_IDS`): Escarcha, Garfio, Calabazo, Ratero, Herrumbre,
  Moho, Conde Hilo y Tizón, con 16 habilidades nuevas en `SkillRules`/`MatchSim` (gancho que atrae, zonas que frenan,
  trampas, robo directo de doblones, humo que hace invisible, embestida, curación, murciélagos, tridente que
  atraviesa, rastro de fuego). Los bots las usan. Dibujos por piezas con `personajes_vudu.py`, iconos con
  `export_fase23.py` y proyectiles en `proyectiles2d.py`. Tests en `_test_new_characters`.
- **Taquilla** de 6 × 2, desbloqueo por nivel (`CHARACTER_UNLOCK_LEVELS`) y botón PROBAR (práctica contra un muñeco
  de paja quieto, sin zona ni experiencia).
- **Lluvia de doblones** a los 45 s, **cámara lenta** tras una baja tuya y al final, **dificultad de los bots** en la
  sala local (`BOT_LEVEL_TUNING`) y **premios divertidos** en el podio (`MatchRanking.fun_awards`).
- Los bots cogen personajes distintos y variados (según el código de la sala).
- Arreglo: el estado de sensación de la partida anterior (tiempos de dash y golpes) hacía dibujar un muñeco gigante
  al empezar otra partida; ahora se borra al empezar (`_reset_feel_state`).
- `README.md` reescrito con todo el juego.

## Registro de Claude (fase 24: pulido final, 15/12/2026, v0.25.0)

Miquel: "quita lo del zoom… el juego lo noto muy verde, es la fase final". Eligió bajas espectaculares, últimos 10 s con tensión, anunciador, muñecos más grandes, panel que se esconde, pasada de bugs y tráiler.

- **Cámara fija por defecto** con toda la arena (`Settings.camera_fixed`, `CAMERA_VERSION` pasa a la fija a quien tenía la que sigue). El tirón y el temblor de cámara siguen (ahora el temblor mueve la cámara, no el nodo).
- **Muñecos un 25 % más grandes** (`PUPPET_SCALE` 0,425). El panel de habilidades se ve 5 s.
- **Bajas:** el muñeco revienta en algodón, alfileres y trozos de su tela, con física (`_spawn_stuffing`), y suena un golpe de tela. Al volver sale de un **portal** con rebote.
- **Anunciador** (`_announce`): ¡PRIMERA SANGRE!, ¡DOBLE BAJA!, ¡TRIPLE BAJA!, ¡MASACRE! y ¡REMONTADA! (una vez por partida: ir muy por detrás y pasar a primero), con cola y sonido propio. Sale de los eventos, así que vale también en el online.
- **Últimos 10 s** (`FINAL_RUSH_*`): los doblones valen el doble (en `MatchSim`), el reloj late en rojo, borde rojo suave, latido cada segundo y música más rápida.
- **Pasada de bugs:**
  - `tests/fase24/stress.gd` juega 12 partidas de bots con los 12 personajes en las 4 arenas y no da ningún problema.
  - Los bots de cuerpo a cuerpo casi nunca pegaban (2 tajos en 12 partidas). Ahora persiguen a un rival cercano cuando tienen el golpe listo (`_bot_hunt_target`); a una persona solo si lleva bastantes doblones.
  - Premios del podio en singular ("1 baja").
- **Nombres originales** para tres hechizos que recordaban a El Señor de los Anillos: Imán Rúnico, Botas de Viento, Capa de Sombra y Anillo Doble.
- **Repositorio:**
  - `AGENTS.md` reescrito con el estado actual (el anterior era el de la fase 15) y con la interfaz de `MatchSim` para el online de Joel;
  - `/out/` ignorada;
  - las ramas antiguas se borran en GitHub y queda solo `main`.

## Registro de Codex (Photon Client-Host, 16/12/2026)

El SDK oficial Fusion Godot 3.0.0 Preview Build 684 se instala localmente en `addons/fusion/` y queda excluido de Git. El anfitrión ejecuta `ServerMain`/`MatchSim` en su proceso y Photon transporta sala, entradas, eventos y snapshots. La prueba previa conectó dos procesos Godot al Cloud europeo, creó y unió la sala y recibió snapshots del inicio de partida.

## Registro de Codex (0.26.0: corazones y enlaces de invitación, 16/12/2026)

- Los snapshots compactos transmiten `hp`; antes los clientes reconstruían el valor base de tres corazones y no reflejaban el daño recibido.
- Los 12 personajes están disponibles desde el inicio. Los niveles siguen desbloqueando cosméticos.
- El lobby ofrece **COPIAR CÓDIGO** y **COPIAR ENLACE**; ya no muestra la URL bajo el recuadro. En Windows, `voodoocombo://join/CODIGO` abre el lanzador y lleva directamente a la sala.
- El lanzador registra el protocolo para el usuario actual, prepara el juego y Fusion en `%LOCALAPPDATA%` y arranca el `.exe` sin extracción manual.
- Verificados `tests/run_tests.gd`, `tests/test_snapshot_size.gd`, regresión ENet (cuatro clientes, rechazo del quinto), publicación del lanzador y paso del código de invitación a Godot.

## Registro de Codex (0.26.1: Google y panel de invitación, 16/12/2026)

- Activado el proveedor Google de Firebase Authentication con la cuenta de soporte del proyecto.
- Añadido en `FirebaseAccount` el flujo OAuth 2.0 de escritorio con PKCE, navegador del sistema, callback loopback y vinculación de la cuenta Google al UID de invitado para conservar su perfil.
- Rediseñada la pantalla Cuenta con panel oscuro, detalles ámbar y acceso destacado con Google; el resto de métodos conserva correo, invitado y sincronización.
- En las salas Photon queda un único panel de invitación que agrupa copiar código y copiar enlace. La invitación antigua con IP solo se dibuja en salas LAN.
- Creado el cliente OAuth de escritorio `VoodooCombo Windows Desktop`; su ID público está en `project.godot`. La audiencia externa está publicada. El secreto del cliente no se incorpora al juego ni al repositorio.

## Registro de Codex (0.26.2: diagnóstico Google y duración de sala, 16/12/2026)

- La pantalla de cuenta muestra el código diagnóstico de OAuth y, si Google devuelve uno, el detalle seguro y el estado HTTP. El intercambio de token conserva los errores estándar (`invalid_grant`, `invalid_client`, etc.) para poder identificar fallos de configuración sin mostrar credenciales.
- Cambiar la duración en una sala ya abierta actualiza solo el control de duración. No reconstruye la tarjeta de invitación superior izquierda.
- Actualizada también la versión de protocolo de la partida a `0.26.2` para que Photon rechace builds incompatibles con un mensaje claro.

## Registro de Codex (0.26.3: acceso Google y sala, 16/12/2026)

- Corregido el intercambio OAuth de escritorio: ahora envía el secreto del cliente junto con el código PKCE. El cliente `VoodooCombo Windows Desktop 0.26.3b` está configurado en `project.godot`; el secreto de la versión publicada se guarda localmente y se inyecta durante la exportación, sin añadirlo a Git.
- El lobby conserva una copia independiente del último estado recibido. Así detecta el cambio exclusivo de duración aunque el servidor haya modificado el diccionario de sala en el mismo sitio, y actualiza la pastilla sin reconstruir el panel de invitación.
- Actualizadas las versiones del juego, el protocolo Photon y el lanzador a `0.26.3`.
- Para generar el ejecutable de entrega, guardar el secreto OAuth de escritorio en `%LOCALAPPDATA%\VoodooCombo\google-oauth-client-secret.txt` y ejecutar `tools/distribution/export-windows.ps1` antes de publicar el lanzador.
- Pasan `tests/run_tests.gd`, el estrés de 12 partidas, la red ENet y WebSocket, las habilidades por WebSocket y la prueba de entrada del lobby. En esta última Fusion imprime `Capture not registered: 'fusion'` al cerrar, aunque la prueba termina con código 0. Falta que Miquel pruebe el inicio de sesión Google desde el ejecutable publicado.

## Registro de Codex (0.26.4: panel de cuenta y entrega OAuth, 16/12/2026)

- La pantalla de cuenta muestra un botón × en la cabecera para cerrarla con el ratón, además del control de volver.
- La página de retorno de Google confirma «Cuenta conectada correctamente» y ofrece cerrar la pestaña; si el navegador bloquea ese cierre, indica cómo cerrarla manualmente.
- Al conectar una cuenta, el panel muestra el estado vinculado y mantiene sincronizar, cerrar sesión con confirmación y volver. El acceso desde el botón Cuenta del menú sigue disponible.
- Exportación Windows realizada con `tools/distribution/export-windows.ps1` para inyectar el secreto OAuth desde `%LOCALAPPDATA%` sin guardarlo en Git, seguida de la publicación del lanzador que integra juego y DLL de Fusion.
- Actualizadas las versiones del juego, el protocolo Photon y el lanzador a `0.26.4`.

## Registro de Claude (icono de la aplicación, 16/12/2026)

- Icono nuevo, elegido por Miquel y Joel: el brujo encapuchado que deja caer a cuatro muñecos colgados de hilos. Lo dibuja `tools/arte/icono.py` (Cairo, todo original) y está en `icon.png` y `icon.ico`. El `.ico` lleva el dibujo completo en 256, 128 y 64 px, y solo la capucha con la cara en 48, 32, 24 y 16 px, para que se distinga en la barra de tareas.
- `project.godot`: `config/icon` y `config/windows_native_icon` (el icono de la ventana y la barra de tareas, que antes era el logo de Godot). La pantalla de arranque usa `splash.png` sobre fondo oscuro en lugar del logo de Godot.
- `export_presets.cfg`: `application/icon` en el preset Windows, así que el `.exe` exportado lleva el icono (comprobado: recursos RT_ICON y RT_GROUP_ICON en el ejecutable).
- El lanzador (`VoodooComboLauncher.csproj`) usa el mismo `icon.ico` con `ApplicationIcon`. **Hay que volver a exportar y publicar el lanzador** para que el icono llegue a la release.
