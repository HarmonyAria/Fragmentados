class_name EffectSelfBuff
extends AbilityEffect
## Aplica un BuffData al jugador.

@export var buff: BuffData
## Si es true, la duración crece con la sinergia y se acorta con el castigo.
@export var scale_duration: bool = true


func execute(ctx: AbilityContext) -> void:
    if buff == null:
        return
    var scale: float = ctx.duration_scale() if scale_duration else 1.0
    ctx.buffs.apply(buff, scale, 1.0)
