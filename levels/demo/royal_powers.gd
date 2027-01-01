class_name RoyalPowers
extends Node2D
## Poderes del rey (teclas 1-3): parecidos a los de los cristales, pero suyos.

const NAMES: Array[String] = ["Lanza del Alba", "Égida Real", "Juicio de la Corona"]
const COOLDOWNS: Array[float] = [3.0, 9.0, 12.0]
const GOLD: Color = Color("ffd24d")

var left: Array[float] = [0.0, 0.0, 0.0]
@onready var _king: PlayerCharacter = get_parent() as PlayerCharacter


func _physics_process(delta: float) -> void:
	for i: int in 3:
		left[i] = maxf(left[i] - delta, 0.0)
		if left[i] <= 0.0 and Input.is_action_just_pressed(StringName("ability_%d" % (i + 1))):
			left[i] = COOLDOWNS[i]
			_cast(i)


func _cast(index: int) -> void:
	match index:
		0:  # tres lanzas en abanico
			for tilt: float in [-0.14, 0.0, 0.14]:
				var lance := Projectile.new()
				lance.direction = Vector2(_king.movement.facing, tilt).normalized()
				lance.speed = 700.0
				lance.max_distance = 340.0
				lance.damage = 16.0
				lance.color = GOLD
				lance.source = _king
				lance.position = _king.position
				_king.get_parent().add_child(lance)
		1:  # protege por todos lados, pero no del todo
			_king.buffs.apply(BuffData.make(&"egida_real", NAMES[1], 3.0, {"damage_taken_mult": 0.3}), 1.0, 1.0)
			_ring(70.0, 3.0)
		2:  # golpe en área que además cura
			_ring(190.0, 0.4)
			for node: Node in get_tree().get_nodes_in_group(&"enemy"):
				var enemy := node as Enemy
				if enemy.global_position.distance_to(_king.global_position) <= 210.0:
					enemy.take_damage(55.0, _king)
			_king.stats.set_health(minf(_king.stats.health + 20.0, _king.stats.max_health))


func _ring(radius: float, seconds: float) -> void:
	var ring := ShockRing.new()
	ring.radius_max = radius
	ring.color = GOLD
	ring.duration = seconds
	ring.position = _king.position
	_king.get_parent().add_child(ring)
