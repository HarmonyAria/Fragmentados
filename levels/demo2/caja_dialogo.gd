@tool
extends CanvasLayer
## Caja de diálogo: retrato animado, nombre con su color, escritura letra a letra y blips.

# quién -> [nombre visible, color, rig del retrato, tono de voz]
const HABLANTES: Dictionary = {
	"Tú": ["Noa", Color("ffd08a"), "noa", 1.25],
	"???": ["???", Color("8fbce8"), "amigo", 0.85],
	"Panadera": ["Panadera", Color("f09a86"), "panadera", 1.05],
	"Niño": ["Niño", Color("ffb84a"), "nino", 1.6],
	"Anciano": ["Anciano", Color("c6c29a"), "anciano", 0.65],
}
const LETRAS_POR_SEGUNDO: float = 38.0

var rigs: Dictionary = {}  # quién -> rig del retrato, según el personaje elegido

var _panel: Panel
var _marco: Control
var _nombre: Label
var _texto: Label
var _seguir: Label
var _voz: AudioStreamPlayer
var _tono: float = 1.0
var _avance: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	layer = 2
	var letra: Font = load("res://assets/ui/cristalina.ttf")
	_panel = Panel.new()
	_panel.position = Vector2(96, 22)
	_panel.size = Vector2(960, 152)
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(0.1, 0.06, 0.15, 0.92)
	caja.border_color = Color("c58a5a")
	caja.set_border_width_all(3)
	caja.corner_detail = 1  # esquinas en bisel, como un cristal
	caja.set_corner_radius_all(20)
	caja.shadow_color = Color(0, 0, 0, 0.45)
	caja.shadow_size = 12
	_panel.add_theme_stylebox_override(&"panel", caja)
	add_child(_panel)
	_marco = Control.new()  # recorta el rig para que solo se vea la cara
	_marco.position = Vector2(16, 14)
	_marco.size = Vector2(124, 124)
	_marco.clip_contents = true
	_panel.add_child(_marco)
	_nombre = _etiqueta(letra, 28)
	_nombre.position = Vector2(164, 10)
	_texto = _etiqueta(null, 23)
	_texto.position = Vector2(164, 52)
	_texto.size = Vector2(760, 90)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_seguir = _etiqueta(letra, 20)
	_seguir.position = Vector2(850, 116)
	_seguir.text = "E  »"
	_voz = AudioStreamPlayer.new()
	_voz.stream = _blip()
	_voz.volume_db = -20.0
	add_child(_voz)
	hide()


func _etiqueta(letra: Font, tam: int) -> Label:
	var label := Label.new()
	if letra != null:
		label.add_theme_font_override(&"font", letra)
	label.add_theme_font_size_override(&"font_size", tam)
	_panel.add_child(label)
	return label


## Un "tic" corto generado en código; cada hablante lo usa con su tono.
func _blip() -> AudioStreamWAV:
	var datos := PackedByteArray()
	datos.resize(900 * 2)
	for i: int in 900:
		var onda: float = sin(i * TAU * 440.0 / 22050.0) * (1.0 - i / 900.0)
		datos.encode_s16(i * 2, int(onda * 9000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = datos
	return wav


## `quien` vacío = acción narrada, sin nombre ni retrato.
func mostrar(quien: String, linea: String, retrato: bool = true) -> void:
	var datos: Array = HABLANTES.get(quien, ["", Color("c9c2d8"), "", 0.0])
	_nombre.text = datos[0]
	_nombre.add_theme_color_override(&"font_color", datos[1])
	_texto.text = linea
	_texto.modulate = Color("c9c2d8") if quien == "" else Color.WHITE
	_texto.visible_characters = 0
	_avance = 0.0
	_tono = datos[3]
	for hijo: Node in _marco.get_children():
		hijo.queue_free()
	var rig_id: String = rigs.get(quien, datos[2])
	var ruta: String = "res://assets/personajes/%s/%s.tscn" % [rig_id, rig_id]
	var hay: bool = retrato and datos[2] != "" and ResourceLoader.exists(ruta)
	_marco.visible = hay
	_texto.position.x = 164.0 if hay else 40.0
	_nombre.position.x = _texto.position.x
	_texto.size.x = 924.0 - _texto.position.x
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if quien != "" else HORIZONTAL_ALIGNMENT_CENTER
	if hay:
		_poner_retrato(ruta, datos[1])
	show()


func _poner_retrato(ruta: String, color: Color) -> void:
	var fondo := ColorRect.new()
	fondo.size = _marco.size
	fondo.color = Color(color, 0.22)
	_marco.add_child(fondo)
	var rig: Node2D = load(ruta).instantiate()
	rig.set_script(null)
	_marco.add_child(rig)
	var anim: AnimationPlayer = rig.get_node("AnimationPlayer")
	anim.play(&"idle")
	anim.advance(0.0)
	var cabeza: Sprite2D = rig.find_child("Cabeza", true, false)
	# se mide dónde queda la cabeza y se acerca el rig hasta que llene el marco
	var centro: Vector2 = rig.global_transform.affine_inverse() * (cabeza.global_transform * cabeza.get_rect().get_center())
	var alto: float = cabeza.get_rect().size.y * (rig.get_node("Visual") as Node2D).scale.y
	var zoom: float = 96.0 / alto
	rig.scale = Vector2(zoom, zoom)
	rig.position = _marco.size * 0.5 - centro * zoom


func escribiendo() -> bool:
	return visible and _texto.visible_characters >= 0 and _texto.visible_characters < _texto.text.length()


func completar() -> void:
	_texto.visible_characters = -1


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_seguir.visible = not escribiendo()
	_seguir.modulate.a = 0.55 + 0.45 * sin(_t * 5.0)
	if not escribiendo():
		return
	var antes: int = _texto.visible_characters
	var signo: bool = antes > 0 and _texto.text[antes - 1] in ".,?!…"
	_avance += delta * LETRAS_POR_SEGUNDO * (0.2 if signo else 1.0)  # pausa en la puntuación
	_texto.visible_characters = mini(int(_avance), _texto.text.length())
	if _texto.visible_characters > antes and _texto.visible_characters % 3 == 0 and _tono > 0.0:
		_voz.pitch_scale = _tono + randf() * 0.08
		_voz.play()
