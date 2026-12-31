class_name Enemy
extends CharacterBody2D
## Enemigo base. Por sí solo es el ZÁNGANO: persigue y golpea cuerpo a cuerpo.
## Cada arquetipo (BruteEnemy, LeaperEnemy, ShooterEnemy, SentinelEnemy, BossColossus)
## hereda de aquí y sustituye comportamiento, estadísticas y forma mediante los ganchos
## marcados con "(virtual)". Crea cualquiera con EnemyFactory.create().
##
## En dominios rítmicos (Acuópolis) el Zángano ataca AL PULSO como en Hi-Fi Rush:
##   pulso 3 -> se tensa (amarillo) · pulso 4 -> rojo (aviso) · tiempo fuerte -> GOLPE.
##   Puedes esquivarlo alejándote o pararlo con K a tempo.

signal died(enemy: Enemy)

enum AttackState { DANCE, WINDUP, RECOVER }


class StatusInstance extends RefCounted:
	var remaining: float = 0.0
	var intensity: float = 1.0


const DOT_DPS: float = 7.0
const CONTACT_RANGE: float = 34.0
const ATTACK_RANGE: float = 64.0

@export var max_health: float = 80.0
@export var move_speed: float = 70.0
@export var contact_damage: float = 8.0
@export var contact_interval: float = 1.0
@export var aggro_range: float = 520.0
@export var gravity: float = 1100.0
## Mecánico: vulnerable a Infiltración de Código.
@export var mechanical: bool = false
## Daño de los proyectiles (tirador, centinela...).
@export var shoot_damage: float = 9.0
## Dominio al que pertenece (NONE = neutral). Define su color, sus ataques y sus debilidades:
## recibe más daño de los fragmentos de los dominios de DomainRelations.WEAK_TO[domain].
@export var domain: Domains.Id = Domains.Id.NONE

# --- Identidad: la fija cada arquetipo en _configure() ---------------------------
var archetype_id: StringName = &"drone"
var archetype_name: String = "ZÁNGANO"
var body_size: Vector2 = Vector2(26.0, 36.0)
var body_tint: Color = Color(0.85, 0.25, 0.25)
var deals_contact_damage: bool = true
## Multiplicador del daño recibido (0.6 = recibe un 40% menos).
var armor: float = 1.0
## Multiplicador del empuje recibido (0 = no se mueve).
var knockback_resist: float = 1.0
## Multiplicador de la duración del aturdimiento (0.4 = se recupera muy rápido).
var stun_resist: float = 1.0
var immune_statuses: Array[CombatTypes.Status] = []

var health: float = 0.0

var _statuses: Dictionary[CombatTypes.Status, StatusInstance] = {}
var _player: PlayerCharacter
var _dead: bool = false
var _hitstun_left: float = 0.0
var _contact_left: float = 0.0
var _confused_dir: float = 0.0
var _confused_left: float = 0.0
var _infight_left: float = 0.0
var _flash_left: float = 0.0
var _body: Polygon2D
var _hp_bg: ColorRect
var _hp_fill: ColorRect
var _hp_width: float = 30.0
var _label: Label

# Ataques al pulso (Zángano)
var _attack_state: AttackState = AttackState.DANCE
var _windup_beats: int = 0
var _recover_beats: int = 0
var _strike_pending: bool = false
var _strike_resolve_left: float = 0.0
var _strike_time: float = 0.0
var _swing_left: float = 0.0
var _pulse: float = 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	add_to_group(&"enemy")
	_configure()
	health = max_health
	_build_visuals()
	WorldManager.conductor.beat.connect(_on_beat)


