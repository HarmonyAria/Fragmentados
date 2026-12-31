class_name MeleeAttackComponent
extends Node
## Ataque básico cuerpo a cuerpo (J).
## - En dominios rítmicos: combo a tempo, REMATE cada 4 golpes, hit-stop y energía.
## - Armonía Sónica: usa la primera ARMA materializada (con durabilidad muy baja).
## - Mimetismo Genético: la habilidad menor del enemigo copiado sustituye al ataque.
## - Vínculo Malicioso (pasiva Rosa): 3 golpes seguidos al mismo enemigo = estado aleatorio.

signal attacked(hits: int)
signal combo_changed(count: int, finisher: bool)
## Se emite al ejecutar un REMATE (el jugador lo usa para el efecto visual).
signal finisher_hit
signal weapons_changed

const CHAIN_STATUSES: Array[CombatTypes.Status] = [
    CombatTypes.Status.CONFUSED, CombatTypes.Status.SLOW,
    CombatTypes.Status.WEAKENED, CombatTypes.Status.DRAIN,
]
const MAX_WEAPONS: int = 5

@export var base_damage: float = 12.0
@export var reach: float = 60.0
@export var vertical_reach: float = 44.0
@export var cooldown: float = 0.35
@export var chain_hits_required: int = 3
@export var chain_miss_penalty: float = 3.0

@export_group("Combo rítmico")
@export var combo_step_bonus: float = 0.15
@export var finisher_every: int = 4
@export var finisher_damage_mult: float = 2.2
@export var finisher_reach_mult: float = 1.5

var stats: StatsComponent
var buffs: BuffComponent
var movement: MovementComponent
var combo: int = 0
## Armas sónicas materializadas (la primera es la que se usa).
var weapons: Array[SonicWeapon] = []
## Habilidad menor copiada por el Mimetismo: &"embestida", &"aplastar" o &"disparo".
var mimic_kind: StringName = &""

var _cooldown_left: float = 0.0
var _combo_left: float = 0.0
var _hit_stop_active: bool = false
var _chain_target: Enemy
var _chain_count: int = 0


func _process(delta: float) -> void:
    _cooldown_left = maxf(_cooldown_left - delta, 0.0)
    if combo > 0:
        _combo_left -= delta
        if _combo_left <= 0.0:
            _set_combo(0, false)
    if mimic_kind != &"" and not buffs.has_flag(&"mimic"):
        mimic_kind = &""
    style = maxf(style - delta * 9.0, 0.0)
    if _queued:
        _queued_left -= delta
        if _queued_left <= 0.0:
            _queued = false
        _try_release()
    if _beat_hit_at >= 0.0 and WorldManager.conductor.get_time() > _beat_hit_at + 0.2:
        _beat_hit_at = -1.0


# --- Armas sónicas ---------------------------------------------------------------

func grant_weapons(list: Array[SonicWeapon]) -> void:
    for weapon: SonicWeapon in list:
        weapons.append(weapon)
    while weapons.size() > MAX_WEAPONS:
        weapons.pop_front()
    weapons_changed.emit()


func get_weapon_summary() -> String:
    var parts: PackedStringArray = PackedStringArray()
    for weapon: SonicWeapon in weapons:
        parts.append("%s x%d" % [weapon.display_name, weapon.durability])
    return " · ".join(parts)


# --- Ataque ----------------------------------------------------------------------------
# J = ligero, L = fuerte. Tres ligeros y un cuarto rematan; el fuerte cambia según lo anterior.
# En dominios rítmicos el golpe SIEMPRE sale en el pulso (estilo Hi-Fi Rush).

const RANKS: Array[String] = ["", "D", "C", "B", "A", "S"]
const BUFFER: float = 0.25  # una pulsación adelantada no se pierde

var style: float = 0.0  # 0 a 100; define el rango
var _queued: bool = false
var _queued_heavy: bool = false
var _queued_slot: int = -1  # >= 0 si lo que espera el pulso es un poder
var _last_move: StringName = &""
var _queued_left: float = 0.0
var _queued_beat: int = -1
var _judgement: RhythmTypes.Judgement = RhythmTypes.Judgement.NONE
var _beat_hit_at: float = -1.0  # instante (reloj del compás) del golpe extra
var _last_heavy: bool = false
var _caster: CharacterBody2D


func rank() -> String:
    return RANKS[clampi(ceili(style / 20.0), 0, 5)]


## Se llama al pulsar J o L.
func press(caster: CharacterBody2D, heavy: bool) -> void:
    _caster = caster
    var conductor: RhythmConductor = WorldManager.conductor
    if _beat_hit_at >= 0.0 and absf(conductor.get_time() - _beat_hit_at) <= conductor.good_window:
        _beat_hit()
        return
    _queued_slot = -1
    _queue(heavy)


