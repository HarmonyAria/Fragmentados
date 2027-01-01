@tool
extends "res://levels/demo2/demo2.gd"
## Demo 2b: la promesa de Año Nuevo. El sol no se rompe; los dos se quedan juntos bajo fuegos artificiales.
## Abre levels/demo2/demo2b.tscn y pulsa F6. Sus textos están en el Inspector.


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		_final.position.y = 50.0  # arriba, para no tapar a los dos


## Aquí la protagonista se llama Ari. La caja sigue recibiendo "Tú" (retrato y estilo); solo se cambia el nombre ya escrito.
func interact() -> void:
	super()
	if not GameSession.female:
		return
	for node: Node in _dialog.find_children("*", "", true, false):
		if str(node.get(&"text")).nocasecmp_to("Noa") == 0:
			node.set(&"text", "Ari")


func _sky(sun: Vector2) -> void:
	super(sun)
	if _stage != Stage.ENDING:
		return
	draw_rect(Rect2(-400, -300, 1952, 960), Color(0.08, 0.06, 0.25, 0.6 * smoothstep(0.0, 4.0, _time)))
	for i: int in 5:  # una llamada de dibujo por cohete
		var clock: float = _time - 1.5 - i * 0.55
		if clock < 0.0:
			continue
		var age: float = fposmod(clock, 2.75) / 2.0
		if age > 1.0:
			continue
		var center := Vector2(130.0 + fposmod(i * 263.0 + floorf(clock / 2.75) * 97.0, 900.0), 230.0 + (i * 67) % 130)
		var rays := PackedVector2Array()
		for k: int in 24:
			var dir := Vector2.from_angle(TAU * k / 24.0)
			var reach: float = (90.0 if k % 2 == 0 else 60.0) * (1.0 - pow(1.0 - age, 3.0))
			var fall := Vector2(0, 30.0 * age * age)
			rays.append(center + dir * reach * 0.7 + fall)
			rays.append(center + dir * reach + fall)
		var color: Color = [Color("ffd27a"), Color("ff8fb1"), Color("9fd8ff"), Color("c9a2ff"), Color("b6f0a8")][i]
		color.a = 1.0 - age
		draw_multiline(rays, color, 3.0)


func _ending(sun: Vector2) -> void:
	_crack.alumbrar(sun, 0.3, 620.0)  # el sol sigue entero
