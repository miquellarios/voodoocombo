# VoodooCombo 0.26.6

![Portada de VoodooCombo](docs/media/readme/portada.jpg)

Party game de arena de **2 a 4 jugadores**: muñecos vudú de trapo se pelean durante 90 segundos en mazmorras con trampas, recogen doblones, encadenan combos y se quitan corazones con habilidades apuntadas con el ratón.

Proyecto **DevChallenge3** de la asignatura de Proyecto (2º DAM, Institut Baix Camp), hecho por **Miquel Larios** y **Joel Puyo**. Motor: Godot 4.7.2, GDScript tipado y renderizador GL Compatibility.

> **Estado:** VoodooCombo 0.26.6 se juega contra bots, en red local o desde casa con Photon Fusion. Quien crea una sala aloja la simulación en su PC; los amigos se unen con el código o el enlace de invitación. El perfil se puede guardar en Firebase con cuenta de invitado, correo o Google.

| Menú | Sala |
|---|---|
| ![Menú](docs/media/readme/menu.jpg) | ![Sala](docs/media/readme/sala.jpg) |
| **Partida** | **Taquilla** |
| ![Partida](docs/media/readme/partida.jpg) | ![Taquilla](docs/media/readme/taquilla.jpg) |

---

## Cómo jugar

- **Windows:** [descarga VoodooCombo.exe](https://github.com/miquellarios/voodoocombo/releases/latest/download/VoodooCombo.exe) y ábrelo. Es un único archivo: prepara Fusion automáticamente la primera vez y arranca el juego; no hay que extraer el ZIP ni mover DLLs. Detalles: [`docs/ENTREGA-WINDOWS.md`](docs/ENTREGA-WINDOWS.md).
- **Desde el código:** abre `project.godot` con Godot 4.7.2 y pulsa F5.
- **Contra bots:** JUGAR → contra bots. Se elige la duración y la dificultad de los bots (fácil, normal o difícil).
- **Red local:** JUGAR → red local. Una persona aloja la partida en su PC y las demás se unen desde la misma red (para clase, sin internet).
- **Invitar en Windows:** en la sala se puede copiar el código o un enlace `voodoocombo://join/CODIGO`. El amigo debe abrir una vez el lanzador para registrar el enlace; también puede pegar el código en JUGAR → UNIRSE.
- **Cuenta:** se puede jugar como invitado, crear cuenta con correo o vincular el perfil a Google. Google se abre en el navegador del sistema; configuración: [`docs/FIREBASE-INVITADOS.md`](docs/FIREBASE-INVITADOS.md).

### Controles

| Acción | Teclado y ratón | Mando |
|---|---|---|
| Moverse | WASD o flechas | Stick izquierdo |
| Esquivar (dash) | Espacio o Shift | A |
| Habilidad 1 | Clic izquierdo (apunta con el ratón) o J | RB |
| Habilidad 2 | Clic derecho o K | LB |
| Hechizo del cofre | E | B |
| Pausa | Esc | Start |
| Emotes (sala y podio) | 1-4 · Q abre la rueda | Y |

---

## La partida (modo Voodoo Combo)

- Partidas de **90 s**. Gana quien tiene más **puntos = doblones que llevas + 5 por cada baja**.
- Cada muñeco tiene **3 corazones**. Los golpes de habilidad, las trampas y la niebla de la zona quitan uno.
- Al caer, el muñeco revienta en relleno y alfileres, sueltas tus doblones por el suelo (como mucho 10 monedas que valen entre todas lo que llevabas) y vuelves a los 3 s por un portal.
- **Combos:** encadena doblones seguidos. x2 a partir de 5 y x3 ("¡VOODOO COMBO!") a partir de 12. Cada doblón suma como mucho 5.
- **Cofres:** sueltan un hechizo. Solo hay un hueco y se lanza con E.
- **A los 45 s llueven doblones** por toda la arena.
- **A los 25 s la zona se cierra** una vez: fuera de ella, la niebla quita corazones.
- **Últimos 10 s:** cada doblón vale el doble, el reloj late en rojo y la música se acelera. Da para remontar.
- **Anunciador:** ¡PRIMERA SANGRE!, ¡DOBLE BAJA!, ¡TRIPLE BAJA!, ¡MASACRE! y ¡REMONTADA!
- **Cámara lenta** un momento tras una baja tuya y en el último segundo de la partida.
- **Cámara fija** con toda la arena a la vista.
- El dash no golpea: sirve para moverse y esquivar.

Los modos Último en Pie y Codicia 2v2 siguen en el código (`GameConfig.MODES_GUARDADOS`), pero están apagados: el equipo decidió dejar un solo modo que funcione muy bien.

---

## Personajes

12 personajes, cada uno con dos habilidades propias. Los cuatro primeros están desde el principio; los demás se desbloquean subiendo de nivel. Desde la taquilla se pueden **probar todos** (también los bloqueados) contra un muñeco de paja.

| Personaje | Clase | Clic izquierdo | Clic derecho | Nivel |
|---|---|---|---|---|
| **Ember** | Mago del fuego | Bola de brasa | Salto de llama | 1 |
| **Tusk** | Trol del pantano | Hachazo | Rugido (empuja y frena) | 1 |
| **Sprocket** | Gnomo inventor | Llave bumerán | Mina de muelle | 1 |
| **Hex** | Nigromante | Calavera errante (frena) | Fosa de almas (atrapa) | 1 |
| **Escarcha** | Bruja del hielo | Carámbano (congela un momento) | Ventisca (zona que frena) | 2 |
| **Garfio** | Pirata de trapo | Garfio (trae al rival hacia ti) | Barril de pólvora | 2 |
| **Calabazo** | Espantapájaros | Bandada (tres cuervos en abanico) | Calabaza traviesa (trampa) | 3 |
| **Ratero** | Rata ladrona | Mordisco (roba 2 doblones) | Bomba de humo (invisible 2 s) | 3 |
| **Herrumbre** | Caballero oxidado | Estocada | Embestida (arrolla y aturde) | 4 |
| **Moho** | Chamana de las setas | Esporas (nube venenosa) | Seta curativa (+1 corazón) | 5 |
| **Conde Hilo** | Vampiro de trapo | Mordisco vampírico (te cura) | Murciélagos (vuelas sin que te den) | 6 |
| **Tizón** | Diablillo | Tridente (atraviesa en línea) | Rastro de fuego | 7 |

## Hechizos de los cofres

Imán (atrae doblones), botas (velocidad y dash), capa (bloquea el siguiente golpe), alfiler vudú, nova de escarcha (congela a los cercanos), maldición ovina (convierte al líder en oveja), anillo (doblones dobles 6 s) y bomba de brea.

## Arenas

| Arena | Trampas |
|---|---|
| Cripta de Huesos | Pinchos y fantasma |
| Biblioteca Arcana | Rayo entre orbes y portales |
| Taller Gnómico | Cinta transportadora, vapor y barriles que explotan |
| Ciénaga Embrujada | Lodo y raíces |

La arena se vota en la sala: 4 mapas en las esquinas y ruleta si hay empate.

---

## Pantallas y progreso

- **Sala:** una mazmorra con los muñecos sobre peanas, emotes, bailes y gritos de guerra.
- **Pantalla de carga** de 15 s con consejos y tus habilidades: hace de tutorial.
- **Taquilla:** personajes (rejilla de 6 × 2 con el muñeco animado y sus dos habilidades), marcos, estelas y emotes. Botón **PROBAR** para el campo de práctica.
- **Podio:** los muñecos celebran, con emotes, retos de la partida, medallas y **premios divertidos** (Verdugo, Manos largas, Escurridizo, Rey del combo, Saco de boxeo...).
- **Progreso:** experiencia y niveles que desbloquean personajes y cosméticos. Nada de pagos, cajas de botín ni rachas diarias.
- **Historial** de partidas.

## Ajustes y accesibilidad

- Idioma: español, catalán e inglés.
- Cámara fija con toda la arena (por defecto) o que sigue al jugador.
- Ventana o pantalla completa, volumen de música y efectos, vibración del mando.
- **Reducir movimiento** (quita temblores, tirones de cámara y cámara lenta) y **reducir destellos**.

---

## Online

| Qué | Estado |
|---|---|
| Contra bots | Hecho |
| Red local (alojar en tu PC) | Hecho |
| Salas con código de 5 letras, votación y sala compartida | Hecho con Photon Fusion Client-Host |
| **Jugar desde casa con un enlace** | Hecho en Windows mediante protocolo `voodoocombo://join/CODIGO` |

Los scripts del servidor de Oracle (`deploy/`, `docs/SERVIDOR-ONLINE.md`) quedan como alternativa, sin usar. **No se activa ningún servicio de pago.**

---

## Estructura del proyecto

| Carpeta | Qué hay |
|---|---|
| `core/` | Reglas y simulación de la partida (`match_sim.gd`), habilidades (`skill_rules.gd`), hechizos, trampas, ranking, títere de los muñecos (`puppet.gd`) y constantes (`game_config.gd`) |
| `scenes/` | Menú y partida (`scenes/main/main.gd`), sala (`scenes/lobby/`), ajustes |
| `autoload/` | Perfil, ajustes, textos en 3 idiomas (`i18n.gd`), sonido y efectos |
| `net/` | Red: servidor dedicado, salas y cliente con predicción |
| `assets/` | Arte, fuentes y sonidos. Cada carpeta tiene un `.md` que explica cómo se usa |
| `tools/arte/` | Scripts que generan todo el arte |
| `tests/` | Pruebas automáticas |
| `docs/` | Bitácora, diseño, historia de las decisiones y propuestas |

## Arte

Todo el arte es **original y está generado por código** (Python, Cairo y Blender por script), sin imágenes de terceros. Los scripts que se usan ahora:

| Script | Genera |
|---|---|
| `tools/arte/personajes_vudu.py` | Los 12 muñecos por piezas (`assets/characters/piezas2d/`) y, con `--portraits`, sus retratos |
| `tools/arte/arenas3d.py` | Las 4 arenas (Blender) |
| `tools/arte/proyectiles2d.py` | Los proyectiles de las habilidades |
| `tools/arte/export_fase23.py` | Los iconos de las 24 habilidades |
| `tools/arte/icono.py` | El icono de la aplicación (`icon.png`, `icon.ico`) y la pantalla de arranque (`splash.png`) |

La lista completa está en `CLAUDE.md` (§5).

## Pruebas

```bash
godot --headless --path . --script res://tests/run_tests.gd   # reglas, habilidades y personajes
bash tools/test-network.sh voodoo ws                           # servidor + 5 clientes sin pantalla
bash tools/test-skills-network.sh ws                           # habilidades por red
```

## Exportar para Windows

```bash
godot --headless --path . --export-release "Windows" build/VoodooCombo.exe
```

---

## Documentación

- `CLAUDE.md`: contexto y decisiones del equipo (para quien abra el proyecto por primera vez).
- `docs/BITACORA.md`: registro de cada fase y de las pruebas.
- `docs/HISTORIA-IA.md` y `docs/propuestas/`: propuestas descartadas y por qué.
- `docs/PLAN-HOST-PHOTON.md`: plan del online.
