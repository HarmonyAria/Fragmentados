class_name FragmentHud
extends CanvasLayer
## HUD de depuración creado 100% por código (no necesita escena).
## Muestra: vida y energía, entorno (dominio) activo y su maldición, conjuntos de
## habilidades (selector clicable), slots 1-3 con cooldown y relación con el dominio,
## habilidades automáticas, efectos activos y, solo donde el ritmo está en juego
## (Acuópolis o fragmento Celeste), el medidor de pulso con BPM y combo.

## Tamaño general del HUD. 1.0 = grande; baja el número para hacerlo más pequeño.
const UI_SCALE: float = 0.62
const MIN_FONT: int = 8

const GREY: Color = Color(0.6, 0.6, 0.6)

var _player: PlayerCharacter
var _domain_label: Label
var _curse_label: Label
var _health_label: Label
var _crystal: CrystalHud
var _energy_label: Label
var _buff_label: RichTextLabel
var _rank_label: Label
var _last_buff_text: String = ""
var _notice: Label  # por qué no salió un poder
var _notice_left: float = 0.0
const REJECTIONS: Dictionary = {
	&"empty_slot": "Este cristal no tiene poder en esa tecla", &"fragmentos_desactivados": "Cristales agotados",
	&"ya_activa": "Ya está activo", &"cooldown": "Todavía está recargando", &"energia": "No te alcanza la energía",
	&"necesita_pared": "Necesitas una pared al lado", &"necesita_enemigo_escaneado": "Primero escanea a un enemigo (cristal Verde, tecla 3)",
	&"necesita_enemigos_cerca": "No hay enemigos cerca", &"necesita_objetivo_mecanico": "Necesitas un enemigo mecánico cerca",
	&"necesita_punto_de_enganche": "No hay punto de enganche a tu alcance", &"necesita_sobrecarga": "Primero activa la Sobrecarga",
}
var _beat_box: VBoxContainer
var _judgement_label: Label
var _judgement_left: float = 0.0
var _meter_info: Label


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top_left(root)
	_build_top_right(root)
	_build_bottom(root)
	_build_beat_hud(root)
	WorldManager.action_judged.connect(_on_action_judged)


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as PlayerCharacter
		if _player == null:
			return
	_update_top_left()
	_update_buffs()
	var melee: MeleeAttackComponent = _player.melee
	var shown: String = "" if melee.rank() == "" else melee.rank() + ("" if melee.combo == 0 else "   x%d" % melee.combo)
	if _rank_label.text != shown:
		_rank_label.text = shown
	_notice_left -= delta
	_notice.visible = _notice_left > 0.0
	_update_beat_hud(delta)


# --- Helpers de tamaño ---------------------------------------------------------------

func _s(value: float) -> float:
	return value * UI_SCALE


func _fs(size: int) -> int:
	return maxi(int(round(float(size) * UI_SCALE)), MIN_FONT)


# --- Construcción ---------------------------------------------------------------

