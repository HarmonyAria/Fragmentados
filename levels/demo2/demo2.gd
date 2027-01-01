@tool
extends Node2D
## Segunda demo (cerrada): casa -> caminata con vecinos -> árbol -> conversación -> el sol agrietado.
## Abre levels/demo2/demo2.tscn y pulsa F6. Los textos se editan en el Inspector (nodo raíz).

enum Stage { CHOOSE, WALK, TALK, ENDING }
enum Pose { APART, SIT, HANDS }

@export_group("Historia")
## [posición x, nombre, frase].
@export var npcs: Array = [
	[650.0, "Panadera", "Desde que el mundo se partió, el pan me sabe igual todos los días."],
	[1150.0, "Niño", "¡Mira! Ese arcoíris llega hasta otro mundo. ¿Habrá alguien del otro lado?"],
	[1700.0, "Anciano", "Junto al árbol hay alguien que no se ha movido en toda la tarde..."],
]
## [quién, texto, postura: 0 de pie, 1 sentados, 2 de la mano]. Quién "" = acción sin voz.
@export var talk: Array = [
	["Tú", "Hola... ¿cómo estás?", Pose.APART],
	["???", "...", Pose.APART],
	["", "Te sientas a su lado. Los dos miran el horizonte.", Pose.SIT],
	["Tú", "Oye... sé que no tengo por qué meterme en tu vida.", Pose.SIT],
	["???", "¿Y entonces?", Pose.SIT],
	["Tú", "Entonces me voy a meter igual. No pienso dejarte a solas. Ni aunque nos separe un mundo entero.", Pose.SIT],
	["???", "¿Y de qué sirve? Si ya lo perdí todo.", Pose.SIT],
	["", "Te levantas y tomas sus manos.", Pose.HANDS],
	["Tú", "¡Escúchame bien! No me importa si tengo que destruir al mismísimo dios.", Pose.HANDS],
	["Tú", "Por nada de este mundo te voy a soltar.", Pose.HANDS],
	["Tú", "Te haré compañía todos los días, hasta que el destino junte nuestros caminos.", Pose.HANDS],
	["Tú", "Así que, por favor... déjame ayudarte a sentirte mejor.", Pose.HANDS],
	["???", "...", Pose.HANDS],
	["", "Sus dedos aprietan los tuyos. Por primera vez, levanta la mirada.", Pose.HANDS],
	["???", "...¿Todos los días?", Pose.HANDS],
	["Tú", "Todos.", Pose.HANDS],
]
const SPEED: float = 130.0
const GROUND: float = 520.0
const TREE_X: float = 2400.0

var _stage: Stage = Stage.CHOOSE
var _x: float = 200.0
var _page: int = 0
var _time: float = 0.0
var _text: Label
var _menu: HBoxContainer
var _noa: Node2D
var _friend: Node2D
var _heroes: Dictionary = {}  # femenino (bool) -> vista 3/4, con la de lado en el meta "side"
var _friends: Dictionary = {}
var _hand_gap: float = 41.0  # separación a la que se tocan las manos
## Puntos de contacto de las cinemáticas, medidos desde el pie del tronco (ajustables en el Inspector).
@export var root_sit_p1 := Vector2(-98, 0)    # quien juega, recostado contra la raíz
@export var root_sit_p2 := Vector2(-39, -33)   # la otra persona, sobre la raíz elevada

var _stand: float = 0.0     # 0 = en la raíz, 1 = de pie
var _hands_time: float = 0.0
var _crack: Node2D
var _turner: Node2D  # funde la vista 3/4 con la lateral
var _sun_zoom: float = 1.0
var _art: Dictionary = {}
var _walking: bool = false
var _facing: float = 1.0
var _noa_x: float = 0.0  # posición suavizada durante la charla
var _pose: int = -1
var _world_xf := Transform2D.IDENTITY
var _close: float = 0.0  # 0 = plano general, 1 = acercamiento a los dos
var _extra: Dictionary = {}  # arte opcional: nombre -> [textura, zona dibujada]
var _final: VBoxContainer
var _cam: float = 0.0  # una sola cámara para todo
var _dialog: CanvasLayer
var _villagers: Dictionary = {}
var _speaker: String = ""  # vecino que está hablando
var _ambient_light: CanvasModulate
var _lights: Array[PointLight2D] = []
var _used_lights: int = 0
# Lo que cambia entre demo 2 y demo 2b
@export var sun_breaks: bool = true
@export var look_up_page: int = 13  # línea en la que la otra persona levanta la mirada
@export var final_lines: Array = [["«Todos.»", 24, Color("c9a9b8")], ["Fin de la segunda demo", 38, Color.WHITE]]
var _players: Array[AudioStreamPlayer] = []
var _song: StringName = &""
var _touch: CanvasLayer
var _arrows: Array[TouchScreenButton] = []
var _front: Node2D  # plantas por delante de los personajes

## Escena que abre "Volver a empezar".
@export_file("*.tscn") var restart_scene: String = "res://levels/demo/demo.tscn"

## Solo en el editor: qué momento de la demo se dibuja.
@export_enum("Menú", "Pueblo", "Sentados", "De la mano") var vista_previa: int = 1:
	set(value):
		vista_previa = value
		if Engine.is_editor_hint() and is_node_ready():
			_preview()


