class_name PowerWheel
extends CanvasLayer
## RULETA DE PODERES. Sustituye a la lista inferior de colores y poderes.
##
## - Mantén TAB (acción "fragment_wheel"): se abre la ruleta y el tiempo se ralentiza.
## - Anillo exterior: los fragmentos (colores). Mueve el RATÓN hacia uno para enfocarlo.
## - Al enfocar un fragmento salen sus PODERES hacia fuera. Pon el ratón sobre uno:
##     · suelta TAB o haz CLIC IZQUIERDO -> cambia al fragmento y usa ese poder
##     · sobre el anillo (sin poder)      -> cambia solo de fragmento
##     · en el centro                     -> no hace nada (cancelar)
## - CLIC DERECHO cancela. Q/E y 1-2-3 siguen funcionando como atajos.
## - Cerrada, dibuja un indicador compacto abajo: fragmento activo y sus poderes con cooldown.
##
## La crea PlayerCharacter como hijo suyo.

## Velocidad del juego mientras la ruleta está abierta (1.0 = no ralentiza).
const SLOW_TIME_SCALE: float = 0.25
const INNER_RADIUS: float = 90.0
const OUTER_RADIUS: float = 184.0
const DEAD_RADIUS: float = 46.0
const PETAL_SIZE: Vector2 = Vector2(196.0, 52.0)
const OUTRO_TIME: float = 1.0  # arranque y recristalización
const REGROW_TIME: float = 60.0  # lo que tarda en recristalizar un cristal arrancado
## Cristalitos de la base: (lado, altura, inclinación, tamaño).
const CLUSTER: Array[Vector4] = [Vector4(-19, 3, -0.9, 0.36), Vector4(19, 5, 0.9, 0.36),
        Vector4(-13, 1, -0.45, 0.30), Vector4(12, 0, 0.4, 0.32), Vector4(-6, -2, -0.2, 0.22),
        Vector4(5, -1, 0.15, 0.26), Vector4(-20, 14, -1.3, 0.22), Vector4(20, 15, 1.3, 0.22)]
const BASE_HEIGHT: float = 648.0

const RELATION_COLORS: Dictionary = {
    Domains.Relation.HOME: Color("7fd6ff"),
    Domains.Relation.SYNERGY: Color("5dff7a"),
    Domains.Relation.PENALTY: Color("ff6b6b"),
    Domains.Relation.CONTESTED: Color("ffe14d"),
    Domains.Relation.NEUTRAL: Color("ffffff"),
}
const RELATION_TEXT: Dictionary = {
    Domains.Relation.HOME: "Dominio propio",
    Domains.Relation.SYNERGY: "Sinergia",
    Domains.Relation.PENALTY: "Castigo",
    Domains.Relation.CONTESTED: "Disputada",
    Domains.Relation.NEUTRAL: "Neutral",
}

var _player: PlayerCharacter
var _view: Control
var _open: bool = false
var _focus: int = -1
var _hover_power: int = -1
var _has_target: bool = false
var _suppress: bool = false
var _petals: Array[Rect2] = []
# Lo que mostraba el indicador en su último dibujo; vacío = redibujar.
var _drawn_key: Array = []
# Animación, en segundos reales (la ruleta ralentiza el juego, no sus efectos).
var _time: float = 0.0  # desde que se abrió
var _focus_time: float = 0.0  # desde que cambió el fragmento enfocado
var _last_focus: int = -1
var _pop: PackedFloat32Array = PackedFloat32Array()  # cuánto ha salido cada cristal (0 a 1)
var _flash: float = 0.0  # destello al cambiar de fragmento
var _outro: float = -1.0  # segundos desde que se arrancó un cristal; -1 = ninguno
var _torn: int = -1  # índice del cristal arrancado
var _seen: Array[Domains.Id] = []  # los nuevos cristalizan al verse por primera vez
var _fresh: Array[Domains.Id] = []
var _clock: float = 0.0  # tiempo de juego sin la cámara lenta de la ruleta
var _torn_at: Dictionary[int, float] = {}  # dominio -> momento en que se arrancó
var _last_active: int = -1


func _ready() -> void:
    layer = 12
    _player = get_parent() as PlayerCharacter
    _view = Control.new()
    _view.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_view)
    _view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _view.draw.connect(_on_draw)


