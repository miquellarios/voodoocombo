# CLAUDE.md: contexto para Claude

> Para el Claude que abra este proyecto por primera vez (por ejemplo, desde la cuenta de Joel).
> Resume lo que se ha decidido en las conversaciones con Miquel, que no están en este repositorio.
> **Las reglas del juego y del código están en `AGENTS.md`.** Este archivo no las repite: explica el contexto, cómo se trabaja y qué falta.

## 1. Qué es esto

- **Proyecto:** VoodooCombo, del DevChallenge3 de Proyecto (2º DAM, Institut Baix Camp).
- **Equipo:** Miquel Larios y Joel Puyo.
- **Juego:** party game multijugador hipercasual, de 2 a 4 jugadores. Muñecos vudú recogen doblones en arenas con trampas durante 90 s, encadenan combos y se roban con habilidades apuntadas con el ratón (fase 17).
- **Motor:** Godot 4.7 con GDScript y renderer Compatibility.
- **Repositorio:** https://github.com/miquellarios/voodoocombo, rama `main`.

## 2. Cómo se reparte el trabajo

| Quién | Qué hace |
|---|---|
| **Codex** (lo maneja Joel) | Escribía el código del juego en Godot (fases 1-14), una fase cada vez, con un commit por bloque (`Fase 11a: …`). |
| **Claude** | Diseño, arte y documentos. **Desde el 01/12/2026 también programa** (Miquel lo pidió: "Claude arregla y prueba"): arregla, prueba con capturas y sube a `main`. |
| **Miquel y Joel** | Prueban, deciden y aprueban. |

**Para no pisarse, cada uno toca solo lo suyo.** Ahora (15/12/2026):
- **El online lo hace Joel con Photon y Firebase** (ver `docs/PLAN-HOST-PHOTON.md`). Lo de Oracle queda aparcado.
- Claude no toca el código de red (`net/`); los personajes nuevos funcionan con lo que ya viaja en los snapshots (proyectiles y zonas van enteros).

Antes de empezar, Codex lee el "Registro de Claude" de `docs/BITACORA.md`. En GitHub solo hay una rama, `main`; el `AGENTS.md` de la raíz describe el juego tal como está ahora.

## 3. Estado actual (01/12/2026)

