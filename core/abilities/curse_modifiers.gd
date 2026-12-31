class_name CurseModifiers
extends Resource
## Multiplicadores que una maldición aplica al jugador. 1.0 = sin efecto.

@export_range(0.1, 3.0, 0.01) var move_speed_mult: float = 1.0
@export_range(0.1, 3.0, 0.01) var melee_damage_mult: float = 1.0
@export_range(0.1, 3.0, 0.01) var ranged_damage_mult: float = 1.0
@export_range(0.1, 3.0, 0.01) var damage_taken_mult: float = 1.0
@export_range(0.0, 3.0, 0.01) var regen_mult: float = 1.0
@export_range(0.1, 3.0, 0.01) var cooldown_mult: float = 1.0
@export_range(0.1, 3.0, 0.01) var vision_mult: float = 1.0
## Probabilidad (0-1) de perturbar los inputs (confusión, ansiedad, glitch).
@export_range(0.0, 1.0, 0.01) var input_chaos: float = 0.0


## Devuelve una copia atenuada. strength = 1.0 -> efecto completo; 0.0 -> sin efecto.
## Sirve para modelar la inmunidad parcial del protagonista.
func scaled(strength: float) -> CurseModifiers:
    var s: float = clampf(strength, 0.0, 1.0)
    var result := CurseModifiers.new()
    result.move_speed_mult = lerpf(1.0, move_speed_mult, s)
    result.melee_damage_mult = lerpf(1.0, melee_damage_mult, s)
    result.ranged_damage_mult = lerpf(1.0, ranged_damage_mult, s)
    result.damage_taken_mult = lerpf(1.0, damage_taken_mult, s)
    result.regen_mult = lerpf(1.0, regen_mult, s)
    result.cooldown_mult = lerpf(1.0, cooldown_mult, s)
    result.vision_mult = lerpf(1.0, vision_mult, s)
    result.input_chaos = input_chaos * s
    return result
