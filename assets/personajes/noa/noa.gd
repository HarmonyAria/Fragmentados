extends CharacterBody2D

@export var velocidad: float = 220.0
@export var salto: float = -420.0

var _frente: Node2D  # 3/4, quieta
var _lado: Node2D  # lateral, en marcha
var _giro: Node2D
var _mezcla: float = 0.0
var _mira: float = 1.0


func _ready() -> void:
	($Visual as Node2D).visible = false
	_frente = _vista("res://assets/personajes/noa/noa.tscn")
	_lado = _vista("res://assets/personajes/noa_lat/noa_lat.tscn")
	_giro = load("res://levels/demo2/giro.gd").new()
	add_child(_giro)


func _vista(ruta: String) -> Node2D:
	var vista: Node2D = load(ruta).instantiate()
	vista.set_script(null)
	(vista.get_node("CollisionShape2D") as CollisionShape2D).disabled = true
	add_child(vista)
	return vista


func _physics_process(delta: float) -> void:
	var direccion: float = Input.get_axis("ui_left", "ui_right")
	velocity.x = direccion * velocidad
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = salto
	move_and_slide()

	if direccion != 0.0:
		_mira = signf(direccion)
	var nueva: StringName = &"jump" if not is_on_floor() else (&"run" if direccion != 0.0 else &"idle")
	_mezcla = move_toward(_mezcla, 0.0 if nueva == &"idle" else 1.0, delta / 0.25)
	_animar(_frente, &"idle")
	_animar(_lado, nueva)
	_giro.mostrar(_frente, _lado, Transform2D.IDENTITY, _mezcla)


func _animar(vista: Node2D, nombre: StringName) -> void:
	var visual: Node2D = vista.get_node("Visual")
	visual.scale.x = absf(visual.scale.x) * _mira
	var player: AnimationPlayer = vista.get_node("AnimationPlayer")
	if player.assigned_animation != nombre:
		player.play(nombre)
