class_name Cryptid
extends Node2D
## Entidad inestable de Resonancia Oculta: vaga al azar y ataca de forma aleatoria,
## tanto a los enemigos como al entorno cercano (nodos del grupo "destructible").
## Es incontrolable: no hace caso al jugador.

var lifetime: float = 7.0
var damage: float = 9.0
var speed: float = 170.0
var wander_radius: float = 260.0

var _dir: Vector2 = Vector2.ZERO
var _change_left: float = 0.0
var _hit_left: float = 0.0
var _home: Vector2 = Vector2.ZERO
var _home_set: bool = false


func _ready() -> void:
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(0, -12), Vector2(10, 0), Vector2(0, 12), Vector2(-10, 0),
	])
	body.color = Color(0.25, 1.0, 0.5)
	add_child(body)


func _physics_process(delta: float) -> void:
	if not _home_set:
		_home = global_position
		_home_set = true

	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return

	_change_left -= delta
	if _change_left <= 0.0:
		_change_left = 0.4
		_dir = Vector2.from_angle(randf() * TAU)
	if global_position.distance_to(_home) > wander_radius:
		_dir = (_home - global_position).normalized()
	global_position += _dir * speed * delta

	_hit_left -= delta
	if _hit_left <= 0.0:
		_hit_left = 0.4
		if randf() < 0.3:
			_strike_environment()
		else:
			_strike_enemies()


func _strike_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as Enemy
		if enemy != null and enemy.global_position.distance_to(global_position) < 36.0:
			enemy.take_damage(damage, self)


func _strike_environment() -> void:
	var ring := ShockRing.new()
	ring.radius_max = 40.0
	ring.color = Color(0.25, 1.0, 0.5, 0.8)
	get_parent().add_child(ring)
	ring.global_position = global_position
	for node: Node in get_tree().get_nodes_in_group(&"destructible"):
		var prop := node as Node2D
		if prop != null and prop.global_position.distance_to(global_position) < 50.0 \
				and prop.has_method("take_damage"):
			prop.call("take_damage", damage, self)