| Fase | Estado |
|---|---|
| 1-14 | Hechas por Codex. Registro en `docs/BITACORA.md`. |
| Arreglos | Hechos por Claude: movimiento suave (interpolación), escala de interfaz quitada, carga, podio, marcador, taquilla e historial. |
| **15** | Hecha por Claude salvo la **reconexión automática (15f)**. Ver "Registro de Claude" en la bitácora. |
| **16 (pulido)** | Hecha por Claude el 04/12/2026: muñecos más grandes y animados, choques, polvo, menos monedas en racimos, sonido con varias voces, marcador simple, suelo limpio y nitidez. Partida rápida quitada de la pantalla. |
| **17 (final)** | Claude, 09-11/12/2026, fusionada a `main` el 11/12/2026: dos habilidades apuntadas por personaje, dash sin golpe (solo esquiva), más cofres y hechizos nuevos, monedas menos caóticas, personajes en 3D (Blender por código), bots menos agresivos, habilidades en la carga y la taquilla, tests y prueba online. Estado y pendientes en `docs/fase-17/ESTADO.md`. |
| **18 (pulido)** | Claude, 11/12/2026, fusionada a `main` (v0.18.0): rendimiento (marcador, parones), simulación local a 60 Hz, esquinas que no atascan, pantalla completa y texturas nítidas, vista previa y panel de habilidades, menú con muñecos 3D, sala, JUGAR, pausa y taquilla. Detalle en el "Registro de Claude" de la bitácora. |
| **18b (arreglos)** | Claude, 11/12/2026, fusionada a `main` (v0.18.2): no entraba en partida, muñecos vistos desde arriba en partida (`assets/characters/cenital`, `core/character_anim.gd`), bots que bailan si van muy por delante, Codicia sin tapar la arena y muchos arreglos de interfaz. Probado en el PC de Miquel. Detalle en la bitácora. |
| **19 (combate)** | Claude, 11-14/12/2026, fusionada a `main` el 14/12/2026 (v0.19.2): tres corazones, bajas que dan 5 puntos y sueltan los doblones, vuelta a los 3 s, 8 monedas, zona que quita corazones, arenas en 3D (`tools/arte/arenas3d.py`), niebla de la zona nueva, capa de luz para habilidades, animaciones de lanzar y morir, bots que esquivan las trampas, Codicia con resultados por equipos. Probado en el PC de Miquel en los tres modos. Detalle en la bitácora. Falta: montar el online (Oracle). |
| **20 (sensación)** | Claude, 14/12/2026, rama `fase-20-sensacion` (v0.21.0): moverse con algo de peso (`core/move_rules.gd`), muñecos títere por piezas (`core/puppet.gd`), solo el modo Voodoo Combo, menos textos y destellos, aviso de hechizo pequeño. |
| **21 (claridad)** | Claude, 15/12/2026, misma rama (v0.22.0), **sin fusionar a `main` hasta que Miquel lo apruebe**: muñecos 2D con contorno (`tools/arte/personajes2d.py`) en partida, menú, sala, taquilla, podio y retratos; cámara que sigue al jugador (opción "Cámara fija" en Ajustes); marcador mínimo; proyectiles 2D más grandes y lentos con franja de aviso; golpes que empujan; efectos de habilidades con contorno; zona una sola vez; retos y medallas solo al final; arenas más limpias. |
| **22 (muñecos y sensación)** | Claude, 15/12/2026, misma rama (v0.23.0), **sin fusionar a `main` hasta que Miquel lo apruebe**: vuelven los muñecos vudú de las primeras versiones, ahora por piezas y animados en código (`tools/arte/personajes_vudu.py`, de frente); dash con impacto (estirón, inclinación, estela, polvo, anillo, aterrizaje con rebote y tirón de cámara); lanzar con retroceso; golpes con destello blanco, inclinación y temblor. |
| **23 (personajes y pulido)** | Claude, 15/12/2026, fusionada a `main` el 15/12/2026 a petición de Miquel (v0.24.0, "casi la versión final"; el `README.md` lo resume todo): **8 personajes nuevos** (12 en total: `GameConfig.CHARACTER_IDS`, kits en `SkillRules.KITS`, dibujos de `tools/arte/modular.py` por piezas con `personajes_vudu.py`, iconos con `export_fase23.py`), taquilla de 6 × 2 con desbloqueo por nivel (`CHARACTER_UNLOCK_LEVELS`) y botón PROBAR (campo de práctica con muñeco de paja), lluvia de doblones a mitad de partida, cámara lenta tras una baja tuya y al final, dificultad de bots en la sala local, premios divertidos en el podio (`MatchRanking.fun_awards`). |
| **24 (pulido final)** | Claude, 15/12/2026, en `main` (v0.25.0): cámara fija con toda la arena, muñecos +25 %, bajas con relleno y alfileres, portal al volver, anunciador, últimos 10 s con doblones dobles, bots de cuerpo a cuerpo que persiguen, nombres de hechizos originales y `AGENTS.md` al día. **Desde aquí Claude no toca el código salvo arreglos que pidan**: Joel integra el online. |

**Cómo probar el online sin Oracle** (lo que hace Claude):
- `tools/test-network.sh voodoo ws`: servidor WebSocket + 5 clientes headless.
- Servidor `godot --headless --path . -- --server --ws --bind 127.0.0.1 --port 7780` y dos juegos con `-- --online-url ws://127.0.0.1:7780`.
- Web: exportar el preset "Web" a `build/web/` y servirlo con Caddy en `:8099` (`/ws` → 7780), como en `docs/codex/fase-15/FASE-15.md` §15h.

