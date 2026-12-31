class_name ShockRing
extends Node2D
## Anillo expansivo (feedback visual de efectos de área).

var radius_max: float = 160.0
var color: Color = Color.WHITE
var duration: float = 0.3

var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= duration:
		queue_free()


func _draw() -> void:
	var k: float = clampf(_t / duration, 0.0, 1.0)
	var c: Color = color
	c.a *= 1.0 - k
	draw_arc(Vector2.ZERO, radius_max * k, 0.0, TAU, 48, c, 3.0)
