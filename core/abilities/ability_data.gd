class_name AbilityData
extends Resource
## Una habilidad de fragmento.

@export var id: StringName = &""
@export var display_name: String = ""
@export var origin_domain: Domains.Id = Domains.Id.NONE
@export_multiline var description: String = ""
## Etiquetas: "melee" y "ranged" activan el multiplicador de daño de la maldición.
@export var tags: PackedStringArray = PackedStringArray()

@export_group("Valores base")
@export var base_potency: float = 1.0
@export var base_cooldown: float = 1.0
@export var base_cost: float = 0.0

@export_group("Activación")
@export var trigger: AbilityTypes.Trigger = AbilityTypes.Trigger.MANUAL
## Para ON_LOW_HEALTH: porcentaje de vida (0-1) por debajo del cual se dispara.
@export_range(0.0, 1.0, 0.01) var trigger_threshold: float = 0.0
@export var requirement: AbilityTypes.Requirement = AbilityTypes.Requirement.NONE
@export var requirement_value: float = 0.0
## Si el jugador tiene esta bandera activa, la habilidad no se puede usar.
@export var blocked_if_flag: StringName = &""
## Pasivas: un golpe de este % de la vida máxima (0-1) "rompe" la habilidad (0 = no se rompe).
@export_range(0.0, 1.0, 0.01) var break_hit_ratio: float = 0.0
@export var break_duration: float = 6.0

@export_group("Pasivas de estado")
## Se aplica mientras el fragmento está equipado y se retira al cambiar de fragmento.
@export var persistent_buff: BuffData
## Se aplica cada vez que VUELVES a equipar el fragmento (p. ej. la penalización de Reserva de Bruto).
@export var enter_drawback: BuffData

@export_group("Efectos")
@export var effects: Array[AbilityEffect] = []

@export_group("Debilidad inherente")
@export_multiline var drawback_description: String = ""
@export var drawback_duration: float = 0.0
@export var drawback_intensity: float = 1.0
## Efectos reales de la debilidad (se aplican al jugador tras usar la habilidad).
@export var drawback_buffs: Array[BuffData] = []

@export_group("Cruce de dominios")
@export var synergy_override: AbilityModifier
@export var penalty_override: AbilityModifier
## Casos especiales de diseño. Clave = valor de Domains.Id (int). Tiene prioridad total.
@export var domain_overrides: Dictionary[int, AbilityModifier] = {}