## Teclas 1-3. En dominios rítmicos el poder también sale en el pulso.
func press_power(caster: CharacterBody2D, slot: int) -> void:
    _caster = caster
    if not WorldManager.rules.uses_combo():
        _cast(slot, -1)
        return
    _queued_slot = slot
    _queue(false)


func _queue(heavy: bool) -> void:
    var conductor: RhythmConductor = WorldManager.conductor
    _queued = true
    _queued_heavy = heavy
    _queued_left = BUFFER
    _queued_beat = -1
    _judgement = WorldManager.evaluate_action()
    if WorldManager.rules.uses_combo():
        # Si vas un pelín tarde sale ya; si no, espera al siguiente pulso.
        var beat: int = int(conductor.get_time() / conductor.beat_duration())
        _queued_beat = beat if conductor.get_phase() <= conductor.good_window else beat + 1
        _queued_left = conductor.beat_duration() * 2.0
    _try_release()


func _try_release() -> void:
    if not _queued or (_queued_slot < 0 and _cooldown_left > 0.0):
        return
    var conductor: RhythmConductor = WorldManager.conductor
    if _queued_beat >= 0 and int(conductor.get_time() / conductor.beat_duration()) < _queued_beat:
        return
    _queued = false
    if _queued_slot >= 0:
        _cast(_queued_slot, _judgement)
    else:
        _strike(_caster, _queued_heavy, _judgement)


## Lanza un poder como parte del combo: apunta solo, no corta la cadena y puedes atacar enseguida.
func _cast(slot: int, judgement: int) -> void:
    var target: Enemy = _nearest(_caster, 320.0)
    if target != null:
        movement.facing = 1.0 if target.global_position.x >= _caster.global_position.x else -1.0
    var user: AbilityUserComponent = (get_parent() as PlayerCharacter).abilities
    if judgement >= 0:
        _judgement = judgement as RhythmTypes.Judgement
    if user.try_use(slot, judgement):
        _cooldown_left = 0.0
        if combo > 0:
            _set_combo(combo, false)


## Todo el daño del jugador pasa por aquí (golpes y poderes): número, aturdimiento y rango.
func on_hit(enemy: Enemy, amount: float, move: StringName) -> void:
    enemy.stagger(0.25)
    _number(enemy, amount, _judgement)
    var gain: float = 15.0 if move != _last_move else 6.0  # variar sube más
    style = minf(style + gain, 100.0)
    _last_move = move


