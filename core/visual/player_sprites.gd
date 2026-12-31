class_name PlayerSprites
extends RefCounted
## Carga las animaciones del jugador desde tiras de PNG, sin editar recursos a mano.
##
## CONVENCIÓN (ver assets/player/README.txt):
##   res://assets/player/<cuerpo>/<animación>.png   (propia de un cuerpo: agil, neutral, robusto, canalizador)
##   res://assets/player/<animación>.png             (compartida por todos los cuerpos)
## Cada PNG es una TIRA HORIZONTAL de fotogramas CUADRADOS (ancho = alto x nº de fotogramas).
## El personaje debe mirar a la DERECHA y tener los pies tocando el borde inferior del fotograma.
## Si no hay ningún PNG, el jugador sigue usando el rectángulo provisional.

const ROOT: String = "res://assets/player"
## animación -> [fotogramas por segundo, ¿en bucle?]
const ANIMATIONS: Dictionary = {
    &"idle": [6.0, true],
    &"run": [12.0, true],
    &"jump": [10.0, false],
    &"fall": [10.0, false],
    &"attack": [18.0, false],
    &"parry": [14.0, false],
    &"hurt": [12.0, false],
}

static var _cache: Dictionary = {}


## Devuelve null si no hay ningún PNG para ese cuerpo.
static func load_frames(body_id: StringName) -> SpriteFrames:
    if not _cache.has(body_id):
        _cache[body_id] = _build(body_id)
    return _cache[body_id] as SpriteFrames


## Altura (= lado) de los fotogramas.
static func frame_height(frames: SpriteFrames) -> float:
    for anim: StringName in frames.get_animation_names():
        if frames.get_frame_count(anim) > 0:
            return float(frames.get_frame_texture(anim, 0).get_height())
    return 48.0


static func _build(body_id: StringName) -> SpriteFrames:
    var frames := SpriteFrames.new()
    frames.remove_animation(&"default")
    var found: bool = false
    for anim: StringName in ANIMATIONS:
        var texture: Texture2D = _find_texture(body_id, anim)
        if texture == null:
            continue
        var config: Array = ANIMATIONS[anim]
        var side: int = texture.get_height()
        @warning_ignore("integer_division")
        var count: int = maxi(texture.get_width() / side, 1)
        frames.add_animation(anim)
        frames.set_animation_speed(anim, float(config[0]))
        frames.set_animation_loop(anim, bool(config[1]))
        for i in count:
            var atlas := AtlasTexture.new()
            atlas.atlas = texture
            atlas.region = Rect2(float(i * side), 0.0, float(side), float(side))
            frames.add_frame(anim, atlas)
        found = true
    return frames if found else null


static func _find_texture(body_id: StringName, anim: StringName) -> Texture2D:
    var candidates: Array[String] = [
        "%s/%s/%s.png" % [ROOT, String(body_id), String(anim)],
        "%s/%s.png" % [ROOT, String(anim)],
    ]
    for path: String in candidates:
        if ResourceLoader.exists(path):
            return load(path) as Texture2D
    return null