**Fase 14:**
- **El cuelgue:** `to_local()` en un `Control` crea un `Label` en cada fotograma.
- **Online a tirones:** el servidor sobrescribe las entradas y cada snapshot va en 2 paquetes.
- **Modo sin internet:** partidas en tu red con un clic y alojar en mi PC.
- **Registros**, para saber por qué se cierra.
- **Lo que quedó a medias de la fase 13:** escala de la interfaz, marcador y podio.

**Fase 15: jugar desde casa con un enlace** (es lo que más valora el profesor):
- servidor en Oracle Cloud Madrid, con WebSocket seguro detrás de Caddy;
- versión web;
- botón INVITAR, que copia un enlace `https://<dominio>/?sala=CODIGO` que te mete directamente en la sala;
- partida rápida;
- reconexión automática.

**Servidor online:**
- Los scripts los hizo Claude y están en `deploy/`:
  - `instalar_servidor.sh`;
  - `actualizar.sh`;
  - `voodoocombo.service`;
  - `Caddyfile.plantilla`.
- La guía para humanos está en `docs/SERVIDOR-ONLINE.md`.
- Ya se ha comprobado:
  - Godot `WebSocketMultiplayerPeer` funciona a través de Caddy en `/ws`;
  - el proyecto exporta a web y arranca en Chrome;
  - el preset Windows exporta desde Linux con las plantillas 4.7.2.
- La cuenta de Oracle y DuckDNS las tienen que crear los humanos.
- La máquina se instala sola al crearla (script de inicio de cloud-init) y **se actualiza sola desde `main`** cada 10 minutos, si nadie está jugando. Por eso a `main` solo se sube lo que funciona.

Capturas de la revisión de la fase 13: `docs/capturas/fase-13-revision/`.

Cada fase de la 11 en adelante tiene su carpeta con dos archivos:
- `FASE-N.md`: los bloques para Codex;
- `AGENTS.md`: cómo queda el juego al terminar esa fase.

Esos `AGENTS.md` por fase son históricos. El de la raíz se reescribió en la fase 24 y describe el juego actual.

Lo que falló al probar la fase 9 (todo está en la fase 10):
- los hechizos se lanzaban solos, sin pulsar E;
- los bonus se multiplicaban, y con un solo doblón se podían llegar a sumar cientos;
- los obstáculos ocupaban el doble de espacio del que se ve;
- el rayo salía desplazado;
- la cinta transportadora estaba girada;
- los textos que saltan duraban muy poco y se veían borrosos.

Qué trae cada fase:
- **Fase 11:**
  - letra nueva;
  - servidor dedicado con ENet;
  - salas con código de 5 letras;
  - lobby de mazmorra con emotes, bailes y gritos de guerra;
  - votación de arena con 4 mapas en las esquinas y ruleta si hay empate.
- **Fase 12:**
  - *game feel*, medallas, música por capas y progreso;
  - quitar el modo Clásico y añadir Último en Pie y Codicia 2v2.

`docs/codex/plan-multijugador.md` es el plan de red que escribió el equipo. Es la base de la parte 1.


## 4. Decisiones del equipo que no hay que volver a plantear

**Puntos**
- Los bonus de un doblón se suman, con un máximo de 5 por doblón.
- Combo x2 a partir de 5 y x3 ("¡VOODOO COMBO!") a partir de 12.
- Cada partida empieza con 8 doblones (fase 19: Miquel pidió "muchas menos monedas y más de pegarse"; en la 16 eran 16 y antes 30).

**Vida (fase 19, decidido por Miquel el 11/12/2026)**
- Tres corazones. Cada golpe de habilidad, trampa o la niebla de la zona quita uno.
- Al morir sueltas todos tus doblones en el suelo (como mucho 10 monedas que valen entre todas lo que llevabas) y vuelves a los 3 s.
- Puntos = doblones que llevas + 5 por cada baja. Último en Pie sigue con sus costuras y rondas.

