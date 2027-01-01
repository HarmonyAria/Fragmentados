extends Node2D
## Sala para probar poderes: un vestíbulo sin dominio y 8 bahías, una por dominio.
## Abre levels/sala_de_poderes/sala_de_poderes.tscn y pulsa F6.

const BAY: float = 720.0
const HELP: String = "B / N bahía · R reiniciar · U cristales · F2 enemigos inofensivos · F3 vaciar energía · F4 vida al 16% · H dañarte"
## Tercer enemigo de cada bahía: bruto, saltador o tirador, por turnos.
const EXTRA: Array[int] = [1, 2, 3]

var _player: PlayerCharacter
var _enemies: Array[Enemy] = []
var _bay: int = -1
var _harmless: bool = false
var _info: Label


func _ready() -> void:
	_player = $Player as PlayerCharacter
	_player.set_placeholder_visible(false)  # la escena del jugador ya trae su sprite
	_solid(Rect2(-BAY, 0.0, BAY * 9.0, 60.0))
	_solid(Rect2(-BAY - 40.0, -600.0, 40.0, 660.0))
	_solid(Rect2(BAY * 8.0, -600.0, 40.0, 660.0))
	_text(Vector2(-BAY * 0.75, -175.0), "Vestíbulo (sin dominio)\nPulsa N para ir a la primera bahía", Color.WHITE)
	for i in 8:
		_build_bay(i)

	add_child(BeatBackground.new())
	add_child(FragmentHud.new())
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_info = Label.new()
	_info.add_theme_font_size_override(&"font_size", 14)
	_info.position = Vector2(14.0, 190.0)
	layer.add_child(_info)

	WorldManager.domain_changed.connect(_on_domain_changed)
	_player.abilities.fragment_changed.connect(_on_fragment_changed)
	_refresh_info()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_N:
			_go_to(_current_bay() + 1)
		KEY_B:
			_go_to(_current_bay() - 1)
		KEY_R:
			_player.stats.reset()
			_player.abilities.reset()
			_spawn_enemies(_bay)
		KEY_U:
			_cycle_unlocked()
		KEY_F2:
			_harmless = not _harmless
			_spawn_enemies(_bay)
			_refresh_info()
		KEY_F3:
			_player.stats.drain_energy(_player.stats.energy)
		KEY_F4:
			_player.stats.set_health(_player.stats.max_health * 0.16)


## Simula el progreso: 1, 2, ... 8 cristales y vuelta a empezar.
func _cycle_unlocked() -> void:
	var user: AbilityUserComponent = _player.abilities
	var count: int = user.unlocked_fragments.size() % 8 + 1
	if count == 1:
		user.switch_fragment(Domains.Id.NEON_GLITCH)
	user.unlocked_fragments.clear()
	for i in count:
		user.unlocked_fragments.append(i as Domains.Id)
	_refresh_info()


func _current_bay() -> int:
	return clampi(floori(_player.global_position.x / BAY), -1, 7)


func _go_to(index: int) -> void:
	var bay: int = clampi(index, -1, 7)
	_player.global_position = Vector2(bay * BAY + 150.0, -40.0)
	_player.velocity = Vector2.ZERO
	_player.reset_physics_interpolation()


func _build_bay(index: int) -> void:
	var domain := index as Domains.Id
	var data: DomainData = WorldManager.get_domain_data(domain)
	var left: float = index * BAY

	var back := Polygon2D.new()
	back.polygon = _corners(Rect2(left, -600.0, BAY, 600.0))
	back.color = Color(data.theme_color, 0.12)
	back.z_index = -5
	add_child(back)

	var zone := DomainZone.new()
	zone.domain = domain
	zone.collision_layer = 0
	zone.collision_mask = 2
	_add_shape(zone, Rect2(left, -600.0, BAY, 660.0))
	zone.body_entered.connect(_on_bay_entered.bind(index))
	add_child(zone)

	var weak: PackedStringArray = PackedStringArray()
	for other in 8:
		if DomainRelations.is_weak_to(domain, other as Domains.Id):
			weak.append(WorldManager.get_domain_data(other as Domains.Id).color_name)
	_text(Vector2(left + 170.0, -180.0), "%s (%s)\nDébil ante: %s" % [
			data.display_name, data.color_name, ", ".join(weak)], data.theme_color)

	# Pilar colgante y techo para Cinética Urbana (se pasa caminando por debajo).
	_solid(Rect2(left + 80.0, -300.0, 30.0, 224.0))
	_solid(Rect2(left + 110.0, -300.0, 150.0, 20.0))
	_solid(Rect2(left + 280.0, -100.0, 110.0, 12.0), true)

	var anchor := GrapplePoint.new()
	anchor.position = Vector2(left + 440.0, -210.0)
	add_child(anchor)


func _spawn_enemies(index: int) -> void:
	for enemy: Enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_enemies.clear()
	if index < 0:
		return
	# El centinela es mecánico: sirve para Infiltración de Código.
	var kinds: Array[int] = [0, 4, EXTRA[index % EXTRA.size()]]
	for i in kinds.size():
		var enemy: Enemy = EnemyFactory.create(kinds[i] as EnemyFactory.Kind)
		enemy.domain = index as Domains.Id
		enemy.position = Vector2(index * BAY + 430.0 + i * 100.0, -40.0)
		add_child(enemy)
		if _harmless:
			enemy.move_speed = 0.0
			enemy.contact_damage = 0.0
			enemy.shoot_damage = 0.0
		_enemies.append(enemy)


# Solo existen los enemigos de la bahía en la que estás.
func _on_bay_entered(body: Node2D, index: int) -> void:
	if body == _player and index != _bay:
		_bay = index
		_spawn_enemies.call_deferred(index)


func _on_domain_changed(_previous: Domains.Id, _current: Domains.Id) -> void:
	_refresh_info()


func _on_fragment_changed(_domain: Domains.Id) -> void:
	_refresh_info()


func _refresh_info() -> void:
	var lines: PackedStringArray = PackedStringArray([HELP])
	if _harmless:
		lines.append("Enemigos inofensivos")
	var abilities: Array[AbilityData] = _player.abilities.get_manual_abilities()
	abilities.append_array(_player.abilities.get_passive_abilities())
	for ability: AbilityData in abilities:
		var result: AbilityResolution = WorldManager.resolve_ability(ability)
		lines.append("%s: %s · potencia x%.2f · CD %.1fs" % [
				ability.display_name, PowerWheel.RELATION_TEXT[result.relation],
				result.potency, result.cooldown])
	_info.text = "\n".join(lines)


func _solid(rect: Rect2, one_way: bool = false) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	_add_shape(body, rect).one_way_collision = one_way
	var visual := Polygon2D.new()
	visual.polygon = _corners(rect)
	visual.color = Color(0.3, 0.3, 0.34)
	body.add_child(visual)
	add_child(body)


func _add_shape(body: CollisionObject2D, rect: Rect2) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	return shape


func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)])


func _text(at: Vector2, content: String, color: Color) -> void:
	var label := Label.new()
	label.text = content
	label.position = at
	label.modulate = color
	add_child(label)