func _ready() -> void:
	if not Engine.is_editor_hint():
		InputSetup.ensure_actions()
	var layer := CanvasLayer.new()
	add_child(layer)
	_text = Label.new()
	_text.position = Vector2(76, 548)
	_text.size = Vector2(1000, 90)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override(&"font_size", 22)
	_text.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_text.add_theme_constant_override(&"outline_size", 8)
	layer.add_child(_text)
	_menu = HBoxContainer.new()
	_menu.add_theme_constant_override(&"separation", 160)
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.position = Vector2(0, 450)
	_menu.size = Vector2(1152, 60)
	layer.add_child(_menu)
	for female: bool in [true, false]:
		var button := Button.new()
		button.text = "Femenino" if female else "Masculino"
		button.custom_minimum_size = Vector2(200, 52)
		button.add_theme_font_size_override(&"font_size", 22)
		button.pressed.connect(choose.bind(female))
		_menu.add_child(button)
		if not Engine.is_editor_hint() and female == GameSession.female:
			button.grab_focus.call_deferred()
	_text.text = "Elige tu personaje"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for art: String in ["cielo.jpg", "colinas.png", "suelo.png", "casa.png", "arbol.png"]:
		var path: String = "res://assets/escenario/" + art
		if ResourceLoader.exists(path):
			_art[art.get_basename()] = load(path)
	for art: String in ["panaderia", "casa2", "pozo", "cerca", "farol", "panadera", "nino", "anciano"]:
		var file: String = "res://assets/escenario/%s.png" % art
		if ResourceLoader.exists(file):
			var texture: Texture2D = load(file)
			_extra[art] = [texture, _solid_rect(texture.get_image())]
	_build_ui()
	_build_lights()
	_front = Node2D.new()
	_front.z_index = 50
	_front.draw.connect(_draw_front)
	add_child(_front)
	for female: bool in [true, false]:
		var id: String = "noa" if female else "noa_m"
		var hero: Node2D = _rig("res://assets/personajes/%s/%s.tscn" % [id, id])
		var side: Node2D = _rig("res://assets/personajes/%s_lat/%s_lat.tscn" % [id, id])
		if hero != null and side != null:
			hero.set_meta(&"side", side)
		_heroes[female] = hero
		var other: String = "amigo" if female else "amiga"
		_friends[female] = _rig("res://assets/personajes/%s/%s.tscn" % [other, other])
	_noa = _heroes[true]
	_friend = _friends[true]
	_crack = load("res://levels/demo2/sol_roto.gd").new()
	add_child(_crack)
	_turner = load("res://levels/demo2/giro.gd").new()
	add_child(_turner)
	for who: String in ["Panadera", "Niño", "Anciano"]:
		var id: String = {"Panadera": "panadera", "Niño": "nino", "Anciano": "anciano"}[who]
		var villager: Node2D = _rig("res://assets/personajes/%s/%s.tscn" % [id, id])
		if villager != null:
			_villagers[who] = villager
	for female: bool in _heroes:  # el protagonista siempre por delante de quien cruce
		var hero: Node2D = _heroes[female]
		if hero == null:
			continue
		for view: Node2D in [hero, hero.get_meta(&"side", hero)]:
			if view.has_meta(&"raised"):
				continue
			view.set_meta(&"raised", true)
			for part: Node in view.find_children("*", "Sprite2D", true, false):
				(part as Sprite2D).z_index += 20
	_dialog = load("res://levels/demo2/caja_dialogo.gd").new()
	add_child(_dialog)
	var letters: Font = load("res://assets/ui/cristalina.ttf")
	_text.add_theme_font_override(&"font", letters)
	for button: Node in _menu.get_children() + _final.get_children():
		(button as Control).add_theme_font_override(&"font", letters)
	if Engine.is_editor_hint():
		layer.visible = false
		_dialog.visible = false
		set_process_unhandled_input(false)
		_preview()
		return
	_build_touch()
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()


## Coloca la demo en un momento fijo para verla en el editor.
func _preview() -> void:
	_stage = [Stage.CHOOSE, Stage.WALK, Stage.TALK, Stage.TALK][vista_previa]
	_x = 900.0 if vista_previa < 2 else TREE_X - 210.0
	_noa_x = _x
	_page = -1
	if vista_previa >= 2:
		var pose: Pose = Pose.SIT if vista_previa == 2 else Pose.HANDS
		for i: int in talk.size():
			if talk[i][2] == pose:
				_page = i
				break
		_close = 1.0
		_stand = 1.0 if pose == Pose.HANDS else 0.0
		_hands_time = 2.0
		_noa_x = _talk_x(pose)
	else:
		_close = 0.0
	_place_handles()
	queue_redraw()


# --- Marcadores del editor: se arrastran para mover a los personajes ----------

var _handles: Dictionary = {}  # nombre -> última posición puesta


func _preview_cam() -> float:
	return clampf(_x - 500.0, 0.0, TREE_X - 800.0)


func _place_handles() -> void:
	var cam: float = _preview_cam()
	var spots: Dictionary = {}
	if vista_previa == 1:
		for i: int in npcs.size():
			spots["Vecino%d" % (i + 1)] = Vector2(float(npcs[i][0]) - cam, GROUND)
	elif vista_previa == 2:
		spots["JugadorSentado"] = Vector2(TREE_X - cam, GROUND) + root_sit_p1
		spots["AmigoSentado"] = Vector2(TREE_X - cam, GROUND) + root_sit_p2
	_handles = spots
	for child: Node in get_children():
		if child is Marker2D:
			(child as Marker2D).visible = spots.has(String(child.name))
			if spots.has(String(child.name)):
				(child as Marker2D).position = spots[String(child.name)]


func _read_handles() -> void:
	var base := Vector2(TREE_X - _preview_cam(), GROUND)
	for key: String in _handles:
		var marker := get_node_or_null(key) as Marker2D
		if marker == null or marker.position == _handles[key]:
			continue
		_handles[key] = marker.position
		if key == "JugadorSentado":
			root_sit_p1 = marker.position - base
			_noa_x = _talk_x(Pose.SIT)
		elif key == "AmigoSentado":
			root_sit_p2 = marker.position - base
		else:
			var moved: Array = npcs.duplicate(true)
			moved[int(key.trim_prefix("Vecino")) - 1][0] = roundf(marker.position.x + _preview_cam())
			npcs = moved
		queue_redraw()


## La escena está dibujada para 1152x648: en pantallas más anchas se amplía, pegada al suelo, hasta llenarlas.
func _fit_screen() -> void:
	var view: Vector2 = get_viewport_rect().size
	var k: float = maxf(view.x / 1152.0, view.y / 648.0)
	get_viewport().canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, Vector2((view.x - 1152.0 * k) * 0.5, view.y - 648.0 * k))
	# los textos y botones no se amplían, solo se centran
	for layer: CanvasLayer in [_menu.get_parent(), _dialog]:
		layer.offset = (view - Vector2(1152, 648)) * Vector2(0.5, 1.0)
	_arrows[0].position = Vector2(40, view.y - 220.0)
	_arrows[1].position = Vector2(190, view.y - 220.0)
	_arrows[2].position = Vector2(view.x - 160.0, view.y - 220.0)


## Botones en pantalla: izquierda, derecha y E. Solo se ven en pantallas táctiles.
func _build_touch() -> void:
	_touch = CanvasLayer.new()
	_touch.layer = 10
	add_child(_touch)
	var circle := GradientTexture2D.new()
	circle.gradient = Gradient.new()
	circle.gradient.offsets = PackedFloat32Array([0.0, 0.92, 1.0])
	circle.gradient.colors = PackedColorArray([Color(0.12, 0.08, 0.17, 0.6), Color(0.12, 0.08, 0.17, 0.6), Color(0, 0, 0, 0)])
	circle.fill = GradientTexture2D.FILL_RADIAL
	circle.fill_from = Vector2(0.5, 0.5)
	circle.fill_to = Vector2(1.0, 0.5)
	circle.width = 120
	circle.height = 120
	for data: Array in [["<", &"move_left"], [">", &"move_right"], ["E", &""]]:
		var button := TouchScreenButton.new()
		button.texture_normal = circle
		button.action = data[1]
		button.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
		button.self_modulate.a = 0.0  # la textura solo define la zona táctil; el fondo lo dibuja el Panel
		var back := Panel.new()
		back.size = Vector2(120, 120)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.12, 0.08, 0.17, 0.7)
		style.border_color = Color("ffd08a")
		style.set_border_width_all(3)
		style.set_corner_radius_all(60)
		back.add_theme_stylebox_override(&"panel", style)
		button.add_child(back)
		var label := Label.new()
		label.text = data[0]
		label.size = Vector2(120, 120)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", 48)
		button.add_child(label)
		_touch.add_child(button)
		_arrows.append(button)
	_arrows[2].pressed.connect(interact)


## El sol se rompe: los personajes y el árbol salen de cuadro.
func _fading() -> bool:
	return _stage == Stage.ENDING and sun_breaks


