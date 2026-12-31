class_name SoundNote
extends Node2D
## Nota musical de la Estela Líquida. Desorienta (confunde) a los enemigos que la tocan.

var lifetime: float = 3.5
var confuse_seconds: float = 2.5

var _age: float = 0.0
var _body: Polygon2D


func _ready() -> void:
	_body = Polygon2D.new()
	_body.polygon = PackedVector2Array([
		Vector2(0, -7), Vector2(5, 0), Vector2(0, 7), Vector2(-5, 0),
	])
	_body.color = Color("5fd0ff")
	add_child(_body)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	_body.modulate.a = 1.0 - _age / lifetime
	_body.position.y = sin(_age * 6.0) * 3.0

	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as Enemy
		if enemy != null and enemy.global_position.distance_to(global_position) < 30.0:
			enemy.apply_status(CombatTypes.Status.CONFUSED, confuse_seconds, 1.0)
