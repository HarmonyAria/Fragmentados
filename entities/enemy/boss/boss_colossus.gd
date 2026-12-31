class_name BossColossus
extends Enemy
## COLOSO DE LA INVERSIÓN — jefe. Enorme, acorazado, y cada ataque es una
## TRANSFIGURACIÓN CORRUPTA de uno de los poderes del jugador:
##
##   Salto Sísmico ........ Cinética Urbana corrupta: salta sobre ti y la onda del aterrizaje
##                          recorre el suelo (salta para esquivarla)
##   Cable Corrupto ....... Anclaje de Red Cinética: un gancho que te ARRASTRA hacia él y te ralentiza
##   Campo de Glitch ...... Glitch de Forma: dentro del área tus controles se INVIERTEN
##   Abanico Espectral .... Armonía Sónica: abanico de hojas de energía apuntadas
##   Carga Sobrecargada ... Sobrecarga Cinética: embiste a toda velocidad; si choca con una pared se aturde
##   Pulso Terminal ....... Pulso Terminal: dos ondas gigantes seguidas (solo en la fase 3)
##
## Fases por vida: 100-66% · 66-33% · 33-0% (más ataques y más rápidos).
## POISE: tus golpes y, sobre todo, tus PARRYS llenan su barra amarilla; al llenarse queda
## aturdido 3 s y recibe daño casi sin armadura. Cada ataque suyo termina con una ventana de
## vulnerabilidad. La cámara tiembla con sus pasos, saltos y golpes.

enum Phase { ONE, TWO, THREE }
enum Attack {
    NONE, SEISMIC_LEAP, CORRUPT_HOOK, GLITCH_FIELD,
    SPECTRAL_FAN, OVERCLOCK_CHARGE, TERMINAL_PULSE,
}

const BOSS_NAME: String = "LA AMALGAMA"
const POISE_MAX: float = 220.0
const FIELD_RADIUS: float = 300.0
const CORE_COLORS: Array[Color] = [Color("a64dff"), Color("ff4da6"), Color("ffffff")]

@export var engage_range: float = 760.0

var _engaged: bool = false
var _phase: Phase = Phase.ONE
var _attack: Attack = Attack.NONE
var _last_attack: Attack = Attack.NONE
var _t: float = 0.0
var _step: int = 0
var _cooldown: float = 2.0
var _poise: float = 0.0
var _stagger_left: float = 0.0
var _recovering: bool = false
var _telegraph: bool = false
var _footstep_left: float = 0.0
var _shake_accum: float = 0.0

# Ataques
var _leap_from: Vector2 = Vector2.ZERO
var _leap_to: Vector2 = Vector2.ZERO
var _mark_left: float = 0.0
var _hook_pos: Vector2 = Vector2.ZERO
var _hook_dir: Vector2 = Vector2.RIGHT
var _hook_result: int = 0
var _hook_line: Line2D
var _field_tick: float = 0.0
var _volleys_left: int = 0
var _charge_dir: float = 1.0
var _charge_hit: bool = false

# Interfaz
var _core: Polygon2D
var _title: Label
var _hp_bar: ProgressBar
var _poise_bar: ProgressBar


func _configure() -> void:
    archetype_id = &"boss"
    archetype_name = "COLOSO"
    max_health = 1800.0
    move_speed = 55.0
    aggro_range = 900.0
    body_size = Vector2(110.0, 140.0)
    body_tint = Color(0.3, 0.12, 0.4)
    armor = 0.55
    knockback_resist = 0.0
    stun_resist = 0.0
    deals_contact_damage = false
    immune_statuses = [
        CombatTypes.Status.FROZEN, CombatTypes.Status.CONFUSED,
        CombatTypes.Status.EMPOWERED, CombatTypes.Status.ENRAGED,
    ]


func _beat_attack(_in_measure: int) -> void:
    pass  # sus ataques no siguen el compás


func _armor_factor() -> float:
    if _stagger_left > 0.0:
        return 1.1   # aturdido: casi sin armadura
    if _recovering:
        return 0.8   # ventana tras un ataque
    return armor


func _uses_physics() -> bool:
    # Durante el salto se mueve a mano (arco), sin gravedad ni colisiones.
    return not (_attack == Attack.SEISMIC_LEAP and _step == 1)


func _controls_horizontal() -> bool:
    return _attack != Attack.OVERCLOCK_CHARGE