func _strike(caster: CharacterBody2D, heavy: bool, judgement: RhythmTypes.Judgement) -> void:
    var rhythm: bool = WorldManager.rules.uses_combo()
    var haste: float = 0.55 if buffs.has_flag(&"overdrive") else 1.0
    var heft: float = 1.7 if heavy or mimic_kind == &"aplastar" else 1.0
    _cooldown_left = cooldown * 0.8 * haste * heft

    var lights: int = 0 if _last_heavy else combo
    _set_combo(lights + 1, false)
    var finisher: bool = heavy or combo >= finisher_every
    var slam: bool = heavy and not caster.is_on_floor()
    var launcher: bool = heavy and not slam and lights == 2

    var weapon: SonicWeapon = weapons[0] if not weapons.is_empty() else null
    var attack_reach: float = reach * (finisher_reach_mult if finisher else 1.15)
    if weapon != null:
        attack_reach *= weapon.reach_mult
    if mimic_kind == &"embestida":
        attack_reach *= 1.3

    # Apunta solo: si hay alguien cerca, te giras y avanzas hacia él.
    var target: Enemy = _nearest(caster, attack_reach + 70.0)
    if target != null:
        movement.facing = 1.0 if target.global_position.x >= caster.global_position.x else -1.0
    var facing: float = movement.facing
    if target != null and absf(target.global_position.x - caster.global_position.x) > 36.0:
        caster.velocity.x = facing * 340.0
    if slam:
        caster.velocity.y = 700.0

    var hits: Array[Enemy] = []
    if mimic_kind != &"disparo":
        for node: Node in caster.get_tree().get_nodes_in_group(&"enemy"):
            var enemy := node as Enemy
            if enemy == null:
                continue
            var offset: Vector2 = enemy.global_position - caster.global_position
            var around: bool = slam or (heavy and lights == 0)  # golpe en área
            if (around or offset.x * facing >= -12.0) and absf(offset.x) <= attack_reach + 20.0 \
                    and absf(offset.y) <= vertical_reach * (2.0 if finisher else 1.2):
                hits.append(enemy)

    var damage: float = base_damage * stats.get_basic_attack_mult() * _synergy_mult()
    damage *= WorldManager.rules.power_multiplier(judgement)
    damage *= 1.0 + combo_step_bonus * float(combo - 1)
    if finisher:
        damage *= finisher_damage_mult * (1.2 if heavy else 1.0)
    if buffs.has_flag(&"frenzy"):
        damage *= 1.4 + minf(stats.recent_damage / 40.0, 2.6)  # +40% base: sirve aunque no te hayan pegado
    if weapon != null:
        damage *= weapon.damage_mult
    match mimic_kind:
        &"embestida":
            damage *= 1.6
            caster.velocity.x = facing * 520.0
        &"aplastar":
            damage *= 2.6

    var push: float = weapon.knockback if weapon != null else 90.0
    for enemy: Enemy in hits:
        enemy.take_damage(damage, caster, &"fuerte" if heavy else &"ligero")
        enemy.stagger(0.55 if finisher else 0.3)
        var side: float = signf(enemy.global_position.x - caster.global_position.x)
        if launcher:
            enemy.apply_knockback(Vector2(0.0, -460.0))
        elif finisher:
            enemy.apply_knockback(Vector2((side if side != 0.0 else facing) * 420.0, -220.0))
        else:
            enemy.apply_knockback(Vector2(facing * push, 0.0))

    if mimic_kind == &"disparo":
        _fire_mimic_shot(caster, facing, damage)
    if weapon != null and not hits.is_empty():
        _wear_weapon(weapon, judgement)
    if not hits.is_empty():
        # Golpear acelera la recarga de los poderes.
        (get_parent() as PlayerCharacter).abilities.reduce_cooldowns(1.5 if finisher else 0.5)
        stats.gain_energy(1.0 + style / 25.0)
        _hit_stop(0.09 if finisher else 0.035)
        if rhythm and finisher:
            _offer_beat_hit(caster)
    if finisher:
        finisher_hit.emit()

    _update_chain(hits)
    _spawn_swing(caster, facing, attack_reach, finisher)
    attacked.emit(hits.size())
    _last_heavy = heavy
    if finisher:
        combo = 0
        _last_heavy = false
    combo_changed.emit(combo, finisher)


## Pelear donde tu cristal tiene sinergia pega más; donde está castigado, menos.
func _synergy_mult() -> float:
    var fragment: int = (get_parent() as PlayerCharacter).abilities.active_fragment
    match AbilityResolver.get_relation(fragment as Domains.Id, WorldManager.current_domain):
        Domains.Relation.HOME, Domains.Relation.SYNERGY:
            return 1.2
        Domains.Relation.PENALTY:
            return 0.85
    return 1.0


func _nearest(caster: Node2D, radius: float) -> Enemy:
    var best: Enemy = null
    for node: Node in caster.get_tree().get_nodes_in_group(&"enemy"):
        var offset: Vector2 = (node as Node2D).global_position - caster.global_position
        if absf(offset.y) <= vertical_reach * 2.0 and offset.length() < radius:
            best = node as Enemy
            radius = offset.length()
    return best


func _number(enemy: Enemy, amount: float, judgement: RhythmTypes.Judgement) -> void:
    var label := Label.new()
    var perfect: bool = judgement == RhythmTypes.Judgement.PERFECT
    label.text = "%d%s" % [roundi(amount), "!" if perfect else ""]
    label.modulate = Color("ffd24d") if perfect else Color.WHITE
    enemy.get_parent().add_child(label)
    label.global_position = enemy.global_position + Vector2(randf_range(-18.0, 4.0), -46.0)
    var tween: Tween = label.create_tween()
    tween.tween_property(label, "position:y", label.position.y - 28.0, 0.45)
    tween.parallel().tween_property(label, "modulate:a", 0.0, 0.45)
    tween.tween_callback(label.queue_free)


## Tras un remate en Acuópolis: un anillo se cierra; pulsa justo en ese pulso para el GOLPE FINAL.
func _offer_beat_hit(caster: Node2D) -> void:
    var conductor: RhythmConductor = WorldManager.conductor
    var beat: float = conductor.beat_duration()
    _beat_hit_at = (floorf(conductor.get_time() / beat + 0.5) + 2.0) * beat
    var ring := BeatPrompt.new()
    ring.until = _beat_hit_at
    caster.add_child(ring)


