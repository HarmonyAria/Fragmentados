class_name EffectSonicWeapons
extends AbilityEffect
## Armonía Sónica: materializa armas de corto alcance moldeadas a partir de la esencia
## musical de los enemigos cercanos. Cada tipo de enemigo da un arma distinta, y todas
## tienen durabilidad muy baja. El ataque básico (J) usa la primera arma de la cola.

@export var radius: float = 300.0
@export var max_weapons: int = 5


func execute(ctx: AbilityContext) -> void:
    var player := ctx.caster as PlayerCharacter
    if player == null:
        return
    var enemies: Array[Enemy] = ctx.get_enemies(radius)
    enemies.sort_custom(func(a: Enemy, b: Enemy) -> bool:
        return a.global_position.distance_to(player.global_position) \
                < b.global_position.distance_to(player.global_position))

    var made: Array[SonicWeapon] = []
    for enemy: Enemy in enemies:
        if made.size() >= max_weapons:
            break
        made.append(_weapon_from(enemy))
        ctx.spawn_ring(36.0, Color("5fd0ff"), enemy.global_position)  # esencia extraída
    # Sinergia/castigo del dominio: más (o menos) daño y golpes antes de romperse.
    for weapon: SonicWeapon in made:
        weapon.damage_mult *= ctx.resolution.potency
        weapon.durability = maxi(1, roundi(weapon.durability * ctx.resolution.potency))
    player.melee.grant_weapons(made)
    ctx.spawn_ring(70.0, Color("5fd0ff"))


func _weapon_from(enemy: Enemy) -> SonicWeapon:
    match enemy.archetype_id:
        &"brute", &"boss":
            return SonicWeapon.make(&"martillo", "Martillo de bajos", 2.4, 0.8, 320.0, 3)
        &"sentinel":
            return SonicWeapon.make(&"diapason", "Diapasón de acero", 2.0, 0.9, 220.0, 3)
        &"leaper":
            return SonicWeapon.make(&"dagas", "Dagas gemelas", 1.4, 0.8, 60.0, 5)
        &"shooter":
            return SonicWeapon.make(&"lanza", "Lanza aguda", 1.6, 1.6, 120.0, 3)
        _:
            return SonicWeapon.make(&"espada", "Espada coral", 1.8, 1.0, 140.0, 4)
