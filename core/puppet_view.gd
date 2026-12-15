class_name PuppetView
extends Control

## Fase 21: muñeco 2D (Puppet) dibujado dentro de un Control, para el menú, la taquilla y el podio.
## Ocupa lo mismo que un fotograma de las hojas de 3/4 de antes (224×256, pies en 112,237), así que sustituye
## a aquellos TextureRect sin cambiar posiciones ni tamaños. Se anima en código, sin saltos entre fotogramas.

const FRAME := Vector2(224.0, 256.0)
const FEET := Vector2(112.0, 237.0)
## Tamaño del muñeco dentro del fotograma (el lienzo de las piezas mide 320 y los pies están a 284).
const SCALE_IN_FRAME := 0.78

var character_id := "mago"
var color_id := "coral"
var anim := "idle"
var flip := false
var phase := 0.0
var tint := Color.WHITE
var time := 0.0
var anim_time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(character: String, color: String, animation: String = "idle", time_offset: float = 0.0) -> PuppetView:
	character_id = character
	color_id = color
	anim = animation
	phase = time_offset
	return self


func set_anim(animation: String) -> void:
	if animation == anim: return
	anim = animation
	anim_time = 0.0


func _process(delta: float) -> void:
	if not Settings.reduce_motion: time += delta
	anim_time += delta
	queue_redraw()


func _draw() -> void:
	var k := size.y / FRAME.y
	var feet := Vector2(size.x * 0.5, FEET.y * k)
	var t := time + phase
	var pose := Puppet.pose(anim, fposmod(t * 1.6, 1.0), 1.0, t, anim_time)
	Puppet.draw(self, character_id, color_id, feet, SCALE_IN_FRAME * k, -1.0 if flip else 1.0, Vector2.ONE, pose, tint)
