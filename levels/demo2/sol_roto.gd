@tool
extends Node2D
## El sol del fondo, agrietándose por fases, y la luz que sigue dando.
## res://assets/sol/fase_0.png es el recorte del cielo; fase_1..fase_4 son la misma imagen con la grieta.

const LADO: float = 205.7  # px que ocupa el recorte sobre el cielo sin acercamiento
const SHADER: String = """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D siguiente : filter_linear;
uniform float mezcla;
uniform float brillo = 1.0;
void fragment() {
	vec4 color = mix(texture(TEXTURE, UV), texture(siguiente, UV), mezcla);
	color.rgb *= brillo;
	color.a = smoothstep(0.43, 0.30, length(UV - 0.5));
	COLOR = color;
}
"""

var _fases: Array[Texture2D] = []
var _sprite: Sprite2D
var _material: ShaderMaterial
var _luz: PointLight2D


func _ready() -> void:
	for i: int in 5:
		var ruta: String = "res://assets/sol/fase_%d.png" % i
		if ResourceLoader.exists(ruta):
			_fases.append(load(ruta))
	_material = ShaderMaterial.new()
	_material.shader = Shader.new()
	_material.shader.code = SHADER
	_sprite = Sprite2D.new()
	_sprite.material = _material
	_sprite.z_index = 60
	_sprite.visible = false
	add_child(_sprite)
	var degradado := Gradient.new()
	degradado.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	degradado.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var textura := GradientTexture2D.new()
	textura.gradient = degradado
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(1.0, 0.5)
	textura.width = 512
	textura.height = 512
	_luz = PointLight2D.new()
	_luz.texture = textura
	_luz.enabled = false
	add_child(_luz)


## Durante la demo: solo la luz cálida del atardecer.
func alumbrar(centro: Vector2, energia: float, radio: float, color: Color = Color("ffa45c")) -> void:
	_luz.enabled = true
	_luz.position = centro
	_luz.color = color
	_luz.energy = energia
	_luz.texture_scale = radio / 256.0


func apagar() -> void:
	_luz.enabled = false
	_sprite.visible = false


## `t` son los segundos del final; `centro` y `zoom`, los del sol del cielo.
func animar(t: float, centro: Vector2, zoom: float) -> void:
	if _fases.size() < 2:
		return
	var avance: float = smoothstep(2.8, 8.6, t) * (_fases.size() - 1)
	var i: int = mini(int(avance), _fases.size() - 2)
	_sprite.texture = _fases[i]
	_material.set_shader_parameter(&"siguiente", _fases[i + 1])
	_material.set_shader_parameter(&"mezcla", smoothstep(0.35, 1.0, avance - i))  # sostiene cada fase y funde
	_material.set_shader_parameter(&"brillo", 1.0 + 0.07 * sin(t * 5.0) * smoothstep(3.0, 6.0, t))
	var tiembla: float = smoothstep(0.0, 0.2, avance - i) * (1.0 - smoothstep(0.2, 0.5, avance - i))
	_sprite.position = centro + Vector2(sin(t * 67.0), cos(t * 53.0)) * 2.5 * tiembla
	_sprite.scale = Vector2.ONE * (LADO * zoom / _sprite.texture.get_width())
	_sprite.modulate.a = smoothstep(1.6, 3.0, t)
	_sprite.visible = t > 1.6
	var rojo: float = smoothstep(3.0, 9.0, t)
	alumbrar(centro, 1.25 + 0.12 * sin(t * 4.0), 560.0, Color("ffc27a").lerp(Color("ff6a45"), rojo))
