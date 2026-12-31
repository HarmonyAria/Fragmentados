class_name CrystalHud
extends Control
## HUD de cristal por capas: ventana con 10 fragmentos rojos (vida) y un cristal
## azul largo (energía). Las puntas de color se apagan junto con la energía.
## Las capas en assets/hud/ salen de los SVG originales exportados a PNG
## (Godot no dibuja los filtros de desenfoque de SVG).

const DIM: Texture2D = preload("res://assets/hud/dim.png")
const COLOR: Texture2D = preload("res://assets/hud/color.png")
const FRAME: Texture2D = preload("res://assets/hud/frame.png")
## Todo se dibuja en las coordenadas de los SVG originales y se escala a este ancho.
const SOURCE: Vector2 = Vector2(1978.0, 406.0)
const WIDTH: float = 440.0
const SHARDS: int = 10

var _health: float = 1.0
var _energy: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SOURCE * (WIDTH / SOURCE.x)


## Proporciones de 0 a 1. Solo redibuja si cambian.
func set_values(health: float, energy: float) -> void:
	if is_equal_approx(health, _health) and is_equal_approx(energy, _energy):
		return
	_health = health
	_energy = energy
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (WIDTH / SOURCE.x))
	var full := Rect2(Vector2.ZERO, SOURCE)
	draw_texture_rect(DIM, full, false)
	draw_texture_rect_region(COLOR, Rect2(Vector2.ZERO, SOURCE * Vector2(_energy, 1.0)),
			Rect2(Vector2.ZERO, COLOR.get_size() * Vector2(_energy, 1.0)))
	draw_texture_rect(FRAME, full, false)

	for i in SHARDS:
		var x: float = 520.0 + i * 95.0
		var top: float = 62.0 if i % 2 == 0 else 80.0
		var shard := PackedVector2Array([Vector2(x + 48, top), Vector2(x + 82, top + 45),
				Vector2(x + 66, 225), Vector2(x + 30, 240), Vector2(x + 8, top + 55)])
		var fill: float = clampf(_health * SHARDS - i, 0.0, 1.0)
		var height: float = 240.0 - top
		# El fragmento se vacía de arriba hacia abajo.
		_crystal(shard, Rect2(x, 240.0 - height * fill, 95.0, height * fill),
				Color("3a2130"), Color("ff3b4e"), Color("ffb3bb"))

	var bar := PackedVector2Array([Vector2(520, 305), Vector2(560, 270), Vector2(1425, 270),
			Vector2(1465, 305), Vector2(1425, 340), Vector2(560, 340)])
	_crystal(bar, Rect2(520, 270, 945.0 * _energy, 70), Color("16283c"),
			Color("2f9bff"), Color("a8e4ff"))


## Un cristal apagado y, encima, la parte que sigue encendida (recortada por `lit`).
func _crystal(points: PackedVector2Array, lit: Rect2, off: Color, on: Color, edge: Color) -> void:
	draw_colored_polygon(points, off)
	if lit.size.x > 1.0 and lit.size.y > 1.0:
		var clip := PackedVector2Array([lit.position, Vector2(lit.end.x, lit.position.y),
				lit.end, Vector2(lit.position.x, lit.end.y)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(points, clip):
			draw_colored_polygon(piece, on)
	var outline: PackedVector2Array = points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, edge, 4.0, true)
