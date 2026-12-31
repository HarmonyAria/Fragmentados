class_name PlayerCharacter
extends CharacterBody2D
## Ensambla los componentes. Crea por código los que falten (Buff y Melee),
## así no tienes que tocar la escena. Incluye el PARRY a tempo (tecla K).

signal parried(judgement: RhythmTypes.Judgement)

const SLOT_ACTIONS: Array[StringName] = [&"ability_1", &"ability_2", &"ability_3"]

## Un parry vale si lo pulsas hasta este tiempo (s) antes de que conecte el golpe.
const PARRY_REACTION: float = 0.28
## Tras pulsar parry no puedes volver a pulsarlo durante este tiempo (evita machacar).
const PARRY_LOCKOUT: float = 0.7
const PERFECT_STUN: float = 2.5
const GOOD_STUN: float = 1.3

## Cuerpo de cada cristal, en el orden de Domains.Id (0 ágil, 1 neutral, 2 robusto, 3 canalizador).
const BODY_BY_FRAGMENT: Array[int] = [0, 0, 1, 1, 0, 3, 2, 3]
## Color del destello al usar una habilidad, según la relación con el dominio activo.
const RELATION_COLORS: Dictionary = {
	Domains.Relation.HOME: Color("7fd6ff"),
	Domains.Relation.SYNERGY: Color("5dff7a"),
	Domains.Relation.PENALTY: Color("ff4d4d"),
	Domains.Relation.CONTESTED: Color("ffe14d"),
	Domains.Relation.NEUTRAL: Color("ffffff"),
}

@onready var stats: StatsComponent = $StatsComponent
@onready var movement: MovementComponent = $MovementComponent
@onready var abilities: AbilityUserComponent = $AbilityUserComponent
@onready var body_visual: Polygon2D = $Body
@onready var camera: Camera2D = $Camera2D

var buffs: BuffComponent
var melee: MeleeAttackComponent
var body_comp: BodyComponent

var _spawn_position: Vector2 = Vector2.ZERO
var _base_zoom: Vector2 = Vector2.ONE
var _smooth_zoom: Vector2 = Vector2.ONE
var _nose: Polygon2D
var _parry_time: float = -100.0
var _parry_judgement: RhythmTypes.Judgement = RhythmTypes.Judgement.NONE
var _parry_lock_until: float = 0.0


func _ready() -> void:
	InputSetup.ensure_actions()
	add_to_group(&"player")
	_spawn_position = global_position
	_base_zoom = camera.zoom
	_smooth_zoom = camera.zoom

	buffs = get_node_or_null("BuffComponent") as BuffComponent
	if buffs == null:
		buffs = BuffComponent.new()
		buffs.name = "BuffComponent"
		add_child(buffs)
	melee = get_node_or_null("MeleeAttackComponent") as MeleeAttackComponent
	if melee == null:
		melee = MeleeAttackComponent.new()
		melee.name = "MeleeAttackComponent"
		add_child(melee)
	body_comp = get_node_or_null("BodyComponent") as BodyComponent
	if body_comp == null:
		body_comp = BodyComponent.new()
		body_comp.name = "BodyComponent"
		add_child(body_comp)
	if get_node_or_null("CameraShaker") == null:
		var shaker := CameraShaker.new()
		shaker.name = "CameraShaker"
		add_child(shaker)
	if get_node_or_null("PowerWheel") == null:
		var wheel := PowerWheel.new()
		wheel.name = "PowerWheel"
		add_child(wheel)

	# Inyección de dependencias
	buffs.stats = stats
	stats.buffs = buffs
	movement.stats = stats
	movement.buffs = buffs
	melee.stats = stats
	melee.buffs = buffs
	melee.movement = movement
	_nose = Polygon2D.new()
	_nose.polygon = PackedVector2Array([
		Vector2(-3, -14), Vector2(3, -14), Vector2(3, -7), Vector2(-3, -7),
	])
	_nose.color = Color(0.1, 0.1, 0.15)
	add_child(_nose)

	abilities.setup(stats, buffs, movement)
	body_comp.setup(self)
	body_comp.select(BODY_BY_FRAGMENT[abilities.active_fragment])
	abilities.fragment_changed.connect(_on_fragment_changed)
	var visual := PlayerVisual.new()
	visual.name = "PlayerVisual"
	add_child(visual)
	visual.setup(self)
	SaveManager.apply_loaded_state(self)  # si vienes de "Continuar", restaura la partida

	abilities.ability_used.connect(_on_ability_used)
	abilities.ability_rejected.connect(_on_ability_rejected)
	buffs.buffs_changed.connect(_on_buffs_changed)
	movement.jumped.connect(_on_jumped)
	melee.finisher_hit.connect(_on_finisher)
	stats.damaged.connect(_on_damaged)
	stats.died.connect(_on_died)
	WorldManager.domain_changed.connect(_on_domain_changed)
	_on_domain_changed(Domains.Id.NONE, WorldManager.current_domain)


