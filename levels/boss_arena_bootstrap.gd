extends Node2D
## Escenario de prueba del jefe. Adjúntalo al nodo RAÍZ de una escena que tenga al jugador.
## Crea (opcional) un suelo ancho con paredes, añade el HUD y coloca el COLOSO frente a ti.
## Las paredes sirven para probar que la Carga Sobrecargada lo aturde al chocar.

@export var add_hud: bool = true
## Crea suelo y paredes. Desactívalo si tu escena ya tiene su propia arena.
@export var build_arena: bool = true
@export var arena_half_width: float = 1100.0
@export var boss_offset: Vector2 = Vector2(720.0, -90.0)
## Puntos de enganche (Anclaje de Red Cinética), relativos al jugador.
@export var anchor_offsets: Array[Vector2] = [
	Vector2(-300.0, -230.0), Vector2(120.0, -260.0), Vector2(520.0, -230.0),
]

var _origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null:
		_origin = player.global_position

	if build_arena:
		_build_arena()
	if add_hud:
		add_child(BeatBackground.new())
		add_child(FragmentHud.new())

	var boss: Enemy = EnemyFactory.create(EnemyFactory.Kind.BOSS)
	add_child(boss)
	boss.global_position = _origin + boss_offset

	for offset: Vector2 in anchor_offsets:
		var anchor := GrapplePoint.new()
		add_child(anchor)
		anchor.global_position = _origin + offset


## Suelo y dos paredes en la capa 1 (mundo), con un dibujo gris para verlos.
func _build_arena() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	var floor_top: float = _origin.y + 24.0
	_add_block(body, Vector2(0.0, floor_top + 20.0) + Vector2(_origin.x, 0.0),
			Vector2(arena_half_width * 2.0 + 80.0, 40.0))
	_add_block(body, Vector2(_origin.x - arena_half_width, floor_top - 300.0),
			Vector2(40.0, 700.0))
	_add_block(body, Vector2(_origin.x + arena_half_width, floor_top - 300.0),
			Vector2(40.0, 700.0))


func _add_block(body: StaticBody2D, center: Vector2, size: Vector2) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = center
	body.add_child(shape)

	var half: Vector2 = size * 0.5
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([
		center + Vector2(-half.x, -half.y), center + Vector2(half.x, -half.y),
		center + Vector2(half.x, half.y), center + Vector2(-half.x, half.y),
	])
	visual.color = Color(0.3, 0.3, 0.34)
	body.add_child(visual)
