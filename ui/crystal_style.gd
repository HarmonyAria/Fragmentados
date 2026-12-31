class_name CrystalStyle
extends RefCounted
## Personalidad visual de cada dominio (silueta y motivo) e icono de cada habilidad.
## Coordenadas del cristal: u de 0 (base) a 66 (punta), v de -22 a 22.

## Una silueta por dominio, en el orden de Domains.Id.
const SHAPES: Array = [
	[0, -10, 20, -18, 24, -12, 46, -22, 66, -4, 52, 4, 58, 16, 30, 20, 26, 12, 0, 10],  # glitch: escalonado
	[0, -8, 40, -14, 72, 0, 40, 14, 0, 8],  # cielo: aguja
	[0, -10, 18, -20, 42, -21, 58, -13, 68, 0, 58, 13, 42, 21, 18, 20, 0, 10],  # agua: gota redonda
	[0, -10, 26, -22, 40, -12, 68, 0, 42, 8, 30, 22, 0, 10],  # natura: hoja
	[0, -9, 36, -20, 32, -6, 70, -2, 34, 20, 38, 6, 0, 10],  # cénit: rayo
	[0, -12, 34, -15, 48, -24, 54, -8, 70, 0, 54, 8, 48, 24, 34, 15, 0, 12],  # astro: estrella
	[0, -13, 38, -20, 70, 6, 46, 10, 52, 19, 0, 13],  # tartarus: filo
	[0, -9, 16, -20, 24, -13, 40, -22, 46, -11, 68, 0, 46, 11, 40, 22, 24, 13, 16, 20, 0, 9],  # umbra: espinas
]
## Trazos en una rejilla 0..10; "|" separa trazos, "o x y r" es un círculo.
const ICONS: Dictionary = {
	&"glitch_de_forma": "1,2 6,2 6,4|4,4 9,4 9,6|2,6 7,6 7,8 2,8 2,6",
	&"retorno_residual": "2,5 3,2 6,1 8,3 9,5|9,2 9,5 6,5|5,6 3,8 5,10 7,8 5,6",
	&"infiltracion_de_codigo": "3,2 1,5 3,8|7,2 9,5 7,8|6,1 4,9",
	&"pulso_de_obsolescencia": "o 5 5 1|o 5 5 3|o 5 5 4.5",
	&"cinetica_urbana": "2,10 2,1|4,7 7,4 9,6|7,4 7,9",
	&"anclaje_de_red_cinetica": "1,9 8,2|5,2 8,2 8,5|o 2 8 1.5",
	&"sintonizador_acustico": "1,6 1,4|3,8 3,2|5,9 5,1|7,8 7,2|9,6 9,4",
	&"armonia_sonica": "4,8 4,1 8,2 8,7|o 3 8 1.5|o 7 7 1.5",
	&"estela_liquida": "1,3 3,1 5,3 7,5 9,3|1,7 3,5 5,7 7,9 9,7",
	&"mimetismo_genetico": "3,1 7,4 3,7 7,10|7,1 3,4 7,7 3,10",
	&"evolucion_suprema": "1,6 5,2 9,6|1,9 5,5 9,9",
	&"escaneo_de_campo": "1,5 3,2 7,2 9,5 7,8 3,8 1,5|o 5 5 1.8",
	&"sobrecarga_cinetica": "6,0 2,6 5,6 4,10 8,4 5,4 6,0",
	&"detonacion_esmeralda": "5,0 6,3 9,1 7,5 10,7 6,7 5,10 4,7 0,7 3,5 1,1 4,3 5,0",
	&"resonancia_oculta": "o 5 2 1.5|o 2 7 1.5|o 8 7 1.5|5,4 3,6|5,4 7,6",
	&"rafaga_estelar": "7,0 8,2 10,3 8,4 7,6 6,4 4,3 6,2 7,0|1,9 5,5|1,6 3,4|4,9 6,7",
	&"baluarte_de_brasa": "1,1 9,1 8,7 5,10 2,7 1,1|5,3 3,6 5,8 7,6 5,3",
	&"artilleria_de_sangre": "7,1 4,5 4,7 6,9 9,8 9,5 7,1|0,4 3,4|1,7 3,7",
	&"frenesi_hibrido": "1,1 6,9|4,1 9,9|7,1 10,6",
	&"pulso_terminal": "0,5 2,5 3,1 5,9 7,3 8,5 10,5",
	&"vinculo_malicioso": "o 3.5 5 2.8|o 6.5 5 2.8",
	&"latigo_carmesi": "1,9 3,6 6,7 8,4 6,2 4,3|7,8 10,6",
	&"hilos_de_marioneta": "1,1 9,1|2,1 3,7|5,1 5,8|8,1 7,7|o 5 9 1",
	&"reserva_de_bruto": "2,10 2,6 1,4 3,3 3,1 8,1 9,6 7,10 2,10",
}