func _track() -> StringName:
	match _stage:
		Stage.CHOOSE:
			return &"v2_1_menu"
		Stage.WALK:
			return &"v2_2_pueblo"
		Stage.TALK:
			var hands: bool = _page >= 0 and talk[clampi(_page, 0, talk.size() - 1)][2] == Pose.HANDS
			return &"v2_3b_promesa" if hands else &"v2_3a_tristeza"
	return &"v4_4_demoniaco" if sun_breaks else &"v2_3b_promesa"


## Fundido cruzado entre la canción que suena y la nueva; todas en bucle.
func _music(song: StringName) -> void:
	if song == _song:
		return
	_song = song
	if _players.is_empty():
		for i: int in 2:
			var created := AudioStreamPlayer.new()
			created.volume_db = -60.0
			add_child(created)
			_players.append(created)
	var path: String = "res://assets/musica/%s.ogg" % song
	if not ResourceLoader.exists(path):
		push_warning("demo2: no encuentro " + path)
		return
	var stream: AudioStreamOggVorbis = load(path)
	stream.loop = true
	var old: AudioStreamPlayer = _players[0]
	var new: AudioStreamPlayer = _players[1]
	_players.reverse()
	new.stream = stream
	new.play()
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(new, "volume_linear", 0.17, 1.5)
	tween.tween_property(old, "volume_linear", 0.0, 1.5)


func _build_lights() -> void:
	_ambient_light = CanvasModulate.new()
	add_child(_ambient_light)
	var fall := Gradient.new()
	fall.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fall.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = fall
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	for i: int in 8:  # pocas y reutilizadas: solo alumbran las que están en pantalla
		var light := PointLight2D.new()
		light.texture = texture
		light.color = Color("ffb45e")
		light.enabled = false
		add_child(light)
		_lights.append(light)


## Coloca una luz en coordenadas del mundo (ya restada la cámara).
func _light(at: Vector2, radius: float, energy: float) -> void:
	var screen: Vector2 = _world_xf * at
	var size: float = radius * _world_xf.get_scale().x
	if _used_lights >= _lights.size() or screen.x < -size or screen.x > 1152.0 + size:
		return
	var light: PointLight2D = _lights[_used_lights]
	_used_lights += 1
	light.enabled = true
	light.position = screen
	light.texture_scale = size / 128.0
	light.energy = energy


func _build_ui() -> void:
	var layer: Node = _menu.get_parent()
	_menu.position.y = 545.0
	for button: Button in _menu.get_children():
		_style(button)
	_text.position.y = 40.0
	_text.add_theme_font_size_override(&"font_size", 40)
	_text.text = "¿Quién eres?"
	_final = VBoxContainer.new()
	_final.position = Vector2(376, 372)
	_final.size = Vector2(400, 260)
	_final.add_theme_constant_override(&"separation", 8)
	_final.visible = false
	layer.add_child(_final)
	for line: Array in final_lines:
		var label := Label.new()
		label.text = line[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", line[1])
		label.add_theme_color_override(&"font_color", line[2])
		label.add_theme_color_override(&"font_outline_color", Color("1a0c18"))
		label.add_theme_constant_override(&"outline_size", 9)
		_final.add_child(label)
	for text: String in ["Volver a empezar", "Salir"]:
		var button := Button.new()
		button.text = text
		_style(button)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_restart if text != "Salir" else get_tree().quit)
		_final.add_child(button)


func _restart() -> void:
	get_viewport().canvas_transform = Transform2D.IDENTITY  # _fit_screen la deja ampliada
	get_tree().change_scene_to_file(restart_scene)


## Zona ocupada por el dibujo: une las manchas grandes e ignora marcas de agua y motas.
func _solid_rect(image: Image) -> Rect2:
	if image.is_compressed():
		image.decompress()
	var bitmap := BitMap.new()
	bitmap.create_from_image_alpha(image, 0.5)
	var boxes: Array[Rect2] = []
	var largest: float = 0.0
	for polygon: PackedVector2Array in bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO, image.get_size())):
		var box := Rect2(polygon[0], Vector2.ZERO)
		for point: Vector2 in polygon:
			box = box.expand(point)
		boxes.append(box)
		largest = maxf(largest, box.get_area())
	var result := Rect2()
	for box: Rect2 in boxes:
		if box.get_area() >= largest * 0.05:
			result = box if result.size == Vector2.ZERO else result.merge(box)
	return result if result.size != Vector2.ZERO else Rect2(Vector2.ZERO, image.get_size())


func _style(button: Button) -> void:
	button.custom_minimum_size = Vector2(230, 54)
	button.add_theme_font_size_override(&"font_size", 22)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(27)
		box.bg_color = Color(0.12, 0.08, 0.17, 0.82)
		box.border_color = Color("ffd08a")
		if state == &"focus":
			box.draw_center = false
			box.set_border_width_all(3)
		elif state != &"normal":
			box.bg_color = Color(0.32, 0.19, 0.3, 0.92)
		button.add_theme_stylebox_override(state, box)


func _rig(path: String) -> Node2D:
	if not ResourceLoader.exists(path):
		push_warning("demo2: no encuentro " + path)
		return null
	var rig: Node2D = load(path).instantiate()
	rig.set_script(null)  # los mueve la demo, sin física
	rig.visible = false
	add_child(rig)
	return rig


## `feet` son los pies en coordenadas del mundo. `via` es una animación de paso antes de `anim`.
func _show_rig(rig: Node2D, feet: Vector2, size: float, anim: StringName, facing: float, via: StringName = &"") -> void:
	if rig.has_meta(&"side"):
		_show_hero(rig, _world_xf * Transform2D(0.0, Vector2(size, size), 0.0, feet), anim, facing, via)
		return
	rig.visible = not _fading() or _time < 4.5  # el fundido se dibuja debajo de los hijos
	rig.transform = _world_xf * Transform2D(0.0, Vector2(size, size), 0.0, feet)
	var visual: Node2D = rig.get_node("Visual")
	visual.scale.x = absf(visual.scale.x) * facing
	var player: AnimationPlayer = rig.get_node("AnimationPlayer")
	player.speed_scale = 1.3 if anim == &"walk" else 1.0
	if rig.get_meta(&"goal", &"") == anim:
		return
	rig.set_meta(&"goal", anim)
	if via != &"":
		player.play(via)
		player.queue(anim)
	else:
		player.play(anim)


## Protagonista: de lado en marcha, 3/4 quieto, con un fundido corto en ambos sentidos.
func _show_hero(rig: Node2D, xf: Transform2D, anim: StringName, facing: float, via: StringName) -> void:
	var side: Node2D = rig.get_meta(&"side")
	var moving: bool = anim == &"walk" or anim == &"run"
	var turn: float = float(rig.get_meta(&"turn", 0.0))
	if _stage != Stage.CHOOSE:
		turn = move_toward(turn, 1.0 if moving else 0.0, get_process_delta_time() / 0.25)
	rig.set_meta(&"turn", turn)
	_play(rig, &"idle" if moving else anim, via, facing)
	_play(side, anim if moving else &"idle", &"", facing)
	if _fading() and _time >= 4.5:
		_turner.terminar()
		rig.visible = false
		side.visible = false
	elif _stage == Stage.CHOOSE:  # en el menú hay dos protagonistas: sin giro
		rig.transform = xf
		rig.visible = true
		side.visible = false
	else:
		_turner.mostrar(rig, side, xf, turn)


