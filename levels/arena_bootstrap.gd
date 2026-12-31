extends Node2D
## Adjúntalo al nodo RAÍZ de tu nivel de prueba.
## Añade el HUD y coloca enemigos de entrenamiento (con respawn) alrededor del jugador.

@export var add_hud: bool = true
@export var respawn_seconds: float = 4.0
## Posiciones relativas al jugador. Y negativa = aparecen un poco en el aire y caen al suelo.
@export var spawn_offsets: Array[Vector2] = [
	Vector2(320.0, -40.0), Vector2(560.0, -40.0), Vector2(-380.0, -40.0),
	Vector2(800.0, -40.0), Vector2(1040.0, -40.0),
]
## Tipo de cada enemigo: 0 Zángano · 1 Bruto · 2 Saltador · 3 Tirador · 4 Centinela (mecánico).
@export var spawn_kinds: Array[int] = [0, 1, 2, 3, 4]
## Dominio de cada enemigo (valor de Domains.Id): 6 Tartarus, 4 Cénit Abyss, 5 Astrópolis, 3 Natura Vertice, 0 Neon Glitch.
## Prueba las debilidades: con Azul equipado, el enemigo de Cénit Abyss te hace x1.35.
@export var spawn_domains: Array[int] = [6, 4, 5, 3, 0]
## Puntos de enganche para el Anclaje de Red Cinética (posiciones relativas al jugador).
@export var anchor_offsets: Array[Vector2] = [Vector2(260.0, -190.0), Vector2(520.0, -210.0), Vector2(-260.0, -190.0)]

var _origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null:
		_origin = player.global_position

	if add_hud:
		add_child(BeatBackground.new())
		add_child(FragmentHud.new())

	for i in spawn_offsets.size():
		_spawn(i)

	for offset: Vector2 in anchor_offsets:
		var anchor := GrapplePoint.new()
		add_child(anchor)
		anchor.global_position = _origin + offset


func _spawn(index: int) -> void:
	var kind: int = spawn_kinds[index] if index < spawn_kinds.size() else 0
	var enemy: Enemy = EnemyFactory.create(kind as EnemyFactory.Kind)
	if index < spawn_domains.size():
		enemy.domain = spawn_domains[index] as Domains.Id
	add_child(enemy)
	enemy.global_position = _origin + spawn_offsets[index]
	enemy.died.connect(_on_enemy_died.bind(index))


func _on_enemy_died(_enemy: Enemy, index: int) -> void:
	await get_tree().create_timer(respawn_seconds).timeout
	_spawn(index)
