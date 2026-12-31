class_name AbilityUserComponent
extends Node
## Gestiona los CONJUNTOS de habilidades (un fragmento = un conjunto), los slots 1-3,
## cooldowns, costes, requisitos, habilidades automáticas y pasivas de estado,
## debilidades reales y el juicio de ritmo de los dominios rítmicos.

signal ability_used(resolution: AbilityResolution, slot: int)
signal ability_rejected(slot: int, reason: StringName)
signal fragment_changed(domain: Domains.Id)

## Fragmentos disponibles, en el orden en que se cicla con Q/E.
@export var unlocked_fragments: Array[Domains.Id] = [
    Domains.Id.NEON_GLITCH, Domains.Id.CIELO_NOCTURNO, Domains.Id.ACUOPOLIS,
    Domains.Id.NATURA_VERTICE, Domains.Id.CENIT_ABYSS, Domains.Id.ASTROPOLIS,
    Domains.Id.TARTARUS, Domains.Id.UMBRA_SANGUINEA,
]

var active_fragment: Domains.Id = Domains.Id.NEON_GLITCH

var _stats: StatsComponent
var _buffs: BuffComponent
var _movement: MovementComponent
var _caster: CharacterBody2D
var _cooldowns: Dictionary[StringName, float] = {}
var _broken_until: Dictionary[StringName, float] = {}
var _energy_depleted: bool = false


func setup(stats: StatsComponent, buffs: BuffComponent, movement: MovementComponent) -> void:
    _stats = stats
    _buffs = buffs
    _movement = movement
    _caster = get_parent() as CharacterBody2D
    if not unlocked_fragments.is_empty():
        active_fragment = unlocked_fragments[0]
    _stats.health_changed.connect(_on_health_changed)
    _stats.energy_changed.connect(_on_energy_changed)
    _stats.damaged.connect(_on_damaged)
    _stats.death_interceptor = _intercept_death
    WorldManager.conductor.measure_started.connect(_on_measure_started)
    WorldManager.domain_changed.connect(_on_domain_changed)
    _enter_fragment(active_fragment, false)


## Borra cooldowns y efectos, y deja puestas las pasivas del fragmento activo.
func reset() -> void:
    _cooldowns.clear()
    _broken_until.clear()
    _energy_depleted = false
    _buffs.clear_all()
    _enter_fragment(active_fragment, false)


# Las pasivas ya puestas cambian de fuerza al cambiar de dominio.
func _on_domain_changed(_previous: Domains.Id, _current: Domains.Id) -> void:
    for ability: AbilityData in get_passive_abilities():
        if ability.trigger == AbilityTypes.Trigger.PASSIVE_STATE and ability.persistent_buff != null:
            _buffs.rescale(ability.persistent_buff, WorldManager.resolve_ability(ability).potency)


func _process(delta: float) -> void:
    for id: StringName in _cooldowns.keys():
        var left: float = _cooldowns[id] - delta
        if left <= 0.0:
            _cooldowns.erase(id)
        else:
            _cooldowns[id] = left


# --- Conjuntos de habilidades (fragmentos) -------------------------------

func switch_fragment(domain: Domains.Id) -> void:
    if domain == active_fragment or not unlocked_fragments.has(domain):
        return
    _leave_fragment(active_fragment)
    active_fragment = domain
    _enter_fragment(domain, true)
    fragment_changed.emit(domain)


func cycle_fragment(step: int) -> void:
    if locked:
        return
    if unlocked_fragments.size() < 2:
        return
    var index: int = unlocked_fragments.find(active_fragment)
    index = posmod(index + step, unlocked_fragments.size())
    switch_fragment(unlocked_fragments[index])


## Al equipar un fragmento se activan sus pasivas de estado (p. ej. Vínculo Malicioso).
## Si VUELVES a él, además se aplica su penalización de entrada (Reserva de Bruto).
func _enter_fragment(domain: Domains.Id, is_return: bool) -> void:
    for ability: AbilityData in get_passive_abilities(domain):
        if ability.trigger != AbilityTypes.Trigger.PASSIVE_STATE:
            continue
        if ability.persistent_buff != null:
            _buffs.apply(ability.persistent_buff, 1.0,
                    WorldManager.resolve_ability(ability).potency)
        if is_return and ability.enter_drawback != null:
            var resolution: AbilityResolution = WorldManager.resolve_ability(ability)
            _buffs.apply(ability.enter_drawback,
                    resolution.drawback_duration_scale, resolution.drawback_intensity)


func _leave_fragment(domain: Domains.Id) -> void:
    for ability: AbilityData in get_passive_abilities(domain):
        if ability.trigger == AbilityTypes.Trigger.PASSIVE_STATE and ability.persistent_buff != null:
            _buffs.clear_buff(ability.persistent_buff.id)