**Personajes y habilidades (fase 17)**
- Nombres en inglés: Ember (mago), Tusk (trol), Sprocket (gnomo) y Hex (nigromante).
- Cada personaje tiene dos habilidades propias que se apuntan con el ratón. Los hechizos solo salen de los cofres.
- El dash ya no golpea: es solo para moverse y esquivar.
- Personajes en 3D renderizados a sprites con `tools/arte/personajes3d.py` (Blender por código, sin assets de terceros).
- **Fase 22 (Joel y Miquel, 15/12/2026):** vuelven los **muñecos vudú de las primeras versiones** (los de `heroes.py`/`sprites3.py`: tela con trama, costuras, ojos de botón, alfileres; la tela es del color del jugador). Joel los prefería; a Miquel no le convencían del todo, pero lo que más valora es que se muevan bien. Se dibujan por piezas con `tools/arte/personajes_vudu.py` en `assets/characters/piezas2d/` y los anima `core/puppet.gd` de frente (`"view": "front"` en `piezas.json`: los pies suben por turnos y el cuerpo se balancea; los brazos van detrás del cuerpo; orejas, rastas y capucha en la pieza `head_back`). Retratos con `--portraits`.
- Descartados el 15/12/2026 (ni a Joel ni a Miquel les convencieron): los 2D con contorno de la fase 21 ("muy simples y muy infantiles") y las dos propuestas de `tools/arte/personajes2d_detalle.py` (vudú más alto y detallado, y héroes ilustrados).
- **Fase 21 (descartada en la 22):** muñecos dibujados con Cairo por piezas (`tools/arte/personajes2d.py` → `assets/characters/piezas2d/`) y animados en código como un títere (`core/puppet.gd`), en todas partes: partida, menú, sala, taquilla y podio (`core/puppet_view.gd`). Los retratos del marcador y de la votación salen del mismo script (`--portraits`). Miran a izquierda o derecha.
- Antes: fase 20, los muñecos 3D por piezas (`personajes_piezas.py`, en `assets/characters/piezas/`, de reserva); fase 18b, vistos desde arriba (`personajes3d_cenital.py`). Las hojas de 3/4 (`assets/characters/<personaje>_<color>.png`) ya solo se usan si falta un muñeco 2D.

**Trampas, partida y hechizos**
- Las trampas quitan un corazón (fase 19; antes, un 15 % de los doblones).
- Partidas de 90 s, de 2 a 4 jugadores.
- La zona se encoge **una sola vez, a los 25 s** (fase 21, Miquel: "zona solo al final"; antes a los 45, 35 y 25 s).
- Hay un solo hueco de hechizo, y el hechizo solo se lanza con la tecla E.

**Claridad (fase 21, decidido por Miquel el 15/12/2026)**
- Cámara que sigue al jugador, como en los MOBA (zoom 1,35, un poco adelantada hacia donde apuntas); flechas en el borde para los rivales que no se ven. En Ajustes se puede poner fija.
- Marcador mínimo: tu tarjeta grande a la izquierda, el reloj en el centro y los rivales pequeños a la derecha.
- Dos habilidades por personaje, pero más claras: proyectiles más grandes y lentos, con una franja en el suelo que avisa de por dónde van, y más recarga.
- Los golpes de habilidad empujan.
- Retos y medallas solo al final (en los resultados), no en mitad de la partida.
- Arenas más limpias: menos huesos y cosas por el suelo, sin círculo de runas.
- 3 bots, como antes.