func _play(rig: Node2D, anim: StringName, via: StringName, facing: float) -> void:
	var visual: Node2D = rig.get_node("Visual")
	visual.scale.x = absf(visual.scale.x) * facing
	var player: AnimationPlayer = rig.get_node("AnimationPlayer")
	player.speed_scale = 1.3 if anim == &"walk" else 1.0
	if rig.get_meta(&"goal", &"") == anim:
		return
	rig.set_meta(&"goal", anim)
	if via != &"":
		player.play(via)
		player.queue(anim)
	else:
		player.play(anim)
		if anim == &"walk" and rig.scene_file_path.ends_with("_lat.tscn"):
			player.seek(player.current_animation_length * 0.22)  # piernas juntas: casi la pose de frente


## Cambia la mano que se toma por res://assets/manos/mano_cerrada.png (muñeca arriba).
func _grip(rig: Node2D, closed: bool) -> void:
	var path: String = "res://assets/manos/mano_cerrada.png"
	var hand := rig.find_child("ManoIzq", true, false) as Sprite2D
	if hand == null or not ResourceLoader.exists(path):
		return
	if not hand.has_meta(&"open"):
		hand.set_meta(&"open", [hand.texture, hand.offset, hand.scale])
	var open_hand: Array = hand.get_meta(&"open")
	if not closed:
		hand.texture = open_hand[0]
		hand.offset = open_hand[1]
		hand.scale = open_hand[2]
		return
	var texture: Texture2D = load(path)
	if not _extra.has("grip"):
		_extra["grip"] = [texture, _solid_rect(texture.get_image())]
	var used: Rect2 = _extra["grip"][1]
	var size: float = (open_hand[0] as Texture2D).get_height() / used.size.y
	hand.texture = texture
	hand.offset = -Vector2(used.get_center().x, used.position.y + used.size.y * 0.08)
	hand.scale = Vector2(size, size)


func choose(female: bool) -> void:
	_turner.terminar()
	GameSession.female = female
	for other: Node2D in _heroes.values() + _friends.values():
		if other != null:
			other.visible = false
			if other.has_meta(&"side"):
				(other.get_meta(&"side") as Node2D).visible = false
	_noa = _heroes[female]
	_friend = _friends[female]
	_hand_gap = 36.0 if female else 38.0
	_dialog.rigs = {"Tú": "noa" if female else "noa_m", "???": "amigo" if female else "amiga"}
	_menu.hide()
	_text.position.y = 582.0
	_text.add_theme_font_size_override(&"font_size", 30)
	_stage = Stage.WALK


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_read_handles()
		return
	_time += delta
	_music(_track())
	_touch.visible = OS.has_feature("android") and (_stage == Stage.WALK or _stage == Stage.TALK)
	for i: int in 2:  # en la charla solo hace falta E
		_arrows[i].modulate.a = 1.0 if _stage == Stage.WALK else 0.0
	var holding: bool = (_stage == Stage.TALK or (_stage == Stage.ENDING and not sun_breaks)) and _page >= 0 and talk[clampi(_page, 0, talk.size() - 1)][2] == Pose.HANDS
	_stand = move_toward(_stand, 1.0 if holding else 0.0, delta / 0.9)
	_hands_time = _hands_time + delta if holding else 0.0
	_close = move_toward(_close, 1.0 if _stage == Stage.TALK and _page >= 0 else 0.0,
			delta * (0.8 if _stage == Stage.TALK else 0.5))
	if _stage == Stage.ENDING and _time > 11.0 and not _final.visible:
		_final.visible = true
		(_final.get_child(2) as Button).grab_focus()
	if _stage == Stage.WALK:
		var axis: float = Input.get_axis(&"move_left", &"move_right")
		var before: float = _x
		_x = clampf(_x + axis * SPEED * delta, 80.0, TREE_X - 210.0)
		_walking = not is_equal_approx(_x, before)
		if axis != 0.0:
			_facing = signf(axis)
		_noa_x = _x
		var near: Array = _near_npc()
		if _speaker != "" and (near.is_empty() or near[1] != _speaker):
			_speaker = ""
			_dialog.hide()
		_text.text = "" if _speaker != "" else ("E: hablar" if not near.is_empty() \
				else ("E: acercarte" if _x > TREE_X - 280.0 else "Camina con A / D o las flechas"))
	elif _stage == Stage.TALK:
		var pose: int = talk[clampi(_page, 0, talk.size() - 1)][2]
		# primero termina de levantarse y después camina
		if (_noa.get_node("AnimationPlayer") as AnimationPlayer).current_animation != "getup":
			_noa_x = move_toward(_noa_x, _talk_x(pose), 110.0 * delta)
	queue_redraw()


func _talk_x(pose: int) -> float:
	return TREE_X + [root_sit_p2.x - 70.0, root_sit_p1.x, root_sit_p2.x - _hand_gap][pose]


func _near_npc() -> Array:
	for npc: Array in npcs:
		if absf(_x - float(npc[0])) < 80.0:
			return npc
	return []


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey

	var pressed: bool = event.is_action_pressed(&"ui_accept") \
			or (key != null and key.pressed and not key.echo and key.physical_keycode == KEY_E)
	if pressed:
		interact()


func interact() -> void:
	if _dialog.escribiendo():  # el primer toque completa la línea; el segundo avanza
		_dialog.completar()
		return
	match _stage:
		Stage.WALK:
			var near: Array = _near_npc()
			if _speaker != "":
				_speaker = ""
				_dialog.hide()
			elif not near.is_empty():
				_speaker = near[1]
				_dialog.mostrar(near[1], near[2])
			elif _x > TREE_X - 280.0:
				_stage = Stage.TALK
				_page = -1
				_text.text = ""
				interact()
		Stage.TALK:
			_page += 1
			_time = 0.0
			if _page >= talk.size():
				_stage = Stage.ENDING
				_dialog.hide()
				return
			var line: Array = talk[_page]
			_dialog.mostrar(line[0], line[1])