func _decide_horizontal(_delta: float) -> float:
    if not _engaged or _attack != Attack.NONE or _stagger_left > 0.0:
        return 0.0
    var player: PlayerCharacter = _get_player()
    if player == null:
        return 0.0
    var dx: float = player.global_position.x - global_position.x
    return signf(dx) * move_speed * _speed_factor() if absf(dx) > 200.0 else 0.0


func _visual_tint() -> Color:
    if _stagger_left > 0.0:
        return Color(1.5, 1.5, 0.6)
    if _telegraph:
        return Color(1.9, 0.5, 0.4)
    return super()


func _on_damaged(dealt: float, _source: Node) -> void:
    _add_poise(dealt)


## El jugador paró uno de mis golpes: acumula poise (el parry PERFECTO, mucho más).
func on_player_parry(stun: float) -> void:
    _add_poise(150.0 if stun >= PlayerCharacter.PERFECT_STUN else 70.0)
    _flash_left = 0.2


func _add_poise(amount: float) -> void:
    if _stagger_left > 0.0:
        return
    _poise += amount
    if _poise >= POISE_MAX:
        _break_poise()


func _break_poise() -> void:
    _poise = 0.0
    _stagger_left = 3.0
    _attack = Attack.NONE
    _recovering = false
    _telegraph = false
    _hide_hook()
    _shake(8.0, 0.4)
    _ring(160.0, Color(1.0, 0.95, 0.4, 0.9))


# --- Bucle principal --------------------------------------------------------------

func _physics_extra(delta: float) -> void:
    var player: PlayerCharacter = _get_player()
    if player == null:
        return
    if not _engaged:
        if global_position.distance_to(player.global_position) <= engage_range:
            _engage()
        return

    _update_bar()
    _update_phase()
    _poise = maxf(_poise - 18.0 * delta, 0.0)
    _footsteps(delta)

    if _stagger_left > 0.0:
        _stagger_left -= delta
        _attack = Attack.NONE
        if _stagger_left <= 0.0:
            _cooldown = 0.8
        return

    if _attack == Attack.NONE:
        _cooldown -= delta
        if _cooldown <= 0.0:
            _pick_attack(player)
    else:
        _run_attack(player, delta)


func _engage() -> void:
    _engaged = true
    _cooldown = 1.5
    _build_bar()
    _shake(10.0, 0.9)


func _footsteps(delta: float) -> void:
    if is_on_floor() and absf(velocity.x) > 10.0 and _attack == Attack.NONE:
        _footstep_left -= delta
        if _footstep_left <= 0.0:
            _footstep_left = 0.55
            _shake(2.5, 0.12)


func _update_phase() -> void:
    var ratio: float = health / max_health
    var target: Phase = Phase.ONE
    if ratio <= 0.33:
        target = Phase.THREE
    elif ratio <= 0.66:
        target = Phase.TWO
    if target > _phase:
        _phase = target
        _attack = Attack.NONE
        _telegraph = false
        _recovering = false
        _hide_hook()
        _cooldown = 1.4
        _core.color = CORE_COLORS[int(_phase)]
        _shake(10.0, 0.9)
        _ring(260.0, CORE_COLORS[int(_phase)])


func _phase_cooldown() -> float:
    match _phase:
        Phase.ONE:
            return 2.4
        Phase.TWO:
            return 1.8
    return 1.3


func _pick_attack(player: PlayerCharacter) -> void:
    var pool: Array[Attack] = [Attack.SEISMIC_LEAP, Attack.SPECTRAL_FAN, Attack.CORRUPT_HOOK]
    if _phase >= Phase.TWO:
        pool.append(Attack.GLITCH_FIELD)
        pool.append(Attack.OVERCLOCK_CHARGE)
    if _phase == Phase.THREE:
        pool.append(Attack.TERMINAL_PULSE)
        pool.append(Attack.TERMINAL_PULSE)
    if global_position.distance_to(player.global_position) < 240.0:
        pool.erase(Attack.CORRUPT_HOOK)  # el gancho solo tiene sentido a distancia
    while pool.size() > 1 and pool.has(_last_attack):
        pool.erase(_last_attack)  # no repetir el mismo ataque dos veces seguidas
    _begin_attack(pool.pick_random())


func _begin_attack(kind: Attack) -> void:
    _attack = kind
    _last_attack = kind
    _t = 0.0
    _step = 0
    _recovering = false
    _telegraph = false
    match kind:
        Attack.SEISMIC_LEAP:
            _leap_from = global_position
            _leap_to = global_position
        Attack.GLITCH_FIELD:
            _field_tick = 0.0
        Attack.SPECTRAL_FAN:
            _volleys_left = 1 + int(_phase)
        Attack.OVERCLOCK_CHARGE:
            _charge_hit = false


