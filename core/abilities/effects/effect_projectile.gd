class_name EffectProjectile
extends AbilityEffect
## Dispara un proyectil hacia delante (y empuja al jugador hacia atrás: retroceso).

@export var speed: float = 650.0
@export var max_distance: float = 280.0
@export var damage: float = 24.0
@export var hit_radius: float = 10.0
@export var knockback: float = 300.0
@export var status: CombatTypes.Status = CombatTypes.Status.NONE
@export var status_duration: float = 0.5
@export var recoil: float = 220.0
@export var color: Color = Color(1.0, 0.55, 0.15)


func execute(ctx: AbilityContext) -> void:
    var projectile: Projectile = ctx.spawn_projectile(
            Vector2(ctx.facing, 0.0), speed, max_distance,
            damage * ctx.damage_scale(), hit_radius, color)
    projectile.knockback = knockback
    projectile.status = status
    projectile.status_duration = status_duration * ctx.duration_scale()
    ctx.caster.velocity.x -= ctx.facing * recoil