func _beat_hit() -> void:
    _beat_hit_at = -1.0
    var damage: float = base_damage * 4.0 * stats.get_basic_attack_mult() * _synergy_mult()
    for node: Node in _caster.get_tree().get_nodes_in_group(&"enemy"):
        var enemy := node as Enemy
        if enemy != null and enemy.global_position.distance_to(_caster.global_position) <= 170.0:
            enemy.take_damage(damage, _caster)
            enemy.stagger(1.0)
    style = 100.0
    var wave := ShockRing.new()
    wave.radius_max = 170.0
    wave.color = Color("5fd0ff")
    _caster.get_parent().add_child(wave)
    wave.global_position = _caster.global_position
    _hit_stop(0.14)
    finisher_hit.emit()


class BeatPrompt extends Node2D:
    var until: float = 0.0

    func _process(_delta: float) -> void:
        if WorldManager.conductor.get_time() > until + 0.2:
            queue_free()
        queue_redraw()

    func _draw() -> void:
        var left: float = maxf(until - WorldManager.conductor.get_time(), 0.0)
        draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 32, Color.WHITE, 2.0, true)
        draw_arc(Vector2.ZERO, 30.0 + left * 60.0, 0.0, TAU, 32, Color("5fd0ff"), 4.0, true)


## Cada golpe con un arma la desgasta (durabilidad extremadamente baja).
## Un golpe PERFECTO a tempo no gasta durabilidad.
func _wear_weapon(weapon: SonicWeapon, judgement: RhythmTypes.Judgement) -> void:
    if judgement == RhythmTypes.Judgement.PERFECT:
        return
    weapon.durability -= 1
    if weapon.durability <= 0:
        weapons.erase(weapon)  # se desintegra
        weapons_changed.emit()


func _fire_mimic_shot(caster: CharacterBody2D, facing: float, damage: float) -> void:
    var projectile := Projectile.new()
    projectile.team = &"player"
    projectile.direction = Vector2(facing, 0.0)
    projectile.speed = 520.0
    projectile.max_distance = 340.0
    projectile.damage = damage * 0.9
    projectile.hit_radius = 8.0
    projectile.color = Color("ffb347")
    projectile.source = caster
    caster.get_parent().add_child(projectile)
    projectile.global_position = caster.global_position + Vector2(facing * 18.0, -4.0)


# --- Combo -------------------------------------------------------------------------

func _set_combo(value: int, finisher: bool) -> void:
    combo = value
    if combo > 0:
        _combo_left = maxf(WorldManager.conductor.beat_duration() * 2.2, 0.9)
    combo_changed.emit(combo, finisher)


## Congela el juego una fracción de segundo para dar peso al impacto.
func _hit_stop(seconds: float) -> void:
    if _hit_stop_active or Engine.time_scale < 0.99:  # no pisar la ralentización de la ruleta
        return
    _hit_stop_active = true
    Engine.time_scale = 0.05
    await get_tree().create_timer(seconds, true, false, true).timeout
    Engine.time_scale = 1.0
    _hit_stop_active = false


# --- Vínculo Malicioso (pasiva Rosa) ------------------------------------------------

func _update_chain(hits: Array[Enemy]) -> void:
    if not buffs.has_flag(&"chain_bond"):
        _chain_count = 0
        _chain_target = null
        return
    if hits.is_empty():
        _chain_count = 0
        _chain_target = null
        stats.lose_health(chain_miss_penalty, false)  # retroceso de daño mental por fallar
        return
    var primary: Enemy = hits[0]
    if is_instance_valid(_chain_target) and primary == _chain_target:
        _chain_count += 1
    else:
        _chain_target = primary
        _chain_count = 1
    if _chain_count >= chain_hits_required:
        var status: CombatTypes.Status = CHAIN_STATUSES.pick_random()
        var bond: AbilityData = WorldManager.get_ability(&"vinculo_malicioso")
        primary.apply_status(status, 4.0 * WorldManager.resolve_ability(bond).potency, 1.0)
        _chain_count = 0


func _spawn_swing(caster: Node2D, facing: float, attack_reach: float, finisher: bool) -> void:
    var half_height: float = 26.0 if finisher else 18.0
    var swing := Polygon2D.new()
    swing.polygon = PackedVector2Array([
        Vector2(10.0 * facing, -half_height), Vector2(attack_reach * facing, -half_height * 0.33),
        Vector2(attack_reach * facing, half_height * 0.33), Vector2(10.0 * facing, half_height),
    ])
    swing.color = Color(1.0, 0.85, 0.3, 0.7) if finisher else Color(1.0, 1.0, 1.0, 0.55)
    caster.add_child(swing)
    var tween: Tween = swing.create_tween()
    tween.tween_property(swing, "modulate:a", 0.0, 0.12)
    tween.tween_callback(swing.queue_free)
