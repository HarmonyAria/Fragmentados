@tool
extends Node2D
## Funde dos vistas de un personaje (3/4 y lateral) sin fantasmas: cada una se dibuja entera
## en su SubViewport y un shader las mezcla. Solo trabaja mientras dura el giro.

const CAJA := Vector2(180, 150)  # espacio alrededor del personaje, en px sin acercamiento
const PIES := Vector2(90, 135)
const SHADER: String = """
shader_type canvas_item;
render_mode blend_premul_alpha;
uniform sampler2D lado : filter_linear;
uniform float mezcla;
void fragment() {
	COLOR = mix(texture(TEXTURE, UV), texture(lado, UV), smoothstep(0.0, 1.0, mezcla));
}
"""

var _vistas: Array[SubViewport] = []
var _casas: Dictionary = {}  # rig -> padre original
var _sprite: Sprite2D


func _ready() -> void:
	z_index = 45  # por delante de los vecinos, detrás del pasto
	for i: int in 2:
		var vista := SubViewport.new()
		vista.transparent_bg = true
		vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(vista)
		_vistas.append(vista)
	var material_ := ShaderMaterial.new()
	material_.shader = Shader.new()
	material_.shader.code = SHADER
	material_.set_shader_parameter(&"lado", _vistas[1].get_texture())
	_sprite = Sprite2D.new()
	_sprite.texture = _vistas[0].get_texture()
	_sprite.centered = false
	_sprite.material = material_
	_sprite.visible = false
	add_child(_sprite)


## `xf` son los pies y el tamaño en el espacio del padre; `mezcla` va de 0 (frente) a 1 (lado).
func mostrar(frente: Node2D, lado: Node2D, xf: Transform2D, mezcla: float) -> void:
	if mezcla <= 0.0 or mezcla >= 1.0:
		terminar()
		var activo: Node2D = frente if mezcla <= 0.0 else lado
		var otro: Node2D = lado if mezcla <= 0.0 else frente
		activo.transform = xf
		activo.visible = true
		otro.visible = false
		return
	var escala: float = xf.get_scale().y
	var resolucion: float = escala * (get_parent() as CanvasItem).get_global_transform_with_canvas().get_scale().y
	var i: int = 0
	for rig: Node2D in [frente, lado]:
		if not _casas.has(rig):
			_casas[rig] = rig.get_parent()
			rig.reparent(_vistas[i], false)
		rig.visible = true
		rig.transform = Transform2D(0.0, Vector2.ONE * resolucion, 0.0, PIES * resolucion)
		_vistas[i].size = Vector2i(CAJA * resolucion)
		_vistas[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS
		i += 1
	var paso: float = escala / resolucion
	_sprite.transform = Transform2D(0.0, Vector2.ONE * paso, 0.0, xf.origin - PIES * escala)
	(_sprite.material as ShaderMaterial).set_shader_parameter(&"mezcla", mezcla)
	_sprite.visible = true


## Devuelve los rigs a la escena.
func terminar() -> void:
	_sprite.visible = false
	for rig: Node2D in _casas:
		rig.reparent(_casas[rig], false)
	_casas.clear()
	for vista: SubViewport in _vistas:
		vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
