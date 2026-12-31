class_name BuffData
extends Resource
## Efecto temporal sobre el jugador (bonificación o debilidad).

@export var id: StringName = &""
@export var display_name: String = ""
@export var is_drawback: bool = false
@export var duration: float = 5.0
## Segundos de espera antes de que el efecto empiece a contar y a aplicarse.
@export var start_delay: float = 0.0

@export_group("Multiplicadores")
@export var move_speed_mult: float = 1.0
@export var damage_dealt_mult: float = 1.0
@export var damage_taken_mult: float = 1.0
@export var front_taken_mult: float = 1.0
@export var back_taken_mult: float = 1.0
@export var regen_mult: float = 1.0
@export var energy_regen_mult: float = 1.0
@export var vision_mult: float = 1.0

@export_group("Otros")
@export var energy_drain_per_sec: float = 0.0
@export var weapon_charges: int = 0
## Banderas de comportamiento: movement_locked, stealth, shield_front, wall_climb,
## overdrive, frenzy, chain_bond, fragments_disabled, mimic, sonic_weapons...
@export var flags: PackedStringArray = PackedStringArray()
## Se aplica cuando este efecto termina porque la energía llegó a 0.
@export var on_deplete: BuffData

const _MULT_FIELDS: Array[StringName] = [
	&"move_speed_mult", &"damage_dealt_mult", &"damage_taken_mult", &"front_taken_mult",
	&"back_taken_mult", &"regen_mult", &"energy_regen_mult", &"vision_mult",
]


static func make(
		buff_id: StringName, buff_name: String, seconds: float,
		values: Dictionary = {}, buff_flags: Array[String] = [],
		drawback: bool = false) -> BuffData:
	var buff := BuffData.new()
	buff.id = buff_id
	buff.display_name = buff_name
	buff.duration = seconds
	buff.is_drawback = drawback
	for key: String in values:
		buff.set(key, values[key])
	buff.flags = PackedStringArray(buff_flags)
	return buff


## Copia con los multiplicadores exagerados (intensity > 1) o suavizados (< 1).
func scaled(intensity: float) -> BuffData:
	if is_equal_approx(intensity, 1.0):
		return self
	var copy: BuffData = duplicate() as BuffData
	for field: StringName in _MULT_FIELDS:
		var value: float = get(field)
		copy.set(field, maxf(0.0, 1.0 + (value - 1.0) * intensity))
	return copy
