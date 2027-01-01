extends Node2D
## Demo: inicio -> prólogo -> plataformas en la alcantarilla -> el parásito ->
## semanas después -> pelea contra la amalgama -> final.
## La historia y la pelea se editan en el Inspector (nodo raíz de demo.tscn).

enum Stage { TITLE, STORY, PLATFORMS, FIGHT, END }

@export_group("Historia")
## Cada toma: [dibujo de DemoArt, texto].
@export var prologue_shots: Array = [
	[&"reino", "En este reino, el Cristal del Mundo reparte emociones a todos."],
	[&"zoom", "A todos... menos a alguien que no está conforme."],
	[&"maldice", "—Maldito cristal... —murmura, casi en los huesos."],
	[&"alcantarilla", "Se retira a las alcantarillas, donde algo brilla."],
	[&"absorbe", "Absorbe un cristal verde neón. Por primera vez, su cuerpo responde."],
]
@export var parasite_shots: Array = [
	[&"sala", "La sala del Cristal del Mundo. Nadie debería estar aquí."],
	[&"parasito", "Se aferra como un parásito y contamina el cristal."],
]
@export var later_shots: Array = [
	[&"semanas", "Semanas después, el próspero reino ha cedido a su influjo."],
	[&"rey", "Solo el rey y el portador de la guarda pueden ver el cristal, cada 20 años. Al fin, el rey entra."],
	[&"amalgama", "Aquel hombre es ahora una amalgama monstruosa, fundida con el cristal."],
]
## Lo que ocurre cuando el monstruo gana.
@export var defeat_shots: Array = [
	[&"fragmentacion", "La amalgama gana. El reino se parte y sus pedazos se alejan, cada uno en su propio mundo."],
	[&"monologo", "«¿Creías que venías a salvarlos, pequeño rey?»"],
	[&"monologo", "«Ellos sentían. Todos sentían. Y a mí no me tocó nada.»"],
	[&"monologo", "«Ahora cada mundo sentirá una sola cosa... hasta pudrirse en ella.»"],
	[&"monologo", "«Y cuando no quede nadie que recuerde estar entero... yo seguiré teniendo hambre.»"],
	[&"cristal_roto", "..."],
]
@export_group("Voz de la amalgama")
## Suena durante las tomas "monologo"; el texto avanza con ella.
@export var monologue_voice: AudioStream = preload("res://assets/musica/amalgama_monologo.ogg")
## Segundo del audio en que entra cada línea del monólogo.
@export var monologue_times: PackedFloat32Array = [0.0, 5.44, 9.35, 13.29]
@export_group("Final")
## Texto sobre la cortina negra y escena que sigue.
@export var curtain_text: String = "Siglos después..."
@export_file("*.tscn") var next_scene: String = "res://levels/demo2/demo2.tscn"
## El rey no puede ganar: al bajarle esta fracción de vida, o al pasar este tiempo, el monstruo vence.
@export var boss_breaks_at: float = 0.4
@export var fight_limit: float = 75.0
## Suelos de la alcantarilla (x, altura de la superficie, ancho).
const LEDGES: Array[Vector3] = [Vector3(-200, 0, 700), Vector3(640, 0, 260), Vector3(1020, -90, 120),
		Vector3(1260, -180, 120), Vector3(1520, -180, 380), Vector3(2280, -180, 320), Vector3(2700, -350, 420)]
## Consejos según lo lejos que vayas: [desde x, texto].
const HINTS: Array = [
	[-999.0, "Muévete con A / D y salta con Espacio"],
	[850.0, "En el aire puedes saltar dos veces más"],
	[1700.0, "Hueco largo: salta, esquiva con Shift en el aire y vuelve a saltar"],
	[2450.0, "Sube: usa los tres saltos. La salida está arriba"],
]
const EXIT_X: float = 3000.0
@export var boss_health: float = 450.0

var _stage: Stage = Stage.TITLE
var _ui: CanvasLayer
var _art: Control
var _text: Label
var _button: Button
var _voice: AudioStreamPlayer
var _hud: CrystalHud
var _world: Node2D  # el nivel actual; se libera entero al cambiar
var _player: PlayerCharacter
var _boss: BossColossus
var _shots: Array = []
var _page: int = 0
var _after: Callable  # qué hacer al acabar la toma final
var _time: float = 0.0
var _checkpoint: Vector2


