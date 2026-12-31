class_name StatsComponent
extends Node
## Vida, energía y estadísticas efectivas (maldición del dominio + buffs activos).

signal health_changed(current: float, maximum: float)
signal energy_changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

@export var max_health: float = 100.0
@export var max_energy: float = 100.0
@export var base_move_speed: float = 220.0
@export var base_jump_velocity: float = -430.0
@export var base_health_regen: float = 1.5
@export var base_energy_regen: float = 8.0

var health: float = 0.0
var energy: float = 0.0
var curse: CurseModifiers = CurseModifiers.new()
var buffs: BuffComponent
## Cuerpo elegido (lo fija BodyComponent).
var body: PlayerBodyData
## Daño recibido recientemente (decae solo). Lo usa Frenesí Híbrido.
var recent_damage: float = 0.0
## Si devuelve true, el golpe mortal se cancela (Retorno Residual).
var death_interceptor: Callable = Callable()

var _dead: bool = false


func _ready() -> void:
    health = max_health
    energy = max_energy
    WorldManager.curse_modifiers_changed.connect(_on_curse_changed)
    _on_curse_changed(WorldManager.get_active_curse())
    health_changed.emit(health, max_health)
    energy_changed.emit(energy, max_energy)


func _process(delta: float) -> void:
    if _dead:
        return
    recent_damage = maxf(recent_damage - 8.0 * delta, 0.0)

    var health_regen_mult: float = curse.regen_mult
    var energy_regen_mult: float = 1.0
    if buffs != null:
        health_regen_mult *= buffs.regen_mult
        energy_regen_mult = buffs.energy_regen_mult

    if health < max_health and health_regen_mult > 0.0:
        _set_health(health + base_health_regen * health_regen_mult * delta)
    if energy < max_energy and energy_regen_mult > 0.0 \
            and (buffs == null or buffs.energy_drain_per_sec <= 0.0):
        _set_energy(energy + base_energy_regen * energy_regen_mult * delta)


# --- Estadísticas efectivas ---------------------------------------------

func get_move_speed() -> float:
    var mult: float = buffs.move_speed_mult if buffs != null else 1.0
    var body_mult: float = body.move_speed_mult if body != null else 1.0
    return base_move_speed * curse.move_speed_mult * mult * body_mult


func get_jump_velocity() -> float:
    var body_mult: float = body.jump_mult if body != null else 1.0
    return base_jump_velocity * body_mult


func get_input_chaos() -> float:
    return curse.input_chaos


## Multiplicador del ataque básico cuerpo a cuerpo.
func get_basic_attack_mult() -> float:
    var mult: float = buffs.damage_dealt_mult if buffs != null else 1.0
    var body_mult: float = body.melee_damage_mult if body != null else 1.0
    return curse.melee_damage_mult * mult * body_mult


# --- Acciones -------------------------------------------------------------

func take_damage(amount: float, direction_mult: float = 1.0) -> void:
    if _dead or amount <= 0.0:
        return
    var buff_mult: float = buffs.damage_taken_mult if buffs != null else 1.0
    var body_taken: float = body.damage_taken_mult if body != null else 1.0
    var taken: float = amount * curse.damage_taken_mult * buff_mult * direction_mult * body_taken
    recent_damage += taken
    damaged.emit(taken)

    var new_health: float = health - taken
    if new_health <= 0.0:
        if death_interceptor.is_valid():
            var saved: bool = death_interceptor.call() as bool
            if saved:
                return
        _set_health(0.0)
        _dead = true
        died.emit()
        return
    _set_health(new_health)


## Pérdida directa de vida (costes de habilidades). Ignora multiplicadores.
func lose_health(amount: float, can_kill: bool) -> void:
    if _dead or amount <= 0.0:
        return
    var lowest: float = 0.0 if can_kill else 1.0
    _set_health(maxf(health - amount, lowest))
    if health <= 0.0:
        _dead = true
        died.emit()


func set_health(value: float) -> void:
    _set_health(value)


func heal(amount: float) -> void:
    if not _dead:
        _set_health(health + amount)


func gain_energy(amount: float) -> void:
    if not _dead:
        _set_energy(energy + amount)


func drain_energy(amount: float) -> void:
    _set_energy(energy - amount)


func try_spend_energy(amount: float) -> bool:
    if amount <= 0.0:
        return true
    if energy < amount:
        return false
    _set_energy(energy - amount)
    return true


func reset() -> void:
    _dead = false
    recent_damage = 0.0
    _set_health(max_health)
    _set_energy(max_energy)


func _set_health(value: float) -> void:
    health = clampf(value, 0.0, max_health)
    health_changed.emit(health, max_health)


func _set_energy(value: float) -> void:
    energy = clampf(value, 0.0, max_energy)
    energy_changed.emit(energy, max_energy)


func _on_curse_changed(modifiers: CurseModifiers) -> void:
    curse = modifiers
