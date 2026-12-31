class_name EffectInfiltrate
extends AbilityEffect
## Infiltración de Código: te fundes dentro de una estructura u oponente de naturaleza
## MECÁNICA y la destruyes desde el interior. Un solo objetivo a la vez.
## Solo afecta a enemigos `mechanical` y a nodos del grupo "structure".

@export var max_range: float = 260.0
@export var fuse_time: float = 0.7


func execute(ctx: AbilityContext) -> void:
    var target: Node2D = find_target(ctx.caster, max_range)
    if target == null:
        return
    var routine := InfiltrationRoutine.new()
    routine.caster = ctx.caster
    routine.target = target
    routine.buffs = ctx.buffs
    routine.fuse_time = fuse_time / ctx.duration_scale()  # sinergia = más rápido
    ctx.level_root().add_child(routine)


## También lo usa el requisito MECHANICAL_NEAR del AbilityUserComponent.
static func find_target(caster: Node2D, reach: float) -> Node2D:
    var best: Node2D = null
    var best_dist: float = reach
    for node: Node in caster.get_tree().get_nodes_in_group(&"enemy"):
        var enemy := node as Enemy
        if enemy != null and enemy.mechanical:
            var d: float = caster.global_position.distance_to(enemy.global_position)
            if d < best_dist:
                best = enemy
                best_dist = d
    for node: Node in caster.get_tree().get_nodes_in_group(&"structure"):
        var structure := node as Node2D
        if structure != null and structure.has_method("take_damage"):
            var d: float = caster.global_position.distance_to(structure.global_position)
            if d < best_dist:
                best = structure
                best_dist = d
    return best