func _ready() -> void:
	InputSetup.ensure_actions()
	WorldManager.enter_domain(Domains.Id.NONE)
	_ui = CanvasLayer.new()
	_ui.layer = 20
	add_child(_ui)
	_art = Control.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	_ui.add_child(_art)
	_text = Label.new()
	_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override(&"font_size", 24)
	_text.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_text.add_theme_constant_override(&"outline_size", 8)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_text)
	_voice = AudioStreamPlayer.new()
	_voice.stream = monologue_voice
	add_child(_voice)
	_button = Button.new()
	_button.add_theme_font_size_override(&"font_size", 24)
	_button.custom_minimum_size = Vector2(220, 52)
	_button.pressed.connect(_on_button)
	_ui.add_child(_button)
	_screen("", "Jugar", VERTICAL_ALIGNMENT_CENTER)


func _screen(message: String, button: String, align: VerticalAlignment) -> void:
	_text.text = message
	_text.vertical_alignment = align
	_text.offset_top = 110.0 if align == VERTICAL_ALIGNMENT_TOP else 0.0
	_text.offset_bottom = -30.0 if align == VERTICAL_ALIGNMENT_BOTTOM else 0.0
	_text.visible_ratio = 1.0
	_button.text = button
	_button.visible = button != ""
	if _button.visible:
		_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 80)
		_button.grab_focus()


func _on_button() -> void:
	_play(prologue_shots, _start_platforms)


# --- Cinemática --------------------------------------------------------------

func _play(shots: Array, after: Callable) -> void:
	_stage = Stage.STORY
	_clear_level()
	_shots = shots
	_after = after
	_page = -1
	_art.show()
	_next_shot()


func _next_shot() -> void:
	_page += 1
	if _page >= _shots.size():
		_after.call()
		return
	_time = 0.0
	_screen(_shots[_page][1], "", VERTICAL_ALIGNMENT_BOTTOM)
	_voice_line()


## Número de línea dentro del monólogo, o -1 si la toma no es del monólogo.
func _monologue_index() -> int:
	if _stage != Stage.STORY or _page >= _shots.size() or _shots[_page][0] != &"monologo":
		return -1
	var index: int = 0
	while _page - index > 0 and _shots[_page - index - 1][0] == &"monologo":
		index += 1
	return index


func _voice_line() -> void:
	var line: int = _monologue_index()
	if line < 0 or line >= monologue_times.size():
		_voice.stop()
		return
	var at: float = monologue_times[line]
	# si el jugador adelanta el texto, la voz salta con él
	if not _voice.playing:
		_voice.play(at)
	elif absf(_voice.get_playback_position() - at) > 0.25:
		_voice.seek(at)


## La línea acaba cuando empieza la siguiente o cuando termina el audio.
func _voice_line_over() -> bool:
	var line: int = _monologue_index()
	if line + 1 < monologue_times.size() and _shots[_page + 1][0] == &"monologo":
		return _voice.get_playback_position() >= monologue_times[line + 1]
	return not _voice.playing


func _unhandled_input(event: InputEvent) -> void:
	if _stage != Stage.STORY or not event.is_pressed() or event.is_echo():
		return
	if event.is_action(&"ui_cancel"):  # Esc salta esta parte
		_after.call()
	elif event.is_action(&"ui_accept") or event is InputEventMouseButton:
		_next_shot()


func _draw_art() -> void:
	_art.draw_set_transform(Vector2.ZERO)
	var t: float = Time.get_ticks_msec() * 0.001
	if _stage == Stage.STORY and _page < _shots.size():
		DemoArt.draw(_art, _shots[_page][0], _time)
		return
	if _stage == Stage.END:
		DemoArt.draw(_art, &"cristal_roto", 10.0)
		return
	_art.draw_rect(Rect2(Vector2.ZERO, _art.size), Color("0d0a18"))
	DemoArt.crystal(_art, Vector2(576, 190 if _stage == Stage.TITLE else 130), 70.0 if _stage == Stage.TITLE else 45.0, Color("bfe9ff") if _stage == Stage.TITLE else DemoArt.GREEN, t)
	if _stage == Stage.TITLE:
		_art.draw_string(ThemeDB.fallback_font, Vector2(0, 430), "FRAGMENTADOS",
				HORIZONTAL_ALIGNMENT_CENTER, 1152, 56, Color("d9c8ff"))


