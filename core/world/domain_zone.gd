class_name DomainZone
extends Area2D
## Colócala en cada nivel/sala. Avisa al WorldManager cuando el jugador entra y sale.
## Requiere que el jugador esté en el grupo "player".
##
## El dominio activo es el de la última zona en la que está el jugador. Al salir de todas
## las zonas no hay dominio. Si una zona está dentro de otra (p. ej. una sala de Acuópolis
## dentro de un nivel Neon Glitch), al salir de la interior vuelves al dominio de la exterior.

@export var domain: Domains.Id = Domains.Id.NEON_GLITCH
@export var player_group: StringName = &"player"
## Actívalo en la zona raíz del nivel para fijar el dominio al cargar la escena.
@export var activate_on_ready: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if activate_on_ready:
		WorldManager.zone_entered(get_instance_id(), domain)


func _exit_tree() -> void:
	# Al cambiar de escena o cerrar el juego la zona desaparece: se retira de la pila.
	var world: Node = get_node_or_null("/root/WorldManager")
	if world != null:
		world.call("zone_exited", get_instance_id())


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(player_group):
		WorldManager.zone_entered(get_instance_id(), domain)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group(player_group):
		WorldManager.zone_exited(get_instance_id())
