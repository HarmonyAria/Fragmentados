class_name AbilityResolver
extends RefCounted
## Lógica pura (sin estado) del sistema cruzado de habilidades.
##
## Regla: para una habilidad de origen A usada en el dominio D:
##   - A == D                           -> HOME
##   - D es débil ante A (y A no ante D) -> SYNERGY
##   - A es débil ante D (y D no ante A) -> PENALTY
##   - ambas se debilitan mutuamente     -> CONTESTED (inestable)
##   - ninguna relación                  -> NEUTRAL


static func get_relation(ability_domain: Domains.Id, active_domain: Domains.Id) -> Domains.Relation:
    if ability_domain == Domains.Id.NONE or active_domain == Domains.Id.NONE:
        return Domains.Relation.NEUTRAL
    if ability_domain == active_domain:
        return Domains.Relation.HOME

    var strong_here: bool = DomainRelations.is_weak_to(active_domain, ability_domain)
    var weak_here: bool = DomainRelations.is_weak_to(ability_domain, active_domain)

    if strong_here and weak_here:
        return Domains.Relation.CONTESTED
    if strong_here:
        return Domains.Relation.SYNERGY
    if weak_here:
        return Domains.Relation.PENALTY
    return Domains.Relation.NEUTRAL


static func resolve(
        ability: AbilityData,
        active_domain: Domains.Id,
        curse: CurseModifiers = null) -> AbilityResolution:
    var relation: Domains.Relation = get_relation(ability.origin_domain, active_domain)
    var modifier: AbilityModifier = _pick_modifier(ability, relation, active_domain)

    var result := AbilityResolution.new()
    result.ability = ability
    result.active_domain = active_domain
    result.relation = relation
    result.modifier = modifier

    result.potency = ability.base_potency * modifier.potency_mult
    result.cooldown = ability.base_cooldown * modifier.cooldown_mult
    result.cost = ability.base_cost * modifier.cost_mult
    result.drawback_duration = ability.drawback_duration * modifier.drawback_duration_mult
    result.drawback_intensity = ability.drawback_intensity * modifier.drawback_intensity_mult
    result.drawback_duration_scale = modifier.drawback_duration_mult

    # La maldición del dominio también afecta a la habilidad (según sus tags).
    if curse != null:
        result.cooldown *= curse.cooldown_mult
        if ability.tags.has("melee"):
            result.potency *= curse.melee_damage_mult
        if ability.tags.has("ranged"):
            result.potency *= curse.ranged_damage_mult

    return result


static func _pick_modifier(
        ability: AbilityData,
        relation: Domains.Relation,
        active_domain: Domains.Id) -> AbilityModifier:
    # 1) Excepción de diseño para este dominio concreto.
    var special: AbilityModifier = ability.domain_overrides.get(active_domain, null)
    if special != null:
        return special

    # 2) Override por tipo de relación, o 3) valores por defecto.
    match relation:
        Domains.Relation.SYNERGY:
            return ability.synergy_override if ability.synergy_override != null \
                    else _default_modifier(relation)
        Domains.Relation.PENALTY:
            return ability.penalty_override if ability.penalty_override != null \
                    else _default_modifier(relation)
        _:
            return _default_modifier(relation)


static func _default_modifier(relation: Domains.Relation) -> AbilityModifier:
    match relation:
        Domains.Relation.HOME:
            return AbilityModifier.make(1.10, 0.90, 0.90, 0.80, 0.80, "Dominio de origen")
        Domains.Relation.SYNERGY:
            return AbilityModifier.make(1.25, 0.80, 0.80, 0.75, 0.75, "Sinergia: el dominio es débil ante este fragmento")
        Domains.Relation.PENALTY:
            return AbilityModifier.make(0.75, 1.25, 1.25, 1.25, 1.25, "Castigo: este fragmento es débil en este dominio")
        Domains.Relation.CONTESTED:
            return AbilityModifier.make(1.00, 1.10, 1.00, 1.25, 1.25, "Inestable: oposición mutua")
        _:
            return AbilityModifier.make()
