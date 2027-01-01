@tool
extends Node2D
## El rey sobre el jugador: elige la animación según lo que hace su padre.
## Suelto en el editor no hace nada: sirve para ver y ajustar las piezas.

## Con espada, cristal al pecho y capa de frente; sin marcar, la hoja de caminar.
@export var combate: bool = true:
	set(value):
		combate = value
		if is_node_ready():
			_vestir()

var _player: PlayerCharacter
var _lock: float = 0.0


func _ready() -> void:
	_vestir()
	if Engine.is_editor_hint():
		return
	_player = get_parent() as PlayerCharacter
	if _player == null:
		return
	await _player.ready
	_player.melee.attacked.connect(func(_hits: int) -> void:
		if _player.melee._queued_heavy:
			_once(&"heavy", 0.75)
		else:
			_once(&"attack", 0.4))
	_player.stats.damaged.connect(func(_amount: float) -> void: _once(&"hurt", 0.3))


func _vestir() -> void:
	var sufijo: String = "_combate" if combate else ""
	($Visual/Torso as Sprite2D).texture = load("res://assets/personajes/rey/torso%s.png" % sufijo)
	($Visual/Torso/Capa as Sprite2D).texture = load("res://assets/personajes/rey/capa%s.png" % sufijo)
	($Visual/Torso/BrazoDer/AntebrazoDer/Espada as Sprite2D).visible = combate


func _once(anim: StringName, seconds: float) -> void:
	_lock = seconds
	($AnimationPlayer as AnimationPlayer).stop()
	($AnimationPlayer as AnimationPlayer).play(anim, 0.05)


func _process(delta: float) -> void:
	if _player == null or Engine.is_editor_hint():
		return
	_player.set_placeholder_visible(false)
	modulate = _player.body_visual.modulate
	var visual := $Visual as Node2D
	visual.scale.x = absf(visual.scale.x) * _player.movement.facing
	_lock -= delta
	if _lock > 0.0:
		return
	var anim: StringName = &"idle"
	if not _player.is_on_floor():
		anim = &"jump"
	elif absf(_player.velocity.x) > 30.0:
		anim = &"run"
	var player := $AnimationPlayer as AnimationPlayer
	if player.assigned_animation != anim:
		player.play(anim, 0.15)
