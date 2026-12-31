class_name EffectSetHealth
extends AbilityEffect
## Fija la vida del jugador a un porcentaje de la máxima (revivir, quedar al borde...).

@export_range(0.0, 1.0, 0.01) var ratio: float = 0.25


func execute(ctx: AbilityContext) -> void:
    ctx.stats.set_health(ctx.stats.max_health * ratio)