func _exit_tree() -> void:
    if _open:
        Engine.time_scale = 1.0


func _process(delta: float) -> void:
    _clock += delta / maxf(Engine.time_scale, 0.01)
    # Cualquier cambio de fragmento (ruleta o Q/E) arranca ese cristal de su hueco.
    var active: int = _player.abilities.active_fragment
    if active != _last_active:
        if _last_active >= 0:
            _torn_at[active] = _clock
        _last_active = active
    if _player == null:
        return
    var pressed: bool = Input.is_action_pressed(&"fragment_wheel")
    if not pressed:
        _suppress = false
    var held: bool = pressed and not _suppress

    if held and not _open:
        _open_wheel()
    elif not held and _open:
        _close_wheel(not pressed)  # al soltar el botón se confirma
    if _open:
        _update_hover()
        _animate(delta / maxf(Engine.time_scale, 0.01))
        _drawn_key.clear()
        _view.queue_redraw()
    elif _outro >= 0.0:
        _outro += delta
        _time += delta
        if _outro >= OUTRO_TIME:
            _outro = -1.0
            _flash = 1.0
        _drawn_key.clear()
        _view.queue_redraw()
    elif _flash > 0.0:
        _flash = maxf(_flash - delta * 2.5, 0.0)
        _drawn_key.clear()
        _view.queue_redraw()
    elif _indicator_changed():
        _view.queue_redraw()


func _animate(real_delta: float) -> void:
    _time += real_delta
    _focus_time += real_delta
    if _focus != _last_focus:
        _last_focus = _focus
        _focus_time = 0.0
    for i in _pop.size():
        _pop[i] = move_toward(_pop[i], 1.0 if i == _focus else 0.0, real_delta * 7.0)


## Cerrada, solo se redibuja si cambia algo visible (o hay un cooldown corriendo).
func _indicator_changed() -> bool:
    var user: AbilityUserComponent = _player.abilities
    for ability: AbilityData in user.get_manual_abilities():
        if user.get_cooldown_remaining(ability.id) > 0.0:
            _drawn_key.clear()
            return true
    var key: Array = [_view.size, user.active_fragment, WorldManager.current_domain]
    if key == _drawn_key:
        return false
    _drawn_key = key
    return true


func _input(event: InputEvent) -> void:
    if not _open or not (event is InputEventMouseButton) or not event.pressed:
        return
    if event.button_index == MOUSE_BUTTON_LEFT:
        _update_hover()
        _close_wheel(true)
        _suppress = true
        get_viewport().set_input_as_handled()
    elif event.button_index == MOUSE_BUTTON_RIGHT:
        _close_wheel(false)
        _suppress = true
        get_viewport().set_input_as_handled()


# --- Abrir / cerrar ---------------------------------------------------------------

func _open_wheel() -> void:
    var user: AbilityUserComponent = _player.abilities
    _open = true
    _focus = user.unlocked_fragments.find(user.active_fragment)
    _hover_power = -1
    _has_target = false
    _time = 0.0
    _focus_time = 0.0
    _last_focus = _focus
    _flash = 0.0
    _outro = -1.0
    _fresh.clear()
    if not _seen.is_empty():
        for domain: Domains.Id in user.unlocked_fragments:
            if not _seen.has(domain):
                _fresh.append(domain)
    _seen.assign(user.unlocked_fragments)
    _pop.resize(user.unlocked_fragments.size())
    _pop.fill(0.0)
    Engine.time_scale = SLOW_TIME_SCALE
    # El ratón parte del centro: elegir es mover desde ahí hacia un sector.
    get_viewport().warp_mouse(_center())


func _close_wheel(confirm: bool) -> void:
    _open = false
    Engine.time_scale = 1.0
    if confirm:
        _confirm()


func _confirm() -> void:
    var user: AbilityUserComponent = _player.abilities
    if _focus < 0 or _focus >= user.unlocked_fragments.size() or not _has_target:
        return
    var slot: int = _hover_power
    if user.unlocked_fragments[_focus] != user.active_fragment:
        _torn = _focus
        _outro = 0.0
    user.switch_fragment(user.unlocked_fragments[_focus])
    if slot >= 0:
        user.try_use(slot)


# --- Selección con el ratón ----------------------------------------------------------