## Habilidades de slot (teclas 1-3) del fragmento indicado (por defecto, el activo).
func get_manual_abilities(domain: Domains.Id = Domains.Id.NONE) -> Array[AbilityData]:
    return _filter(domain, true)


## Habilidades automáticas y pasivas del fragmento indicado.
func get_passive_abilities(domain: Domains.Id = Domains.Id.NONE) -> Array[AbilityData]:
    return _filter(domain, false)


## La demo juega sin cristales: sin poderes, sin pasivas y sin cambiar de fragmento.
var locked: bool = false


func reduce_cooldowns(seconds: float) -> void:
    for id: StringName in _cooldowns.keys():
        _cooldowns[id] = maxf(_cooldowns[id] - seconds, 0.0)


func get_cooldown_remaining(ability_id: StringName) -> float:
    return _cooldowns.get(ability_id, 0.0)


func is_broken(ability: AbilityData) -> bool:
    return _broken_until.get(ability.id, 0.0) > _now()


# --- Uso ---------------------------------------------------------------------

## `judged` es el juicio rítmico de cuando pulsaste; -1 = juzgar ahora.
func try_use(slot: int, judged: int = -1) -> bool:
    var list: Array[AbilityData] = get_manual_abilities()
    if slot < 0 or slot >= list.size():
        ability_rejected.emit(slot, &"empty_slot")
        return false
    var ability: AbilityData = list[slot]

    if _buffs.has_flag(&"fragments_disabled"):
        ability_rejected.emit(slot, &"fragmentos_desactivados")
        return false
    if ability.blocked_if_flag != &"" and _buffs.has_flag(ability.blocked_if_flag):
        ability_rejected.emit(slot, &"ya_activa")
        return false
    if get_cooldown_remaining(ability.id) > 0.0:
        ability_rejected.emit(slot, &"cooldown")
        return false

    var failure: StringName = _requirement_failure(ability)
    if failure != &"":
        ability_rejected.emit(slot, failure)
        return false

    var resolution: AbilityResolution = WorldManager.resolve_ability(ability)
    if not _stats.try_spend_energy(resolution.cost):
        ability_rejected.emit(slot, &"energia")
        return false

    # Dominios rítmicos: la acción se juzga contra el pulso (potencia y cooldown).
    var judgement: RhythmTypes.Judgement = WorldManager.evaluate_action() \
            if judged < 0 else judged as RhythmTypes.Judgement
    resolution.potency *= WorldManager.rules.power_multiplier(judgement)
    resolution.cooldown *= WorldManager.rules.cooldown_multiplier(judgement)
    _apply_body(resolution)

    if resolution.cooldown > 0.0:
        _cooldowns[ability.id] = resolution.cooldown
    _execute(ability, resolution)
    ability_used.emit(resolution, slot)
    return true


func _execute(ability: AbilityData, resolution: AbilityResolution) -> void:
    var ctx := AbilityContext.new()
    ctx.caster = _caster
    ctx.resolution = resolution
    ctx.stats = _stats
    ctx.buffs = _buffs
    ctx.movement = _movement
    ctx.facing = _movement.facing
    ctx.is_broken = is_broken(ability)

    for effect: AbilityEffect in ability.effects:
        if effect != null:
            effect.execute(ctx)

    # Debilidad real: efectos negativos ya escalados por el dominio activo.
    for drawback: BuffData in ability.drawback_buffs:
        if drawback != null:
            _buffs.apply(drawback, resolution.drawback_duration_scale, resolution.drawback_intensity)


# --- Habilidades automáticas ----------------------------------------------

func _on_health_changed(current: float, maximum: float) -> void:
    if maximum <= 0.0 or current <= 0.0 or _buffs.has_flag(&"fragments_disabled"):
        return
    var ratio: float = current / maximum
    for ability: AbilityData in get_passive_abilities():
        if ability.trigger == AbilityTypes.Trigger.ON_LOW_HEALTH \
                and ratio <= ability.trigger_threshold:
            _fire_passive(ability, false)


## Resonancia Oculta: se dispara sola al agotar por completo la energía bajo presión
## (hay enemigos cerca).
func _on_energy_changed(current: float, _maximum: float) -> void:
    if current > 5.0:
        _energy_depleted = false
        return
    if current > 0.5 or _energy_depleted:
        return
    _energy_depleted = true
    if _buffs.has_flag(&"fragments_disabled"):
        return
    for ability: AbilityData in get_passive_abilities():
        if ability.trigger == AbilityTypes.Trigger.ON_ENERGY_DEPLETED \
                and _requirement_failure(ability) == &"":
            _fire_passive(ability, false)


func _on_measure_started(_measure: int) -> void:
    if _buffs.has_flag(&"fragments_disabled"):
        return
    for ability: AbilityData in get_passive_abilities():
        if ability.trigger == AbilityTypes.Trigger.ON_MEASURE:
            _fire_passive(ability, true)


