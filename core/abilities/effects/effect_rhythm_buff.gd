class_name EffectRhythmBuff
extends AbilityEffect
## Sintonizador Acústico: cada compás aplica el siguiente bonus del ciclo.
## Si el ritmo está roto (golpe crítico), aplica la versión invertida (penalización).
## Todos los buffs del ciclo deben compartir el mismo id para no acumularse.

@export var cycle: Array[BuffData] = []
@export var broken_cycle: Array[BuffData] = []


func execute(ctx: AbilityContext) -> void:
    if cycle.is_empty():
        return
    var index: int = ctx.caster.get_meta(&"rhythm_cycle_index", 0) as int
    var use_broken: bool = ctx.is_broken and not broken_cycle.is_empty()
    var list: Array[BuffData] = broken_cycle if use_broken else cycle
    var buff: BuffData = list[index % list.size()]
    ctx.caster.set_meta(&"rhythm_cycle_index", index + 1)

    # Dura un compás (con un pequeño solape para que no haya huecos entre bonus).
    var seconds: float = WorldManager.conductor.measure_duration() * 1.15
    var strength: float = ctx.resolution.drawback_intensity if use_broken else ctx.resolution.potency
    ctx.buffs.apply(buff, seconds / maxf(buff.duration, 0.01), strength)
