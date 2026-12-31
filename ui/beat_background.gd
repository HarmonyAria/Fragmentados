class_name BeatBackground
extends CanvasLayer
## Capa DETRÁS del mundo que late con el color del dominio en cada pulso
## (más fuerte en el tiempo fuerte). Solo actúa en dominios rítmicos.

var _rect: ColorRect


func _ready() -> void:
    layer = -10
    _rect = ColorRect.new()
    _rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _rect.color = Color(1.0, 1.0, 1.0, 0.0)
    add_child(_rect)
    _rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
    if not WorldManager.rules.uses_rhythm_hud():
        _rect.color.a = 0.0
        return
    var data: DomainData = WorldManager.get_current_domain_data()
    var color: Color = data.theme_color if data != null else Color.WHITE
    var conductor: RhythmConductor = WorldManager.conductor
    var strength: float = 0.22 if conductor.get_beat_in_measure() == 0 else 0.12
    color.a = strength * exp(-conductor.get_phase() * 6.0)
    _rect.color = color