func _draw() -> void:
	_used_lights = 0
	_crack.apagar()
	for light: PointLight2D in _lights:
		light.enabled = false
	_front.visible = _stage == Stage.WALK or _stage == Stage.TALK or (_stage == Stage.ENDING and (_time < 4.5 or not sun_breaks))
	_front.queue_redraw()
	# el atardecer se oscurece un poco para que las luces se noten
	_ambient_light.color = Color.WHITE if _stage == Stage.CHOOSE else Color(0.74, 0.68, 0.84)
	if _fading():  # el sol recupera su brillo
		# anochece, pero lo que toca el sol sigue encendido
		_ambient_light.color = Color(0.74, 0.68, 0.84).lerp(Color(0.16, 0.1, 0.2), smoothstep(2.0, 8.0, _time))
	_front.modulate.a = 1.0 - _close  # de cerca, el pasto del frente estorba
	if _stage == Stage.CHOOSE:
		_menu_scene()
		return
	var pan: float = smoothstep(0.0, 5.0, _time) if _fading() else 0.0
	var cam: float = clampf(_x - 500.0, 0.0, TREE_X - 800.0)
	if _stage != Stage.WALK:
		cam = TREE_X - 800.0
	_cam = cam
	# Al final la cámara se acerca al sol y el suelo sale de cuadro.
	var sun := Vector2(576, 415) if _art.has("cielo") else Vector2(960, 330)
	var zoom: float = 1.0 + 1.6 * pan
	var shift: Vector2 = sun.lerp(Vector2(576, 235), pan) - sun * zoom
	draw_set_transform(shift, 0.0, Vector2.ONE * zoom)
	_sky(sun)
	# La cámara sube al horizonte: el suelo, el árbol y los dos salen por abajo.
	var focus := Vector2(TREE_X - 112.0 - cam, GROUND - 60.0)
	var near: float = 1.0 + 1.3 * _close
	var closeup := Transform2D(0.0, Vector2(near, near), 0.0, (Vector2(576, 370) - focus * 2.3) * _close)
	_world_xf = Transform2D(0.0, Vector2(zoom, zoom), 0.0, shift + Vector2(0, 700.0 * pan)) * closeup
	_sun_zoom = zoom
	draw_set_transform_matrix(_world_xf)
	_world(cam)
	_ambient(TREE_X - cam)
	_light(Vector2(TREE_X - 130.0 - cam, GROUND - 100.0), 190.0, 0.55)
	draw_set_transform(Vector2.ZERO)
	if _stage == Stage.ENDING:
		_ending(sun)
	else:
		_crack.alumbrar(sun, 0.3, 620.0)


func _menu_scene() -> void:
	_world_xf = Transform2D.IDENTITY
	_sky(Vector2(576, 415))
	if _art.has("colinas"):
		_tile(_art["colinas"], Time.get_ticks_msec() * 0.006, GROUND - 138.0)
	if _art.has("suelo"):
		_tile(_art["suelo"], 0.0, GROUND - 34.0)
	var focused: Control = get_viewport().gui_get_focus_owner()
	for female: bool in [true, false]:
		var feet := Vector2(396 if female else 756, GROUND)
		var chosen: bool = focused != null and _menu.get_child(0 if female else 1) == focused
		if chosen:  # halo detrás del elegido
			for k: int in 4:
				draw_circle(feet + Vector2(0, -125), 60.0 + k * 28.0, Color(1.0, 0.85, 0.55, 0.08))
		var hero: Node2D = _heroes.get(female)
		if hero != null:
			_show_rig(hero, feet, 2.5, &"idle", 1.0)
		else:
			draw_set_transform(feet, 0.0, Vector2.ONE * 3.0)
			_player_figure(Vector2.ZERO, female, false)
			draw_set_transform(Vector2.ZERO)


func _sky(sun: Vector2) -> void:
	if _art.has("cielo"):
		var sky: Texture2D = _art["cielo"]
		draw_texture_rect(sky, Rect2(0, -130, 1152, 648), false)
		draw_texture_rect_region(sky, Rect2(0, 517, 1152, 400), Rect2(0, sky.get_height() - 3, sky.get_width(), 2))
		return
	var own: Texture2D = DemoArt.texture(&"atardecer")
	if own != null:
		draw_texture_rect(own, Rect2(0, 0, 1152, 648), false)
		return
	var top := Color("2b2357")
	var middle := Color("d9627a")
	var low := Color("ffc46b")
	draw_polygon(PackedVector2Array([Vector2(-400, -300), Vector2(1552, -300), Vector2(1552, 260), Vector2(-400, 260)]),
			PackedColorArray([top, top, middle, middle]))
	draw_polygon(PackedVector2Array([Vector2(-400, 260), Vector2(1552, 260), Vector2(1552, 660), Vector2(-400, 660)]),
			PackedColorArray([middle, middle, low, low]))
	for i: int in 6:
		draw_arc(Vector2(520, 560), 460.0 - i * 13.0, PI, TAU, 90, Color.from_hsv(i / 7.0, 0.6, 1.0, 0.4), 12.0, true)
	for k: int in 3:
		draw_circle(sun, 90.0 + k * 34.0, Color(1.0, 0.85, 0.5, 0.12))
	draw_circle(sun, 72.0, Color("ffe6a3"))
	for i: int in 4:  # los otros mundos, a lo lejos
		var at := Vector2(140 + i * 290, 150 + (i % 2) * 80 + sin(Time.get_ticks_msec() * 0.0008 + i) * 6.0)
		draw_colored_polygon(PackedVector2Array([at, at + Vector2(90, 0), at + Vector2(52, 36), at + Vector2(30, 24)]),
				Color(0.2, 0.14, 0.34, 0.55))


func _world(cam: float) -> void:
	if _art.has("colinas"):
		_tile(_art["colinas"], cam * 0.3, GROUND + 10.0 - 148.0)
	else:
		for i: int in 9:  # colinas, más lentas que el suelo
			draw_circle(Vector2(i * 330.0 - cam * 0.3, 620), 190.0 + (i % 3) * 30.0, Color("4a2f55"))
	if _art.has("suelo"):
		draw_rect(Rect2(-400, GROUND + 140, 1952, 200), Color("3f2436"))
		_tile(_art["suelo"], cam, GROUND - 34.0)
	else:
		draw_rect(Rect2(-400, GROUND, 1952, 300), Color("2d2238"))
	var house: Texture2D = DemoArt.texture(&"casa")
	var hx: float = 110.0 - cam
	if _art.has("casa"):
		draw_texture_rect(_art["casa"], Rect2(-22.0 - cam, GROUND - 267.0, 392.0, 285.0), false)
	elif house != null:
		draw_texture(house, Vector2(hx, GROUND - house.get_height()))
	else:
		draw_rect(Rect2(hx, GROUND - 90, 110, 90), Color("7a5240"))
		draw_colored_polygon(PackedVector2Array([Vector2(hx - 14, GROUND - 90), Vector2(hx + 55, GROUND - 145),
				Vector2(hx + 124, GROUND - 90)]), Color("8f3f45"))
		draw_rect(Rect2(hx + 66, GROUND - 46, 24, 46), Color("ffd98a"))
	_village(cam)
	for npc: Array in npcs:
		_villager(npc[1], float(npc[0]), cam)
	_tree(TREE_X - cam)
	_couple(cam)