func _end_attack() -> void:
    _attack = Attack.NONE
    _t = 0.0
    _step = 0
    _telegraph = false
    _recovering = false
    _cooldown = _phase_cooldown()


func _run_attack(player: PlayerCharacter, delta: float) -> void:
    _t += delta
    match _attack:
        Attack.SEISMIC_LEAP:
            _do_seismic_leap(player, delta)
        Attack.CORRUPT_HOOK:
            _do_corrupt_hook(player, delta)
        Attack.GLITCH_FIELD:
            _do_glitch_field(player, delta)
        Attack.SPECTRAL_FAN:
            _do_spectral_fan(player)
        Attack.OVERCLOCK_CHARGE:
            _do_overclock_charge(player, delta)
        Attack.TERMINAL_PULSE:
            _do_terminal_pulse(delta)


# --- Salto Sísmico (Cinética Urbana corrupta) --------------------------------------

func _do_seismic_leap(player: PlayerCharacter, delta: float) -> void:
    match _step:
        0:  # se agacha: marca dónde va a caer (sigue tu posición y luego se bloquea)
            _telegraph = true
            if _t < 0.45:
                var reach: float = clampf(player.global_position.x - global_position.x, -520.0, 520.0)
                _leap_to = Vector2(global_position.x + reach, global_position.y)
            _mark_left -= delta
            if _mark_left <= 0.0:
                _mark_left = 0.2
                _ring(60.0, Color(1.0, 0.3, 0.3, 0.9), _leap_to + Vector2(0.0, body_size.y * 0.5))
            if _t >= 0.7:
                _leap_from = global_position
                _step = 1
                _t = 0.0
                _telegraph = false
        1:  # en el aire: arco hasta el punto marcado
            var k: float = clampf(_t / 0.85, 0.0, 1.0)
            global_position = _leap_from.lerp(_leap_to, k) + Vector2(0.0, -sin(k * PI) * 260.0)
            velocity = Vector2.ZERO
            if k >= 1.0:
                _land(player)
                _step = 2
                _t = 0.0
                _recovering = true
        2:  # recuperación
            if _t >= 0.9:
                _end_attack()


func _land(player: PlayerCharacter) -> void:
    global_position = _leap_to
    velocity = Vector2.ZERO
    _shake(14.0, 0.55)
    _ring(140.0, Color(1.0, 0.45, 0.3, 0.95))
    if global_position.distance_to(player.global_position) <= 110.0:
        _hit_player(player, 30.0)
    var speeds: Array[float] = [420.0, 620.0]
    if _phase == Phase.THREE:
        speeds.append(820.0)
    for wave_speed: float in speeds:
        _spawn_wave(wave_speed, 22.0, 380.0, 0.0, Color(1.0, 0.45, 0.3))


# --- Cable Corrupto (Anclaje de Red Cinética corrupto) ------------------------------

func _do_corrupt_hook(player: PlayerCharacter, delta: float) -> void:
    match _step:
        0:  # prepara el gancho
            _telegraph = true
            if _t >= 0.6:
                _telegraph = false
                _hook_pos = global_position + Vector2(0.0, -20.0)
                _hook_dir = (player.global_position - _hook_pos).normalized()
                _hook_result = 0
                _show_hook()
                _step = 1
                _t = 0.0
        1:  # el gancho vuela en línea recta
            _hook_pos += _hook_dir * 780.0 * delta
            _update_hook_line()
            if _hook_pos.distance_to(player.global_position) <= 34.0:
                _hook_result = 1
            elif _hook_pos.distance_to(global_position) > 640.0:
                _hook_result = 2
            if _hook_result == 1:
                _pull_player(player)
                _step = 2
                _t = 0.0
            elif _hook_result == 2:
                _hide_hook()
                _step = 4
                _t = 0.0
                _recovering = true
        2:  # te arrastra
            _hook_pos = player.global_position
            _update_hook_line()
            if _t >= 0.5:
                _step = 3
                _t = 0.0
        3:  # puñetazo al llegar
            _hide_hook()
            _shake(9.0, 0.3)
            _ring(100.0, Color("2bd0ff"))
            if global_position.distance_to(player.global_position) <= 190.0:
                _hit_player(player, 20.0)
            _step = 4
            _t = 0.0
            _recovering = true
        4:
            if _t >= 0.8:
                _end_attack()


