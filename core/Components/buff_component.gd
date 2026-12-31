class_name BuffComponent
extends Node
## Mantiene los efectos temporales del jugador y expone los multiplicadores ya combinados.

signal buffs_changed

class ActiveBuff extends RefCounted:
    var data: BuffData
    var delay_left: float = 0.0
    var remaining: float = 0.0


var stats: StatsComponent

# --- valores combinados (los leen Stats, Movement, Melee...) -------------
var move_speed_mult: float = 1.0
var damage_dealt_mult: float = 1.0
var damage_taken_mult: float = 1.0
var front_taken_mult: float = 1.0
var back_taken_mult: float = 1.0
var regen_mult: float = 1.0
var energy_regen_mult: float = 1.0
var vision_mult: float = 1.0
var energy_drain_per_sec: float = 0.0
var weapon_charges: int = 0

var _active: Array[ActiveBuff] = []
var _flags: Dictionary[StringName, bool] = {}


func apply(data: BuffData, duration_scale: float = 1.0, intensity: float = 1.0) -> void:
    if data.id != &"":
        _remove_by_id(data.id)
    var buff := ActiveBuff.new()
    buff.data = data.scaled(intensity)
    buff.delay_left = data.start_delay
    buff.remaining = data.duration * duration_scale
    _active.append(buff)
    if data.weapon_charges > 0:
        weapon_charges = data.weapon_charges
    _recompute()


## Cambia la fuerza de un efecto activo sin reiniciar su duración ni su retraso.
func rescale(data: BuffData, intensity: float) -> void:
    for buff: ActiveBuff in _active:
        if buff.data.id == data.id:
            buff.data = data.scaled(intensity)
    _recompute()


func has_flag(flag: StringName) -> bool:
    return _flags.has(flag)


func has_buff(id: StringName) -> bool:
    for buff: ActiveBuff in _active:
        if buff.data.id == id:
            return true
    return false


func clear_buff(id: StringName) -> void:
    _remove_by_id(id)
    _recompute()


func clear_flag(flag: StringName) -> void:
    for i in range(_active.size() - 1, -1, -1):
        if _active[i].data.flags.has(String(flag)):
            _active.remove_at(i)
    _recompute()


func clear_all() -> void:
    _active.clear()
    weapon_charges = 0
    _recompute()


func consume_weapon_charge() -> bool:
    if weapon_charges <= 0:
        return false
    weapon_charges -= 1
    return true


func is_in_drawback() -> bool:
    for buff: ActiveBuff in _active:
        if buff.data.is_drawback and buff.delay_left <= 0.0:
            return true
    return false


## Para el HUD.
func get_summaries() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for buff: ActiveBuff in _active:
        var label: String = buff.data.display_name if buff.data.display_name != "" else String(buff.data.id)
        result.append({
            "name": label,
            "remaining": buff.remaining,
            "pending_in": maxf(buff.delay_left, 0.0),
            "drawback": buff.data.is_drawback,
        })
    return result


func _process(delta: float) -> void:
    if _active.is_empty():
        return

    # Drenaje de energía (Sobrecarga Cinética)
    if energy_drain_per_sec > 0.0 and stats != null:
        stats.drain_energy(energy_drain_per_sec * delta)
        if stats.energy <= 0.0:
            _deplete_drainers()

    var changed: bool = false
    for i in range(_active.size() - 1, -1, -1):
        var buff: ActiveBuff = _active[i]
        if buff.delay_left > 0.0:
            buff.delay_left -= delta
            if buff.delay_left <= 0.0:
                changed = true
            continue
        buff.remaining -= delta
        if buff.remaining <= 0.0:
            _active.remove_at(i)
            changed = true
    if changed:
        _recompute()


func _deplete_drainers() -> void:
    var follow_ups: Array[BuffData] = []
    for i in range(_active.size() - 1, -1, -1):
        var buff: ActiveBuff = _active[i]
        if buff.data.energy_drain_per_sec > 0.0 and buff.delay_left <= 0.0:
            _active.remove_at(i)
            if buff.data.on_deplete != null:
                follow_ups.append(buff.data.on_deplete)
    _recompute()
    for follow_up: BuffData in follow_ups:
        apply(follow_up)


func _remove_by_id(id: StringName) -> void:
    for i in range(_active.size() - 1, -1, -1):
        if _active[i].data.id == id:
            _active.remove_at(i)


func _recompute() -> void:
    move_speed_mult = 1.0
    damage_dealt_mult = 1.0
    damage_taken_mult = 1.0
    front_taken_mult = 1.0
    back_taken_mult = 1.0
    regen_mult = 1.0
    energy_regen_mult = 1.0
    vision_mult = 1.0
    energy_drain_per_sec = 0.0
    _flags.clear()

    var has_weapon: bool = false
    for buff: ActiveBuff in _active:
        if buff.data.weapon_charges > 0:
            has_weapon = true
        if buff.delay_left > 0.0:
            continue
        var d: BuffData = buff.data
        move_speed_mult *= d.move_speed_mult
        damage_dealt_mult *= d.damage_dealt_mult
        damage_taken_mult *= d.damage_taken_mult
        front_taken_mult *= d.front_taken_mult
        back_taken_mult *= d.back_taken_mult
        regen_mult *= d.regen_mult
        energy_regen_mult *= d.energy_regen_mult
        vision_mult *= d.vision_mult
        energy_drain_per_sec += d.energy_drain_per_sec
        for flag: String in d.flags:
            _flags[StringName(flag)] = true
    if not has_weapon:
        weapon_charges = 0
    buffs_changed.emit()