# --- Niveles -----------------------------------------------------------------

func _start_platforms() -> void:
	_stage = Stage.PLATFORMS
	_art.hide()
	_world = _new_world(Color("0f1d17"), Rect2(-500, -900, 4000, 1400))
	for ledge: Vector3 in LEDGES:
		_solid(Rect2(ledge.x, ledge.y, ledge.z, 30), Color("3f5a4a"))
	_solid(Rect2(-240, -600, 40, 640), Color("3f5a4a"))
	var water := Polygon2D.new()
	water.polygon = _corners(Rect2(-500, 150, 4000, 300))
	water.color = Color(0.15, 0.6, 0.3, 0.5)
	_world.add_child(water)
	var door := Polygon2D.new()
	door.polygon = _corners(Rect2(EXIT_X, -440, 50, 90))
	door.color = DemoArt.GREEN
	_world.add_child(door)
	_checkpoint = Vector2(-100, -40)
	_spawn_player(_checkpoint, 0)  # cuerpo ágil: triple salto
	_hooded_look()


func _start_fight() -> void:
	_stage = Stage.FIGHT
	_art.hide()
	_world = _new_world(Color("101c16"), Rect2(-900, -700, 1800, 900))
	_solid(Rect2(-640, 0, 1280, 200), Color("2f4a3a"))
	_solid(Rect2(-680, -600, 40, 800), Color("2f4a3a"))
	_solid(Rect2(640, -600, 40, 800), Color("2f4a3a"))
	_spawn_player(Vector2(-320, -40), 1)  # el rey
	_player.camera.zoom = Vector2.ONE * 1.4
	_player._base_zoom = Vector2.ONE * 1.4
	_player._smooth_zoom = Vector2.ONE * 1.4
	_hud = CrystalHud.new()
	_hud.position = Vector2(12, 10)
	_ui.add_child(_hud)
	_player.add_child(RoyalPowers.new())
	_spawn_boss()
	_screen("J golpea · L golpe fuerte · Shift esquiva\n1 %s · 2 %s · 3 %s" % RoyalPowers.NAMES, "", VERTICAL_ALIGNMENT_TOP)
	_time = 0.0


func _spawn_boss() -> void:
	if is_instance_valid(_boss):
		_boss.queue_free()
	_boss = BossColossus.new()
	_boss.position = Vector2(220, -90)
	_world.add_child(_boss)
	_boss.max_health = boss_health
	_boss.health = boss_health
	# Cristales verdes brotando del cuerpo.
	var growth := Node2D.new()
	growth.draw.connect(func() -> void:
		for i: int in 7:
			var at := Vector2.from_angle(-PI + i * PI / 6.0) * Vector2(70, 85)
			DemoArt.crystal(growth, at, 12.0 + 6.0 * (i % 2), DemoArt.GREEN.darkened(0.15), 0.0))
	_boss.add_child(growth)
	var own: Texture2D = DemoArt.texture(&"monstruo")
	if own != null:  # tu textura sustituye al cuerpo del coloso
		for child: Node in _boss.get_children():
			if child is Node2D and not child is CollisionShape2D:
				(child as Node2D).visible = false
		_add_sprite(_boss, own)


func _new_world(color: Color, area: Rect2) -> Node2D:
	_clear_level()
	var world := Node2D.new()
	add_child(world)
	var back := Polygon2D.new()
	back.polygon = _corners(area)
	back.color = color
	back.z_index = -5
	world.add_child(back)
	return world


func _clear_level() -> void:
	if is_instance_valid(_world):
		_world.queue_free()
	if is_instance_valid(_hud):
		_hud.queue_free()
	_world = null
	_player = null


func _spawn_player(at: Vector2, body: int) -> void:
	_player = (load("res://entities/player/player.tscn") as PackedScene).instantiate() as PlayerCharacter
	_player.position = at
	_world.add_child(_player)
	_player.abilities.locked = true  # la demo va sin poderes de cristal
	_player.abilities.reset()
	_player.body_comp.select(body)
	_player.stats.reset()
	_player.set_placeholder_visible(false)
	_player.get_node("PowerWheel").queue_free()
	_player.stats.died.connect(_on_died)


