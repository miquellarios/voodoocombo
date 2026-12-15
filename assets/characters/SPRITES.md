# Sprites de personajes — VoodooCombo

Desde la fase 17, estos sprites son **personajes en 3D** que ha hecho **Claude** por código con Blender (`tools/arte/personajes3d.py`, módulo `bpy`, render con Cycles): muñecos vudú de arpillera, con botones por ojos, costuras y alfileres.
No hay ningún modelo, textura ni imagen de terceros: cada pieza es una primitiva de Blender (esferas, conos, toros) colocada desde el script, y las telas son materiales procedurales.
Las hojas tienen el mismo formato que las 2D de antes (Cairo, `sprites3.py`), así que se pueden cambiar sin tocar el código del juego.
En el juego se dibujan a escala 0,48 con el ancla en `(112, 184)` (`core/game_config.gd`).

**Cómo regenerarlas** (unos 3 minutos por hoja en CPU):

```bash
# una vez: Python 3.11 con bpy 5.0.1 (por ejemplo con uv)
uv venv /opt/bpyenv --python 3.11 && uv pip install --python /opt/bpyenv/bin/python bpy==5.0.1 pillow numpy
# hojas y retratos grandes (portrait_*.png); --only mago,trol para repetir solo algunos
/opt/bpyenv/bin/python tools/arte/personajes3d.py --sheets tools/arte/out/sheets3d --samples 32 --skip-existing
cp tools/arte/out/sheets3d/*.png assets/characters/
# retratos pequeños del marcador y la pantalla de carga (assets/ui/retrato_<personaje>_<color>.png)
python3 tools/arte/retratos3d.py tools/arte/out/sheets3d assets/ui
```

## Hojas de la partida: vistas desde arriba (fase 18)

En la partida los muñecos se ven desde arriba y miran hacia donde van. Esas hojas están en `cenital/` y las hace
`tools/arte/personajes3d_cenital.py` con los mismos muñecos, pero con la cámara a 38° del suelo (a 55° el sombrero
del mago le tapaba la cara) y tres direcciones: abajo, lado (derecha; la izquierda es el lado en espejo) y arriba.
Las de 3/4 de la raíz siguen en el menú, la sala, el podio y la taquilla, donde se ven mejor de frente.

Para no renderizar 16 hojas, se renderiza cada muñeco una vez en gris con una máscara de qué partes van del color
del jugador (túnica, piel, ropa, ribete; la capucha del nigromante, en oscuro) y se tiñe en los 4 colores.
Después se recortan los fotogramas al tamaño justo del muñeco para que pesen menos en la tarjeta gráfica.

```bash
/opt/bpyenv/bin/python tools/arte/personajes3d_cenital.py --sheets tools/arte/out/cenital --samples 14   # ~40 min
python3 tools/arte/recortar_cenital.py tools/arte/out/cenital assets/characters/cenital                  # dice frame_w, frame_h y origen
```

El tamaño de fotograma y el origen (los pies) que dice `recortar_cenital.py` van en `characters.json`, bloque `cenital`.

Para añadir animaciones sin renderizar todo otra vez (fase 19): se añaden al final de `ANIMATIONS` y
`--append cast,death` renderiza solo esas filas y las pega debajo de las hojas `_base` y `_mask` que ya hay.

| Animación | Filas (abajo, lado, arriba) | Frames | FPS | Bucle |
|---|---|---|---|---|
| `idle` | 0, 1, 2 | 8 | 8 | sí |
| `walk` | 3, 4, 5 | 12 | 16 | sí |
| `dash` | 6, 7, 8 | 4 | 16 | sí |
| `hurt` | 9, 10, 11 | 4 | 12 | no |
| `win` | 12 (solo abajo) | 8 | 10 | sí |
| `cast` | 13, 14, 15 | 6 | 18 | no (fase 19: lanzar una habilidad) |
| `death` | 16 (solo abajo) | 8 | 12 | no (fase 19: caer al morir) |

