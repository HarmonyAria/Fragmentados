class_name EffectLaunch
extends AbilityEffect
## Fija la velocidad del jugador (salto potenciado, impulso...).
## x se multiplica por la dirección en la que mira; un eje a 0 se deja como está.

@export var velocity: Vector2 = Vector2(0.0, -600.0)


func execute(ctx: AbilityContext) -> void:
    if velocity.x != 0.0:
        ctx.caster.velocity.x = velocity.x * ctx.facing
    if velocity.y != 0.0:
        ctx.caster.velocity.y = velocity.y
