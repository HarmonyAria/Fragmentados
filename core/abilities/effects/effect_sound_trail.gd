class_name EffectSoundTrail
extends AbilityEffect
## Estela Líquida: sigilo + estela de notas que confunde a los enemigos que la cruzan.

@export var duration: float = 6.0
@export var confuse_seconds: float = 2.5


func execute(ctx: AbilityContext) -> void:
    var scaled: float = duration * ctx.duration_scale()
    var stealth: BuffData = BuffData.make(
        &"estela_sigilo", "Estela líquida", scaled,
        {"move_speed_mult": 1.15}, ["stealth"])
    ctx.buffs.apply(stealth, 1.0, 1.0)

    var emitter := SoundTrailEmitter.new()
    emitter.duration = scaled
    emitter.confuse_seconds = confuse_seconds * ctx.duration_scale()
    emitter.caster = ctx.caster
    emitter.buffs = ctx.buffs
    ctx.level_root().add_child(emitter)