func _physics_process(delta: float) -> void:
	_tick_statuses(delta)
	_contact_left = maxf(_contact_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	_swing_left = maxf(_swing_left - delta, 0.0)
	_pulse = move_toward(_pulse, 0.0, delta * 5.0)

	if _strike_pending:
		_strike_resolve_left -= delta
		if _strike_resolve_left <= 0.0:
			_resolve_strike()

	_physics_extra(delta)
	if _dead:
		return

	if _uses_physics():
		if not is_on_floor():
			velocity.y += gravity * delta
		var desired_x: float = 0.0
		_hitstun_left -= delta
		if not has_status(CombatTypes.Status.FROZEN) and _hitstun_left <= 0.0:
			desired_x = _decide_horizontal(delta)
		if _controls_horizontal():
			velocity.x = move_toward(velocity.x, desired_x, 1600.0 * delta)
		move_and_slide()

	_check_contact()
	_update_visuals()


# --- Ganchos para los arquetipos (virtual) -------------------------------------------

## Fija estadísticas, tamaño, color y resistencias. Se llama antes de crear los visuales.
func _configure() -> void:
	pass


## Se ejecuta cada frame de física antes del movimiento (IA propia, ataques...).
func _physics_extra(_delta: float) -> void:
	pass


## false = el arquetipo mueve el cuerpo a mano (saltos del jefe) y se salta gravedad y movimiento.
func _uses_physics() -> bool:
	return true


## false = el arquetipo controla la velocidad horizontal (embestidas, saltos).
func _controls_horizontal() -> bool:
	return true


## Multiplicador de daño recibido en este instante (armadura, ventanas de vulnerabilidad).
func _armor_factor() -> float:
	return armor


## Se llama tras recibir daño (ya con la armadura aplicada).
func _on_damaged(_dealt: float, _source: Node) -> void:
	pass


## Lógica de ataque en cada pulso del reloj (solo en dominios rítmicos).
func _beat_attack(in_measure: int) -> void:
	_drone_beat_attack(in_measure)


## Color con el que se tiñe el cuerpo (telegrafía de ataques).
func _visual_tint() -> Color:
	if _swing_left > 0.0:
		return Color(2.2, 2.2, 2.2)  # el golpe
	if _flash_left > 0.0:
		return Color(1.8, 1.8, 1.8)
	if _attack_state == AttackState.WINDUP:
		# amarillo = se prepara · rojo = el golpe cae en el siguiente pulso
		return Color(1.6, 1.4, 0.5) if _windup_beats == 0 else Color(1.9, 0.5, 0.4)
	return Color.WHITE


## El jugador paró uno de mis golpes (el jefe lo usa para acumular poise).
func on_player_parry(_stun: float) -> void:
	pass


# --- API pública (la usan efectos y proyectiles) ---------------------------

func take_damage(amount: float, _source: Node = null, move: StringName = &"poder") -> void:
	if _dead or amount <= 0.0:
		return
	var factor: float = _armor_factor()
	if has_status(CombatTypes.Status.WEAKENED):
		factor *= 1.3
	# Debilidad oculta: el fragmento activo del jugador es efectivo contra este dominio.
	var attacker := _source as PlayerCharacter
	if attacker != null and domain != Domains.Id.NONE \
			and DomainRelations.is_weak_to(domain, attacker.abilities.active_fragment):
		factor *= 1.3
	if has_status(CombatTypes.Status.SCANNED):
		factor *= 1.25
	var dealt: float = amount * factor
	health -= dealt
	if attacker != null:
		attacker.melee.on_hit(self, dealt + minf(health, 0.0), move)  # sin contar el exceso
	_flash_left = 0.12
	_on_damaged(dealt, _source)
	if health <= 0.0:
		_die()


## Golpeado: deja de moverse y se le corta el ataque que preparaba.
func stagger(seconds: float) -> void:
	_hitstun_left = maxf(_hitstun_left, seconds * stun_resist)
	_attack_state = AttackState.DANCE
	_strike_pending = false


func apply_knockback(impulse: Vector2) -> void:
	velocity += impulse * knockback_resist


func apply_status(status: CombatTypes.Status, duration: float, intensity: float = 1.0) -> void:
	if status == CombatTypes.Status.NONE or _dead or immune_statuses.has(status):
		return
	if status == CombatTypes.Status.FROZEN:
		duration *= stun_resist
	var instance: StatusInstance = _statuses.get(status, null)
	if instance == null:
		instance = StatusInstance.new()
		_statuses[status] = instance
	instance.remaining = maxf(instance.remaining, duration)
	instance.intensity = maxf(instance.intensity, intensity)


func has_status(status: CombatTypes.Status) -> bool:
	return _statuses.has(status)


func is_scanned() -> bool:
	return has_status(CombatTypes.Status.SCANNED)


func get_negative_status_count() -> int:
	var count: int = 0
	for status: CombatTypes.Status in _statuses.keys():
		if CombatTypes.is_negative(status):
			count += 1
	return count


# --- Ataques al pulso (Zángano) ----------------------------------------------------

func _on_beat(in_measure: int, _total: int) -> void:
	if not WorldManager.rules.enemy_uses_beat_attacks():
		_attack_state = AttackState.DANCE
		_strike_pending = false
		return
	_pulse = 1.0
	_beat_attack(in_measure)


func _drone_beat_attack(in_measure: int) -> void:
	if has_status(CombatTypes.Status.FROZEN):  # aturdido: se interrumpe el ataque
		_attack_state = AttackState.DANCE
		_strike_pending = false
		return

	match _attack_state:
		AttackState.DANCE:
			if in_measure == 2 and _can_start_windup():
				_attack_state = AttackState.WINDUP
				_windup_beats = 0
		AttackState.WINDUP:
			_windup_beats += 1
			if _windup_beats >= 2:
				_begin_strike()
				_attack_state = AttackState.RECOVER
				_recover_beats = 1
		AttackState.RECOVER:
			_recover_beats -= 1
			if _recover_beats <= 0:
				_attack_state = AttackState.DANCE


func _can_start_windup() -> bool:
	if has_status(CombatTypes.Status.CONFUSED):
		return false
	if has_status(CombatTypes.Status.EMPOWERED) and _nearest_other_enemy(ATTACK_RANGE * 3.0) != null:
		return true
	var player: PlayerCharacter = _get_player()
	if player == null or player.is_stealthed():
		return false
	return global_position.distance_to(player.global_position) <= ATTACK_RANGE * 3.0


func _begin_strike() -> void:
	var conductor: RhythmConductor = WorldManager.conductor
	# Marca exacta del pulso en el que "golpea" (el parry se compara con ella).
	_strike_time = conductor.get_time() - conductor.get_phase()
	# El golpe conecta casi en el pulso: el parry del jugador vale si lo pulsó justo antes.
	_strike_resolve_left = 0.02
	_strike_pending = true
	_swing_left = 0.18


func _resolve_strike() -> void:
	_strike_pending = false
	if has_status(CombatTypes.Status.FROZEN) or has_status(CombatTypes.Status.CONFUSED):
		return
	var strength: float = contact_damage * 1.5 * _damage_factor()

	if has_status(CombatTypes.Status.EMPOWERED):
		var rival: Enemy = _nearest_other_enemy(ATTACK_RANGE + 16.0)
		if rival != null:
			rival.take_damage(strength * 3.0, self)
			return

	var player: PlayerCharacter = _get_player()
	if player == null or player.is_stealthed():
		return
	if global_position.distance_to(player.global_position) > ATTACK_RANGE + 16.0:
		return  # esquivado: te alejaste a tiempo

	# take_hit devuelve cuántos segundos debo quedar aturdido si el jugador paró el golpe
	# (0 = te alcanzó). Un parry perfecto además provoca un contraataque.
	var stun: float = player.take_hit(strength, global_position, false, domain)
	if stun > 0.0:
		apply_status(CombatTypes.Status.FROZEN, stun, 1.0)
		if stun >= PlayerCharacter.PERFECT_STUN:
			take_damage(12.0, player)


# --- Comportamiento base ----------------------------------------------------------

func _decide_horizontal(delta: float) -> float:
	var speed: float = move_speed * _speed_factor()

	if has_status(CombatTypes.Status.CONFUSED):
		_confused_left -= delta
		if _confused_left <= 0.0:
			_confused_left = 0.5
			var options: Array[float] = [-1.0, 0.0, 1.0]
			_confused_dir = options.pick_random()
		_infight(delta)
		# Va por sus aliados; solo deambula si está solo.
		var victim: Enemy = _nearest_other_enemy(420.0)
		if victim == null:
			return _confused_dir * speed
		var gap: float = victim.global_position.x - global_position.x
		return signf(gap) * speed if absf(gap) > 30.0 else 0.0

	# Mientras prepara o recupera un ataque al pulso se queda plantado.
	if _attack_state != AttackState.DANCE and WorldManager.rules.enemy_uses_beat_attacks():
		return 0.0

	var target: Node2D = _pick_target()
	if target == null:
		return 0.0
	var dx: float = target.global_position.x - global_position.x
	return signf(dx) * speed if absf(dx) > 20.0 else 0.0


func _pick_target() -> Node2D:
	if has_status(CombatTypes.Status.EMPOWERED):
		var rival: Enemy = _nearest_other_enemy(420.0)
		if rival != null:
			return rival
	var player: PlayerCharacter = _get_player()
	if player == null or player.is_stealthed():
		return null
	var reach: float = aggro_range * (1.6 if player.buffs.has_flag(&"loud") else 1.0)
	if global_position.distance_to(player.global_position) > reach:
		return null
	return player


func _infight(delta: float) -> void:
	_infight_left -= delta
	if _infight_left > 0.0:
		return
	var other: Enemy = _nearest_other_enemy(60.0)
	if other != null:
		other.take_damage(14.0, self)
		_infight_left = 0.5


func _check_stealth_contact() -> void:
	var player: PlayerCharacter = _get_player()
	if player != null and player.is_stealthed() \
			and global_position.distance_to(player.global_position) <= CONTACT_RANGE:
		player.break_stealth()  # chocar con un enemigo disipa el camuflaje


func _check_contact() -> void:
	if _contact_left > 0.0 or has_status(CombatTypes.Status.FROZEN) \
			or has_status(CombatTypes.Status.CONFUSED):
		return

	# Dominios rítmicos o arquetipos sin daño por roce: solo se vigila el sigilo.
	if not deals_contact_damage or WorldManager.rules.enemy_uses_beat_attacks():
		_check_stealth_contact()
		return

	var strength: float = _damage_factor()

	if has_status(CombatTypes.Status.EMPOWERED):
		var rival: Enemy = _nearest_other_enemy(CONTACT_RANGE + 6.0)
		if rival != null:
			rival.take_damage(contact_damage * strength * 3.0, self)
			_contact_left = contact_interval
			return

	var player: PlayerCharacter = _get_player()
	if player == null:
		return
	if global_position.distance_to(player.global_position) <= CONTACT_RANGE:
		_contact_left = contact_interval
		if player.is_stealthed():
			player.break_stealth()
		else:
			player.take_hit(contact_damage * strength, global_position, false, domain)


# --- Utilidades para los arquetipos --------------------------------------------------

## Dispara un proyectil enemigo hacia `direction`.
func _fire_projectile(direction: Vector2, speed: float, damage: float,
		radius: float = 7.0, color: Color = Color(1.0, 0.85, 0.2)) -> void:
	var projectile := Projectile.new()
	projectile.team = &"enemy"
	projectile.direction = direction.normalized()
	projectile.speed = speed
	projectile.max_distance = 700.0
	projectile.damage = damage
	projectile.hit_radius = radius
	projectile.color = color
	projectile.origin = global_position
	projectile.attacker_domain = domain
	projectile.source = self
	get_parent().add_child(projectile)
	projectile.global_position = global_position + projectile.direction * (body_size.x * 0.5 + 6.0)


## Golpea al jugador respetando su parry. Devuelve true si le alcanzó.
func _hit_player(player: PlayerCharacter, amount: float) -> bool:
	var stun: float = player.take_hit(amount * _damage_factor(), global_position, false, domain)
	if stun > 0.0:
		apply_status(CombatTypes.Status.FROZEN, stun, 1.0)
		on_player_parry(stun)
		return false
	return true


func _player_distance() -> float:
	var player: PlayerCharacter = _get_player()
	if player == null:
		return INF
	return global_position.distance_to(player.global_position)


func _get_player() -> PlayerCharacter:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as PlayerCharacter
	return _player


# --- Estados ----------------------------------------------------------------

func _tick_statuses(delta: float) -> void:
	for status: CombatTypes.Status in _statuses.keys():
		var instance: StatusInstance = _statuses[status]
		if status == CombatTypes.Status.DOT:
			take_damage(DOT_DPS * instance.intensity * delta)
			if _dead:
				return
		if status == CombatTypes.Status.DRAIN:  # drenaje de vida: te cura mientras dura
			var drained: float = DOT_DPS * 0.8 * instance.intensity * delta
			take_damage(drained)
			var drainer: PlayerCharacter = _get_player()
			if drainer != null:
				drainer.stats.heal(drained * 0.6)
			if _dead:
				return
		instance.remaining -= delta
		if instance.remaining <= 0.0:
			_statuses.erase(status)
			_on_status_expired(status)


func _on_status_expired(status: CombatTypes.Status) -> void:
	if status == CombatTypes.Status.EMPOWERED:
		# Evolución Suprema: al terminar se curan y se vuelven agresivos contra el jugador.
		health = minf(health + max_health * 0.4, max_health)
		apply_status(CombatTypes.Status.ENRAGED, 6.0, 1.0)


func _speed_factor() -> float:
	var factor: float = WorldManager.rules.enemy_move_factor(WorldManager.conductor)
	if has_status(CombatTypes.Status.SLOW):
		factor *= 0.4
	if has_status(CombatTypes.Status.EMPOWERED):
		factor *= 1.4
	if has_status(CombatTypes.Status.ENRAGED):
		factor *= 1.5
	return factor


func _damage_factor() -> float:
	var factor: float = 1.0
	if has_status(CombatTypes.Status.EMPOWERED):
		factor *= 1.6
	if has_status(CombatTypes.Status.ENRAGED):
		factor *= 1.3
	return factor


func _nearest_other_enemy(max_range: float) -> Enemy:
	var best: Enemy = null
	var best_dist: float = max_range
	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var other := node as Enemy
		if other == null or other == self:
			continue
		var d: float = global_position.distance_to(other.global_position)
		if d < best_dist:
			best = other
			best_dist = d
	return best


func _die() -> void:
	_dead = true
	died.emit(self)
	queue_free()


# --- Visuales -----------------------------------------------------------------

func _build_visuals() -> void:
	var half: Vector2 = body_size * 0.5

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = body_size
	shape.shape = rect
	add_child(shape)

	_body = Polygon2D.new()
	_body.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y),
	])
	_body.color = body_tint
	if domain != Domains.Id.NONE:
		var domain_data: DomainData = WorldManager.get_domain_data(domain)
		if domain_data != null:
			_body.color = _body.color.lerp(domain_data.theme_color, 0.7)
	add_child(_body)

	_hp_width = body_size.x + 6.0
	_hp_bg = ColorRect.new()
	_hp_bg.color = Color(0, 0, 0, 0.6)
	_hp_bg.size = Vector2(_hp_width, 4.0)
	_hp_bg.position = Vector2(-_hp_width * 0.5, -half.y - 10.0)
	add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.3, 1.0, 0.4)
	_hp_fill.size = Vector2(_hp_width, 4.0)
	_hp_fill.position = _hp_bg.position
	add_child(_hp_fill)

	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 10)
	_label.position = Vector2(-50.0, -half.y - 44.0)
	_label.size = Vector2(100.0, 32.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_label)


