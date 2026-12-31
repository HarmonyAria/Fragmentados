class_name BeatIndicator
extends Control
## Barra de sonido de Acuópolis: una onda líquida que late, cristales celestes que entran
## por los lados y llegan al centro justo en el pulso (verde PERFECTO, amarillo BIEN),
## y debajo la Ovación en forma de notas.

const HALF_WIDTH: float = 130.0
const SPACING: float = 75.0  # píxeles entre pulsos (a escala 1.0)
const CELESTE: Color = Color("5fd0ff")
const GOLD: Color = Color("ffd24d")

## Lo fija el HUD (1.0 = tamaño original).
var ui_scale: float = 1.0

var _hit_color: Color = CELESTE
var _hit_left: float = 0.0  # destello tras cada acción juzgada


func _ready() -> void:
	ui_scale *= 1.25  # que se lea bien sin tocar el HUD de cristal
	custom_minimum_size = Vector2(380.0, 124.0) * ui_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	WorldManager.action_judged.connect(_on_judged)


func _process(delta: float) -> void:
	_hit_left = maxf(_hit_left - delta * 3.0, 0.0)
	if is_visible_in_tree():
		queue_redraw()


func _on_judged(judgement: RhythmTypes.Judgement) -> void:
	_hit_left = 1.0
	match judgement:
		RhythmTypes.Judgement.PERFECT:
			_hit_color = Color("5dff9a")
		RhythmTypes.Judgement.GOOD:
			_hit_color = GOLD
		_:
			_hit_color = Color("ff5a6a")


func _draw() -> void:
	var conductor: RhythmConductor = WorldManager.conductor
	if conductor == null:
		return
	var s: float = ui_scale
	var rules := WorldManager.rules as AcuopolisRules
	# Fuera de Acuópolis (solo fragmento Celeste) no se juzga nada: se ve tenue.
	var alpha: float = 1.0 if rules != null else 0.55
	var shake: float = sin(_hit_left * 40.0) * 5.0 * _hit_left if _hit_color.r > 0.9 and _hit_color.g < 0.5 else 0.0
	var center := Vector2(size.x * 0.5 + shake * s, 40.0 * s)
	var half: float = HALF_WIDTH * s
	var progress: float = conductor.get_progress()
	var beat_index: int = conductor.get_beat_in_measure()
	var beats: int = conductor.beats_per_measure
	var spacing: float = SPACING * s
	var px_per_second: float = spacing / conductor.beat_duration()
	var pulse: float = exp(-conductor.get_phase() * 6.0)

	var plate := PackedVector2Array([center + Vector2(-half - 24.0 * s, 0), center + Vector2(-half, -26.0 * s),
			center + Vector2(half, -26.0 * s), center + Vector2(half + 24.0 * s, 0),
			center + Vector2(half, 26.0 * s), center + Vector2(-half, 26.0 * s)])
	draw_colored_polygon(plate, Color(0.04, 0.1, 0.18, 0.82 * alpha))
	plate.append(plate[0])
	draw_polyline(plate, Color(CELESTE.lerp(_hit_color, _hit_left), alpha), 2.0 * s, true)

	# Onda de sonido: más alta en el pulso y cerca del centro.
	for layer in 2:
		var wave := PackedVector2Array()
		for i in 49:
			var x: float = -half + half * 2.0 * i / 48.0
			var envelope: float = 1.0 - absf(x) / half
			wave.append(center + Vector2(x, sin(i * (0.7 + 0.35 * layer) - conductor.get_time() * (9.0 - 4.0 * layer))
					* (3.0 + 17.0 * pulse) * envelope * s))
		draw_polyline(wave, Color(CELESTE.lightened(0.3 * layer), (0.75 - 0.4 * layer) * alpha), 2.0, true)

	var good: float = conductor.good_window * px_per_second
	var perfect: float = conductor.perfect_window * px_per_second
	draw_rect(Rect2(center.x - good, center.y - 20.0 * s, good * 2.0, 40.0 * s), Color(GOLD, 0.14 * alpha))
	draw_rect(Rect2(center.x - perfect, center.y - 20.0 * s, perfect * 2.0, 40.0 * s), Color(0.4, 1.0, 0.6, 0.26 * alpha))

	var shape: PackedVector2Array = CrystalStyle.shape(Domains.Id.ACUOPOLIS)
	for i in 3:
		var distance: float = (float(i) + 1.0 - progress) * spacing
		if distance > half:
			continue
		var strong: bool = (beat_index + 1 + i) % beats == 0
		var color := Color(GOLD if strong else CELESTE, alpha * (1.0 - i * 0.2))
		var scale_by: float = (0.34 if strong else 0.26) * s
		for side: float in [-1.0, 1.0]:  # la punta mira al centro
			var tip := Vector2(center.x + side * distance, center.y)
			var frame := Transform2D(0.0 if side < 0.0 else PI, Vector2.ONE * scale_by, 0.0,
					tip + Vector2(side * 68.0 * scale_by * 0.5, 0.0))
			draw_colored_polygon(frame * shape, color)

	# Cristal central que late, y anillo al juzgar.
	var big: float = (0.34 + 0.14 * pulse) * s
	draw_colored_polygon(Transform2D(-PI * 0.5, Vector2.ONE * big, 0.0, center + Vector2(0, 34.0 * big)) * shape,
			Color(Color.WHITE.lerp(CELESTE, 0.3).lerp(_hit_color, _hit_left), alpha))
	if _hit_left > 0.0:
		draw_arc(center, (14.0 + 34.0 * (1.0 - _hit_left)) * s, 0.0, TAU, 32, Color(_hit_color, _hit_left), 3.0 * s, true)

	# Compás.
	for i in beats:
		draw_circle(center + Vector2((i - (beats - 1) * 0.5) * 16.0 * s, -33.0 * s), (4.0 if i == beat_index else 2.5) * s,
				(GOLD if i == 0 else CELESTE) if i == beat_index else Color(1, 1, 1, 0.3 * alpha))

	if rules == null:
		return
	# Ovación: ocho notas; llenas, el próximo tiempo fuerte suelta el drop.
	var full: bool = rules.crescendo >= AcuopolisRules.CRESCENDO_MAX
	for i in AcuopolisRules.CRESCENDO_MAX:
		var lit: bool = i < rules.crescendo
		var color: Color = GOLD if full else (CELESTE if lit else Color(1, 1, 1, 0.25))
		var hop: float = pulse * 4.0 * s if lit else 0.0
		var at := center + Vector2((i - 3.5) * 24.0 * s, 46.0 * s - hop)
		draw_circle(at, (6.0 if lit else 4.0) * s, color)
		draw_line(at + Vector2(5.0 * s, 0), at + Vector2(5.0 * s, -14.0 * s), color, 2.0 * s)
		draw_line(at + Vector2(5.0 * s, -14.0 * s), at + Vector2(11.0 * s, -10.0 * s), color, 2.0 * s)
	if full:
		draw_string(ThemeDB.fallback_font, Vector2(0, center.y + 70.0 * s), "¡OVACIÓN! Prepárate para el drop",
				HORIZONTAL_ALIGNMENT_CENTER, size.x, int(14.0 * s), Color(GOLD, 0.6 + 0.4 * pulse))