static var _cache: Dictionary = {}


static func shape(domain: int) -> PackedVector2Array:
	var raw: Array = SHAPES[domain]
	var points := PackedVector2Array()
	for i in range(0, raw.size(), 2):
		points.append(Vector2(raw[i], raw[i + 1]))
	return points


static func icon(view: Control, id: StringName, center: Vector2, size: float, color: Color) -> void:
	if not _cache.has(id):
		var strokes: Array[PackedVector2Array] = []
		for part: String in String(ICONS.get(id, "5,0 10,5 5,10 0,5 5,0")).split("|"):
			var points := PackedVector2Array()
			if part.begins_with("o "):
				var v: PackedFloat64Array = part.substr(2).split_floats(" ")
				for i in 17:
					points.append(Vector2(v[0], v[1]) + Vector2.from_angle(TAU * i / 16.0) * v[2])
			else:
				for pair: String in part.split(" "):
					var xy: PackedFloat64Array = pair.split_floats(",")
					points.append(Vector2(xy[0], xy[1]))
			strokes.append(points)
		_cache[id] = strokes
	var frame := Transform2D(0.0, Vector2.ONE * size / 10.0, 0.0, center - Vector2.ONE * size * 0.5)
	for stroke: PackedVector2Array in _cache[id]:
		view.draw_polyline(frame * stroke, color, maxf(size * 0.09, 1.5), true)


