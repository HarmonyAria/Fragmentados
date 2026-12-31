class_name BodyComponent
extends Node
## Aplica el cuerpo elegido al jugador: estadísticas, movimiento, combate, tamaño y color.
## La crea PlayerCharacter. Se cambia en caliente con las teclas 7-8-9-0 o desde el HUD.

signal body_changed(body: PlayerBodyData)

var bodies: Array[PlayerBodyData] = []
var current: PlayerBodyData
var current_index: int = -1

var _player: PlayerCharacter
var _captured: bool = false
var _base_health: float = 100.0
var _base_energy: float = 100.0
var _base_energy_regen: float = 8.0
var _base_gravity: float = 1100.0
var _base_melee_cooldown: float = 0.35
var _size: Vector2 = Vector2(24.0, 40.0)
var _trim: Polygon2D
var trim_visible: bool = true


func setup(player: PlayerCharacter) -> void:
    _player = player
    bodies = PlayerBodies.build_all()


func select(index: int) -> void:
    if index < 0 or index >= bodies.size() or index == current_index:
        return
    current_index = index
    apply(bodies[index])


func apply(body: PlayerBodyData) -> void:
    var stats: StatsComponent = _player.stats
    var movement: MovementComponent = _player.movement
    var melee: MeleeAttackComponent = _player.melee

    var collision := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
    var rect: RectangleShape2D = collision.shape as RectangleShape2D if collision != null else null

    if not _captured:
        _captured = true
        _base_health = stats.max_health
        _base_energy = stats.max_energy
        _base_energy_regen = stats.base_energy_regen
        _base_gravity = movement.gravity
        _base_melee_cooldown = melee.cooldown
        if rect != null:
            _size = rect.size

    # Conserva el porcentaje de vida y energía al cambiar de cuerpo.
    var health_ratio: float = stats.health / maxf(stats.max_health, 1.0)
    var energy_ratio: float = stats.energy / maxf(stats.max_energy, 1.0)
    stats.max_health = _base_health * body.health_mult
    stats.max_energy = _base_energy * body.energy_mult
    stats.base_energy_regen = _base_energy_regen * body.energy_regen_mult
    stats.body = body
    stats.set_health(stats.max_health * health_ratio)
    stats.energy = clampf(stats.max_energy * energy_ratio, 0.0, stats.max_energy)
    stats.energy_changed.emit(stats.energy, stats.max_energy)

    movement.max_air_jumps = body.air_jumps
    movement.gravity = _base_gravity * body.gravity_mult
    melee.cooldown = _base_melee_cooldown * body.melee_cooldown_mult

    _resize(body.size, rect)
    _paint(body)
    current = body
    body_changed.emit(body)


## Cambia colisión y dibujo manteniendo los pies en el mismo sitio (para no hundirte en el suelo).
func _resize(new_size: Vector2, rect: RectangleShape2D) -> void:
    if rect != null:
        rect.size = new_size
    _player.body_visual.polygon = PackedVector2Array([
        Vector2(-new_size.x * 0.5, -new_size.y * 0.5), Vector2(new_size.x * 0.5, -new_size.y * 0.5),
        Vector2(new_size.x * 0.5, new_size.y * 0.5), Vector2(-new_size.x * 0.5, new_size.y * 0.5),
    ])
    _player.global_position.y += (_size.y - new_size.y) * 0.5
    _size = new_size


## Franja de color en la parte baja del cuerpo para distinguir el tipo.
func _paint(body: PlayerBodyData) -> void:
    if _trim == null:
        _trim = Polygon2D.new()
        _player.add_child(_trim)
    var half: Vector2 = body.size * 0.5
    _trim.polygon = PackedVector2Array([
        Vector2(-half.x, half.y - 7.0), Vector2(half.x, half.y - 7.0),
        Vector2(half.x, half.y), Vector2(-half.x, half.y),
    ])
    _trim.color = body.tint
    _trim.visible = trim_visible


func set_trim_visible(show_it: bool) -> void:
    trim_visible = show_it
    if _trim != null:
        _trim.visible = show_it
