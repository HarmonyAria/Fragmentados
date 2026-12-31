class_name EffectRandomSelfBuff
extends AbilityEffect
## Aplica UNO de varios buffs elegido al azar (no acumulables).

@export var options: Array[BuffData] = []


func execute(ctx: AbilityContext) -> void:
    if options.is_empty():
        return
    var chosen: BuffData = options.pick_random()
    if chosen != null:
        ctx.buffs.apply(chosen, ctx.duration_scale(), 1.0)