func _build_top_left(root: Control) -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(_s(14.0), _s(12.0))
	box.custom_minimum_size = Vector2(_s(320.0), 0.0)
	box.add_theme_constant_override(&"separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)

	_crystal = CrystalHud.new()
	box.add_child(_crystal)
	_domain_label = _make_label(box, 18)
	_curse_label = _make_label(box, 12)
	_health_label = _make_label(box, 13)
	_energy_label = _make_label(box, 13)

	var hint: Label = _make_label(box, 11)
	hint.text = "J ligero · L fuerte · Shift esquivar · K parry · 1-3 poderes · Tab ruleta"
	hint.modulate = GREY


func _build_top_right(root: Control) -> void:
	_buff_label = RichTextLabel.new()
	_buff_label.bbcode_enabled = true
	_buff_label.fit_content = true
	_buff_label.scroll_active = false
	_buff_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_label.add_theme_font_size_override(&"normal_font_size", _fs(13))
	_buff_label.custom_minimum_size = Vector2(_s(300.0), 0.0)
	root.add_child(_buff_label)
	_buff_label.set_anchors_and_offsets_preset(
			Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, int(_s(12.0)))


func _on_rejected(_slot: int, reason: StringName) -> void:
	_notice.text = REJECTIONS.get(reason, String(reason))
	_notice_left = 1.8


func _build_bottom(root: Control) -> void:
	_rank_label = _make_label(root, 40)
	_rank_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, int(_s(24.0)))
	_rank_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_rank_label.modulate = Color("ffd24d")
	_notice = _make_label(root, 16)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, int(_s(130.0)))
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.visible = false
	var player := get_tree().get_first_node_in_group(&"player") as PlayerCharacter
	if player != null:
		player.abilities.ability_rejected.connect(_on_rejected)
	# La lista de colores y poderes ya no está: ahora es la ruleta (Tab). Aquí solo queda el cuerpo.
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(_s(460.0), 0.0)
	box.add_theme_constant_override(&"separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)


	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.set_anchors_and_offsets_preset(
			Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, int(_s(14.0)))


func _make_label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", _fs(font_size))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


# --- Actualización -----------------------------------------------------------------

func _update_top_left() -> void:
	var data: DomainData = WorldManager.get_current_domain_data()
	if data == null:
		_domain_label.text = "Entorno: sin dominio"
		_domain_label.modulate = Color.WHITE
		_curse_label.text = ""
	else:
		_domain_label.text = "Entorno: %s (%s)" % [data.display_name, data.color_name]
		_domain_label.modulate = data.theme_color
		_curse_label.text = "%s — %s" % [data.curse_name, data.curse_theme]

	var stats: StatsComponent = _player.stats
	_health_label.text = "Vida  %d / %d" % [roundi(stats.health), roundi(stats.max_health)]
	_energy_label.text = "Energía  %d / %d" % [roundi(stats.energy), roundi(stats.max_energy)]
	_crystal.set_values(stats.health / stats.max_health, stats.energy / stats.max_energy)


func _update_buffs() -> void:
	var lines: PackedStringArray = PackedStringArray()
	for entry: Dictionary in _player.buffs.get_summaries():
		var color: String = "#ff7777" if entry["drawback"] else "#8dff9a"
		var pending: float = entry["pending_in"]
		var timing: String = "en %.1fs" % pending if pending > 0.0 else "%.1fs" % float(entry["remaining"])
		lines.append("[color=%s]%s  %s[/color]" % [color, entry["name"], timing])
	var weapon_text: String = _player.melee.get_weapon_summary()
	if weapon_text != "":
		lines.append("[color=#8fe3ff]Armas: %s[/color]" % weapon_text)
	if _player.melee.mimic_kind != &"":
		lines.append("[color=#8dff9a]Habilidad copiada: %s[/color]" % String(_player.melee.mimic_kind))
	var text: String = "\n".join(lines)
	if text != _last_buff_text:
		_last_buff_text = text
		_buff_label.text = text


# --- Ritmo (solo visible donde está en juego) -------------------------------------------

func _build_beat_hud(root: Control) -> void:
	_beat_box = VBoxContainer.new()
	_beat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beat_box.custom_minimum_size = Vector2(_s(380.0), 0.0)
	_beat_box.add_theme_constant_override(&"separation", 0)
	root.add_child(_beat_box)

	var indicator := BeatIndicator.new()
	indicator.ui_scale = UI_SCALE
	_beat_box.add_child(indicator)

	_meter_info = Label.new()
	_meter_info.add_theme_font_size_override(&"font_size", _fs(13))
	_meter_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meter_info.custom_minimum_size = Vector2(0.0, _s(18.0))
	_meter_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beat_box.add_child(_meter_info)

	_judgement_label = Label.new()
	_judgement_label.add_theme_font_size_override(&"font_size", _fs(20))
	_judgement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_judgement_label.custom_minimum_size = Vector2(0.0, _s(30.0))
	_judgement_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beat_box.add_child(_judgement_label)

	_beat_box.set_anchors_and_offsets_preset(
			Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, int(_s(10.0)))


## El ritmo solo está "en juego" en Acuópolis o con el fragmento Celeste equipado
## (su pasiva Sintonizador Acústico usa el compás). En cualquier otro caso, todo oculto.
func _rhythm_in_play() -> bool:
	return WorldManager.rules.uses_rhythm_hud() \
			or _player.abilities.active_fragment == Domains.Id.ACUOPOLIS


func _update_beat_hud(delta: float) -> void:
	_beat_box.visible = _rhythm_in_play()

	var combo: int = _player.melee.combo
	var text: String = "%d BPM" % roundi(WorldManager.conductor.bpm)
	if combo > 0:
		text += "   ·   COMBO x%d" % combo
	_meter_info.text = text
	_meter_info.modulate = Color("ffd24d") if combo > 0 else Color(1.0, 1.0, 1.0, 0.7)

	_judgement_left = maxf(_judgement_left - delta, 0.0)
	_judgement_label.modulate.a = clampf(_judgement_left / 0.7, 0.0, 1.0)


func _on_action_judged(judgement: RhythmTypes.Judgement) -> void:
	_judgement_label.text = RhythmTypes.judgement_text(judgement)
	match judgement:
		RhythmTypes.Judgement.PERFECT:
			_judgement_label.modulate = Color("5dff7a")
		RhythmTypes.Judgement.GOOD:
			_judgement_label.modulate = Color("ffe14d")
		_:
			_judgement_label.modulate = Color("ff6b6b")
	_judgement_left = 0.7
