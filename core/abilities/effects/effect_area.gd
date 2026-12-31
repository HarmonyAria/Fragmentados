class_name EffectArea
extends AbilityEffect
## Efecto de área alrededor del jugador: daño, empuje y/o un estado sobre los enemigos.

@export var radius: float = 160.0
@export var front_only: bool = false
@export var damage: float = 0.0
@export var knockback: float = 0.0
@export var status: CombatTypes.Status = CombatTypes.Status.NONE
@export var status_duration: float = 3.0
@export var status_intensity: float = 1.0
@export var ring_color: Color = Color(1.0, 1.0, 1.0, 0.6)


func execute(ctx: AbilityContext) -> void:
    for enemy: Enemy in ctx.get_enemies(radius, front_only):
        if damage > 0.0:
            enemy.take_damage(damage * ctx.damage_scale(), ctx.caster)
        if knockback > 0.0:
            var dir: float = signf(enemy.global_position.x - ctx.caster.global_position.x)
            if dir == 0.0:
                dir = ctx.facing
            enemy.apply_knockback(Vector2(dir * knockback, -140.0))
        if status != CombatTypes.Status.NONE:
            enemy.apply_status(status, status_duration * ctx.duration_scale(), status_intensity)
    ctx.spawn_ring(radius, ring_color)
