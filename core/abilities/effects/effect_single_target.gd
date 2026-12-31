class_name EffectSingleTarget
extends AbilityEffect
## Golpe a un único objetivo (el más cercano delante). Infiltración de Código.

@export var max_range: float = 240.0
@export var front_only: bool = true
@export var damage: float = 50.0
@export var mechanical_mult: float = 3.0


func execute(ctx: AbilityContext) -> void:
    var target: Enemy = ctx.nearest_enemy(max_range, front_only)
    if target == null:
        return
    var dmg: float = damage * ctx.damage_scale()
    if target.mechanical:
        dmg *= mechanical_mult
    target.take_damage(dmg, ctx.caster)
    ctx.spawn_ring(46.0, Color("a64dff"), target.global_position)
