class_name SentinelEnemy
extends Enemy
## CENTINELA: torreta MECÁNICA inmóvil. Carga un disparo (se ilumina de cian ~0.6 s) y lo
## lanza apuntando a donde estás en ese momento. Inmune a la confusión; no se le puede empujar.
## Al ser mecánico, Infiltración de Código lo destruye desde dentro.

const CHARGE_TIME: float = 0.6

var _cooldown: float = 1.0
var _charge_left: float = 0.0
var _charging: bool = false


func _configure() -> void:
    archetype_id = &"sentinel"
    archetype_name = "CENTINELA"
    mechanical = true
    max_health = 120.0
    move_speed = 0.0
    body_size = Vector2(30.0, 30.0)
    body_tint = Color(0.45, 0.6, 0.85)
    armor = 0.8
    knockback_resist = 0.0
    deals_contact_damage = false
    shoot_damage = 14.0
    immune_statuses = [CombatTypes.Status.CONFUSED]


func _beat_attack(_in_measure: int) -> void:
    pass


func _decide_horizontal(_delta: float) -> float:
    return 0.0


func _physics_extra(delta: float) -> void:
    var player: PlayerCharacter = _get_player()
    if _charging:
        _charge_left -= delta
        if has_status(CombatTypes.Status.FROZEN) or player == null:
            _charging = false
            _cooldown = 1.0
            return
        if _charge_left <= 0.0:
            _fire_projectile(player.global_position - global_position, 480.0, shoot_damage, 8.0,
                    Color("8fe3ff"))
            _charging = false
            # Ralentizado dispara con menos frecuencia.
            _cooldown = 1.7 * (2.5 if has_status(CombatTypes.Status.SLOW) else 1.0)
        return

    _cooldown -= delta
    if _cooldown <= 0.0 and player != null and not player.is_stealthed() \
            and not has_status(CombatTypes.Status.FROZEN) \
            and global_position.distance_to(player.global_position) <= 560.0:
        _charging = true
        _charge_left = CHARGE_TIME


func _visual_tint() -> Color:
    if _charging:
        return Color(0.6, 1.6, 1.8)
    return super()
