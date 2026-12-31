class_name MovementComponent
extends Node
## Movimiento de plataformas: correr, salto con coyote time y buffer, DOBLE SALTO,
## escalada de paredes y techos (buff), balanceo con cable (Anclaje) y fase (Infiltración).

signal jumped(is_air_jump: bool)

@export var gravity: float = 1100.0
@export var max_fall_speed: float = 900.0
@export var acceleration: float = 1800.0
@export var friction: float = 2200.0
@export var coyote_time: float = 0.10
@export var jump_buffer_time: float = 0.10
@export var max_air_jumps: int = 1
@export_range(0.3, 1.2, 0.05) var air_jump_multiplier: float = 0.9
@export var climb_speed: float = 160.0
@export var swing_push: float = 520.0
## Confusión (input_chaos de la maldición): cada cuántos segundos se "tira el dado"
## y cuánto dura el control invertido.
@export var chaos_roll_interval: float = 0.6
@export var chaos_duration: float = 0.35

var stats: StatsComponent
var buffs: BuffComponent
var facing: float = 1.0
var movement_locked: bool = false
var swinging: bool = false
var dash_left: float = 0.0  # mientras sea > 0 no te pueden golpear
var _dash_wait: float = 0.0

var _coyote_left: float = 0.0
var _buffer_left: float = 0.0
var _air_jumps_left: int = 0
var _chaos_left: float = 0.0
var _chaos_roll_left: float = 0.0
var _swing_anchor: Vector2 = Vector2.ZERO
var _swing_length: float = 0.0
var _swing_left: float = 0.0
var _swing_age: float = 0.0


## Empieza a balancearte alrededor de `anchor` (Anclaje de Red Cinética).
func start_swing(body: CharacterBody2D, anchor: Vector2, duration: float) -> void:
    swinging = true
    _swing_anchor = anchor
    _swing_length = body.global_position.distance_to(anchor)
    _swing_left = duration
    _swing_age = 0.0
    _air_jumps_left = max_air_jumps


func end_swing() -> void:
    swinging = false


func physics_step(body: CharacterBody2D, delta: float) -> void:
    # Fundido dentro de un objetivo (Infiltración de Código): sin física propia.
    if buffs != null and buffs.has_flag(&"phased"):
        body.velocity = Vector2.ZERO
        return

    var locked: bool = movement_locked or (buffs != null and buffs.has_flag(&"movement_locked"))
    var direction: float = 0.0 if locked else Input.get_axis(&"move_left", &"move_right")
    direction = _apply_chaos(direction, delta)
    if buffs != null and buffs.has_flag(&"inverted_controls"):
        direction = -direction
    if absf(direction) > 0.0:
        facing = signf(direction)

    if swinging:
        _swing_step(body, delta, direction)
        return

    dash_left -= delta
    _dash_wait -= delta
    if Input.is_action_just_pressed(&"dash") and _dash_wait <= 0.0 and not locked:
        dash_left = 0.18
        _dash_wait = 0.45
    if dash_left > 0.0:
        body.velocity = Vector2(facing * 620.0, 0.0)
        body.move_and_slide()
        return

    var max_speed: float = stats.get_move_speed()
    var rate: float = acceleration if absf(direction) > 0.0 else friction
    body.velocity.x = move_toward(body.velocity.x, direction * max_speed, rate * delta)

    var cling: bool = buffs != null and buffs.has_flag(&"wall_climb") and not locked
    if cling and body.is_on_wall():
        # Mantén Espacio para subir; si lo sueltas te quedas agarrado a la pared.
        body.velocity.y = -climb_speed if Input.is_action_pressed(&"jump") else 0.0
        _air_jumps_left = max_air_jumps
    elif cling and body.is_on_ceiling():
        # Colgado del techo: puedes desplazarte; salta para soltarte.
        body.velocity.y = -30.0
        _air_jumps_left = max_air_jumps
        if Input.is_action_just_pressed(&"jump"):
            body.velocity.y = 160.0
            buffs.clear_flag(&"wall_climb")
    else:
        _vertical_step(body, delta, locked)

    body.move_and_slide()


func _swing_step(body: CharacterBody2D, delta: float, direction: float) -> void:
    _swing_left -= delta
    _swing_age += delta
    body.velocity.y = minf(body.velocity.y + gravity * delta, max_fall_speed)
    body.velocity.x += direction * swing_push * delta
    body.move_and_slide()

    # Restricción del péndulo: la distancia al punto de enganche no puede superar el cable.
    var offset: Vector2 = body.global_position - _swing_anchor
    var distance: float = offset.length()
    if distance > _swing_length and distance > 0.0:
        var radial: Vector2 = offset / distance
        body.global_position = _swing_anchor + radial * _swing_length
        var outward: float = body.velocity.dot(radial)
        if outward > 0.0:
            body.velocity -= radial * outward

    var released: bool = Input.is_action_just_pressed(&"jump")
    if released or _swing_left <= 0.0 or (_swing_age > 0.3 and body.is_on_floor()):
        swinging = false
        if released:
            body.velocity.y = minf(body.velocity.y, stats.get_jump_velocity() * 0.6)


func _vertical_step(body: CharacterBody2D, delta: float, locked: bool) -> void:
    if body.is_on_floor():
        _coyote_left = coyote_time
        _air_jumps_left = max_air_jumps
    else:
        body.velocity.y = minf(body.velocity.y + gravity * delta, max_fall_speed)
        _coyote_left -= delta

    if Input.is_action_just_pressed(&"jump"):
        _buffer_left = jump_buffer_time
    else:
        _buffer_left -= delta

    if _buffer_left > 0.0 and not locked:
        if _coyote_left > 0.0:
            body.velocity.y = stats.get_jump_velocity()
            _buffer_left = 0.0
            _coyote_left = 0.0
            jumped.emit(false)
        elif _air_jumps_left > 0:
            body.velocity.y = stats.get_jump_velocity() * air_jump_multiplier
            _buffer_left = 0.0
            _air_jumps_left -= 1
            jumped.emit(true)

    # Salto variable: soltar el botón corta el impulso
    if Input.is_action_just_released(&"jump") and body.velocity.y < 0.0:
        body.velocity.y *= 0.5


func _apply_chaos(direction: float, delta: float) -> float:
    var chaos: float = stats.get_input_chaos()
    if chaos <= 0.0:
        return direction
    if _chaos_left > 0.0:
        _chaos_left -= delta
        return -direction
    _chaos_roll_left -= delta
    if _chaos_roll_left <= 0.0:
        _chaos_roll_left = chaos_roll_interval
        if randf() < chaos:
            _chaos_left = chaos_duration
    return direction