func _physics_process(delta: float) -> void:
	movement.physics_step(self, delta)

	if Input.is_action_just_pressed(&"attack"):
		melee.press(self, false)
	if Input.is_action_just_pressed(&"heavy"):
		melee.press(self, true)
	if Input.is_action_just_pressed(&"parry"):
		_try_parry()
	if Input.is_action_just_pressed(&"fragment_prev"):
		abilities.cycle_fragment(-1)
	if Input.is_action_just_pressed(&"fragment_next"):
		abilities.cycle_fragment(1)
	for slot in SLOT_ACTIONS.size():
		if Input.is_action_just_pressed(SLOT_ACTIONS[slot]):
			melee.press_power(self, slot)
	if Input.is_action_just_pressed(&"debug_damage"):
		stats.take_damage(10.0)


func _process(delta: float) -> void:
	# Visión: la maldición del dominio y los buffs alejan o acercan la cámara.
	var vision: float = clampf(stats.curse.vision_mult * buffs.vision_mult, 0.4, 1.5)
	_smooth_zoom = _smooth_zoom.lerp(_base_zoom / vision, clampf(6.0 * delta, 0.0, 1.0))
	# En dominios rítmicos la cámara "rebota" en cada pulso.
	var bump: float = 0.0
	if WorldManager.rules.uses_rhythm_hud():
		bump = 0.025 * exp(-WorldManager.conductor.get_phase() * 10.0)
	camera.zoom = _smooth_zoom * (1.0 + bump)
	_nose.position.x = movement.facing * 9.0


# --- API para enemigos y proyectiles -------------------------------------------

func is_stealthed() -> bool:
	return buffs.has_flag(&"stealth")


func break_stealth() -> void:
	buffs.clear_flag(&"stealth")


## Recibir un golpe. Devuelve los segundos que debe quedar aturdido el atacante
## si el golpe fue PARADO (0.0 = no hubo parry).
func take_hit(amount: float, from_position: Vector2, is_ranged: bool = false,
		attacker_domain: Domains.Id = Domains.Id.NONE) -> float:
	if movement.dash_left > 0.0:
		return 0.0  # esquivado
	if _parry_judgement != RhythmTypes.Judgement.NONE \
			and _now() - _parry_time <= PARRY_REACTION:
		var judgement: RhythmTypes.Judgement = _parry_judgement
		_parry_judgement = RhythmTypes.Judgement.NONE
		_on_parry_success(judgement)
		return PERFECT_STUN if judgement == RhythmTypes.Judgement.PERFECT else GOOD_STUN

	var side: float = signf(from_position.x - global_position.x)
	var from_front: bool = side == 0.0 or side == movement.facing
	if is_ranged and from_front and buffs.has_flag(&"shield_front"):
		_flash(Color("ffb347"), 0.25)  # bloqueado por el escudo
		return 0.0
	var direction_mult: float = buffs.front_taken_mult if from_front else buffs.back_taken_mult
	stats.take_damage(amount, direction_mult * _fragment_weakness_mult(attacker_domain))
	return 0.0


# --- Parry -------------------------------------------------------------------------