func _update_hover() -> void:
    var user: AbilityUserComponent = _player.abilities
    var count: int = user.unlocked_fragments.size()
    if count == 0:
        return
    var mouse: Vector2 = _view.get_local_mouse_position()
    var offset: Vector2 = mouse - _center()
    var outside_dead: bool = offset.length() >= DEAD_RADIUS * _scale()

    _compute_petals()
    _hover_power = -1
    for i in _petals.size():
        if _petals[i].has_point(mouse):
            _hover_power = i
            break
    if _hover_power < 0 and outside_dead:
        _focus = _sector_at(offset, count)
        _compute_petals()
    _has_target = _hover_power >= 0 or outside_dead


func _sector_at(offset: Vector2, count: int) -> int:
    var angle: float = atan2(offset.y, offset.x) + PI * 0.5  # 0 = arriba
    var step: float = TAU / float(count)
    return int(floor(fposmod(angle + step * 0.5, TAU) / step)) % count


func _sector_direction(index: int, count: int) -> Vector2:
    var angle: float = -PI * 0.5 + TAU / float(count) * float(index)
    return Vector2(cos(angle), sin(angle))


## Coloca los poderes del fragmento enfocado en línea recta hacia fuera de su sector.
func _compute_petals() -> void:
    _petals.clear()
    var user: AbilityUserComponent = _player.abilities
    var count: int = user.unlocked_fragments.size()
    if _focus < 0 or _focus >= count:
        return
    var powers: Array[AbilityData] = user.get_manual_abilities(user.unlocked_fragments[_focus])
    var s: float = _scale()
    var direction: Vector2 = _sector_direction(_focus, count)
    var size: Vector2 = PETAL_SIZE * s
    # En vertical los poderes se apilan por su alto; en horizontal, por su ancho.
    var step: float = lerpf(size.y + 6.0 * s, size.x + 8.0 * s, absf(direction.x))
    var start: float = OUTER_RADIUS * s + 12.0 * s + step * 0.5
    for i in powers.size():
        var middle: Vector2 = _center() + direction * (start + step * float(i))
        var card: Rect2 = Rect2(middle - size * 0.5, size)
        # Que ninguna tarjeta se salga de la pantalla.
        card.position = card.position.clamp(Vector2(6, 6), _view.size - card.size - Vector2(6, 6))
        _petals.append(card)


func _center() -> Vector2:
    return _view.size * 0.5


func _scale() -> float:
    return clampf(_view.size.y / BASE_HEIGHT, 0.7, 1.6)


# --- Dibujo ------------------------------------------------------------------------

func _on_draw() -> void:
    if _player == null:
        return
    if _open:
        _draw_wheel(1.0)
        return
    if _outro >= 0.0:
        _draw_wheel(clampf((OUTRO_TIME - _outro) / 0.3, 0.0, 1.0))
    _draw_indicator()


