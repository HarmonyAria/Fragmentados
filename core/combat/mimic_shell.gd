class_name MimicShell
extends Polygon2D
## Forma del enemigo copiado: se dibuja sobre el jugador mientras dura el Mimetismo Genético.

var buffs: BuffComponent


func _ready() -> void:
    polygon = PackedVector2Array([
        Vector2(-16, -22), Vector2(16, -22), Vector2(16, 22), Vector2(-16, 22),
    ])
    modulate.a = 0.85


func _process(_delta: float) -> void:
    if buffs == null or not buffs.has_flag(&"mimic"):
        queue_free()
