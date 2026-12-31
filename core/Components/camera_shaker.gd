class_name CameraShaker
extends Node
## Sacude la cámara del jugador. Cualquiera puede pedirlo con WorldManager.shake_camera(fuerza, segundos).
## La crea PlayerCharacter como hijo suyo y busca su Camera2D.

var _camera: Camera2D
var _strength: float = 0.0
var _left: float = 0.0
var _total: float = 0.01


func _ready() -> void:
    _camera = get_parent().get_node_or_null("Camera2D") as Camera2D
    WorldManager.camera_shake_requested.connect(_on_shake_requested)


func _on_shake_requested(strength: float, seconds: float) -> void:
    strength *= GameSettings.camera_shake  # ajuste del jugador (0 = sin temblor)
    if strength <= 0.01:
        return
    # Un temblor más débil no interrumpe a uno más fuerte que sigue activo.
    var current: float = _strength * (_left / _total) if _left > 0.0 else 0.0
    if strength >= current:
        _strength = strength
        _total = maxf(seconds, 0.05)
        _left = _total


func _process(delta: float) -> void:
    if _camera == null:
        return
    if _left > 0.0:
        _left -= delta
        var amount: float = _strength * clampf(_left / _total, 0.0, 1.0)
        _camera.offset = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
    elif _camera.offset != Vector2.ZERO:
        _camera.offset = Vector2.ZERO
