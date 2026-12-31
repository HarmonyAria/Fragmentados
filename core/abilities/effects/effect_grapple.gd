class_name EffectGrapple
extends AbilityEffect
## Anclaje de Red Cinética: lanzas un cable de energía azul a un punto de enganche del
## entorno (GrapplePoint) y te balanceas como un péndulo. Los enemigos que toca el cable
## quedan ralentizados. Salta para soltarte con el impulso del balanceo.

@export var max_range: float = 360.0
@export var swing_seconds: float = 2.8
@export var slow_seconds: float = 3.0
@export var cable_width: float = 28.0


func execute(ctx: AbilityContext) -> void:
    var anchor: Node2D = find_anchor(ctx.caster, ctx.facing, max_range)
    if anchor == null:
        return
    var from: Vector2 = ctx.caster.global_position
    var to: Vector2 = anchor.global_position

    for enemy: Enemy in ctx.get_enemies(max_range):
        var closest: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
        if closest.distance_to(enemy.global_position) <= cable_width:
            enemy.apply_status(CombatTypes.Status.SLOW, slow_seconds * ctx.duration_scale(), 1.0)

    ctx.movement.start_swing(ctx.caster, to, swing_seconds)
    var rope := GrappleRope.new()
    rope.caster = ctx.caster
    rope.anchor_position = to
    rope.movement = ctx.movement
    ctx.level_root().add_child(rope)


## También lo usa el requisito ANCHOR_NEAR del AbilityUserComponent.
static func find_anchor(caster: Node2D, facing: float, reach: float) -> Node2D:
    var best: Node2D = null
    var best_dist: float = reach
    for node: Node in caster.get_tree().get_nodes_in_group(&"anchor_point"):
        var anchor := node as Node2D
        if anchor == null:
            continue
        var offset: Vector2 = anchor.global_position - caster.global_position
        if offset.y > -40.0 or offset.x * facing < -40.0:
            continue  # debe estar por encima y no del todo a tu espalda
        var d: float = offset.length()
        if d < best_dist:
            best = anchor
            best_dist = d
    return best
