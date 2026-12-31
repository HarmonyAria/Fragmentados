class_name PullRoutine
extends Node
## Arrastra al jugador hacia `anchor` durante un tiempo (Cable Corrupto del jefe).

var target: PlayerCharacter
var anchor: Node2D
var stop_distance: float = 110.0
var duration: float = 0.5
var pull_speed: float = 950.0

var _left: float = 0.0


func _ready() -> void:
    _left = duration


func _physics_process(delta: float) -> void:
    _left -= delta
    if not is_instance_valid(target) or not is_instance_valid(anchor) or _left <= 0.0:
        queue_free()
        return
    var to_anchor: Vector2 = anchor.global_position - target.global_position
    if to_anchor.length() <= stop_distance:
        queue_free()
        return
    target.velocity.x = to_anchor.normalized().x * pull_speed
