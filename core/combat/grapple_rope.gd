class_name GrappleRope
extends Line2D
## Cable de energía azul entre el jugador y el punto de enganche mientras te balanceas.

var caster: Node2D
var anchor_position: Vector2 = Vector2.ZERO
var movement: MovementComponent


func _ready() -> void:
    top_level = true
    global_position = Vector2.ZERO
    width = 3.0
    default_color = Color("2b4cff")
    points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


func _process(_delta: float) -> void:
    if not is_instance_valid(caster) or movement == null or not movement.swinging:
        queue_free()
        return
    points = PackedVector2Array([caster.global_position + Vector2(0.0, -8.0), anchor_position])
