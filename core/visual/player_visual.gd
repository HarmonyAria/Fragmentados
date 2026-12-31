class_name PlayerVisual
extends Node2D
## Sustituye el rectángulo provisional del jugador por un sprite animado (si hay assets).
## Elige la animación según lo que hace el jugador y copia sobre el sprite los efectos
## visuales existentes (destellos al usar habilidades, gris de las debilidades, latido).
##
## Ajustes en el Inspector del nodo PlayerVisual (o en código):
##   art_scale   -> tamaño del dibujo respecto al cuerpo (si tus fotogramas llevan margen, baja el valor)
##   foot_offset -> sube (negativo) o baja (positivo) el sprite para que los pies toquen el suelo

@export var art_scale: float = 1.0
@export var foot_offset: float = 0.0

var _player: PlayerCharacter
var _sprite: AnimatedSprite2D
var _base_scale: Vector2 = Vector2.ONE
var _locked_anim: StringName = &""
var _locked_left: float = 0.0


func setup(player: PlayerCharacter) -> void:
    _player = player
    player.body_comp.body_changed.connect(_on_body_changed)
    player.melee.attacked.connect(func(_hits: int) -> void: _lock(&"attack", 0.3))
    player.stats.damaged.connect(func(_amount: float) -> void: _lock(&"hurt", 0.25))
    if player.body_comp.current != null:
        _on_body_changed(player.body_comp.current)


func has_sprite() -> bool:
    return _sprite != null and _sprite.visible


func _on_body_changed(body: PlayerBodyData) -> void:
    var frames: SpriteFrames = PlayerSprites.load_frames(body.id)
    if frames == null:
        if _sprite != null:
            _sprite.visible = false
        _player.set_placeholder_visible(true)
        return

    if _sprite == null:
        _sprite = AnimatedSprite2D.new()
        add_child(_sprite)
    _sprite.sprite_frames = frames
    _sprite.visible = true
    _player.set_placeholder_visible(false)

    # Los cuerpos más grandes/pequeños escalan el dibujo; los pies quedan en el borde inferior.
    var factor: float = body.size.y / 40.0 * art_scale
    _base_scale = Vector2(factor, factor)
    var frame_h: float = PlayerSprites.frame_height(frames)
    _sprite.scale = _base_scale
    _sprite.position = Vector2(0.0, body.size.y * 0.5 - frame_h * factor * 0.5 + foot_offset)
    _play(&"idle")


func _lock(anim: StringName, seconds: float) -> void:
    _locked_anim = anim
    _locked_left = seconds


func _process(delta: float) -> void:
    if _sprite == null or not _sprite.visible:
        return
    # El rectángulo oculto sigue recibiendo los destellos: se copian al sprite.
    var placeholder: Polygon2D = _player.body_visual
    _sprite.modulate = placeholder.modulate
    _sprite.self_modulate = placeholder.self_modulate
    _sprite.scale = _base_scale * placeholder.scale
    _sprite.flip_h = _player.movement.facing < 0.0

    if Input.is_action_just_pressed(&"parry"):
        _lock(&"parry", 0.3)
    _locked_left = maxf(_locked_left - delta, 0.0)

    var anim: StringName = &"idle"
    if _locked_left > 0.0:
        anim = _locked_anim
    elif not _player.is_on_floor():
        anim = &"jump" if _player.velocity.y < -20.0 else &"fall"
    elif absf(_player.velocity.x) > 30.0:
        anim = &"run"
    _play(anim)


func _play(anim: StringName) -> void:
    var frames: SpriteFrames = _sprite.sprite_frames
    if not frames.has_animation(anim):
        anim = &"idle"
        if not frames.has_animation(anim):
            return
    if _sprite.animation != anim or not _sprite.is_playing():
        _sprite.play(anim)
