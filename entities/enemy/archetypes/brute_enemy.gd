class_name BruteEnemy
extends Enemy
## BRUTO: lento, enorme y acorazado. Casi no se deja empujar ni aturdir.
## Ataque único: MACHAQUE. Se detiene, levanta el puño (se pone rojo ~1 s) y golpea el
## suelo en un área alrededor de él haciendo temblar la cámara. Tras el golpe queda
## expuesto unos instantes (recibe mucho más daño): esa es tu ventana.

enum SlamState { IDLE, WINDUP, RECOVER }

const SLAM_RANGE: float = 130.0
const SLAM_RADIUS: float = 125.0
const WINDUP_TIME: float = 0.9
const RECOVER_TIME: float = 1.0

var _slam: SlamState = SlamState.IDLE
var _slam_left: float = 0.0
var _slam_cooldown: float = 1.2


func _configure() -> void:
    archetype_id = &"brute"
    archetype_name = "BRUTO"
    max_health = 260.0
    move_speed = 38.0
    body_size = Vector2(46.0, 58.0)
    body_tint = Color(0.55, 0.2, 0.2)
    armor = 0.6
    knockback_resist = 0.25
    stun_resist = 0.4
    deals_contact_damage = false


func _beat_attack(_in_measure: int) -> void:
    pass  # su machaque no sigue el compás


func _armor_factor() -> float:
    # Tras el golpe queda expuesto.
    return armor * (1.7 if _slam == SlamState.RECOVER else 1.0)


func _decide_horizontal(delta: float) -> float:
    if has_status(CombatTypes.Status.CONFUSED):
        return super(delta)
    if _slam != SlamState.IDLE:
        return 0.0
    var player: PlayerCharacter = _get_player()
    if player == null or player.is_stealthed():
        return 0.0
    var dx: float = player.global_position.x - global_position.x
    if absf(dx) > aggro_range:
        return 0.0
    return signf(dx) * move_speed * _speed_factor() if absf(dx) > 70.0 else 0.0


func _physics_extra(delta: float) -> void:
    _slam_cooldown -= delta
    match _slam:
        SlamState.IDLE:
            var player: PlayerCharacter = _get_player()
            if _slam_cooldown <= 0.0 and player != null and not player.is_stealthed() \
                    and not has_status(CombatTypes.Status.FROZEN) \
                    and global_position.distance_to(player.global_position) <= SLAM_RANGE:
                _slam = SlamState.WINDUP
                _slam_left = WINDUP_TIME
        SlamState.WINDUP:
            if has_status(CombatTypes.Status.FROZEN):  # un buen aturdimiento interrumpe el golpe
                _slam = SlamState.IDLE
                _slam_cooldown = 1.0
                return
            _slam_left -= delta
            if _slam_left <= 0.0:
                _slam_now()
                _slam = SlamState.RECOVER
                _slam_left = RECOVER_TIME
        SlamState.RECOVER:
            _slam_left -= delta
            if _slam_left <= 0.0:
                _slam = SlamState.IDLE
                _slam_cooldown = 1.6


func _slam_now() -> void:
    var ring := ShockRing.new()
    ring.radius_max = SLAM_RADIUS
    ring.color = Color(1.0, 0.45, 0.3, 0.9)
    get_parent().add_child(ring)
    ring.global_position = global_position + Vector2(0.0, body_size.y * 0.5)
    WorldManager.shake_camera(7.0, 0.3)

    var player: PlayerCharacter = _get_player()
    if player != null and not player.is_stealthed() \
            and global_position.distance_to(player.global_position) <= SLAM_RADIUS:
        _hit_player(player, 24.0)


func _visual_tint() -> Color:
    if _slam == SlamState.WINDUP:
        return Color(1.9, 0.5, 0.4)
    if _slam == SlamState.RECOVER:
        return Color(0.7, 0.9, 1.5)  # expuesto
    return super()
