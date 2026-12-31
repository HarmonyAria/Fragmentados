class_name RhythmConductor
extends Node
## Reloj de ritmo global. Lo crea WorldManager (WorldManager.conductor).
## Siempre corre (tempo ambiente); los dominios rítmicos lo aceleran y juzgan al jugador.

signal beat(beat_in_measure: int, total_beats: int)
signal measure_started(measure: int)

@export var beats_per_measure: int = 4
## Segundos de margen alrededor del pulso para PERFECTO / BIEN.
@export var perfect_window: float = 0.10
@export var good_window: float = 0.20
## Si es true suena un metrónomo generado por código (sin archivos de audio).
@export var audible: bool = false
@export_range(0.0, 1.0, 0.05) var volume: float = 0.35

var bpm: float = 80.0

var _anchor_usec: int = 0
var _last_beat: int = -1
var _audio_player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback


func _ready() -> void:
    _anchor_usec = Time.get_ticks_usec()
    _setup_audio()


## Reinicia el reloj con un nuevo tempo (el siguiente pulso cae en el instante 0).
func start(new_bpm: float) -> void:
    bpm = maxf(new_bpm, 20.0)
    _anchor_usec = Time.get_ticks_usec()
    _last_beat = -1


func beat_duration() -> float:
    return 60.0 / bpm


func measure_duration() -> float:
    return beat_duration() * float(beats_per_measure)


## Segundos transcurridos desde el último pulso.
func get_phase() -> float:
    return fposmod(_elapsed(), beat_duration())


## 0 justo después de un pulso, 1 justo antes del siguiente.
func get_progress() -> float:
    return get_phase() / beat_duration()


## 0 = primer pulso del compás (tiempo fuerte).
func get_beat_in_measure() -> int:
    return posmod(int(floor(_elapsed() / beat_duration())), beats_per_measure)


## Segundos desde que arrancó el reloj (para comparar marcas de tiempo exactas).
func get_time() -> float:
    return _elapsed()


## Índice absoluto del pulso más cercano (el anterior o el siguiente).
func get_nearest_beat_index() -> int:
    return int(round(_elapsed() / beat_duration()))


## Distancia con signo (en segundos) al pulso más cercano.
func get_offset_to_nearest_beat() -> float:
    var phase: float = get_phase()
    var period: float = beat_duration()
    return phase if phase <= period * 0.5 else phase - period


func judge() -> RhythmTypes.Judgement:
    var offset: float = absf(get_offset_to_nearest_beat())
    if offset <= perfect_window:
        return RhythmTypes.Judgement.PERFECT
    if offset <= good_window:
        return RhythmTypes.Judgement.GOOD
    return RhythmTypes.Judgement.MISS


func _elapsed() -> float:
    return float(Time.get_ticks_usec() - _anchor_usec) / 1000000.0


func _process(_delta: float) -> void:
    var current: int = int(floor(_elapsed() / beat_duration()))
    if current - _last_beat > 8:
        _last_beat = current - 1  # tras una pausa larga no "recuperamos" todos los pulsos
    while _last_beat < current:
        _last_beat += 1
        var in_measure: int = posmod(_last_beat, beats_per_measure)
        beat.emit(in_measure, _last_beat)
        if in_measure == 0:
            measure_started.emit(int(floor(float(_last_beat) / float(beats_per_measure))))
        if audible and GameSettings.metronome:
            _click(in_measure == 0)


func _setup_audio() -> void:
    var generator := AudioStreamGenerator.new()
    generator.mix_rate = 22050.0
    generator.buffer_length = 0.25
    _audio_player = AudioStreamPlayer.new()
    _audio_player.stream = generator
    _audio_player.volume_db = linear_to_db(maxf(volume, 0.001))
    add_child(_audio_player)
    _audio_player.play()
    _playback = _audio_player.get_stream_playback() as AudioStreamGeneratorPlayback


## Clic de metrónomo: seno con envolvente que decae. El tiempo fuerte suena más agudo.
func _click(accent: bool) -> void:
    if _playback == null:
        return
    var frequency: float = 880.0 if accent else 660.0
    for i in 1400:
        if _playback.get_frames_available() < 1:
            break
        var t: float = float(i) / 22050.0
        var sample: float = sin(TAU * frequency * t) * exp(-t * 38.0)
        _playback.push_frame(Vector2(sample, sample))
