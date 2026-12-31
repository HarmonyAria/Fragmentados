class_name SaveManager
extends RefCounted
## Guardado de partida en user://savegame.json (un solo archivo).
## Guarda: escena, posición, cuerpo, fragmento equipado, vida/energía y coleccionables.

const SAVE_PATH: String = "user://savegame.json"
const VERSION: int = 1


static func has_save() -> bool:
    return FileAccess.file_exists(SAVE_PATH)


static func save_game(player: PlayerCharacter) -> bool:
    var tree: SceneTree = player.get_tree()
    var ids: Array[String] = []
    for id: StringName in GameSession.collected:
        ids.append(String(id))
    var data: Dictionary = {
        "version": VERSION,
        "scene": tree.current_scene.scene_file_path if tree.current_scene != null else "",
        "body": player.body_comp.current_index,
        "fragment": int(player.abilities.active_fragment),
        "position": [player.global_position.x, player.global_position.y],
        "health_ratio": player.stats.health / maxf(player.stats.max_health, 1.0),
        "energy_ratio": player.stats.energy / maxf(player.stats.max_energy, 1.0),
        "collected": ids,
    }
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_warning("SaveManager: no se pudo escribir %s" % SAVE_PATH)
        return false
    file.store_string(JSON.stringify(data, "\t"))
    return true


## Lee el archivo y prepara GameSession. Devuelve false si no hay partida válida.
static func load_game() -> bool:
    if not has_save():
        return false
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return false
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        return false
    var data: Dictionary = parsed
    GameSession.selected_body = int(data.get("body", 1))
    GameSession.level_scene_path = String(data.get("scene", ""))
    GameSession.pending_state = data
    GameSession.pending_load = true
    GameSession.collected = {}
    for id: Variant in data.get("collected", []):
        GameSession.collected[StringName(str(id))] = true
    return GameSession.level_scene_path != ""


## La llama el jugador al aparecer en el nivel: restaura la partida si venimos de "Continuar".
static func apply_loaded_state(player: PlayerCharacter) -> void:
    if not GameSession.pending_load:
        return
    GameSession.pending_load = false
    var data: Dictionary = GameSession.pending_state
    var pos: Array = data.get("position", [])
    if pos.size() == 2:
        player.global_position = Vector2(float(pos[0]), float(pos[1]))
    player.abilities.switch_fragment(int(data.get("fragment", int(player.abilities.active_fragment))) as Domains.Id)
    player.stats.set_health(player.stats.max_health * clampf(float(data.get("health_ratio", 1.0)), 0.05, 1.0))
    player.stats.energy = player.stats.max_energy * clampf(float(data.get("energy_ratio", 1.0)), 0.0, 1.0)
    player.stats.energy_changed.emit(player.stats.energy, player.stats.max_energy)