## El protagonista del prólogo no es el rey: se tapa el sprite y se dibuja encapuchado.
func _hooded_look() -> void:
	for child: Node in _player.get_children():
		if child is Node2D and not (child is Camera2D or child is CollisionShape2D):
			(child as Node2D).visible = false
	var own: Texture2D = DemoArt.texture(&"encapuchado")
	if own != null:
		_add_sprite(_player, own).name = "Encapuchado"
		return
	var hood := Node2D.new()
	hood.name = "Encapuchado"
	hood.draw.connect(func() -> void:
		DemoArt.person(hood, Vector2(0, 33), 1.3, Color("4a3f63"), true)
		hood.draw_circle(Vector2(-2, -2), 4.0, DemoArt.GREEN))
	_player.add_child(hood)


func _on_died() -> void:
	if _stage == Stage.FIGHT:
		_defeat.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	match _stage:
		Stage.TITLE:
			_art.queue_redraw()
		Stage.STORY:
			_text.visible_ratio = minf(_time / 1.8, 1.0)
			_art.queue_redraw()
			var voiced: bool = _monologue_index() >= 0 and _monologue_index() < monologue_times.size()
			if (_voice_line_over() and _time > 0.5) if voiced else _time > 6.0:  # avanza sola
				_next_shot()
		Stage.PLATFORMS:
			_platform_step()
		Stage.FIGHT:
			if _boss.health <= _boss.max_health * boss_breaks_at or _time > fight_limit:
				_defeat()
			elif _player != null:
				_hud.set_values(_player.stats.health / _player.stats.max_health,
						_player.stats.energy / _player.stats.max_energy)


func _platform_step() -> void:
	var at: Vector2 = _player.global_position
	var hood := _player.get_node("Encapuchado") as Node2D
	hood.scale.x = _player.movement.facing
	for hint: Array in HINTS:
		if at.x >= hint[0] and _text.text != hint[1]:
			var later: int = HINTS.find(hint) + 1
			if later >= HINTS.size() or at.x < HINTS[later][0]:
				_screen(hint[1], "", VERTICAL_ALIGNMENT_TOP)
	if _player.is_on_floor():
		for ledge: Vector3 in LEDGES:
			if at.x >= ledge.x and at.x <= ledge.x + ledge.z and absf(at.y - ledge.y + 33.0) < 12.0:
				_checkpoint = Vector2(ledge.x + 40.0, ledge.y - 40.0)
	if at.y > 200.0:  # al agua: vuelves al último suelo
		_player.global_position = _checkpoint
		_player.velocity = Vector2.ZERO
	if at.x >= EXIT_X - 10.0 and at.y < -340.0:
		_play(parasite_shots, func() -> void: _play(later_shots, _start_fight))


func _add_sprite(to: Node, texture_2d: Texture2D) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture_2d
	to.add_child(sprite)
	return sprite


func _defeat() -> void:
	if _stage == Stage.FIGHT:
		_play(defeat_shots, _finish)


func _finish() -> void:
	_voice.stop()
	_stage = Stage.END
	_clear_level()
	_art.show()
	_art.queue_redraw()
	_screen("", "", VERTICAL_ALIGNMENT_TOP)
	_curtain()


## Cortina negra con el salto en el tiempo; al terminar carga la siguiente escena.
func _curtain() -> void:
	var curtain := ColorRect.new()
	curtain.color = Color.BLACK
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.modulate.a = 0.0
	_ui.add_child(curtain)
	var label := Label.new()
	label.text = curtain_text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", load("res://assets/ui/cristalina.ttf"))
	label.add_theme_font_size_override(&"font_size", 40)
	curtain.add_child(label)
	var tween: Tween = create_tween()
	tween.tween_property(curtain, "modulate:a", 1.0, 2.0)
	tween.tween_interval(3.0)
	tween.tween_callback(get_tree().change_scene_to_file.bind(next_scene))


func _solid(rect: Rect2, color: Color) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	var look := Polygon2D.new()
	look.polygon = _corners(rect)
	look.color = color
	var own: Texture2D = DemoArt.texture(&"suelo")
	if own != null:
		look.color = Color.WHITE
		look.texture = own
		look.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	body.add_child(look)
	_world.add_child(body)


func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)])
