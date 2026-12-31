class_name SoundTrailEmitter
extends Node
## Deja notas tras el jugador mientras dure el sigilo de la Estela Líquida.

var duration: float = 6.0
var confuse_seconds: float = 2.5
var caster: Node2D
var buffs: BuffComponent

var _left: float = 0.0
var _spawn_left: float = 0.0


func _ready() -> void:
	_left = duration


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(caster) or not buffs.has_flag(&"stealth"):
		queue_free()
		return
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = 0.12
		var note := SoundNote.new()
		note.confuse_seconds = confuse_seconds
		get_parent().add_child(note)
		note.global_position = caster.global_position + Vector2(0.0, 14.0)