## Respiran, se vuelven hacia quien se acerca; el niño da saltitos y el anciano se mece.
func _villager(who: String, world_x: float, cam: float) -> void:
	if _villagers.has(who):
		var rig: Node2D = _villagers[who]
		var screen: float = world_x - cam
		if screen < -90.0 or screen > 1240.0:
			rig.visible = false
			return
		var phase: float = fposmod(Time.get_ticks_msec() * 0.001 + world_x * 0.01, 9.0)
		var anim: StringName = &"idle"
		if _speaker == who:
			anim = &"talk"
		elif phase < 2.6:
			anim = &"jump" if who == "Niño" and phase < 0.9 else &"gesto"
		var looks: float = signf(_x - world_x) if absf(_x - world_x) < 240.0 else 1.0
		_show_rig(rig, Vector2(screen, GROUND), 1.0, anim, looks if looks != 0.0 else 1.0)
		return
	var t: float = Time.get_ticks_msec() * 0.001 + world_x
	var child: bool = who == "Niño"
	var facing: float = -1.0 if absf(_x - world_x) < 220.0 and _x < world_x else 1.0
	var hop: float = absf(sin(t * 4.0)) * 9.0 * maxf(0.0, sin(t * 0.8)) if child else 0.0
	var breath: float = 1.0 + 0.018 * sin(t * (1.6 if who == "Anciano" else 2.4))
	var lean: float = 0.035 * sin(t * 0.9) if who == "Anciano" else 0.018 * sin(t * 1.3)
	draw_set_transform_matrix(_world_xf * Transform2D(lean, Vector2(facing, breath), 0.0,
			Vector2(world_x - cam, GROUND - hop)))
	var art: String = {"Panadera": "panadera", "Niño": "nino", "Anciano": "anciano"}[who]
	if _extra.has(art):
		var region: Rect2 = _extra[art][1]
		var tall: float = 70.0 if child else 100.0
		var width: float = region.size.x * tall / region.size.y
		draw_texture_rect_region(_extra[art][0], Rect2(-width * 0.5, 3.0 - tall, width, tall), region)
	else:
		DemoArt.person(self, Vector2.ZERO, 0.9 if child else 1.3, Color.from_hsv(world_x / 1900.0, 0.45, 0.8))
	draw_set_transform_matrix(_world_xf)


## Casas con humo y ventanas que titilan, faroles que se mecen y luciérnagas.
func _village(cam: float) -> void:
	if not _art.has("casa"):
		return
	var t: float = Time.get_ticks_msec() * 0.001
	# [x, escala, volteada, tinte, arte propio, ventana (fracción del dibujo)]
	for house: Array in [[640.0, 0.82, true, Color("d9c3d6"), "panaderia", Vector2(0.69, 0.69)],
			[1100.0, 0.95, false, Color("c9d0e8"), "casa2", Vector2(0.61, 0.74)],
			[1480.0, 0.7, true, Color("b9a8c8"), "", Vector2(0.73, 0.66)],
			[1780.0, 0.85, false, Color("e8c9c0"), "", Vector2(0.73, 0.66)]]:
		var x: float = float(house[0]) - cam
		if x < -300.0 or x > 1450.0:
			continue  # fuera de pantalla
		var own: bool = _extra.has(house[4])
		var size := Vector2(392, 285) * float(house[1])
		if own:
			var region: Rect2 = _extra[house[4]][1]
			size = Vector2(region.size.x / region.size.y, 1.0) * 285.0 * float(house[1])
		var box := Rect2(x - size.x * 0.5, GROUND + 6.0 - size.y, size.x, size.y)
		var mirrored: bool = house[2] and not own
		if own:
			_prop(house[4], x, size.y, 6.0)
		else:
			draw_texture_rect(_art["casa"], Rect2(box.position, Vector2(-size.x if mirrored else size.x, size.y)),
					false, house[3])
		var window: Vector2 = house[5]
		if mirrored:
			window.x = 1.0 - window.x
		_glow(box.position + window * box.size, 16.0, t * 3.0 + float(house[0]))
		_light(box.position + window * box.size + Vector2(0, 25), 150.0, 0.8 + 0.06 * sin(t * 3.0 + float(house[0])))
		var chimney: Vector2 = box.position + Vector2(box.size.x * (0.34 if mirrored else 0.66), 4.0)
		for k: int in 6:  # humo
			var age: float = fposmod(t * 0.22 + k / 6.0 + float(house[0]) * 0.01, 1.0)
			draw_circle(chimney + Vector2(age * 34.0 + sin(age * 7.0 + k) * 5.0, -age * 85.0),
					4.0 + age * 11.0, Color(0.93, 0.85, 0.9, 0.32 * (1.0 - age)))
	for place: Array in [["cerca", 420.0, 45.0], ["pozo", 1310.0, 90.0], ["cerca", 1950.0, 45.0]]:
		_prop(place[0], float(place[1]) - cam, place[2], 4.0)
	for x: float in [360.0, 880.0, 1620.0, 2040.0]:
		_lamp(x, cam, t)
	_bushes(cam, t)
	for k: int in 22:  # luciérnagas
		var home := Vector2(fposmod(k * 263.0 - cam, 1300.0) - 70.0, GROUND - 20.0 - fposmod(k * 47.0, 110.0))
		var at: Vector2 = home + Vector2(sin(t * 0.7 + k) * 18.0, cos(t * 0.9 + k * 2.0) * 10.0)
		draw_circle(at, 1.6, Color(1.0, 0.9, 0.55, 0.35 + 0.35 * sin(t * 2.0 + k)))


## Arbustos con flores que se mecen, repartidos por todo el camino.
func _bushes(cam: float, t: float) -> void:
	for i: int in 16:
		var x: float = 130.0 + i * 172.0 + fposmod(i * 61.0, 70.0) - cam
		if x < -80.0 or x > 1230.0 or absf(x + cam - (TREE_X - 60.0)) < 130.0:
			continue
		var s: float = 0.7 + fposmod(i * 0.37, 0.6)
		var sway: float = sin(t * 1.4 + i * 1.7) * 2.0
		if _art.has("arbol"):  # la copa del árbol, en pequeño, hace de arbusto
			var crown: Texture2D = _art["arbol"]
			var size := Vector2(84.0, 36.0) * s
			draw_texture_rect_region(crown, Rect2(x - size.x * 0.5 + sway, GROUND + 6.0 - size.y, size.x, size.y),
					Rect2(Vector2.ZERO, crown.get_size() * Vector2(1.0, 0.52)), Color(1.25, 1.1, 1.15) if i % 3 else Color(1.0, 1.25, 1.05))
		for k: int in 4:
			draw_circle(Vector2(x - 18.0 * s + k * 12.0 * s + sway, GROUND - (16.0 + 13.0 * (k % 2)) * s), 2.4,
					Color("f0a0a8") if i % 2 == 0 else Color("ffd27a"))


## Pasto alto al frente. Se dibuja en una sola llamada por color.
func _draw_front() -> void:
	_front.transform = _world_xf
	var t: float = Time.get_ticks_msec() * 0.001
	var cam: float = _cam
	var blades: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	for i: int in 40:
		var world_x: float = i * 71.0 + fposmod(i * 37.0, 40.0)
		var x: float = world_x - cam
		if x < -40.0 or x > 1190.0:
			continue
		var base := Vector2(x, GROUND + 30.0 + fposmod(i * 13.0, 14.0))
		for k: int in 7:
			var root := base + Vector2((k - 3) * 4.0, 0)
			var tip := root + Vector2((k - 3) * 3.0 + sin(t * 1.8 + world_x * 0.03 + k * 0.4) * 4.0, -14.0 - (k * 5 % 13))
			var mid: Vector2 = root.lerp(tip, 0.55) + Vector2((k - 3) * -0.8, 0)
			blades[k % 2].append_array(PackedVector2Array([root, mid, mid, tip]))
	for k: int in 2:
		if not blades[k].is_empty():
			_front.draw_multiline(blades[k], Color("5a3a58") if k == 0 else Color("7d4f62"), 2.5)