func _pull_player(player: PlayerCharacter) -> void:
    var pull := PullRoutine.new()
    pull.target = player
    pull.anchor = self
    get_parent().add_child(pull)
    player.buffs.apply(BuffData.make(
            &"cable_corrupto", "Cable corrupto", 2.0, {"move_speed_mult": 0.55}, [], true), 1.0, 1.0)


func _show_hook() -> void:
    if _hook_line == null:
        _hook_line = Line2D.new()
        _hook_line.top_level = true
        _hook_line.width = 5.0
        _hook_line.default_color = Color("2bd0ff")
        add_child(_hook_line)
        _hook_line.global_position = Vector2.ZERO
    _hook_line.visible = true
    _update_hook_line()


func _update_hook_line() -> void:
    if _hook_line != null:
        _hook_line.points = PackedVector2Array([global_position + Vector2(0.0, -20.0), _hook_pos])


func _hide_hook() -> void:
    if _hook_line != null:
        _hook_line.visible = false


# --- Campo de Glitch (Glitch de Forma corrupto) -------------------------------------

func _do_glitch_field(player: PlayerCharacter, delta: float) -> void:
    match _step:
        0:
            _telegraph = true
            if _t >= 0.6:
                _telegraph = false
                _step = 1
                _t = 0.0
                _shake(3.0, 0.3)
        1:  # mientras dure el campo, quien esté dentro tiene los controles invertidos
            _field_tick -= delta
            if _field_tick <= 0.0:
                _field_tick = 0.35
                _ring(FIELD_RADIUS, Color(0.65, 0.3, 1.0, 0.85))
                if global_position.distance_to(player.global_position) <= FIELD_RADIUS:
                    player.buffs.apply(BuffData.make(
                            &"glitch_corrupto", "Glitch corrupto", 0.7,
                            {}, ["inverted_controls"], true), 1.0, 1.0)
            if _t >= 4.0:
                _step = 2
                _t = 0.0
                _recovering = true
        2:
            if _t >= 0.7:
                _end_attack()


# --- Abanico Espectral (Armonía Sónica corrupta) -----------------------------------

func _do_spectral_fan(player: PlayerCharacter) -> void:
    match _step:
        0:
            _telegraph = true
            if _t >= 0.5:
                _telegraph = false
                _step = 1
                _t = 0.0
                _fire_fan(player)
                _volleys_left -= 1
        1:
            if _volleys_left > 0:
                if _t >= 0.55:
                    _t = 0.0
                    _fire_fan(player)
                    _volleys_left -= 1
            elif _t >= 0.5:
                _step = 2
                _t = 0.0
                _recovering = true
        2:
            if _t >= 0.7:
                _end_attack()


func _fire_fan(player: PlayerCharacter) -> void:
    var base: Vector2 = player.global_position - global_position
    for i in 7:
        var dir: Vector2 = base.rotated(deg_to_rad(float(i - 3) * 12.0))
        _fire_projectile(dir, 420.0, 11.0, 9.0, Color("66e0ff"))
    _shake(3.0, 0.15)


# --- Carga Sobrecargada (Sobrecarga Cinética corrupta) ------------------------------

func _do_overclock_charge(player: PlayerCharacter, delta: float) -> void:
    match _step:
        0:  # se tensa: temblor creciente
            velocity.x = 0.0
            _telegraph = true
            _shake_accum -= delta
            if _shake_accum <= 0.0:
                _shake_accum = 0.2
                _shake(3.0, 0.2)
            if _t >= 0.7:
                var dir: float = signf(player.global_position.x - global_position.x)
                _charge_dir = dir if dir != 0.0 else 1.0
                _telegraph = false
                _charge_hit = false
                _step = 1
                _t = 0.0
        1:  # embiste
            velocity.x = _charge_dir * 720.0
            _shake_accum -= delta
            if _shake_accum <= 0.0:
                _shake_accum = 0.2
                _shake(4.0, 0.15)
            if not _charge_hit and global_position.distance_to(player.global_position) <= 90.0:
                _charge_hit = true
                _hit_player(player, 26.0)
            if is_on_wall():  # se estrella: queda aturdido
                _shake(12.0, 0.4)
                _ring(150.0, Color(1.0, 0.9, 0.3))
                velocity.x = 0.0
                _stagger_left = 1.4
                _end_attack()
                return
            if _t >= 1.1:
                _step = 2
                _t = 0.0
                _recovering = true
        2:  # frena
            velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
            if _t >= 1.0:
                _end_attack()


# --- Pulso Terminal (fase 3) -------------------------------------------------------

