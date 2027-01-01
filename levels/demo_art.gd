@tool
class_name DemoArt
extends RefCounted
## Dibujos de la cinemática y figuras de la demo. Coordenadas para 1152 x 648.

const GREEN: Color = Color("39ff6a")


## Persona: `at` son sus pies. Encapuchado = flaco, encorvado y con capucha.
static func person(v: CanvasItem, at: Vector2, s: float, color: Color, hooded: bool = false) -> void:
	if not hooded:
		v.draw_rect(Rect2(at + Vector2(-8, -34) * s, Vector2(16, 34) * s), color)
		v.draw_circle(at + Vector2(0, -43) * s, 9.0 * s, Color("e8b894"))
		return
	v.draw_line(at + Vector2(-5, 0) * s, at + Vector2(-1, -18) * s, Color("b9ad9a"), 2.5 * s)
	v.draw_line(at + Vector2(6, 0) * s, at + Vector2(1, -18) * s, Color("b9ad9a"), 2.5 * s)
	v.draw_colored_polygon(PackedVector2Array([at + Vector2(-13, -12) * s, at + Vector2(-6, -44) * s,
			at + Vector2(8, -52) * s, at + Vector2(16, -42) * s, at + Vector2(9, -14) * s]), color)
	v.draw_circle(at + Vector2(9, -40) * s, 5.5 * s, Color("15101c"))
	v.draw_circle(at + Vector2(11, -41) * s, 1.3 * s, Color("cfc6b0"))


static func crystal(v: CanvasItem, at: Vector2, size: float, color: Color, t: float) -> void:
	for k: int in 3:
		v.draw_circle(at, size * (1.3 + 0.35 * k + 0.06 * sin(t * 2.0)), Color(color, 0.07))
	v.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size * 1.5), at + Vector2(size * 0.7, -size * 0.3),
			at + Vector2(0, size * 1.5), at + Vector2(-size * 0.7, -size * 0.3)]), color)
	v.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size * 1.5), at + Vector2(0, size * 1.5),
			at + Vector2(-size * 0.7, -size * 0.3)]), color.lightened(0.35))


static func crown(v: CanvasItem, at: Vector2, s: float) -> void:
	v.draw_colored_polygon(PackedVector2Array([at, at + Vector2(-2, -14) * s, at + Vector2(6, -7) * s,
			at + Vector2(10, -17) * s, at + Vector2(14, -7) * s, at + Vector2(22, -14) * s,
			at + Vector2(20, 0) * s]), Color("ffd24d"))


static func _kingdom(v: CanvasItem, t: float, corrupt: bool) -> void:
	v.draw_rect(Rect2(0, 0, 1152, 648), Color("10261a") if corrupt else Color("6fb6e8"))
	for i: int in 13:
		var h: float = 110.0 + 70.0 * absf(sin(i * 2.3))
		var wall: Color = Color("1f3326") if corrupt else Color("e9ddc8")
		v.draw_rect(Rect2(i * 90.0, 470.0 - h, 66, h), wall)
		v.draw_colored_polygon(PackedVector2Array([Vector2(i * 90 - 6, 470 - h), Vector2(i * 90 + 33, 420 - h),
				Vector2(i * 90 + 72, 470 - h)]), Color("274d33") if corrupt else Color("b0524a"))
	v.draw_rect(Rect2(0, 470, 1152, 178), Color("16201a") if corrupt else Color("8c8272"))
	crystal(v, Vector2(576, 170), 62.0, GREEN.darkened(0.25) if corrupt else Color("bfe9ff"), t)
	# Las emociones bajan del cristal hacia la gente.
	for i: int in 40:
		var go: float = fposmod(t * 0.18 + i * 0.13, 1.0)
		var goal := Vector2(60.0 + fposmod(i * 197.0, 1030.0), 440.0)
		var color: Color = GREEN if corrupt else Color.from_hsv(fposmod(i * 0.125, 1.0), 0.6, 1.0)
		v.draw_circle(Vector2(576, 190).lerp(goal, go) + Vector2(sin(go * 9.0 + i) * 14.0, 0), 3.5, color)
	for i: int in 11:
		var bob: float = 0.0 if corrupt else absf(sin(t * 3.0 + i)) * 7.0
		person(v, Vector2(80 + i * 96, 520 + (i % 3) * 14 - bob), 1.1,
				Color("2f5a3c") if corrupt else Color.from_hsv(fposmod(i * 0.17, 1.0), 0.55, 0.85))


static var _textures: Dictionary[StringName, Texture2D] = {}


## Tu textura, si existe en assets/demo/ (ver LEEME.txt).
static func texture(name: StringName) -> Texture2D:
	# Hay que guardarla: si nadie la retiene, se libera antes de dibujarse y sale en blanco.
	if not _textures.has(name):
		var path: String = "res://assets/demo/%s.png" % name
		_textures[name] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[name]


