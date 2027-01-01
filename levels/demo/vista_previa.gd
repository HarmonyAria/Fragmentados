@tool
extends Node2D
## Dibuja una toma de la historia en el editor. En el juego no existe.

@export_enum("reino", "zoom", "maldice", "alcantarilla", "absorbe", "sala", "parasito", "semanas", "rey", "amalgama", "fragmentacion", "monologo", "cristal_roto") var toma: String = "reino":
	set(value):
		toma = value
		queue_redraw()
@export_range(0.0, 8.0, 0.1) var segundo: float = 3.0:
	set(value):
		segundo = value
		queue_redraw()


func _ready() -> void:
	if not Engine.is_editor_hint():
		queue_free()


func _draw() -> void:
	if Engine.is_editor_hint():
		DemoArt.draw(self, StringName(toma), segundo)
