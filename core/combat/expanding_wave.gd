class_name ExpandingWave
extends Node2D
## Onda de choque a ras de suelo que se expande desde un punto en AMBAS direcciones.
## Solo golpea al jugador si está en el suelo: SALTA para esquivarla. Se puede parar con K.

var max_radius: float = 360.0
var speed: float = 520.0
var damage: float = 26.0
var color: Color = Color(1.0, 0.4, 0.3)
var attacker_domain: Domains.Id = Domains.Id.NONE
var grounded_only: bool = true
## Segundos de lentitud que aplica al jugador si le alcanza (0 = ninguna).
var slow_seconds: float = 0.0
## Quien la lanza: recibe on_player_parry() si el jugador la para (acumula poise).
var source: Node2D

var _radius: float = 0.0
var _hit: bool = false


func _physics_process(delta: float) -> void:
    _radius += speed * delta
    queue_redraw()
    if _radius >= max_radius:
        queue_free()
        return
    if _hit:
        return

    var player := get_tree().get_first_node_in_group(&"player") as PlayerCharacter
    if player == null:
        return
    var dx: float = absf(player.global_position.x - global_position.x)
    if absf(dx - _radius) > 26.0:
        return
    if grounded_only and (not player.is_on_floor() \
            or absf(player.global_position.y - global_position.y) > 120.0):
        return  # estás en el aire (o en otra plataforma): la onda pasa por debajo

    _hit = true
    var stun: float = player.take_hit(damage, global_position, false, attacker_domain)
    if stun > 0.0:
        if is_instance_valid(source) and source.has_method("on_player_parry"):
            source.call("on_player_parry", stun)
    elif slow_seconds > 0.0:
        player.buffs.apply(BuffData.make(
                &"onda_sismica", "Onda sísmica", slow_seconds,
                {"move_speed_mult": 0.5}, [], true), 1.0, 1.0)


func _draw() -> void:
    var fade: float = 1.0 - clampf(_radius / max_radius, 0.0, 1.0) * 0.6
    var c: Color = color
    c.a = fade
    for side: float in [-1.0, 1.0]:
        var x: float = side * _radius
        draw_rect(Rect2(x - 7.0, -48.0, 14.0, 48.0), c)
        draw_line(Vector2(x, -2.0), Vector2(x - side * 70.0, -2.0), Color(c.r, c.g, c.b, c.a * 0.5), 4.0)