func _do_terminal_pulse(delta: float) -> void:
    match _step:
        0:  # concentra energía
            _telegraph = true
            _shake_accum -= delta
            if _shake_accum <= 0.0:
                _shake_accum = 0.3
                _shake(3.5, 0.3)
            if _t >= 1.3:
                _telegraph = false
                _fire_terminal()
                _step = 1
                _t = 0.0
        1:
            if _t >= 0.6:
                _fire_terminal()
                _step = 2
                _t = 0.0
                _recovering = true
        2:
            if _t >= 1.4:
                _end_attack()


func _fire_terminal() -> void:
    _shake(16.0, 0.7)
    _ring(220.0, Color(1.0, 1.0, 1.0, 0.95))
    _spawn_wave(400.0, 34.0, 480.0, 3.0, Color(1.0, 1.0, 1.0))


# --- Utilidades -------------------------------------------------------------------

func _feet() -> Vector2:
    return global_position + Vector2(0.0, body_size.y * 0.5)


func _shake(strength: float, seconds: float) -> void:
    WorldManager.shake_camera(strength, seconds)


func _ring(radius: float, color: Color, at: Vector2 = Vector2.INF) -> void:
    var ring := ShockRing.new()
    ring.radius_max = radius
    ring.color = color
    get_parent().add_child(ring)
    ring.global_position = _feet() if at == Vector2.INF else at


func _spawn_wave(wave_speed: float, wave_damage: float, radius: float, slow: float, color: Color) -> void:
    var wave := ExpandingWave.new()
    wave.speed = wave_speed
    wave.damage = wave_damage
    wave.max_radius = radius
    wave.slow_seconds = slow
    wave.color = color
    wave.attacker_domain = domain
    wave.source = self
    get_parent().add_child(wave)
    wave.global_position = _feet()


func _die() -> void:
    _shake(18.0, 1.1)
    for offset: Vector2 in [Vector2(-40.0, -30.0), Vector2(40.0, -60.0), Vector2(0.0, 10.0)]:
        _ring(180.0, Color(1.0, 0.8, 0.4), global_position + offset)
    super()


# --- Visuales e interfaz -----------------------------------------------------------

func _build_visuals() -> void:
    super()
    _hp_bg.visible = false   # usa su propia barra en pantalla
    _hp_fill.visible = false
    for side: float in [-1.0, 1.0]:
        var shoulder := Polygon2D.new()
        shoulder.polygon = PackedVector2Array([
            Vector2(side * 55.0, -70.0), Vector2(side * 90.0, -50.0),
            Vector2(side * 90.0, -8.0), Vector2(side * 55.0, -20.0),
        ])
        shoulder.color = body_tint.darkened(0.3)
        add_child(shoulder)
    _core = Polygon2D.new()
    _core.polygon = PackedVector2Array([
        Vector2(0, -26), Vector2(20, -4), Vector2(0, 18), Vector2(-20, -4),
    ])
    _core.color = CORE_COLORS[0]
    add_child(_core)


func _build_bar() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 11
    add_child(layer)
    var root := Control.new()
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(root)
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var box := VBoxContainer.new()
    box.custom_minimum_size = Vector2(560.0, 0.0)
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    box.add_theme_constant_override(&"separation", 2)
    root.add_child(box)

    _title = Label.new()
    _title.add_theme_font_size_override(&"font_size", 14)
    _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    box.add_child(_title)
    _hp_bar = _make_bar(box, Color("c93030"), 14.0)
    _poise_bar = _make_bar(box, Color("ffd24d"), 6.0)

    box.grow_horizontal = Control.GROW_DIRECTION_BOTH
    box.grow_vertical = Control.GROW_DIRECTION_BEGIN
    box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 110)


func _make_bar(parent: Control, color: Color, height: float) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.custom_minimum_size = Vector2(560.0, height)
    bar.show_percentage = false
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var fill := StyleBoxFlat.new()
    fill.bg_color = color
    bar.add_theme_stylebox_override(&"fill", fill)
    var background := StyleBoxFlat.new()
    background.bg_color = Color(0.0, 0.0, 0.0, 0.6)
    bar.add_theme_stylebox_override(&"background", background)
    parent.add_child(bar)
    return bar


func _update_bar() -> void:
    if _hp_bar == null:
        return
    _title.text = "%s  —  FASE %d" % [BOSS_NAME, int(_phase) + 1]
    _hp_bar.max_value = max_health
    _hp_bar.value = health
    _poise_bar.max_value = POISE_MAX
    _poise_bar.value = POISE_MAX if _stagger_left > 0.0 else _poise