La dirección se elige en `CharacterAnim.direction_for` (`core/character_anim.gd`): hacia donde se mueve, hacia donde
sale el dash o, parado, hacia donde apunta; con un margen para que en diagonal no cambie en cada fotograma.

## Archivos

| Archivo | Qué es |
|---|---|
| `<personaje>_<color>.png` | Hoja de sprites. Personajes: `mago`, `trol`, `gnomo`, `nigro`. Colores: `coral`, `azul`, `lima`, `hueso` (16 hojas en total) |
| `portrait_<personaje>.png` | Retrato grande (512×640) para el menú, la selección de personaje y el podio |
| `crown.png` | Corona del líder, que se dibuja encima del personaje |
| `characters.json` | Metadatos: tamaño de frame, origen, animaciones, nombres y colores |

## Formato de la hoja

- **Frames:** de 224×256 px.
- **Filas:** cada fila es una animación.
- **Columnas:** cada columna es un frame.
- **Origen:** el punto del personaje que corresponde a su posición en el juego es `(112, 168)` dentro del frame. Los pies quedan en `y ≈ 227`.
- **Orientación:** miran a la derecha; para ir a la izquierda, `flip_h = true`.
- **Escala:** el personaje está dibujado con radio 60 px. En el juego el radio de colisión es de 22 px, así que el `AnimatedSprite2D` va con `scale ≈ 0.37`, o 0.5 si se quiere un poco más grande.

| Animación | Fila | Frames | FPS | Bucle |
|---|---|---|---|---|
| `idle` | 0 | 6 | 6 | sí |
| `walk` | 1 | 8 | 12 | sí |
| `dash` | 2 | 2 | 12 | sí |
| `hurt` | 3 | 2 | 10 | no |
| `win` | 4 | 6 | 10 | sí |

## Cómo cargarlos en Godot 4 (para Codex)

```gdscript
# autoload/char_sprites.gd
extends Node

const DIR := "res://assets/characters/"
var meta: Dictionary = {}
var _cache: Dictionary = {}

func _ready() -> void:
	meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "characters.json"))

func frames_for(character: String, color: String) -> SpriteFrames:
	var key := character + "_" + color
	if _cache.has(key):
		return _cache[key]
	var sheet: Texture2D = load(DIR + key + ".png")
	var fw := int(meta["frame_w"])
	var fh := int(meta["frame_h"])
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim_name in meta["animations"]:
		var a: Dictionary = meta["animations"][anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(a["fps"]))
		frames.set_animation_loop(anim_name, bool(a["loop"]))
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(i * fw, int(a["row"]) * fh, fw, fh)
			frames.add_frame(anim_name, at)
	_cache[key] = frames
	return frames
```

Uso en el jugador:

```gdscript
@onready var sprite: AnimatedSprite2D = $Sprite

func setup_look(character: String, color: String) -> void:
	sprite.sprite_frames = CharSprites.frames_for(character, color)
	sprite.centered = false
	sprite.offset = Vector2(-112, -168)   # el origen del frame queda en la posición del jugador
	sprite.scale = Vector2(0.37, 0.37)
	sprite.play("idle")
```

- `walk` cuando se mueve; `idle` cuando está quieto.
- `dash` durante el dash y `hurt` al recibir un golpe.
- `win` en el podio.
- `flip_h` según la dirección horizontal.

## Personajes y colores

- **El personaje es un cosmético:** se elige en Personalizar y viaja en `request_join`.
- **El color depende del jugador:** J1 coral, J2 azul, J3 lima, J4 hueso.
- **Combinaciones:** cualquier personaje puede salir con cualquier color, porque hay una hoja para cada combinación.

| id | Nombre | Rol |
|---|---|---|
| `mago` | Ember | Mago del fuego |
| `trol` | Tusk | Trol del pantano |
| `gnomo` | Sprocket | Gnomo inventor |
| `nigro` | Hex | Nigromante |

## Fase 20: muñecos por piezas (los de la partida)