## Lo propio de cada dominio, animado sobre su cristal. `frame` pasa de (u, v) a pantalla.
static func motif(view: Control, domain: int, frame: Transform2D, color: Color, t: float) -> void:
	var light: Color = color.lightened(0.6)
	var s: float = frame.get_scale().x
	match domain:
		0:  # bandas que saltan
			for i in 3:
				var jump: float = sin(floorf(t * 9.0) * (7.3 + i * 3.1))
				if jump > 0.2:
					var u: float = 14.0 + i * 15.0
					view.draw_line(frame * Vector2(u, -18 + jump * 10), frame * Vector2(u + 4, 8 + jump * 12),
							Color(0.4, 1.0, 1.0, 0.8) if i % 2 == 0 else Color(1.0, 0.3, 1.0, 0.8), 3.0 * s)
		1:  # estrellas solitarias que titilan
			for i in 5:
				view.draw_circle(frame * Vector2(12 + i * 11, sin(i * 4.7) * 9.0),
						(0.6 + absf(sin(t * 1.7 + i * 2.0)) * 1.8) * s, light)
		2:  # burbujas
			for i in 4:
				var rise: float = fposmod(t * 0.35 + i * 0.27, 1.0)
				view.draw_arc(frame * Vector2(8 + rise * 50, sin(t * 2.0 + i * 2.0) * 9.0),
						(2.0 + i % 2 * 1.5) * s, 0.0, TAU, 10, Color(light, 1.0 - rise), 1.2)
		3:  # enredadera
			var vine := PackedVector2Array()
			for i in 12:
				vine.append(frame * Vector2(i * 5.5, sin(i * 0.9 + t * 2.0) * 7.0))
			view.draw_polyline(vine, Color("1d6b32"), 2.0 * s, true)
			for i: int in [3, 6, 9]:
				view.draw_circle(vine[i], 2.8 * s, light)
		4:  # descargas
			var bolt := PackedVector2Array()
			for i in 7:
				bolt.append(frame * Vector2(4 + i * 10, sin(floorf(t * 16.0) * (i + 1) * 2.7) * 10.0))
			view.draw_polyline(bolt, Color(1.0, 1.0, 1.0, 0.85), 1.6 * s, true)
		5:  # brasas que suben
			for i in 6:
				var go: float = fposmod(t * 0.8 + i * 0.17, 1.0)
				view.draw_circle(frame * Vector2(10 + go * 62, sin(i * 5.1) * 14.0 * go),
						2.4 * (1.0 - go) * s, Color(1.0, 0.9, 0.5, 1.0 - go * 0.5))
		6:  # gotas y un tajo
			view.draw_line(frame * Vector2(10, 12), frame * Vector2(54, -8), Color("4a0808"), 3.0 * s, true)
			for i in 3:
				var fall: float = fposmod(t * 0.6 + i * 0.33, 1.0)
				view.draw_circle(frame * Vector2(22 + i * 13, 4) + Vector2(0, fall * 26.0 * s),
						2.5 * (1.0 - fall) * s, Color("ff3030"))
		7:  # hilos que laten
			var beat: float = 1.0 + 0.25 * maxf(sin(t * 5.0), 0.0)
			for i in 5:
				view.draw_line(frame * Vector2(30, 0), frame * (Vector2(30, 0)
						+ Vector2.from_angle(TAU * i / 5.0 + t * 0.4) * 17.0 * beat), Color(light, 0.7), 1.0)
			view.draw_circle(frame * Vector2(30, 0), 3.5 * beat * s, Color("5a0a30"))