## Capas de una toma, de atrás hacia delante: reino_1.png, reino_2_nubes.png, reino_3_flota.png...
static func layers(shot: StringName) -> Array:
	var found: Array = []
	for i: int in range(1, 13):
		for suffix: String in ["", "_nubes", "_flota", "_aves"]:
			var art: Texture2D = texture(StringName("%s_%d%s" % [shot, i, suffix]))
			if art != null:
				found.append([art, suffix])
				break
	return found


## Da vida a tu fondo fijo: la cámara se acerca y por encima se dibuja lo que se mueve.
static func _animate(v: CanvasItem, shot: StringName, art: Texture2D, stack: Array, t: float) -> void:
	var zoom: float = 1.0 + 0.012 * minf(t, 8.0)
	var from := Vector2(576, 324)  # punto de la imagen que se mira
	var to := Vector2(576, 324)  # dónde queda en pantalla
	var man := Vector2(470, 590)
	if shot == &"zoom" or shot == &"maldice":
		var near: float = smoothstep(0.3, 3.5, t) if shot == &"zoom" else 1.0
		zoom = lerpf(1.0, 2.3, near)
		from = Vector2(576, 324).lerp(man + Vector2(0, -50), near)
		to = Vector2(576, 324).lerp(Vector2(576, 340), near)
	# La imagen nunca deja huecos en los bordes.
	to = to.clamp(Vector2(1152, 648) - (Vector2(1152, 648) - from) * zoom, from * zoom)
	v.draw_set_transform(to - from * zoom, 0.0, Vector2.ONE * zoom)
	if stack.is_empty():
		v.draw_texture_rect(art, Rect2(0, 0, 1152, 648), false)
	else:
		var center := Vector2(576, 324)
		for k: int in stack.size():
			# Cuanto más al frente está la capa, más se acerca: da profundidad.
			var depth: float = float(k) / maxf(stack.size() - 1, 1.0)
			var extra: float = 1.0 + 0.012 * minf(t, 8.0) * depth
			var offset := Vector2.ZERO
			var wraps: bool = false  # lo que sale por un lado entra por el otro
			if stack[k][1] == "_nubes":
				offset.x = fposmod(9.0 * t, 1152.0)
				wraps = true
			elif stack[k][1] == "_aves":
				offset = Vector2(fposmod(38.0 * t, 1152.0), sin(t * 2.2) * 7.0)
				wraps = true
			elif stack[k][1] == "_flota":
				offset.y = sin(t * 1.4 + k) * 8.0
			v.draw_set_transform(to - from * zoom + (center * (1.0 - extra) + offset) * zoom, 0.0,
					Vector2.ONE * zoom * extra)
			v.draw_texture_rect(stack[k][0], Rect2(0, 0, 1152, 648), false)
			if wraps:
				v.draw_texture_rect(stack[k][0], Rect2(-1152, 0, 1152, 648), false)
		v.draw_set_transform(to - from * zoom, 0.0, Vector2.ONE * zoom)

	match shot:
		&"reino":
			var sun := Vector2(394, 146) if stack.is_empty() else Vector2(379, 178)
			# Con capas, los rayos y las aves ya vienen en tu arte.
			for i: int in (7 if stack.is_empty() else 0):  # rayos que giran despacio
				var a: float = i * TAU / 7.0 + t * 0.07
				v.draw_colored_polygon(PackedVector2Array([sun, sun + Vector2.from_angle(a - 0.07) * 520.0,
						sun + Vector2.from_angle(a + 0.07) * 520.0]),
						Color(1.0, 0.97, 0.8, 0.09 + 0.04 * sin(t * 1.5 + i)))
			for i: int in 46:  # las emociones bajan del sol hacia la ciudad
				var go: float = fposmod(t * 0.16 + i * 0.137, 1.0)
				var goal := Vector2(90.0 + fposmod(i * 211.0, 1000.0), 380.0 + fposmod(i * 53.0, 150.0))
				var at: Vector2 = sun.lerp(goal, go) + Vector2(sin(go * 9.0 + i) * 18.0, -sin(go * PI) * 50.0)
				var hue: Color = Color.from_hsv(fposmod(i * 0.125, 1.0), 0.75, 0.95, sin(go * PI))
				v.draw_circle(at, 7.0, Color(hue, hue.a * 0.25))
				v.draw_circle(at, 3.0, hue)
			for i: int in (6 if stack.is_empty() else 0):  # bandada
				var bird := Vector2(fposmod(t * 45.0 + i * 37.0, 1300.0) - 80.0, 120.0 + i % 3 * 22.0 + sin(t * 2.0 + i) * 6.0)
				var flap: float = sin(t * 9.0 + i) * 6.0
				v.draw_polyline(PackedVector2Array([bird + Vector2(-9, -flap), bird, bird + Vector2(9, -flap)]),
						Color("8a6a2a"), 2.0, true)
		&"zoom", &"maldice":
			for i: int in 34:  # todos reciben emociones... menos él
				var go: float = fposmod(t * 0.12 + i * 0.173, 1.0)
				var at := Vector2(fposmod(i * 197.0, 1152.0) + sin(go * 7.0 + i) * 14.0, 80.0 + go * 500.0)
				if at.distance_to(man + Vector2(0, -40)) > 110.0:
					v.draw_circle(at, 2.6, Color.from_hsv(fposmod(i * 0.125, 1.0), 0.7, 0.95, sin(go * PI)))
			v.draw_circle(man, 34.0, Color(0.2, 0.16, 0.25, 0.18))
			var shake: float = sin(t * 34.0) * 0.7 if shot == &"maldice" else 0.0
			var hooded: Texture2D = texture(&"encapuchado")
			if hooded != null:  # tu personaje, con los pies sobre la calle
				var big: float = 120.0 / hooded.get_height()
				v.draw_texture_rect(hooded, Rect2(man + Vector2(shake - hooded.get_width() * big * 0.5, -120.0),
						hooded.get_size() * big), false)
			else:
				person(v, man + Vector2(shake, 0), 1.9, Color("3b3348"), true)
	v.draw_set_transform(Vector2.ZERO)
	if shot == &"maldice":  # la luz se apaga a su alrededor
		var dim: float = smoothstep(0.0, 2.0, t)
		var middle := Vector2(576, 340)
		var clear := Color(0.05, 0.03, 0.1, 0.0)
		var dark := Color(0.05, 0.03, 0.1, 0.8 * dim)
		for i: int in 48:  # anillo degradado, sin franjas
			var a: Vector2 = Vector2.from_angle(i * TAU / 48.0)
			var b: Vector2 = Vector2.from_angle((i + 1) * TAU / 48.0)
			v.draw_polygon(PackedVector2Array([middle + a * 180.0, middle + b * 180.0, middle + b * 720.0, middle + a * 720.0]),
					PackedColorArray([clear, clear, dark, dark]))