**Sensación (fase 22, Miquel: "lo que más valoro es una buena animación y una buena sensación al recibir, lanzar habilidades y moverse")**
- Dash con impacto: se estira e inclina hacia donde va, deja estela de su color y líneas de velocidad, polvo y anillo al salir, aterriza con un aplastón que rebota y la cámara da un tirón.
- Lanzar: el muñeco se echa atrás al soltar la habilidad y se inclina hacia donde apunta; la cámara retrocede un poco.
- Recibir: destello blanco, se inclina hacia donde le empujan, tiembla y la cámara da un tirón (y tiembla si eres tú).
- Correr: se inclina hacia donde va y se estira un poco con la velocidad.
- Todo esto se apaga con "Reducir movimiento" (y el destello con "Reducir destellos"). Números en `GameConfig.FEEL_*` y `CAMERA_KICK_*`.

**Pantallas**
- Pantalla de carga de 15 s con consejos, que hace de tutorial.
- Nombre de jugador visible sobre su muñeco.
- Al final, un podio con los personajes celebrando y emotes, en lugar de tablas de texto.
- Los niveles desbloquean cosméticos.

**Modo Clásico**
- Se quita del todo. Miquel lo decidió sabiendo que era el requisito literal del enunciado.

**Modos**
- **De momento solo Voodoo Combo** (Miquel, 14/12/2026: "borra esos modos de momento; que el único que haya funcione de manera óptima"). Último en Pie y Codicia 2v2 siguen en el código (`GameConfig.MODES_GUARDADOS`) para recuperarlos más adelante.
- Los modos nuevos son Último en Pie y Codicia 2v2.
- Quedan como ideas para más adelante, sin hacer: Patata Vudú, Altar, Cazador 1v3 y Fútbol Vudú.

**Online**
- Desde casa: servidor en Oracle Always Free (Madrid). Se entra con enlace de invitación o código de sala; versión web sin instalar nada.
- Sin internet (clase): partidas en la red local, como reserva.
- **No se activa ningún servicio de pago.**

**Lobby**
- Mazmorra oscura con telarañas, en el espíritu de WoW, El Señor de los Anillos, D&D y Magic.
- **Todo original:** ni nombres, ni frases, ni logos de esas marcas.

**Dopamina "de la buena"**
- Nada de cajas de botín de pago ni de rachas diarias.

**Letra y color ("Brasa minimal", ver `AGENTS.md` §7)**
- Títulos y menú: Cinzel Bold, con las letras separadas, en hueso `#EFE7DA`. Lo destacado, en brasa `#FF6A2B` con un brillo suave.
- Textos en partida: Oswald Bold plana con contorno oscuro.
- Sin dorado ni marrón en la interfaz.
- Miquel rechazó varias propuestas antes:
  - las letras góticas;
  - el metal biselado, que le pareció de plástico;
  - los colores demasiado marrones y dorados.
- Lo que quiere es minimalista, y que la dopamina venga del movimiento: rebotes, temblores y números que suben.

Las propuestas descartadas y por qué están en `docs/HISTORIA-IA.md` y en `docs/propuestas/`.

## 5. Arte: cómo se genera

Todo el arte es original y sale de los scripts de Python y Cairo de `tools/arte/`. No hay imágenes de terceros.

**Preparar el PC (una vez)**

```bash
cd tools/arte
pip install -r requirements.txt        # en Linux con el Python del sistema: añadir --break-system-packages
python3 instalar_fuentes.py            # copia las fuentes de assets/fonts a ~/.fonts para Cairo
```

**Convenciones**
- Los assets se exportan al doble de tamaño y en Godot se dibujan a escala 0,5.
- Cada carpeta de assets tiene un `.md` que explica cómo usarla en Godot: `assets/ui/UI.md`, `assets/arenas/ARENAS.md`, `assets/items/ITEMS.md` y `assets/characters/SPRITES.md`.

**Qué script genera cada cosa**

