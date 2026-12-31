class_name AbilityResolution
extends RefCounted
## Resultado ya calculado de usar una habilidad en un dominio concreto.

var ability: AbilityData
var active_domain: Domains.Id = Domains.Id.NONE
var relation: Domains.Relation = Domains.Relation.NEUTRAL
var modifier: AbilityModifier

var potency: float = 0.0
var cooldown: float = 0.0
var cost: float = 0.0
var drawback_duration: float = 0.0
var drawback_intensity: float = 1.0
## Cuánto se alarga/acorta la duración de las debilidades reales (drawback_buffs).
var drawback_duration_scale: float = 1.0


func describe() -> String:
    return "%s (%s) en %s -> %s | pot %.2f | CD %.2fs | coste %.2f | debilidad x%.2f (dur x%.2f)" % [
        ability.display_name,
        Domains.name_of(ability.origin_domain),
        Domains.name_of(active_domain),
        Domains.relation_name(relation),
        potency, cooldown, cost, drawback_intensity, drawback_duration_scale,
    ]
