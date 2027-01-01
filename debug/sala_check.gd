extends Node
## Recorre la sala y usa todos los poderes en las 8 bahías. Abre sala_check.tscn y pulsa F6.

var _fails: int = 0


func _ready() -> void:
	var room: Node = (load("res://levels/sala_de_poderes/sala_de_poderes.tscn") as PackedScene).instantiate()
	add_child(room)
	var player := room.get_node("Player") as PlayerCharacter
	await _frames(30)
	for bay in 8:
		room.call("_go_to", bay)
		await _frames(30)
		_expect(WorldManager.current_domain == bay, "dominio de la bahía %d" % bay)
		_expect(player.is_on_floor(), "suelo en la bahía %d" % bay)
		_expect(get_tree().get_nodes_in_group(&"enemy").size() == 3, "3 enemigos en la bahía %d" % bay)
		for fragment in 8:
			player.stats.reset()
			player.abilities.switch_fragment(fragment as Domains.Id)
			player.abilities.reset()
			for slot in 3:
				player.abilities.try_use(slot)
				await _frames(2)

	# Las pasivas cambian de fuerza con el dominio (Reserva de Bruto, tras sus 3 s).
	player.abilities.switch_fragment(Domains.Id.UMBRA_SANGUINEA)
	room.call("_go_to", 7)
	await _frames(10)
	player.stats.reset()
	player.abilities.reset()
	await _frames(200)
	var at_home: float = player.buffs.damage_dealt_mult
	room.call("_go_to", 6)  # Tartarus castiga al Rosa
	await _frames(10)
	var punished: float = player.buffs.damage_dealt_mult
	print("Reserva de Bruto: origen x%.2f, castigo x%.2f" % [at_home, punished])
	_expect(punished < at_home, "la pasiva se debilita con el castigo")

	print("sala_check: ", "OK" if _fails == 0 else "%d FALLOS" % _fails)
	get_tree().quit(_fails)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("FALLO: ", what)
