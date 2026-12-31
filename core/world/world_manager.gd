extends Node
## AUTOLOAD: registrar como "WorldManager". NO le pongas class_name.
## Sabe en qué dominio estamos, aplica la maldición, las reglas propias del dominio
## (ritmo en Acuópolis...) y resuelve habilidades.

signal domain_changed(previous: Domains.Id, current: Domains.Id)
signal curse_modifiers_changed(modifiers: CurseModifiers)
## El jugador hizo una acción y el dominio la juzgó (solo dominios rítmicos).
signal action_judged(judgement: RhythmTypes.Judgement)
## Pide un temblor de cámara (lo atiende el CameraShaker del jugador).
signal camera_shake_requested(strength: float, seconds: float)

const ABILITY_DB_PATH: String = "res://data/abilities/ability_database.tres"
## false = usa el catálogo en código (ArsenalCatalog), que ya trae los efectos reales.
const USE_TRES_DATABASE: bool = false
## 0.0 = sin inmunidad, 1.0 = inmune total. El protagonista es parcialmente inmune.
const PROTAGONIST_IMMUNITY: float = 0.4
## Tempo del reloj de ritmo fuera de los dominios rítmicos.
const AMBIENT_BPM: float = 80.0

var current_domain: Domains.Id = Domains.Id.NONE
var ability_database: AbilityDatabase
var conductor: RhythmConductor
## Reglas de jugabilidad del dominio activo (Strategy).
var rules: DomainRules = DomainRules.new()

var _domains: Dictionary[Domains.Id, DomainData] = {}
var _active_curse: CurseModifiers = CurseModifiers.new()
# Zonas de dominio que el jugador ocupa ahora, en orden de entrada (la última manda).
var _zone_stack: Array[int] = []
var _zone_domains: Dictionary[int, Domains.Id] = {}
var _zone_refresh_pending: bool = false


func _ready() -> void:
    conductor = RhythmConductor.new()
    conductor.name = "RhythmConductor"
    add_child(conductor)
    conductor.start(AMBIENT_BPM)

    for data: DomainData in DomainDefaults.build_all():
        _domains[data.id] = data

    if USE_TRES_DATABASE and ResourceLoader.exists(ABILITY_DB_PATH):
        ability_database = load(ABILITY_DB_PATH) as AbilityDatabase
    else:
        ability_database = ArsenalCatalog.build_database()


# --- Dominios -----------------------------------------------------------

func enter_domain(new_domain: Domains.Id) -> void:
    if new_domain == current_domain:
        return
    var previous: Domains.Id = current_domain
    rules.on_exit(conductor)
    current_domain = new_domain
    rules = DomainRulesRegistry.create(new_domain)
    rules.on_enter(conductor)
    _rebuild_curse()
    domain_changed.emit(previous, current_domain)
    curse_modifiers_changed.emit(_active_curse)


## Las llaman las DomainZone. El dominio activo es el de la última zona ocupada; si no
## ocupas ninguna, no hay dominio (sin maldición ni reglas rítmicas). Zonas solapadas
## funcionan como capas: al salir de la interior vuelves al dominio de la exterior.
func zone_entered(zone_id: int, domain: Domains.Id) -> void:
    _zone_domains[zone_id] = domain
    _zone_stack.erase(zone_id)
    _zone_stack.append(zone_id)
    _queue_zone_refresh()


func zone_exited(zone_id: int) -> void:
    _zone_stack.erase(zone_id)
    _zone_domains.erase(zone_id)
    _queue_zone_refresh()


# Se aplica al final del frame: así, al cruzar de una zona a otra, no se pasa por "sin dominio".
func _queue_zone_refresh() -> void:
    if _zone_refresh_pending:
        return
    _zone_refresh_pending = true
    call_deferred(&"_apply_zone_domain")


func _apply_zone_domain() -> void:
    _zone_refresh_pending = false
    var domain: Domains.Id = Domains.Id.NONE
    if not _zone_stack.is_empty():
        domain = _zone_domains.get(_zone_stack.back(), Domains.Id.NONE)
    enter_domain(domain)


func get_domain_data(id: Domains.Id) -> DomainData:
    return _domains.get(id, null) as DomainData


func get_current_domain_data() -> DomainData:
    return get_domain_data(current_domain)


func get_all_domains() -> Array[DomainData]:
    var result: Array[DomainData] = []
    for data: DomainData in _domains.values():
        result.append(data)
    return result


func get_active_curse() -> CurseModifiers:
    return _active_curse


func _rebuild_curse() -> void:
    var data: DomainData = get_current_domain_data()
    if data == null or data.curse == null:
        _active_curse = CurseModifiers.new()
    else:
        _active_curse = data.curse.scaled(1.0 - PROTAGONIST_IMMUNITY)


# --- Cámara ---------------------------------------------------------------

## fuerza en píxeles de desplazamiento (3 = leve, 8 = fuerte, 16 = brutal).
func shake_camera(strength: float, seconds: float) -> void:
    camera_shake_requested.emit(strength, seconds)


# --- Ritmo ----------------------------------------------------------------

## Juzga una acción del jugador según las reglas del dominio actual.
func evaluate_action() -> RhythmTypes.Judgement:
    var judgement: RhythmTypes.Judgement = rules.judge_action(conductor)
    if judgement != RhythmTypes.Judgement.NONE:
        action_judged.emit(judgement)
    return judgement


# --- Habilidades --------------------------------------------------------

func get_ability(id: StringName) -> AbilityData:
    if ability_database == null:
        return null
    return ability_database.get_ability(id)


## Calcula cómo se comporta `ability` en el dominio ACTUAL.
func resolve_ability(ability: AbilityData) -> AbilityResolution:
    return AbilityResolver.resolve(ability, current_domain, _active_curse)


## Igual, pero para un dominio arbitrario (UI de previsualización, tooltips...).
func preview_ability(ability: AbilityData, domain: Domains.Id) -> AbilityResolution:
    var data: DomainData = get_domain_data(domain)
    var curse: CurseModifiers = null
    if data != null and data.curse != null:
        curse = data.curse.scaled(1.0 - PROTAGONIST_IMMUNITY)
    return AbilityResolver.resolve(ability, domain, curse)
