class_name EffectBloodShot
extends AbilityEffect
## Artillería de Sangre: cuantos más estados negativos tenga el objetivo, más daño
## hace el disparo y más vida te cuesta (2% por estado). Por debajo del 10% de vida
## el coste puede matarte.

@export var base_damage: float = 22.0
@export var damage_per_status: float = 10.0
@export_range(0.0, 0.2, 0.005) var health_cost_per_status: float = 0.02
@export var max_range: float = 520.0
@export var speed: float = 700.0


func execute(ctx: AbilityContext) -> void:
    var target: Enemy = ctx.nearest_enemy(max_range, true)
    var status_count: int = target.get_negative_status_count() if target != null else 0

    var cost: float = ctx.stats.max_health * health_cost_per_status * float(status_count)
    var critical: bool = ctx.stats.health <= ctx.stats.max_health * 0.10
    if critical:
        cost = maxf(cost, ctx.stats.max_health * 0.05)
    if cost > 0.0:
        ctx.stats.lose_health(cost, critical)

    var damage: float = (base_damage + damage_per_status * float(status_count)) * ctx.damage_scale()
    var dir := Vector2(ctx.facing, 0.0)
    if target != null:
        dir = (target.global_position - ctx.caster.global_position).normalized()
    var projectile: Projectile = ctx.spawn_projectile(
            dir, speed, max_range, damage, 10.0, Color("e02424"))
    projectile.knockback = 120.0
