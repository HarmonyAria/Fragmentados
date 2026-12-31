class_name EffectClearBuff
extends AbilityEffect
## Termina un buff activo por su id (Detonación Esmeralda corta la Sobrecarga).

@export var buff_id: StringName = &""


func execute(ctx: AbilityContext) -> void:
    ctx.buffs.clear_buff(buff_id)
