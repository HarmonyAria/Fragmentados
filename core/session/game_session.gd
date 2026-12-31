class_name GameSession
extends RefCounted
## Estado que sobrevive entre escenas (pantalla inicial -> nivel -> pausa). Son variables
## estáticas: no hace falta registrar ningún Autoload.

## Índice del cuerpo elegido (orden de PlayerBodies: 0 Ágil, 1 Neutral, 2 Robusto, 3 Canalizador).
static var selected_body: int = 1
## Modelo elegido para el juego final (por ahora solo lo usa la demo 2).
static var female: bool = true
## Escena del nivel que se carga al empezar o continuar.
static var level_scene_path: String = ""
## Pantalla inicial (a donde vuelve "Guardar y salir").
static var title_scene_path: String = "res://escenas/demo.tscn"
## true = al cargar el nivel hay que restaurar la partida guardada.
static var pending_load: bool = false
static var pending_state: Dictionary = {}
## Coleccionables conseguidos: id (StringName) -> true.
static var collected: Dictionary = {}


static func new_game(body_index: int, level_path: String) -> void:
    selected_body = body_index
    level_scene_path = level_path
    pending_load = false
    pending_state = {}
    collected = {}


## Devuelve true si es la primera vez que se consigue.
static func collect(id: StringName) -> bool:
    if collected.has(id):
        return false
    collected[id] = true
    return true


static func is_collected(id: StringName) -> bool:
    return collected.has(id)