func _try_parry() -> void:
	if not WorldManager.rules.allows_parry():
		return
	var now: float = _now()
	if now < _parry_lock_until:
		return
	_parry_lock_until = now + PARRY_LOCKOUT

	var judgement: RhythmTypes.Judgement = WorldManager.conductor.judge()
	if judgement == RhythmTypes.Judgement.MISS:
		_parry_judgement = RhythmTypes.Judgement.NONE
		WorldManager.action_judged.emit(RhythmTypes.Judgement.MISS)
		return
	_parry_time = now
	_parry_judgement = judgement
	_flash(Color("8fe3ff"), 0.2)
	_spawn_ring(34.0, Color("8fe3ff"))


func _on_parry_success(judgement: RhythmTypes.Judgement) -> void:
	var perfect: bool = judgement == RhythmTypes.Judgement.PERFECT
	stats.gain_energy(20.0 if perfect else 10.0)
	WorldManager.action_judged.emit(judgement)
	_flash(Color("ffd24d") if perfect else Color("8fe3ff"), 0.35)
	_spawn_ring(70.0 if perfect else 52.0, Color("ffd24d") if perfect else Color("8fe3ff"))
	parried.emit(judgement)


# --- Utilidades -----------------------------------------------------------------------

func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _spawn_ring(radius: float, color: Color) -> void:
	var ring := ShockRing.new()
	ring.radius_max = radius
	ring.color = color
	get_parent().add_child(ring)
	ring.global_position = global_position


func _flash(color: Color, seconds: float = 0.4) -> void:
	body_visual.modulate = color
	var tween: Tween = create_tween()
	tween.tween_property(body_visual, "modulate", Color.WHITE, seconds)


# --- Reacciones -------------------------------------------------------------------

func _on_fragment_changed(fragment: Domains.Id) -> void:
	body_comp.select(BODY_BY_FRAGMENT[fragment])


func _on_ability_used(resolution: AbilityResolution, _slot: int) -> void:
	var flash: Color = RELATION_COLORS.get(resolution.relation, Color.WHITE)
	_flash(flash)
	print(resolution.describe())


func _on_ability_rejected(slot: int, reason: StringName) -> void:
	print("Slot %d rechazado: %s" % [slot + 1, reason])


func _on_buffs_changed() -> void:
	body_visual.self_modulate = Color(0.6, 0.6, 0.6) if buffs.is_in_drawback() else Color.WHITE


func _on_jumped(is_air_jump: bool) -> void:
	if not is_air_jump:
		return
	var tween: Tween = create_tween()
	body_visual.scale = Vector2(0.75, 1.25)
	tween.tween_property(body_visual, "scale", Vector2.ONE, 0.2)


func _on_finisher() -> void:
	_flash(Color(1.0, 1.0, 1.0), 0.3)
	_spawn_ring(90.0, Color(1.0, 1.0, 1.0, 0.9))


func _on_damaged(_amount: float) -> void:
	_flash(Color("ff5555"), 0.2)


func _on_domain_changed(_previous: Domains.Id, current: Domains.Id) -> void:
	var data: DomainData = WorldManager.get_domain_data(current)
	if data != null:
		body_visual.color = data.theme_color.lerp(Color.WHITE, 0.5)


func _on_died() -> void:
	global_position = _spawn_position
	velocity = Vector2.ZERO
	stats.reset()
	abilities.reset()  # limpia efectos y vuelve a aplicar las pasivas


## "Debilidades Globales del Fragmento": con un fragmento equipado, los ataques de enemigos
## de ciertos dominios te hacen más daño (Naranja tiene una vulnerabilidad ampliada).
func _fragment_weakness_mult(attacker_domain: Domains.Id) -> float:
	if attacker_domain == Domains.Id.NONE:
		return 1.0
	var fragment: Domains.Id = abilities.active_fragment
	if DomainRelations.is_weak_to(fragment, attacker_domain):
		return 1.35
	return 1.0


## Muestra u oculta el dibujo provisional (rectángulo, nariz y franja de color).
## Lo usa PlayerVisual cuando hay un sprite real.
func set_placeholder_visible(show_it: bool) -> void:
	if body_visual != null:
		body_visual.visible = show_it
	if _nose != null:
		_nose.visible = show_it
	if body_comp != null:
		body_comp.set_trim_visible(show_it)
