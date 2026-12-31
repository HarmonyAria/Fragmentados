class_name ShooterEnemy
extends Enemy
## TIRADOR: mantiene la distancia (retrocede si te acercas) y dispara RÁFAGAS de 3
## proyectiles apuntados. Se ilumina un instante antes de disparar. Baluarte de Brasa
## bloquea sus disparos; es el contrapunto del Bruto y del Saltador.

const BURST_SIZE: int = 3

var _burst_left: int = 0
var _shot_left: float = 0.0
var _cooldown: float = 1.5
var _aiming: bool = false


func _configure() -> void:
    archetype_id = &"shooter"
    archetype_name = "TIRADOR"
    max_health = 55.0
    move_speed = 65.0
    body_size = Vector2(22.0, 34.0)
    body_tint = Color(0.7, 0.45, 0.9)
    deals_contact_damage = false
    shoot_damage = 9.0


func _beat_attack(_in_measure: int) -> void:
    pass


func _decide_horizontal(delta: float) -> float:
    if has_status(CombatTypes.Status.CONFUSED):
        return super(delta)
    var player: PlayerCharacter = _get_player()
    if player == null or player.is_stealthed():
        return 0.0
    var dx: float = player.global_position.x - global_position.x
    var speed: float = move_speed * _speed_factor()
    if absf(dx) > aggro_range:
        return 0.0
    if absf(dx) < 260.0:
        return -signf(dx) * speed * 0.8  # retrocede
    if absf(dx) > 380.0:
        return signf(dx) * speed
    return 0.0


func _physics_extra(delta: float) -> void:
    _cooldown -= delta
    var player: PlayerCharacter = _get_player()
    if _burst_left > 0:
        _shot_left -= delta
        if _shot_left <= 0.0 and player != null:
            _fire_projectile(player.global_position - global_position, 360.0, shoot_damage)
            _burst_left -= 1
            _shot_left = 0.14
            if _burst_left == 0:
                _aiming = false
        return

    var can_start: bool = _cooldown <= 0.0 and player != null and not player.is_stealthed() \
            and not has_status(CombatTypes.Status.FROZEN) and not has_status(CombatTypes.Status.CONFUSED) \
            and global_position.distance_to(player.global_position) <= 520.0
    # En dominios rítmicos solo empieza la ráfaga en su ventana del compás.
    if can_start and WorldManager.rules.enemy_uses_beat_attacks() \
            and not WorldManager.rules.enemy_can_shoot(WorldManager.conductor):
        can_start = false
    if can_start:
        _burst_left = BURST_SIZE
        _shot_left = 0.35  # aviso antes del primer disparo
        _cooldown = 2.8
        _aiming = true


func _visual_tint() -> Color:
    if _aiming:
        return Color(1.8, 1.5, 0.5)
    return super()