static func draw(v: CanvasItem, shot: StringName, t: float) -> void:
	var own: Texture2D = texture(shot)
	if shot == &"maldice" and own == null:
		own = texture(&"zoom")  # sin maldice.png, se queda cerca sobre la misma calle
	var stack: Array = layers(shot)
	if shot == &"maldice" and stack.is_empty() and texture(&"maldice") == null:
		stack = layers(&"zoom")
	if own != null or not stack.is_empty():
		_animate(v, shot, own, stack, t)
		return
	match shot:
		&"reino":
			_kingdom(v, t, false)
		&"zoom", &"maldice":
			var z: float = 1.0 + 2.6 * (smoothstep(0.0, 2.5, t) if shot == &"zoom" else 1.0)
			var focus := Vector2(230, 505)
			var screen: Vector2 = focus.lerp(Vector2(576, 420), (z - 1.0) / 2.6)
			v.draw_set_transform(screen - focus * z, 0.0, Vector2.ONE * z)
			_kingdom(v, t, false)
			person(v, focus, 1.2, Color("3b3348"), true)
			v.draw_set_transform(Vector2.ZERO)
		&"alcantarilla", &"absorbe":
			v.draw_rect(Rect2(0, 0, 1152, 648), Color("0b1410"))
			for i: int in 4:
				v.draw_arc(Vector2(576, 470), 150.0 + i * 120.0, PI, TAU, 40, Color("22352b"), 22.0)
			v.draw_rect(Rect2(0, 470, 1152, 178), Color("12261c"))
			var pull: float = smoothstep(0.3, 2.6, t) if shot == &"absorbe" else 0.0
			var man := Vector2(420, 470)
			person(v, man, 3.0, Color("3b3348").lerp(GREEN.darkened(0.5), pull), true)
			if pull < 0.98:
				crystal(v, Vector2(720, 390).lerp(man + Vector2(20, -100), pull), 34.0 * (1.0 - 0.7 * pull), GREEN, t)
			else:
				for i: int in 14:
					v.draw_line(man + Vector2(0, -90), man + Vector2(0, -90) + Vector2.from_angle(i * TAU / 14.0 + t) * 190.0,
							Color(GREEN, 0.6), 3.0)
		&"sala", &"parasito":
			v.draw_rect(Rect2(0, 0, 1152, 648), Color("131730"))
			for i: int in 7:
				v.draw_rect(Rect2(70 + i * 170, 60, 34, 440), Color("252b52"))
			v.draw_rect(Rect2(0, 500, 1152, 148), Color("2d335c"))
			var taint: float = smoothstep(0.2, 3.5, t) if shot == &"parasito" else 0.0
			crystal(v, Vector2(576, 270), 110.0, Color("bfe9ff").lerp(GREEN.darkened(0.3), taint), t)
			person(v, Vector2(330, 500).lerp(Vector2(560, 410), taint), 2.4, Color("3b3348"), true)
			for i: int in 18:
				var end: Vector2 = Vector2(576, 270) + Vector2.from_angle(i * 2.4) * (40.0 + 130.0 * taint)
				if taint > 0.05:
					v.draw_line(Vector2(576, 270), end, Color(GREEN, 0.8), 2.0 + 4.0 * taint)
		&"fragmentacion":  # el reino se parte en mundos que se alejan
			v.draw_rect(Rect2(0, 0, 1152, 648), Color("07040c"))
			var away: float = smoothstep(0.0, 4.0, t)
			for i: int in 8:
				var out: Vector2 = Vector2.from_angle(i * TAU / 8.0 + 0.3)
				var at: Vector2 = Vector2(576, 290) + out * (60.0 + 230.0 * away) * Vector2(1.5, 0.85)
				var color: Color = Color.from_hsv(i / 8.0, 0.65, 0.8)
				v.draw_colored_polygon(PackedVector2Array([at + Vector2(-70, 0), at + Vector2(70, 0),
						at + Vector2(28, 40), at + Vector2(-8, 62), at + Vector2(-40, 30)]), color.darkened(0.6))
				for k: int in 3:
					v.draw_rect(Rect2(at + Vector2(-40 + k * 30, -26 - k % 2 * 14), Vector2(18, 26 + k % 2 * 14)), color)
				v.draw_line(Vector2(576, 290), at, Color(GREEN, 0.25 * (1.0 - away) + 0.05), 3.0)
		&"monologo":  # oscuridad y unos ojos que se abren
			v.draw_rect(Rect2(0, 0, 1152, 648), Color.BLACK)
			var open: float = smoothstep(0.0, 1.5, t)
			for side: float in [-1.0, 1.0]:
				var eye := Vector2(576 + side * 110, 260)
				v.draw_colored_polygon(PackedVector2Array([eye + Vector2(-55, 0), eye + Vector2(0, -20 * open - 1),
						eye + Vector2(55, side * 6), eye + Vector2(0, 16 * open + 1)]), GREEN)
				v.draw_rect(Rect2(eye + Vector2(-4, -16 * open), Vector2(8, 30 * open)), Color.BLACK)
		&"cristal_roto":  # los pedazos del cristal forman una cara
			v.draw_rect(Rect2(0, 0, 1152, 648), Color("05030a"))
			var form: float = smoothstep(0.5, 4.5, t)
			var face: Array[Vector2] = [Vector2(-95, -70), Vector2(95, -70), Vector2(-60, -55), Vector2(60, -55),
					Vector2(-110, 80), Vector2(-60, 110), Vector2(-15, 85), Vector2(30, 118), Vector2(75, 88), Vector2(115, 70)]
			for i: int in face.size():
				var from: Vector2 = Vector2.from_angle(i * 2.4) * (40.0 + i * 9.0)
				var at: Vector2 = Vector2(576, 270) + from.lerp(face[i], form) * 1.3
				crystal(v, at, 34.0 if i < 2 else 20.0, Color("bfe9ff").lerp(GREEN.darkened(0.35), form), t)
			v.draw_polyline(PackedVector2Array([Vector2(580, 80), Vector2(550, 200), Vector2(598, 270),
					Vector2(560, 360), Vector2(590, 470)]), Color(GREEN, 1.0 - form * 0.6), 4.0)
		&"semanas":
			_kingdom(v, t, true)
		&"rey", &"amalgama":
			v.draw_rect(Rect2(0, 0, 1152, 648), Color("0e1712"))
			v.draw_rect(Rect2(0, 500, 1152, 148), Color("1c2b22"))
			person(v, Vector2(250, 500), 3.0, Color("d9a62e"))
			crown(v, Vector2(218, 348), 3.0)
			if shot == &"rey":
				v.draw_rect(Rect2(760, 120, 200, 380), Color("2b3d31"))
				v.draw_line(Vector2(860, 120), Vector2(860, 500), Color(GREEN, 0.4 + 0.3 * sin(t * 3.0)), 6.0)
			else:
				crystal(v, Vector2(830, 300), 120.0, GREEN.darkened(0.45), t)
				for i: int in 9:
					var out: Vector2 = Vector2.from_angle(i * TAU / 9.0 + sin(t + i) * 0.2)
					crystal(v, Vector2(830, 300) + out * 140.0, 26.0 + 8.0 * sin(t * 2.0 + i), GREEN.darkened(0.2), t)
				person(v, Vector2(815, 390), 3.4, Color("14351f"), true)
