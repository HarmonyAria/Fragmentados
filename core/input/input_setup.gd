class_name InputSetup
extends RefCounted
## Registra las acciones de input por código si no existen todavía.

const ACTIONS: Dictionary = {
    &"move_left": [KEY_A, KEY_LEFT],
    &"move_right": [KEY_D, KEY_RIGHT],
    &"jump": [KEY_SPACE, KEY_W, KEY_UP],
    &"attack": [KEY_J],
    &"parry": [KEY_K],
    &"heavy": [KEY_L],
    &"dash": [KEY_SHIFT],
    &"pause": [KEY_ESCAPE],
    &"fragment_wheel": [KEY_TAB],
    &"toggle_debug": [KEY_F1],
    &"ability_1": [KEY_1],
    &"ability_2": [KEY_2],
    &"ability_3": [KEY_3],
    &"fragment_prev": [KEY_Q],
    &"fragment_next": [KEY_E],
    &"debug_damage": [KEY_H],
}


static func ensure_actions() -> void:
    for action: StringName in ACTIONS:
        if InputMap.has_action(action):
            continue
        InputMap.add_action(action)
        for keycode: int in ACTIONS[action]:
            var event := InputEventKey.new()
            event.physical_keycode = keycode as Key
            InputMap.action_add_event(action, event)