func _glow(at: Vector2, radius: float, phase: float) -> void:
	var flicker: float = 1.0 + 0.12 * sin(phase) + 0.06 * sin(phase * 2.7)
	for k: int in 3:
		draw_circle(at, radius * (1.0 + k * 0.7) * flicker, Color(1.0, 0.75, 0.35, 0.07))


## Poste con el farol colgando y meciéndose.
func _lamp(world_x: float, cam: float, t: float) -> void:
	var x: float = world_x - cam
	var top := Vector2(x, GROUND - 112.0)
	draw_line(Vector2(x, GROUND + 4.0), top, Color("4a2c33"), 7.0)
	draw_line(top, top + Vector2(24, 0), Color("4a2c33"), 5.0)
	var hook: Vector2 = top + Vector2(22, 2)
	var sway := Transform2D(sin(t * 1.6 + world_x) * 0.1, hook)
	_light(sway * Vector2(0, 30), 210.0, 1.15 + 0.08 * sin(t * 5.0 + world_x))
	draw_set_transform_matrix(_world_xf * sway)
	_glow(Vector2(0, 22), 18.0, t * 5.0 + world_x)
	if _extra.has("farol"):
		var region: Rect2 = _extra["farol"][1]
		var size := Vector2(region.size.x * 40.0 / region.size.y, 40.0)
		draw_texture_rect_region(_extra["farol"][0], Rect2(Vector2(-size.x * 0.5, 0), size), region)
	else:
		draw_rect(Rect2(-7, 8, 14, 20), Color("ffd08a"))
	draw_set_transform_matrix(_world_xf)


