class_name LeaperEnemy
extends Enemy
## SALTADOR: frágil y muy rápido. Ronda a media distancia, se agacha (aviso) y SALTA sobre
## ti en arco; si te alcanza en el aire te muerde. Después retrocede unos segundos.
## Mientras está en el aire no puede cambiar de rumbo: ahí es fácil de castigar.

enum LeapState { PROWL, CROUCH, AIRBORNE, RETREAT }

const CROUCH_TIME: float = 0.4

var _state: LeapState = LeapState.PROWL
var _t: float = 0.0
var _air_time: float = 0.0
var _cooldown: float = 1.0
var _bit: bool = false


func _configure() -> void:
    archetype_id = &"leaper"
    archetype_name = "SALTADOR"
    max_health = 45.0
    move_speed = 150.0
    body_size = Vector2(22.0, 30.0)
    body_tint = Color(0.95, 0.7, 0.2)
    deals_contact_damage = false


func _beat_attack(_in_measure: int) -> void:
    pass


func _controls_horizontal() -> bool:
    return _state != LeapState.AIRBORNE


func _decide_horizontal(delta: float) -> float:
    if has_status(CombatTypes.Status.CONFUSED):
        return super(delta)
    var player: PlayerCharacter = _get_player()
    if player == null or player.is_stealthed():
        return 0.0
    var dx: float = player.global_position.x - global_position.x
    var away: float = -signf(dx)
    var speed: float = move_speed * _speed_factor()
    match _state:
        LeapState.PROWL:
            if absf(dx) > 300.0:
                return signf(dx) * speed
            if absf(dx) < 170.0:
                return away * speed * 0.8
            return 0.0
        LeapState.RETREAT:
            return away * speed * 1.1
    return 0.0


func _physics_extra(delta: float) -> void:
    _cooldown -= delta
    var player: PlayerCharacter = _get_player()
    match _state:
        LeapState.PROWL:
            if _cooldown <= 0.0 and player != null and not player.is_stealthed() \
                    and is_on_floor() and not has_status(CombatTypes.Status.FROZEN):
                var distance: float = global_position.distance_to(player.global_position)
                if distance >= 110.0 and distance <= 360.0:
                    _state = LeapState.CROUCH
                    _t = CROUCH_TIME
        LeapState.CROUCH:
            _t -= delta
            if has_status(CombatTypes.Status.FROZEN) or player == null:
                _state = LeapState.PROWL
                return
            if _t <= 0.0:
                var dir: float = signf(player.global_position.x - global_position.x)
                if dir == 0.0:
                    dir = 1.0
                velocity = Vector2(dir * 340.0, -430.0)
                _state = LeapState.AIRBORNE
                _air_time = 0.0
                _bit = false
        LeapState.AIRBORNE:
            _air_time += delta
            if not _bit and player != null and not player.is_stealthed() \
                    and global_position.distance_to(player.global_position) <= 38.0:
                _bit = true
                _hit_player(player, 13.0)
            if _air_time > 0.15 and is_on_floor():
                _state = LeapState.RETREAT
                _t = 1.0
        LeapState.RETREAT:
            _t -= delta
            if _t <= 0.0:
                _state = LeapState.PROWL
                _cooldown = 1.8


func _visual_tint() -> Color:
    if _state == LeapState.CROUCH:
        return Color(1.9, 0.5, 0.4)  # aviso: va a saltar
    return super()
