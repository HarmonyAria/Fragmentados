class_name EffectSummonCryptids
extends AbilityEffect
## Convoca criptidos inestables (Resonancia Oculta).

@export var count: int = 3
@export var lifetime: float = 7.0
@export var damage: float = 9.0


func execute(ctx: AbilityContext) -> void:
    for i in count:
        var cryptid := Cryptid.new()
        cryptid.lifetime = lifetime
        cryptid.damage = damage * ctx.damage_scale()
        ctx.level_root().add_child(cryptid)
        cryptid.global_position = ctx.caster.global_position \
                + Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, -10.0))
