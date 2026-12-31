class_name GameSettings
extends RefCounted
## Configuración del jugador (se guarda en user://settings.cfg y se aplica al instante).

const PATH: String = "user://settings.cfg"

static var master_volume: float = 1.0
static var fullscreen: bool = false
static var vsync: bool = true
## Tamaño del HUD (1.0 = tamaño base).
static var ui_scale: float = 0.8
## Intensidad del temblor de cámara (0 = desactivado).
static var camera_shake: float = 1.0
static var metronome: bool = true

static var _loaded: bool = false


static func ensure_loaded() -> void:
    if _loaded:
        return
    _loaded = true
    var cfg := ConfigFile.new()
    if cfg.load(PATH) == OK:
        master_volume = float(cfg.get_value("audio", "master", master_volume))
        metronome = bool(cfg.get_value("audio", "metronome", metronome))
        fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
        vsync = bool(cfg.get_value("video", "vsync", vsync))
        ui_scale = float(cfg.get_value("interface", "ui_scale", ui_scale))
        camera_shake = float(cfg.get_value("interface", "camera_shake", camera_shake))
    apply()


static func save_settings() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("audio", "master", master_volume)
    cfg.set_value("audio", "metronome", metronome)
    cfg.set_value("video", "fullscreen", fullscreen)
    cfg.set_value("video", "vsync", vsync)
    cfg.set_value("interface", "ui_scale", ui_scale)
    cfg.set_value("interface", "camera_shake", camera_shake)
    cfg.save(PATH)


static func apply() -> void:
    AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
    AudioServer.set_bus_mute(0, master_volume <= 0.001)
    var target_mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN \
            if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
    if DisplayServer.window_get_mode() != target_mode:
        DisplayServer.window_set_mode(target_mode)
    DisplayServer.window_set_vsync_mode(
            DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


static func reset_defaults() -> void:
    master_volume = 1.0
    fullscreen = false
    vsync = true
    ui_scale = 0.8
    camera_shake = 1.0
    metronome = true
    apply()
    save_settings()
