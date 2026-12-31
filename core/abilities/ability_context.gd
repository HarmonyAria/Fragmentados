class_name AbilityContext
extends RefCounted
## Todo lo que un efecto necesita saber para ejecutarse.

var caster: CharacterBody2D
var resolution: AbilityResolution
var stats: StatsComponent
var buffs: BuffComponent
var movement: MovementComponent
var facing: float = 1.0
## true si una pasiva está "rota" (p. ej. Sintonizador tras un golpe crítico).
var is_broken: bool = false


## Escala el daño según sinergia/castigo del dominio y los buffs de daño del jugador.
func damage_scale() -> float:
    return resolution.potency * buffs.damage_dealt_mult


## Escala la duración de los estados que se aplican a enemigos.
func duration_scale() -> float:
    return maxf(resolution.potency, 0.25)


func level_root() -> Node:
    return caster.get_parent()


func get_enemies(radius: float, front_only: bool = false) -> Array[Enemy]:
    var result: Array[Enemy] = []
    for node: Node in caster.get_tree().get_nodes_in_group(&"enemy"):
        var enemy := node as Enemy
        if enemy == null:
            continue
        var offset: Vector2 = enemy.global_position - caster.global_position
        if offset.length() > radius:
            continue
        if front_only and offset.x * facing < -12.0:
            continue
        result.append(enemy)
    return result


func nearest_enemy(max_range: float, front_only: bool = false) -> Enemy:
    var best: Enemy = null
    var best_dist: float = INF
    for enemy: Enemy in get_enemies(max_range, front_only):
        var d: float = caster.global_position.distance_to(enemy.global_position)
        if d < best_dist:
            best = enemy
            best_dist = d
    return best


func spawn_projectile(
        direction: Vector2, speed: float, max_distance: float,
        damage: float, hit_radius: float, color: Color) -> Projectile:
    var projectile := Projectile.new()
    projectile.team = &"player"
    projectile.direction = direction
    projectile.speed = speed
    projectile.max_distance = max_distance
    projectile.damage = damage
    projectile.hit_radius = hit_radius
    projectile.color = color
    projectile.source = caster
    level_root().add_child(projectile)
    projectile.global_position = caster.global_position + Vector2(facing * 18.0, -4.0)
    return projectile


func spawn_ring(radius: float, color: Color, at: Vector2 = Vector2.INF) -> void:
    var ring := ShockRing.new()
    ring.radius_max = radius
    ring.color = color
    level_root().add_child(ring)
    ring.global_position = caster.global_position if at == Vector2.INF else at