## Indicador compacto (ruleta cerrada): fragmento activo y sus poderes con cooldown.
func _draw_indicator() -> void:
    var user: AbilityUserComponent = _player.abilities
    var s: float = _scale()
    var font: Font = ThemeDB.fallback_font
    var data: DomainData = WorldManager.get_domain_data(user.active_fragment)
    var color: Color = data.theme_color if data != null else Color.WHITE
    var powers: Array[AbilityData] = user.get_manual_abilities()

    var box := Vector2(66.0, 30.0) * s
    var gap: float = 6.0 * s
    var dot: float = 12.0 * s
    var width: float = dot * 2.0 + gap + float(powers.size()) * (box.x + gap)
    var x: float = (_view.size.x - width) * 0.5
    var y: float = _view.size.y - 64.0 * s
    var fs: int = maxi(int(round(11.0 * s)), 8)

    var dot_center := Vector2(x + dot, y + box.y * 0.5)
    _draw_crystal(dot_center + Vector2(0.0, dot * 1.3), Vector2.UP, dot / 30.0, color, Color.WHITE, user.active_fragment)
    if _flash > 0.0:
        _view.draw_arc(dot_center, dot + (1.0 - _flash) * 46.0 * s, 0.0, TAU, 32, Color(color, _flash), 4.0 * s, true)
    x += dot * 2.0 + gap

    if powers.is_empty():
        _view.draw_string(font, Vector2(x, y + box.y * 0.62), "solo pasivas", HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
                Color(1.0, 1.0, 1.0, 0.55))
    for i in powers.size():
        var ability: AbilityData = powers[i]
        var relation: Domains.Relation = WorldManager.preview_ability(
                ability, WorldManager.current_domain).relation
        var rel_color: Color = RELATION_COLORS[relation]
        var rect := Rect2(Vector2(x, y), box)
        _view.draw_rect(rect, Color(0.05, 0.05, 0.09, 0.6))
        var cooldown: float = user.get_cooldown_remaining(ability.id)
        if cooldown > 0.0:
            var fraction: float = clampf(cooldown / maxf(ability.base_cooldown, 0.01), 0.0, 1.0)
            _view.draw_rect(Rect2(rect.position, Vector2(box.x, box.y * fraction)), Color(0.0, 0.0, 0.0, 0.6))
        _view.draw_rect(rect, Color(rel_color, 0.8), false, 2.0)
        var label: String = "%d %s" % [i + 1, ability.display_name.left(8)]
        _view.draw_string(font, Vector2(x + 4.0 * s, y + box.y * 0.45), label,
                HORIZONTAL_ALIGNMENT_LEFT, box.x - 6.0 * s, fs, Color.WHITE)
        if cooldown > 0.0:
            _view.draw_string(font, Vector2(x + 4.0 * s, y + box.y * 0.88), "%.1fs" % cooldown,
                    HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 1.0, 1.0, 0.8))
        x += box.x + gap

    var hint: String = "%s  ·  Tab: ruleta" % (data.display_name if data != null else "")
    _view.draw_string(font, Vector2(0.0, y - 4.0 * s), hint, HORIZONTAL_ALIGNMENT_CENTER,
            _view.size.x, fs, Color(1.0, 1.0, 1.0, 0.45))


func _draw_wheel(fade: float) -> void:
    var user: AbilityUserComponent = _player.abilities
    var fragments: Array[Domains.Id] = user.unlocked_fragments
    var count: int = fragments.size()
    var s: float = _scale()
    var center: Vector2 = _center()
    var font: Font = ThemeDB.fallback_font
    var focus_color: Color = Color("8a7aa8")
    if _focus >= 0 and _focus < count:
        focus_color = WorldManager.get_domain_data(fragments[_focus]).theme_color
    var appear: float = clampf(_time / 0.22, 0.0, 1.0) * fade
    var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)

    _view.draw_rect(Rect2(Vector2.ZERO, _view.size), Color(0.02, 0.0, 0.06, 0.65 * appear))
    for k in 4:
        _view.draw_circle(center, (130.0 + 30.0 * k) * s * appear, Color(focus_color, 0.04))
    if appear > 0.05 and _focus >= 0 and _focus < count:
        CrystalStyle.aura(_view, fragments[_focus], center, 112.0 * s * appear, Color(focus_color, appear), _time)

    # Portacristales: con pocos cristales sigue siendo un polígono.
    var sides: int = maxi(count, 6)
    var plate := PackedVector2Array()
    for i in sides:
        plate.append(center + Vector2.from_angle(-PI * 0.5 + TAU / sides * (i + 0.5) - (1.0 - appear) * 1.5)
                * 112.0 * s * _ease_back(appear))
    if appear > 0.05:
        _view.draw_colored_polygon(plate, Color("2a2436"))
        plate.append(plate[0])
        _view.draw_polyline(plate, Color("8a7aa8").lerp(focus_color, 0.35 + 0.35 * pulse), 3.0 * s, true)
    if _open and _focus_time < 0.45:
        var wave: float = _focus_time / 0.45
        _view.draw_arc(center, (100.0 + 110.0 * wave) * s, 0.0, TAU, 48,
                Color(focus_color, 0.7 * (1.0 - wave)), 5.0 * s * (1.0 - wave), true)

    for i in count:
        var born: float = clampf((_time - 0.03 * i) / 0.3, 0.0, 1.0)
        if born <= 0.0:
            continue
        var domain: Domains.Id = fragments[i]
        var color: Color = WorldManager.get_domain_data(domain).theme_color
        var direction: Vector2 = _sector_direction(i, count).rotated(-(1.0 - born) * 1.2)
        var pop: float = _pop[i] if i < _pop.size() else 0.0
        var base: Vector2 = center + direction * lerpf(20.0, 104.0 + 16.0 * pop + 3.0 * pulse * pop, born) * s
        var size: float = maxf(_ease_back(born) * (1.0 + 0.22 * pop) * fade, 0.01) * s
        var edge: Color = Color.WHITE if i == _focus or domain == user.active_fragment else color.darkened(0.5)
        var socket: Vector2 = center + direction * 104.0 * s
        var grown: float = _regrown(domain)
        if domain in _fresh:
            grown = minf(grown, _time / 1.2)
        # La copa del soporte, con sus dos brazos.
        var side: Vector2 = direction.orthogonal() * 23.0 * s
        _view.draw_polyline(PackedVector2Array([socket + side + direction * 16.0 * s, socket + side - direction * 6.0 * s,
                socket - side - direction * 6.0 * s, socket - side + direction * 16.0 * s]),
                Color("c9bce0", born * fade), 5.0 * s, true)
        if _outro >= 0.0 and i == _torn:
            _draw_tear(domain, center, direction, color)
        elif grown >= 1.0:
            for k in range(3, 0, -1):
                if pop > 0.0:
                    var halo: float = size * (1.0 + 0.13 * k)
                    _view.draw_colored_polygon(Transform2D(direction.angle(), Vector2(halo, halo), 0.0,
                            base - direction * 4.0 * k * s) * CrystalStyle.shape(domain),
                            Color(color, pop * (0.10 + 0.05 * pulse)))
            _draw_crystal(base, direction, size, color, edge, domain)
        elif grown > 0.35:  # el grande vuelve a crecer, todavía translúcido
            var part: float = (grown - 0.35) / 0.65
            _draw_crystal(socket, direction, size * lerpf(0.25, 0.95, part),
                    Color(color, 0.45 + 0.4 * part), Color(1.0, 1.0, 1.0, 0.6), domain)
        _draw_cluster(domain, socket, direction, size, color, grown)

    if not _open:
        return
    _draw_center(center, s, font)
    _draw_petals(s, font)
    _view.draw_string(font, Vector2(0.0, _view.size.y - 18.0 * s),
            "Suelta Tab o haz clic para elegir  ·  clic derecho cancela",
            HORIZONTAL_ALIGNMENT_CENTER, _view.size.x, maxi(int(round(12.0 * s)), 9), Color(1.0, 1.0, 1.0, 0.6))