## Un golpe crítico "rompe" las pasivas que lo declaran (Sintonizador Acústico).
func _on_damaged(amount: float) -> void:
    for ability: AbilityData in get_passive_abilities():
        if ability.break_hit_ratio <= 0.0:
            continue
        if amount >= ability.break_hit_ratio * _stats.max_health:
            _broken_until[ability.id] = _now() + ability.break_duration
            if ability.trigger == AbilityTypes.Trigger.ON_MEASURE:
                _fire_passive(ability, true)  # aplica la versión invertida al instante


func _intercept_death() -> bool:
    if _buffs.has_flag(&"fragments_disabled"):
        return false
    for ability: AbilityData in get_passive_abilities():
        if ability.trigger == AbilityTypes.Trigger.ON_LETHAL_HIT and _fire_passive(ability, false):
            return true
    return false


func _fire_passive(ability: AbilityData, silent: bool) -> bool:
    if get_cooldown_remaining(ability.id) > 0.0:
        return false
    var resolution: AbilityResolution = WorldManager.resolve_ability(ability)
    _apply_body(resolution)
    # El cooldown se fija ANTES de ejecutar para evitar re-disparos en cadena.
    if resolution.cooldown > 0.0:
        _cooldowns[ability.id] = resolution.cooldown
    _execute(ability, resolution)
    if not silent:
        ability_used.emit(resolution, -1)
    return true


# --- Utilidades ---------------------------------------------------------------

func _now() -> float:
    return float(Time.get_ticks_msec()) / 1000.0


func _filter(domain: Domains.Id, manual: bool) -> Array[AbilityData]:
    var target: Domains.Id = active_fragment if domain == Domains.Id.NONE else domain
    var result: Array[AbilityData] = []
    if locked:
        return result
    var database: AbilityDatabase = WorldManager.ability_database
    if database == null:
        return result
    for ability: AbilityData in database.get_by_domain(target):
        var is_manual: bool = ability.trigger == AbilityTypes.Trigger.MANUAL
        if is_manual == manual:
            result.append(ability)
    return result


## Devuelve "" si se cumple el requisito; si no, el motivo del rechazo.
func _requirement_failure(ability: AbilityData) -> StringName:
    var origin: Vector2 = _caster.global_position
    match ability.requirement:
        AbilityTypes.Requirement.WALL_NEAR:
            var distance: float = maxf(ability.requirement_value, 24.0)
            for side: float in [-1.0, 1.0]:
                if _caster.test_move(_caster.global_transform, Vector2(side * distance, 0.0)):
                    return &""
            return &"necesita_pared"
        AbilityTypes.Requirement.SCANNED_ENEMY:
            var reach: float = maxf(ability.requirement_value, 300.0)
            for node: Node in get_tree().get_nodes_in_group(&"enemy"):
                var enemy := node as Enemy
                if enemy != null and enemy.is_scanned() \
                        and enemy.global_position.distance_to(origin) <= reach:
                    return &""
            return &"necesita_enemigo_escaneado"
        AbilityTypes.Requirement.ENEMY_NEAR:
            var radius: float = maxf(ability.requirement_value, 200.0)
            for node: Node in get_tree().get_nodes_in_group(&"enemy"):
                var near := node as Node2D
                if near != null and near.global_position.distance_to(origin) <= radius:
                    return &""
            return &"necesita_enemigos_cerca"
        AbilityTypes.Requirement.MECHANICAL_NEAR:
            var mech_reach: float = maxf(ability.requirement_value, 200.0)
            return &"" if EffectInfiltrate.find_target(_caster, mech_reach) != null \
                    else &"necesita_objetivo_mecanico"
        AbilityTypes.Requirement.ANCHOR_NEAR:
            var anchor_reach: float = maxf(ability.requirement_value, 200.0)
            return &"" if EffectGrapple.find_anchor(_caster, _movement.facing, anchor_reach) != null \
                    else &"necesita_punto_de_enganche"
        AbilityTypes.Requirement.OVERDRIVE_ACTIVE:
            return &"" if _buffs.has_flag(&"overdrive") else &"necesita_sobrecarga"
        AbilityTypes.Requirement.ENERGY_LOW:
            var ratio: float = ability.requirement_value if ability.requirement_value > 0.0 else 0.15
            return &"" if _stats.energy <= _stats.max_energy * ratio else &"necesita_energia_baja"
    return &""


## El cuerpo elegido modifica la potencia y el cooldown de todas las habilidades.
func _apply_body(resolution: AbilityResolution) -> void:
    var body: PlayerBodyData = _stats.body
    if body != null:
        resolution.potency *= body.ability_power_mult
        resolution.cooldown *= body.ability_cooldown_mult