## Hojas que caen de la copa del árbol y pájaros que cruzan el cielo.
func _ambient(tree_x: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.001
	for k: int in 16:
		var age: float = fposmod(t * (0.07 + 0.012 * (k % 4)) + k * 0.381, 1.0)
		if _close > 0.3 or _fading():
			break  # en el plano cercano las hojas estorban sobre las manos
		var at := Vector2(tree_x - 190.0 + fposmod(k * 83.0, 380.0) + age * 60.0 + sin(age * 14.0 + k) * 16.0,
				GROUND - 300.0 + fposmod(k * 29.0, 90.0) + age * (300.0 - fposmod(k * 29.0, 90.0)))
		var turn := Transform2D(sin(t * 2.0 + k) * 1.4, Vector2(1.0, 0.35 + 0.65 * absf(sin(t * 1.7 + k))), 0.0, at)
		var color: Color = [Color("8a4a5c"), Color("a5615a"), Color("5c3350")][k % 3]
		color.a = minf(1.0, (1.0 - age) * 5.0)
		draw_colored_polygon(turn * PackedVector2Array([Vector2(-6, 0), Vector2(0, -3), Vector2(6, 0), Vector2(0, 3)]), color)
	for k: int in 3:
		var at := Vector2(fposmod(t * (28.0 + k * 7.0) + k * 420.0, 1400.0) - 120.0, 120.0 + k * 45.0 + sin(t + k) * 9.0)
		var wing: float = sin(t * 9.0 + k * 2.0) * 5.0
		draw_polyline(PackedVector2Array([at + Vector2(-8, -wing), at, at + Vector2(8, -wing)]), Color("43294a"), 2.0, true)


## Dibuja un arte opcional apoyado en el suelo. Devuelve false si no existe.
func _prop(art: String, x: float, tall: float, sink: float = 3.0) -> bool:
	if not _extra.has(art):
		return false
	var region: Rect2 = _extra[art][1]
	var width: float = region.size.x * tall / region.size.y
	draw_texture_rect_region(_extra[art][0], Rect2(x - width * 0.5, GROUND + sink - tall, width, tall), region)
	return true


func _tile(texture: Texture2D, offset: float, y: float) -> void:
	var size: Vector2 = texture.get_size() * 0.75
	for i: int in range(-1, 3):
		draw_texture_rect(texture, Rect2(i * size.x - fposmod(offset, size.x), y, size.x + 1.0, size.y), false)


func _tree(x: float) -> void:
	if _art.has("arbol"):
		# en el final se desvanece para no cruzarse por delante del sol
		var alpha: float = 1.0 - smoothstep(0.3, 2.4, _time) if _fading() else 1.0
		draw_texture_rect(_art["arbol"], Rect2(x - 279.0, GROUND - 480.0, 546.0, 508.0), false, Color(1, 1, 1, alpha))
		return
	var own: Texture2D = DemoArt.texture(&"arbol")
	if own != null:
		draw_texture(own, Vector2(x - own.get_width() * 0.5, GROUND - own.get_height()))
		return
	draw_colored_polygon(PackedVector2Array([Vector2(x - 26, GROUND), Vector2(x - 10, GROUND - 190),
			Vector2(x + 12, GROUND - 190), Vector2(x + 30, GROUND)]), Color("2a1a22"))
	for leaf: Vector3 in [Vector3(-80, -220, 68), Vector3(0, -270, 86), Vector3(82, -215, 70), Vector3(10, -205, 74)]:
		draw_circle(Vector2(x + leaf.x, GROUND + leaf.y), leaf.z, Color("2f3b34"))


func _couple(cam: float) -> void:
	var pose: int = Pose.APART
	if _stage != Stage.WALK:
		pose = talk[clampi(_page, 0, talk.size() - 1)][2]
	var sad := Vector2(TREE_X - 150.0 - cam, GROUND)
	var me := Vector2(_noa_x - cam, GROUND)
	var up: bool = pose == Pose.HANDS and _page >= look_up_page  # ya levantó la mirada
	if _noa != null and _friend != null:
		_cinematic(pose, up, Vector2(TREE_X - cam, GROUND))
		return
	if _noa != null:
		_noa.visible = false
		_friend_hide()
	var at := Vector2(_x - cam, GROUND)
	if pose != Pose.APART:
		at = sad - Vector2(46 if pose == Pose.SIT else 52, 0)
	_figure(&"npc_triste", sad, Color("7d8fc4"), pose != Pose.HANDS, not up)
	_player_figure(at, GameSession.female, pose == Pose.SIT)
	if pose == Pose.HANDS:
		draw_polyline(PackedVector2Array([at + Vector2(8, -34), (at + sad) * 0.5 + Vector2(0, -30),
				sad + Vector2(-8, -34)]), Color("e8b894"), 5.0, true)


## Sombra de contacto: sin ella los personajes parecen flotar sobre las raíces.
func _shadow(at: Vector2) -> void:
	for k: int in 3:
		draw_set_transform_matrix(_world_xf * Transform2D(0.0, Vector2(1.0, 0.22), 0.0, at + Vector2(0, 1)))
		draw_circle(Vector2.ZERO, 22.0 - k * 5.0, Color(0.06, 0.02, 0.08, 0.2))
	draw_set_transform_matrix(_world_xf)


## Escena A (sentados en las raíces) y escena B (la promesa, de pie).
func _cinematic(pose: int, up: bool, base: Vector2) -> void:
	var moving: bool = _stage == Stage.TALK and absf(_noa_x - _talk_x(pose)) > 1.0
	var rose: bool = _pose == Pose.SIT and (moving or pose == Pose.HANDS)
	var sat: bool = not moving and _pose != Pose.SIT and pose == Pose.SIT
	var mine: StringName = &"idle"
	# la otra persona no se levanta: sigue sentada en la raíz y ofrece la mano
	var theirs: StringName = &"sit_root_sad" if pose == Pose.APART or (pose == Pose.HANDS and not up) else &"sit_root"
	if moving:
		var front: AnimationPlayer = _noa.get_node("AnimationPlayer")
		var rising: bool = _pose == Pose.SIT or front.current_animation == "getup"
		mine = &"idle" if rising else &"walk"
		_hands_time = 0.0  # el apretón empieza al llegar
	elif pose == Pose.SIT:
		mine = &"lean"
	elif pose == Pose.HANDS:
		mine = &"hands"
	elif _stage == Stage.WALK and _walking:
		mine = &"walk"
	var me := Vector2(_noa_x + base.x - TREE_X, base.y + (root_sit_p1.y if pose == Pose.SIT and not moving else 0.0))
	var other: Vector2 = base + root_sit_p2
	_shadow(me)
	_shadow(other + Vector2(-16, 24.0))  # los pies apoyados en la raíz baja
	_show_rig(_friend, other, 1.0, theirs, -1.0)
	var facing: float = _facing if _stage == Stage.WALK else (-1.0 if pose == Pose.SIT else 1.0)
	if moving:
		facing = signf(_talk_x(pose) - _noa_x)
	_show_rig(_noa, me, 1.0, mine, facing, &"getup" if rose else (&"sitdown" if sat else &""))
	_pose = -1 if moving else pose

	# apretón: ambas manos van al mismo punto, tras una pequeña anticipación
	var t: float = _hands_time - 0.9
	var weight: float = 0.0
	if t > 0.0:
		weight = -0.12 * pow(minf(t / 0.2, 1.0), 2.0) if t < 0.2 else -0.12 + 1.12 * (1.0 - pow(1.0 - minf((t - 0.2) / 0.5, 1.0), 3.0))
	_grip(_noa, weight > 0.6)
	_grip(_friend, weight > 0.6)
	var mine_arm := _noa.find_child("BrazoIzq", true, false) as Node2D
	var their_arm := _friend.find_child("BrazoIzq", true, false) as Node2D
	if weight != 0.0 and mine_arm != null and their_arm != null:
		# entre los dos hombros, así sirve para cualquier pareja y altura de asiento
		var anchor: Vector2 = (mine_arm.global_position + their_arm.global_position) * 0.5
		anchor += _world_xf.basis_xform(Vector2(0, 9.0 + sin(_hands_time * 2.0)))
		_reach(_noa, anchor, weight)
		_reach(_friend, anchor, weight)


## IK de dos huesos sobre el brazo que se toma, mezclada encima de la animación.
func _reach(rig: Node2D, target: Vector2, weight: float) -> void:
	var visual: Node2D = rig.get_node("Visual")
	var arm := rig.find_child("BrazoIzq", true, false) as Node2D
	var fore := rig.find_child("AntebrazoIzq", true, false) as Node2D
	var hand := rig.find_child("ManoIzq", true, false) as Sprite2D
	if arm == null or fore == null or hand == null:
		return
	var grip := func() -> Vector2: return visual.to_local(hand.to_global(hand.get_rect().get_center()))
	var shoulder: Vector2 = visual.to_local(arm.global_position)
	var elbow: Vector2 = visual.to_local(fore.global_position)
	var upper: float = shoulder.distance_to(elbow)
	var lower: float = elbow.distance_to(grip.call())
	var goal: Vector2 = visual.to_local(target)
	var reach: float = clampf(shoulder.distance_to(goal), absf(upper - lower) + 1.0, upper + lower - 1.0)
	var bend: float = acos(clampf((upper * upper + reach * reach - lower * lower) / (2.0 * upper * reach), -1.0, 1.0))
	var base_angle: float = (goal - shoulder).angle()
	var a: Vector2 = Vector2.from_angle(base_angle + bend)
	var b: Vector2 = Vector2.from_angle(base_angle - bend)
	var wanted: float = (a if a.y > b.y else b).angle()  # codo hacia abajo
	arm.rotation += angle_difference((elbow - shoulder).angle(), wanted) * weight
	elbow = visual.to_local(fore.global_position)
	fore.rotation += angle_difference((grip.call() - elbow).angle(), (goal - elbow).angle()) * weight


func _friend_hide() -> void:
	if _friend != null:
		_friend.visible = false


## El modelo elegido: tu textura jugador2_femenino / jugador2_masculino, o la figura provisional.
func _player_figure(at: Vector2, female: bool, sitting: bool) -> void:
	var texture_name: StringName = &"jugador2_femenino" if female else &"jugador2_masculino"
	if DemoArt.texture(texture_name) == null:
		var head := at + Vector2(0, -54.0 if sitting else -72.0)
		var hair := Color("4a2a1c")
		if female:  # melena por detrás
			draw_rect(Rect2(head + Vector2(-13, -4), Vector2(26, 26)), hair)
		_figure(texture_name, at, Color("e8a85c") if female else Color("5fae8c"), sitting, false)
		draw_circle(head + Vector2(0, -5), 9.0, hair)
		return
	_figure(texture_name, at, Color.WHITE, sitting, false)


## `name` es la textura propia; si no existe, una figura sencilla de pie o sentada.
func _figure(texture_name: StringName, at: Vector2, color: Color, sitting: bool, head_down: bool) -> void:
	var own: Texture2D = DemoArt.texture(texture_name)
	if own != null:
		draw_texture(own, at - Vector2(own.get_width() * 0.5, own.get_height()))
		return
	var hips: float = -10.0 if sitting else -28.0
	draw_line(at + Vector2(0, hips), at + (Vector2(20, -2) if sitting else Vector2(-6, 0)), color.darkened(0.4), 7.0)
	if not sitting:
		draw_line(at + Vector2(0, hips), at + Vector2(6, 0), color.darkened(0.4), 7.0)
	draw_line(at + Vector2(0, hips), at + Vector2(0, hips - 32), color, 16.0)
	draw_circle(at + Vector2(5 if head_down else 0, hips - (37 if head_down else 44)), 10.0, Color("e8b894"))


## El sol se agrieta y sigue alumbrando las colinas mientras cae la noche.
func _ending(sun: Vector2) -> void:
	var rise: float = smoothstep(2.0, 5.5, _time)
	if _art.has("colinas"):
		_tile(_art["colinas"], 0.0, 650.0 - 150.0 * rise)
	if _art.has("suelo"):
		_tile(_art["suelo"], 0.0, 660.0 - 62.0 * rise)
	_crack.animar(_time, sun.lerp(Vector2(576, 235), smoothstep(0.0, 5.0, _time)), _sun_zoom)
	_finish_stars()


func _finish_stars() -> void:
	var stars: float = smoothstep(10.0, 11.5, _time)
	for i: int in 70:
		var at := Vector2(fposmod(i * 197.3, 1152.0), fposmod(i * 89.7, 648.0))
		draw_circle(at, 1.0 + (i % 3) * 0.5, Color(1, 0.9, 0.85, stars * (0.25 + 0.2 * sin(_time * 1.5 + i))))