## El cristal elegido tiembla, se arranca, vuela al indicador y su hueco vuelve a cristalizar.
func _draw_tear(domain: Domains.Id, center: Vector2, direction: Vector2, color: Color) -> void:
    var s: float = _scale()
    var socket: Vector2 = center + direction * 104.0 * s
    if _outro < 0.2:
        var tremble: float = _outro / 0.2
        var shake: Vector2 = direction.orthogonal() * sin(_outro * 110.0) * 5.0 * tremble * s
        _draw_crystal(socket + direction * 22.0 * tremble * s + shake, direction, 1.25 * s, color, Color.WHITE, domain)
        for k in 5:  # grietas en la base
            _view.draw_line(socket, socket + direction.rotated((k - 2) * 0.6) * (10.0 + k % 2 * 9.0)
                    * tremble * s, Color.WHITE, 2.0 * s, true)
        return
    var fly: float = clampf((_outro - 0.2) / 0.55, 0.0, 1.0)
    var goal := Vector2(_view.size.x * 0.5 - 70.0 * s, _view.size.y - 49.0 * s)
    var from: Vector2 = socket + direction * 22.0 * s
    var at: Vector2 = from.lerp(from + direction * 110.0 * s, fly).lerp(goal, fly * fly)
    if fly < 1.0:
        for k in range(4, 0, -1):  # estela
            _draw_spark(at.lerp(from, k * 0.07), (7.0 - k) * s, Color(color, 0.7 - k * 0.12))
        _draw_crystal(at, direction.rotated(fly * TAU * 1.5), lerpf(1.25, 0.4, fly) * s, color, Color.WHITE, domain)
    var burst: float = (_outro - 0.2) / 0.4
    if burst < 1.0:
        for k in 10:  # astillas
            var away: Vector2 = direction.rotated((k - 4.5) * 0.42)
            _draw_spark(socket + away * (20.0 + 70.0 * burst) * (0.7 + 0.3 * (k % 3)) * s,
                    (5.0 - k % 3) * (1.0 - burst) * s, color.lightened(0.4))


