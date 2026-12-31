class_name AbilityModifier
extends Resource
## Cambios que el contexto (dominio activo) aplica a una habilidad. 1.0 = sin cambio.

@export_range(0.0, 5.0, 0.01) var potency_mult: float = 1.0
@export_range(0.0, 5.0, 0.01) var cooldown_mult: float = 1.0
@export_range(0.0, 5.0, 0.01) var cost_mult: float = 1.0
## Afectan a la debilidad propia de la habilidad (la "contraparte").
@export_range(0.0, 5.0, 0.01) var drawback_duration_mult: float = 1.0
@export_range(0.0, 5.0, 0.01) var drawback_intensity_mult: float = 1.0
@export var note: String = ""


static func make(
        potency: float = 1.0, cooldown: float = 1.0, cost: float = 1.0,
        drawback_duration: float = 1.0, drawback_intensity: float = 1.0,
        note_text: String = "") -> AbilityModifier:
    var m := AbilityModifier.new()
    m.potency_mult = potency
    m.cooldown_mult = cooldown
    m.cost_mult = cost
    m.drawback_duration_mult = drawback_duration
    m.drawback_intensity_mult = drawback_intensity
    m.note = note_text
    return m