| Script | Qué genera |
|---|---|
| `sprites3.py` | Personajes |
| `export_arenas.py` | Arenas, trampas y `arenas.json`, con la hitbox de cada obstáculo |
| `export_ui.py` | Interfaz de la fase 9 |
| `export_fase10.py` y `export_carga.py` | Fase 10 |
| `export_fase11.py` y `export_fase11b.py` | Lobby y cartas |
| `export_fase12.py` | Votación y medallas |
| `export_tipografia.py` | Logo "Brasa minimal" y referencias de letra |
| `export_fase13.py` | Efectos de hechizos y referencias de hechizos y ajustes |
| `export_fase15.py` | Referencias de la pantalla JUGAR (online) y de INVITAR |
| `modular.py` | Muñecos por piezas (cabeza, ojos, cara, mano, espalda, ropa): propuesta de 8 personajes nuevos y cosméticos mezclables |
| `trailer.py` | Tráiler, que necesita `ffmpeg` |
| `personajes3d.py` | Fase 17: personajes en 3D con Blender (`bpy`) y Cycles, renderizados a las mismas hojas de sprites |
| `export_fase17.py` | Fase 17: iconos de habilidades, hechizos nuevos y proyectiles |
| `personajes3d_cenital.py` y `recortar_cenital.py` | Fase 18b: muñecos de la partida vistos desde arriba, en 3 direcciones (ver `assets/characters/SPRITES.md`) |
| `personajes_piezas.py` | Fase 20: muñecos por piezas para el títere de la partida (`assets/characters/piezas/`) |
| `proyectiles3d.py` | Fase 20: bola de brasa, calavera, llave, bomba y mina en 3D (`assets/items/proyectiles.png`) |
| `arenas3d.py` | Fase 19: las cuatro arenas en 3D con Blender (`fondo3d.png`, `objetos3d.png/json`; ver `assets/arenas/ARENAS.md`). Fase 21: `CLEAN_FACTOR` deja menos cosas por el suelo |
| `personajes_vudu.py` | Fase 22: los muñecos vudú de las primeras versiones, por piezas para el títere (`assets/characters/piezas2d/`) y, con `--portraits`, los retratos. **Es el que se usa ahora** |
| `personajes2d.py` | Fase 21 (descartado): muñecos 2D con contorno por piezas |
| `personajes2d_detalle.py` | Fase 22 (propuestas descartadas): vudú más alto y detallado, y héroes ilustrados |
| `proyectiles2d.py` | Fase 21: bola de brasa, calavera, llave, bomba y mina en 2D (`assets/items/proyectiles.png`) |

**Cómo se trabaja el arte**
1. Generar en `out/`, que git ignora.
2. Enseñar una vista previa al equipo.
3. Cuando lo aprueben, copiar a `assets/` y las referencias a `docs/media/`.

**Capturas del juego en Godot sin pantalla**

Para revisar pantallas concretas, Claude usa una escena `capture.tscn` (fuera del repositorio). Instancia `main.tscn`, llama a `_build_settings()`, `_begin_match()`, etc., y guarda el viewport con `get_viewport().get_texture().get_image().save_png()`. Se lanza con `--fixed-fps 30 --resolution 1280x720`.


```bash
xvfb-run godot --path . --write-movie /ruta/absoluta/captura.png --fixed-fps 10 --quit-after N
```

La ruta tiene que ser absoluta: con una relativa no se guarda nada.

## 6. Cómo trabajar con Miquel y Joel

- Escriben en castellano informal y rápido. Responde en castellano, claro y sin rollo.
- En lo visual, enseña imágenes antes de cerrar nada. Ofrece varias opciones y deja que elijan; iteran mucho.
- Si algo va contra el enunciado o puede salir mal, avisa una vez y luego respeta lo que decidan.
- **Git:**
  - Haz commits pequeños y descriptivos, en castellano.
  - Antes de hacer push, comprueba que `origin` apunta a `https://github.com/miquellarios/voodoocombo`. A veces vuelve a apuntar al repositorio viejo de Joel, `joelpuyo-source/voodoo-combo`, y ese push falla.
