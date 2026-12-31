class_name InfiltrationRoutine
extends Node
## Infiltración de Código: te fundes dentro del objetivo mecánico, quedas intangible un
## instante y lo destruyes desde el interior.

var caster: CharacterBody2D
var target: Node2D
var buffs: BuffComponent
var fuse_time: float = 0.7

var _elapsed: float = 0.0


func _ready() -> void:
    buffs.apply(BuffData.make(
            &"infiltracion", "Fundido en el objetivo", fuse_time,
            {"damage_taken_mult": 0.0}, ["movement_locked", "phased"]), 1.0, 1.0)
    caster.modulate.a = 0.25
    var tween: Tween = create_tween()
    tween.tween_property(caster, "global_position", target.global_position, 0.25)


func _physics_process(delta: float) -> void:
    if not is_instance_valid(caster):
        queue_free()
        return
    _elapsed += delta
    if not is_instance_valid(target):
        _finish()
        return
    if _elapsed >= fuse_time:
        if target.has_method("take_damage"):
            target.call("take_damage", 99999.0, caster)  # se destruye desde dentro
        _spawn_ring()
        _finish()


func _finish() -> void:
    caster.modulate.a = 1.0
    buffs.clear_buff(&"infiltracion")
    queue_free()


func _spawn_ring() -> void:
    var ring := ShockRing.new()
    ring.radius_max = 60.0
    ring.color = Color("a64dff")
    get_parent().add_child(ring)
    ring.global_position = caster.global_position