## El aura completa de la ruleta, con el carácter del dominio. `r` es el radio del soporte en px.
static func aura(view: Control, domain: int, center: Vector2, r: float, color: Color, t: float) -> void:
	var light: Color = color.lightened(0.5)
	var k: float = r / 112.0
	match domain:
		0:  # marcos rotos y barras que saltan
			for i in 14:
				var jump: float = sin(floorf(t * 8.0) * (i * 2.3 + 1.7))
				var at: Vector2 = center + Vector2(jump * 40.0 * k, (i - 6.5) * 30.0 * k)
				var side: float = (1.0 if i % 2 == 0 else -1.0) * (195.0 + 35.0 * absf(jump)) * k
				view.draw_rect(Rect2(at + Vector2(side - 30.0 * k, 0), Vector2(60.0 * k * absf(jump) + 8.0, 5.0 * k)),
						Color(0.4, 0.95, 1.0, 0.75) if i % 3 == 0 else Color(color, 0.7))
			for i in 2:
				var half: float = (182.0 + 26.0 * i) * k
				var shift := Vector2(sin(floorf(t * 11.0) * (3.1 + i)) * 7.0 * k, 0)
				view.draw_rect(Rect2(center + shift - Vector2(half, half) * 0.78, Vector2(half, half) * 1.56),
						Color(light, 0.25), false, 2.0)
		1:  # constelación
			var stars := PackedVector2Array()
			for i in 22:
				stars.append(center + Vector2.from_angle(i * TAU / 22.0 + t * 0.06) * (190.0 + 55.0 * sin(i * 7.9)) * k)
			for i in stars.size():
				if i % 3 != 0:
					view.draw_line(stars[i], stars[(i + 1) % stars.size()], Color(color, 0.45), 1.0, true)
				view.draw_circle(stars[i], (1.5 + 2.5 * absf(sin(t * 1.3 + i))) * k, light)
		2:  # ondas y burbujas
			for i in 4:
				var wave: float = fposmod(t * 0.22 + i * 0.25, 1.0)
				view.draw_arc(center, (130.0 + 130.0 * wave) * k, 0.0, TAU, 64, Color(light, 0.6 * (1.0 - wave)), 3.0, true)
			for i in 20:
				var rise: float = fposmod(t * 0.18 + i * 0.137, 1.0)
				view.draw_arc(center + Vector2(sin(i * 5.3) * 250.0 + sin(t * 2.0 + i) * 8.0, 260.0 - 520.0 * rise) * k,
						(3.0 + i % 4 * 2.0) * k, 0.0, TAU, 12, Color(light, 0.7 * (1.0 - rise)), 1.5, true)
		3:  # enredadera que rodea la rueda
			var vine := PackedVector2Array()
			for i in 97:
				var a: float = i * TAU / 96.0
				vine.append(center + Vector2.from_angle(a + t * 0.08) * (196.0 + 11.0 * sin(a * 9.0 + t)) * k)
			view.draw_polyline(vine, Color("1d6b32"), 4.0 * k, true)
			for i in range(0, 96, 6):
				var out: Vector2 = (vine[i] - center).normalized()
				var leaf := Transform2D(out.angle() + sin(t * 1.6 + i) * 0.35 + 0.6, Vector2.ONE * 0.36 * k, 0.0, vine[i])
				view.draw_colored_polygon(leaf * shape(3), color if i % 12 == 0 else light)
		4:  # rayos
			for i in 10:
				var step: float = floorf(t * 14.0)
				var out: Vector2 = Vector2.from_angle(i * TAU / 10.0 + sin(step + i) * 0.12)
				var bolt := PackedVector2Array()
				for j in 6:
					bolt.append(center + out * (178.0 + 17.0 * j) * k
							+ out.orthogonal() * sin(step * (j + 2) * 3.7 + i) * 11.0 * k)
				if sin(step * 2.1 + i * 4.0) > -0.2:
					view.draw_polyline(bolt, Color(light, 0.85), 2.0 * k, true)
		5:  # lluvia de estrellas en órbita
			for i in 16:
				var a: float = i * TAU / 16.0 + t * (0.5 + 0.2 * (i % 3))
				var far: float = (184.0 + 22.0 * (i % 3)) * k
				view.draw_arc(center, far, a - 0.35, a, 10, Color(color, 0.55), 2.5 * k, true)
				var star := Transform2D(a * 3.0, Vector2.ONE * 0.2 * k, 0.0, center + Vector2.from_angle(a) * far)
				view.draw_colored_polygon(star * Transform2D(0.0, Vector2(-34, 0)) * shape(5), light)
		6:  # corona de filos y sangre que gotea
			for i in 28:
				var out: Vector2 = Vector2.from_angle(i * TAU / 28.0 - t * 0.12)
				var side: Vector2 = out.orthogonal() * 9.0 * k
				var tip: float = 196.0 + (30.0 if i % 2 == 0 else 8.0) + 5.0 * sin(t * 3.0 + i)
				view.draw_colored_polygon(PackedVector2Array([center + out * 180.0 * k + side,
						center + out * tip * k + side * 1.2, center + out * 180.0 * k - side]), Color(color, 0.8))
			for i in 12:
				var fall: float = fposmod(t * 0.5 + i * 0.19, 1.0)
				view.draw_circle(center + Vector2(sin(i * 3.9) * 215.0, 120.0 + 150.0 * fall * fall) * k,
						4.0 * (1.0 - fall) * k, Color("c01818"))
		7:  # telaraña que late
			var beat: float = 1.0 + 0.05 * maxf(sin(t * 5.0), 0.0)
			var web := PackedVector2Array()
			for i in 13:
				var out: Vector2 = Vector2.from_angle(i * TAU / 12.0 + 0.1)
				view.draw_line(center + out * 120.0 * k, center + out * 250.0 * beat * k, Color(light, 0.4), 1.0, true)
				web.append(out)
			for ring in 4:
				view.draw_polyline(Transform2D(0.0, Vector2.ONE * (160.0 + 28.0 * ring) * beat * k, 0.0, center) * web,
						Color(color, 0.7 - ring * 0.12), 1.5, true)