## De 0 (recién arrancado) a 1 (entero).
func _regrown(domain: Domains.Id) -> float:
    if not _torn_at.has(domain):
        return 1.0
    return clampf((_clock - _torn_at[domain]) / REGROW_TIME, 0.0, 1.0)


## Los cristalitos de la base: se caen al arrancar el grande y vuelven a brotar poco a poco.
func _draw_cluster(domain: Domains.Id, socket: Vector2, direction: Vector2, size: float, color: Color,
        grown: float) -> void:
    var s: float = _scale()
    var age: float = _clock - _torn_at.get(domain, -100.0)
    var side: Vector2 = direction.orthogonal()
    var shape: PackedVector2Array = CrystalStyle.shape(domain)
    for k in CLUSTER.size():
        var bit: Vector4 = CLUSTER[k]
        var at: Vector2 = socket + (side * bit.x + direction * bit.y) * s
        var angle: float = direction.angle() + bit.z
        if age < 1.4:  # caída con gravedad, girando
            var fallen: Vector2 = at + Vector2(bit.x * 2.6 * age, (-90.0 + 14.0 * k) * age + 420.0 * age * age) * s
            _draw_shard(shape, fallen, angle + age * (5.0 + k) * signf(bit.x), bit.w * 1.3 * size,
                    Color(color, 1.0 - age / 1.4))
        # Cada uno brota en su momento, durante la primera mitad del minuto.
        var sprout: float = 1.0 if grown >= 1.0 else clampf((grown - 0.04 - 0.05 * k) * 7.0, 0.0, 1.0)
        if sprout > 0.0:
            _draw_shard(shape, at, angle, bit.w * 1.3 * size * sprout, color)
            if fposmod(_time * 0.6 + k * 0.37, 2.0) < 0.3:
                _draw_spark(at + Vector2.from_angle(angle) * 60.0 * bit.w * 1.3 * size, 2.5 * s, Color(0.7, 1.0, 1.0))


func _draw_shard(shape: PackedVector2Array, at: Vector2, angle: float, size: float, color: Color) -> void:
    if size < 0.03:
        return
    var points: PackedVector2Array = Transform2D(angle, Vector2(size, size), 0.0, at) * shape
    _view.draw_colored_polygon(points, color.lightened(0.15))
    _view.draw_line(at, points[points.size() / 2], Color(color.lightened(0.6), color.a), 1.0, true)
    points.append(points[0])
    _view.draw_polyline(points, Color(color.darkened(0.45), color.a), 1.0, true)


