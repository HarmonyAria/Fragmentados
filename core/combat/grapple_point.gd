class_name GrapplePoint
extends Node2D
## Punto de enganche del Anclaje de Red Cinética. Colócalo en el nivel (por encima del
## suelo): el cable solo puede engancharse a estos puntos.


func _ready() -> void:
    add_to_group(&"anchor_point")
    queue_redraw()


func _draw() -> void:
    draw_circle(Vector2.ZERO, 8.0, Color(0.2, 0.45, 1.0, 0.35))
    draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 20, Color("2b4cff"), 2.0)
    draw_circle(Vector2.ZERO, 3.0, Color("8fb4ff"))
