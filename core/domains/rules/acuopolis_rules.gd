class_name AcuopolisRules
extends DomainRules
## Acuópolis (Celeste) — El Espejismo Sintético: un mundo que aplaude mecánicamente.
## Combate rítmico (inspirado en Hi-Fi Rush):
## - El mundo late al compás (fondo, cámara, enemigos) y suena el metrónomo.
## - Tus golpes a tempo encadenan combo; el 4º es un remate. Fuera de ritmo se rompe la cadena.
## - Los enemigos avisan en el 4º pulso y golpean en el tiempo fuerte: se pueden parar con K.
## - Los enemigos se mueven a ráfagas en cada pulso.

const BPM: float = 100.0

const PERFECT_POWER: float = 1.5
const GOOD_POWER: float = 1.15
const MISS_POWER: float = 0.8

## Ovación: actuar a ritmo con enemigos cerca la llena; al completarse, el siguiente
## tiempo fuerte suelta el DROP (daña y aturde a todos, y te recupera).
const CRESCENDO_MAX: int = 8
const DROP_RADIUS: float = 420.0
const DROP_DAMAGE: float = 45.0
const DROP_CELESTE_DAMAGE: float = 70.0  # con el cristal Celeste equipado

signal dropped

var crescendo: int = 0
var _conductor: RhythmConductor
var _last_counted: int = -1  # un solo punto por pulso, para que no sirva machacar el botón


func on_enter(conductor: RhythmConductor) -> void:
    conductor.start(BPM)
    conductor.audible = true
    _conductor = conductor
    conductor.measure_started.connect(_on_measure)
    WorldManager.action_judged.connect(_on_action)


func on_exit(conductor: RhythmConductor) -> void:
    conductor.measure_started.disconnect(_on_measure)
    WorldManager.action_judged.disconnect(_on_action)
    conductor.audible = false
    conductor.start(WorldManager.AMBIENT_BPM)


func uses_rhythm_hud() -> bool:
    return true


func uses_combo() -> bool:
    return true


func allows_parry() -> bool:
    return true


func enemy_uses_beat_attacks() -> bool:
    return true


func judge_action(conductor: RhythmConductor) -> RhythmTypes.Judgement:
    return conductor.judge()


func power_multiplier(judgement: RhythmTypes.Judgement) -> float:
    match judgement:
        RhythmTypes.Judgement.PERFECT:
            return PERFECT_POWER
        RhythmTypes.Judgement.GOOD:
            return GOOD_POWER
        RhythmTypes.Judgement.MISS:
            return MISS_POWER
    return 1.0


func cooldown_multiplier(judgement: RhythmTypes.Judgement) -> float:
    match judgement:
        RhythmTypes.Judgement.PERFECT:
            return 0.8
        RhythmTypes.Judgement.MISS:
            return 1.2
    return 1.0


func enemy_move_factor(conductor: RhythmConductor) -> float:
    # Ráfaga de velocidad justo en el pulso que decae casi a cero entre pulsos.
    return 0.12 + 1.9 * exp(-conductor.get_phase() * 7.0)


func enemy_can_shoot(conductor: RhythmConductor) -> bool:
    return conductor.get_beat_in_measure() == 2 and conductor.get_phase() < 0.2


func enemy_is_telegraphing(conductor: RhythmConductor) -> bool:
    return conductor.get_beat_in_measure() == conductor.beats_per_measure - 1


func _on_action(judgement: RhythmTypes.Judgement) -> void:
    if judgement == RhythmTypes.Judgement.MISS:
        crescendo = maxi(crescendo - 2, 0)
        return
    var beat: int = _conductor.get_nearest_beat_index()
    var player: PlayerCharacter = _player()
    if beat == _last_counted or player == null or _enemies_near(player).is_empty():
        return
    _last_counted = beat
    var points: int = 1
    if judgement == RhythmTypes.Judgement.PERFECT \
            and player.abilities.active_fragment == Domains.Id.ACUOPOLIS:
        points = 2
    crescendo = mini(crescendo + points, CRESCENDO_MAX)


func _on_measure(_measure: int) -> void:
    if crescendo >= CRESCENDO_MAX:
        drop()


func drop() -> void:
    crescendo = 0
    var player: PlayerCharacter = _player()
    if player == null:
        return
    var celeste: bool = player.abilities.active_fragment == Domains.Id.ACUOPOLIS
    for enemy: Enemy in _enemies_near(player):
        enemy.take_damage(DROP_CELESTE_DAMAGE if celeste else DROP_DAMAGE, player)
        enemy.apply_status(CombatTypes.Status.FROZEN, 2.0)
    player.stats.heal(15.0)
    player.stats.gain_energy(35.0)
    for i in 3:
        var ring := ShockRing.new()
        ring.radius_max = DROP_RADIUS * (0.5 + 0.25 * i)
        ring.color = Color("5fd0ff")
        ring.duration = 0.35 + 0.15 * i
        player.get_parent().add_child(ring)
        ring.global_position = player.global_position
    dropped.emit()


func _player() -> PlayerCharacter:
    return _conductor.get_tree().get_first_node_in_group(&"player") as PlayerCharacter


func _enemies_near(player: PlayerCharacter) -> Array[Enemy]:
    var near: Array[Enemy] = []
    for node: Node in player.get_tree().get_nodes_in_group(&"enemy"):
        var enemy := node as Enemy
        if enemy != null and enemy.global_position.distance_to(player.global_position) <= DROP_RADIUS:
            near.append(enemy)
    return near