## Placa cuadrada central, con el carácter del dominio enfocado.
func _draw_center(center: Vector2, s: float, font: Font) -> void:
    var user: AbilityUserComponent = _player.abilities
    _view.draw_circle(center, INNER_RADIUS * s, Color(0.06, 0.06, 0.1, 0.95))
    if _focus < 0 or _focus >= user.unlocked_fragments.size():
        return
    var domain: Domains.Id = user.unlocked_fragments[_focus]
    var data: DomainData = WorldManager.get_domain_data(domain)
    var color: Color = data.theme_color
    var half: float = 62.0 * s
    var box := Rect2(center - Vector2(half, half), Vector2(half, half) * 2.0)
    _view.draw_rect(box, Color(color.darkened(0.8), 0.9))
    _view.draw_rect(box, color, false, 2.0 * s)
    for k in 4:  # la silueta del dominio adorna las esquinas
        var out: Vector2 = Vector2(1, 1).rotated(k * PI * 0.5)
        var frame := Transform2D(out.angle(), Vector2.ONE * 0.24 * s, 0.0, center + out * half * 0.92)
        _view.draw_colored_polygon(frame * CrystalStyle.shape(domain), color)

    # Tipografía inclinada, gruesa o espaciada según el dominio.
    var style := FontVariation.new()
    style.base_font = font
    style.variation_embolden = [0.5, 0.0, 0.2, 0.3, 0.5, 0.7, 1.2, 0.3][domain]
    style.spacing_glyph = [1, 3, 1, 0, 0, 0, 0, 1][domain]
    style.variation_transform = Transform2D(Vector2(1, [0.0, 0.0, 0.0, 0.0, 0.3, 0.15, 0.0, 0.22][domain]),
            Vector2(0, 1), Vector2.ZERO)
    var width: float = half * 2.0 - 12.0 * s
    var x: float = center.x - width * 0.5
    var fs: int = int(round(17.0 * s))
    while fs > 8 and style.get_string_size(data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
        fs -= 1
    var title := Vector2(x, center.y - 34.0 * s)
    if domain == Domains.Id.NEON_GLITCH:
        var jitter: float = sin(floorf(_time * 12.0) * 5.3) * 3.0 * s
        _view.draw_string(style, title + Vector2(jitter, 0), data.display_name,
                HORIZONTAL_ALIGNMENT_CENTER, width, fs, Color(0.2, 1.0, 1.0, 0.7))
        _view.draw_string(style, title - Vector2(jitter, 0), data.display_name,
                HORIZONTAL_ALIGNMENT_CENTER, width, fs, Color(1.0, 0.2, 0.8, 0.7))
    elif domain == Domains.Id.ACUOPOLIS:
        title.y += sin(_time * 3.0) * 2.0 * s
    _view.draw_string(style, title, data.display_name, HORIZONTAL_ALIGNMENT_CENTER, width, fs, color.lightened(0.45))
    _view.draw_line(Vector2(x, center.y - 27.0 * s), Vector2(x + width, center.y - 27.0 * s), color, 1.5 * s)

    var lines: PackedStringArray = PackedStringArray(["Débil ante", _weakness_names(domain)])
    for ability: AbilityData in user.get_passive_abilities(domain):
        lines.append(ability.display_name)
    var left: float = (1.0 - _regrown(domain)) * REGROW_TIME
    if left > 0.0:
        lines.append("Recristaliza en %d s" % ceili(left))
    var fs_body: int = maxi(int(round(10.0 * s)), 8)
    for n in lines.size():
        var size_n: int = fs_body
        while size_n > 6 and font.get_string_size(lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1, size_n).x > width:
            size_n -= 1
        _view.draw_string(font, Vector2(x, center.y + (-14.0 + 14.0 * n + (6.0 if n >= 2 else 0.0)) * s),
                lines[n], HORIZONTAL_ALIGNMENT_CENTER, width, size_n,
                color.lightened(0.6) if n >= 2 else Color(1.0, 1.0, 1.0, 0.6 if n == 0 else 0.95))


## Poderes del fragmento enfocado, como tarjetas-esquirla con su emblema.
func _draw_petals(s: float, font: Font) -> void:
    var user: AbilityUserComponent = _player.abilities
    if _focus < 0 or _focus >= user.unlocked_fragments.size():
        return
    var domain: Domains.Id = user.unlocked_fragments[_focus]
    var color: Color = WorldManager.get_domain_data(domain).theme_color
    var powers: Array[AbilityData] = user.get_manual_abilities(domain)
    var fs: int = maxi(int(round(12.0 * s)), 9)
    var fs_small: int = maxi(int(round(10.0 * s)), 8)
    var out: Vector2 = _sector_direction(_focus, user.unlocked_fragments.size())
    if powers.is_empty():
        _view.draw_string(font, _center() + out * ((OUTER_RADIUS + 70.0) * s) - Vector2(70.0 * s, 0.0),
                "Solo habilidades pasivas", HORIZONTAL_ALIGNMENT_CENTER, 140.0 * s, fs_small,
                Color(1.0, 1.0, 1.0, 0.7))
        return
    for i in mini(powers.size(), _petals.size()):
        var ability: AbilityData = powers[i]
        var enter: float = clampf((_focus_time - 0.05 * i) / 0.18, 0.0, 1.0)
        var rect: Rect2 = _petals[i]
        rect.position -= out * 30.0 * s * pow(1.0 - enter, 2.0)
        var hovered: bool = i == _hover_power
        if hovered:
            rect = rect.grow(3.0 * s)
        var relation: Domains.Relation = WorldManager.preview_ability(
                ability, WorldManager.current_domain).relation
        var cooldown: float = user.get_cooldown_remaining(ability.id)
        var cut: float = 16.0 * s
        var mid: float = rect.position.y + rect.size.y * 0.5
        var card := PackedVector2Array([Vector2(rect.position.x, mid), rect.position + Vector2(cut, 0),
                Vector2(rect.end.x - cut * 0.4, rect.position.y), Vector2(rect.end.x, mid),
                rect.end - Vector2(cut * 1.6, 0), Vector2(rect.position.x + cut, rect.end.y)])
        _view.draw_colored_polygon(card, Color(color.darkened(0.55 if hovered else 0.72), 0.96))
        card.append(card[0])
        _view.draw_polyline(card, color.lightened(0.4) if hovered else color, (3.0 if hovered else 1.5) * s, true)
        var medal := Vector2(rect.position.x + 30.0 * s, mid)
        var badge := Transform2D(-PI * 0.5, Vector2.ONE * 0.66 * s, 0.0, medal + Vector2(0, 23.0 * s))
        _view.draw_colored_polygon(badge * CrystalStyle.shape(domain), color.darkened(0.15))
        CrystalStyle.icon(_view, ability.id, medal, 22.0 * s, Color.WHITE)
        if cooldown > 0.0:  # barrido de recarga
            var part: float = clampf(cooldown / maxf(ability.base_cooldown, 0.01), 0.02, 0.98)
            var wedge := PackedVector2Array([medal])
            for k in 17:
                wedge.append(medal + Vector2.from_angle(-PI * 0.5 + TAU * part * k / 16.0) * 21.0 * s)
            _view.draw_colored_polygon(wedge, Color(0.0, 0.0, 0.0, 0.7))
        var text_x: float = rect.position.x + 56.0 * s
        var width: float = rect.size.x - 70.0 * s
        var name_size: int = fs
        while name_size > 8 and font.get_string_size(ability.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > width:
            name_size -= 1
        _view.draw_string(font, Vector2(text_x, mid - 4.0 * s), ability.display_name,
                HORIZONTAL_ALIGNMENT_LEFT, width, name_size, Color.WHITE)
        var note: String = "%d · %s" % [i + 1, RELATION_TEXT[relation]]
        if cooldown > 0.0:
            note += " · %.1fs" % cooldown
        _view.draw_string(font, Vector2(text_x, mid + 14.0 * s), note,
                HORIZONTAL_ALIGNMENT_LEFT, width, fs_small, RELATION_COLORS[relation])


## Cristal que nace en `base` y apunta hacia `direction`, con la silueta de su dominio.
func _draw_crystal(base: Vector2, direction: Vector2, size: float, color: Color, edge: Color,
        domain: int) -> void:
    var frame := Transform2D(direction.angle(), Vector2(size, size), 0.0, base)
    var points: PackedVector2Array = frame * CrystalStyle.shape(domain)
    _view.draw_colored_polygon(points, color)
    var core: Vector2 = frame * Vector2(30, 0)
    for k in points.size():  # facetas: luz de un lado, sombra del otro
        var shade: Color = color.lightened(0.4) if k < points.size() / 2 else color.darkened(0.3)
        _view.draw_primitive(PackedVector2Array([core, points[k], points[(k + 1) % points.size()]]),
                PackedColorArray([color, shade, shade]), PackedVector2Array())
    CrystalStyle.motif(_view, domain, frame, color, _time)
    points.append(points[0])
    _view.draw_polyline(points, edge, maxf(2.0 * size, 1.0), true)


func _ease_back(t: float) -> float:
    return 1.0 + 2.7 * pow(t - 1.0, 3.0) + 1.7 * pow(t - 1.0, 2.0)


func _draw_spark(at: Vector2, radius: float, color: Color) -> void:
    if radius < 0.5:
        return
    _view.draw_primitive(PackedVector2Array([at + Vector2(0, -radius * 1.8), at + Vector2(radius, 0),
            at + Vector2(0, radius * 1.8), at + Vector2(-radius, 0)]),
            PackedColorArray([color, color, color, color]), PackedVector2Array())


## Fragmentos ante los que `fragment` es vulnerable ("Debilidades Globales").
func _weakness_names(fragment: Domains.Id) -> String:
    var names: PackedStringArray = PackedStringArray()
    var list: Array = DomainRelations.WEAK_TO.get(fragment, [])
    for weak_domain: Domains.Id in list:
        var data: DomainData = WorldManager.get_domain_data(weak_domain)
        if data != null:
            names.append(data.color_name)
    return ", ".join(names) if not names.is_empty() else "nadie"