En partida ya no se usan las hojas cenitales: cada muñeco se dibuja como un títere con las piezas de
`assets/characters/piezas/<personaje>_<color>.png` (de `tools/arte/personajes_piezas.py`). `piezas.json` guarda,
por personaje y color, cada pieza (`leg_back`, `leg_front`, `arm_back`, `body`, `head`, `arm_front`, en ese orden
de dibujo) con su rectángulo en la hoja (`region`), su esquina en el lienzo de 320 px (`corner`) y su pivote
(`pivot`: cadera, hombro, cuello; el del cuerpo son los pies), y el punto de los pies (`feet`). `core/puppet.gd`
calcula la pose (idle, walk, dash, hurt, cast, death, win) y la dibuja; `GameConfig.PUPPET_SCALE` es el tamaño.

```bash
/opt/bpyenv/bin/python tools/arte/personajes_piezas.py --samples 32            # los 16 (4 personajes × 4 colores)
/opt/bpyenv/bin/python tools/arte/personajes_piezas.py --only mago --colors coral
```


## Fase 21: muñecos 2D con contorno (en todas partes)

Miquel eligió "2D plano tipo dibujo", estilo "con contorno". Los muñecos se dibujan con Cairo, por piezas, en
`tools/arte/personajes2d.py`: relleno plano, sombra recortada, brillo pequeño y contorno oscuro grueso. Salen a
`assets/characters/piezas2d/<personaje>_<color>.png` + `piezas.json`, con el mismo formato que los de la fase 20
(mismas piezas, lienzo de 320 px y pies en 160,284) y una pieza más, `head_blink` (ojos cerrados, para parpadear).
`core/puppet.gd` lee esta carpeta (`Puppet.FOLDER`); los 3D por piezas siguen en `piezas/` de reserva.

Se usan en la partida, en el menú, en la sala, en la taquilla y en el podio. Fuera de la partida, cada muñeco es un
`PuppetView` (`core/puppet_view.gd`): un Control del tamaño de un fotograma de las hojas antiguas (224×256, pies en
112,237) que se anima solo (idle, win, sad...). La sala (`online_lobby.gd`) lo dibuja con `Puppet.draw(..., base)`.

```bash
python3 tools/arte/personajes2d.py                       # piezas de los 16 (4 personajes × 4 colores)
python3 tools/arte/personajes2d.py --portraits           # retratos del marcador (assets/ui/retrato_*) y de la votación (portrait_*)
python3 tools/arte/personajes2d.py --sheet /tmp/hoja.png # hoja de muestra para enseñar
```

## Fase 22: vuelven los muñecos vudú de las primeras versiones, por piezas

Joel prefería los muñecos de las primeras versiones y Miquel quería sobre todo buena animación. Así que se usan
los de entonces (`tools/arte/heroes.py`, el mismo dibujo que `sprites3.py` y el tráiler), pero por piezas para el
títere: `tools/arte/personajes_vudu.py` escribe `assets/characters/piezas2d/<personaje>_<color>.png` y `piezas.json`.

Son muñecos de frente, así que `piezas.json` trae dos claves nuevas que lee `core/puppet.gd`:

- `"order"`: `head_back, leg_back, leg_front, arm_back, arm_front, body, head` (los brazos van detrás del cuerpo,
  como en el dibujo original). `head_back` es lo que cuelga detrás de la cabeza (orejas y rastas del trol, capucha
  del nigromante) y se mueve con la cabeza. El bastón del mago va en su mano (`arm_front`).
- `"view": "front"`: al andar, los pies suben por turnos y el cuerpo bota y se balancea, en vez de girar las
  piernas de lado; el dash también tiene su pose de frente.

Las almas que giran alrededor del nigromante no van en la pieza (`heroes.face_front(..., orbit=False)`).

```bash
python3 tools/arte/personajes_vudu.py                 # piezas de los 16
python3 tools/arte/personajes_vudu.py --portraits     # retratos del marcador y de la votación
python3 tools/arte/personajes_vudu.py --sheet /tmp/hoja.png
```

Descartados: los 2D con contorno de la fase 21 (`personajes2d.py`) y las propuestas de
`personajes2d_detalle.py` (`--style vudu` y `--style heroe`).