func _update_visuals() -> void:
	_hp_fill.size.x = _hp_width * clampf(health / max_health, 0.0, 1.0)
	_body.scale = Vector2(1.0 + 0.14 * _pulse, 1.0 - 0.10 * _pulse)  # late con el compás
	_body.modulate = _visual_tint()

	var lines: PackedStringArray = PackedStringArray()
	lines.append(archetype_name)
	var names: PackedStringArray = PackedStringArray()
	for status: CombatTypes.Status in _statuses.keys():
		names.append(CombatTypes.status_name(status))
	if not names.is_empty():
		lines.append(" ".join(names))
	if is_scanned() and domain != Domains.Id.NONE:
		lines.append("DÉBIL: " + _weakness_names())
	_label.text = "\n".join(lines)


## Color del cuerpo (lo usa el Mimetismo Genético para copiar la forma).
func get_body_color() -> Color:
	return _body.color if _body != null else body_tint


## Nombres de los fragmentos contra los que este enemigo es débil (se revelan con el Escaneo).
func _weakness_names() -> String:
	var names: PackedStringArray = PackedStringArray()
	var list: Array = DomainRelations.WEAK_TO.get(domain, [])
	for weak_domain: Domains.Id in list:
		var data: DomainData = WorldManager.get_domain_data(weak_domain)
		if data != null:
			names.append(data.color_name)
	return ", ".join(names) if not names.is_empty() else "ninguna"
