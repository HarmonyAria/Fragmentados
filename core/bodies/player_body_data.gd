class_name PlayerBodyData
extends Resource
## Un tipo de cuerpo del protagonista: forma, estadísticas y estilo de juego.
## Todos los multiplicadores son 1.0 = sin cambio.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Color de la franja identificativa del cuerpo.
@export var tint: Color = Color.WHITE
## Tamaño del cuerpo (colisión y dibujo).
@export var size: Vector2 = Vector2(24.0, 40.0)

@export_group("Vitalidad")
@export var health_mult: float = 1.0
@export var damage_taken_mult: float = 1.0
@export var energy_mult: float = 1.0
@export var energy_regen_mult: float = 1.0

@export_group("Movilidad")
@export var move_speed_mult: float = 1.0
@export var jump_mult: float = 1.0
@export var air_jumps: int = 1
@export var gravity_mult: float = 1.0

@export_group("Combate")
@export var melee_damage_mult: float = 1.0
## < 1 = golpea más rápido; > 1 = golpes lentos y pesados.
@export var melee_cooldown_mult: float = 1.0
@export var ability_power_mult: float = 1.0
@export var ability_cooldown_mult: float = 1.0
