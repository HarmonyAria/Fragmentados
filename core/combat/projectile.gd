class_name Projectile
extends Node2D
## Proyectil simple. Detecta objetivos por distancia (sin capas de colisión).
## team = &"player" daña enemigos; team = &"enemy" daña al jugador.

var team: StringName = &"player"
var direction: Vector2 = Vector2.RIGHT
var speed: float = 600.0
var max_distance: float = 300.0
var damage: float = 10.0
var hit_radius: float = 10.0
var knockback: float = 0.0
var status: CombatTypes.Status = CombatTypes.Status.NONE
var status_duration: float = 1.0
var color: Color = Color.WHITE
var source: Node
## Posición del tirador (para saber si el golpe viene de frente o de espaldas).
var origin: Vector2 = Vector2.ZERO
## Dominio del tirador (para la debilidad global del fragmento del jugador).
var attacker_domain: Domains.Id = Domains.Id.NONE

var _travelled: float = 0.0


func _ready() -> void:
	var shape := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 10:
		var angle: float = TAU * float(i) / 10.0
		points.append(Vector2(cos(angle), sin(angle)) * hit_radius)
	shape.polygon = points
	shape.color = color
	add_child(shape)


func _physics_process(delta: float) -> void:
	var step: Vector2 = direction * speed * delta
	global_position += step
	_travelled += step.length()

	var hit: bool = _hit_enemies() if team == &"player" else _hit_player()
	if hit or _travelled >= max_distance:
		queue_free()


func _hit_enemies() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as Enemy
		if enemy == null:
			continue
		if enemy.global_position.distance_to(global_position) <= hit_radius + 16.0:
			enemy.take_damage(damage, source)
			if knockback > 0.0:
				enemy.apply_knockback(Vector2(signf(direction.x) * knockback, -80.0))
			if status != CombatTypes.Status.NONE:
				enemy.apply_status(status, status_duration, 1.0)
			return true
	return false


func _hit_player() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as PlayerCharacter
	if player == null:
		return false
	if player.global_position.distance_to(global_position) <= hit_radius + 20.0:
		player.take_hit(damage, origin, true, attacker_domain)
		return true
	return false
