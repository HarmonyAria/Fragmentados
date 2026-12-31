class_name SonicWeapon
extends RefCounted
## Arma materializada por Armonía Sónica a partir de la esencia musical de un enemigo.
## Tiene durabilidad muy baja: se desintegra tras unos pocos impactos.

var kind: StringName = &"espada"
var display_name: String = "Espada coral"
var damage_mult: float = 1.8
var reach_mult: float = 1.0
var knockback: float = 140.0
var durability: int = 4


static func make(
        weapon_kind: StringName, weapon_name: String, damage: float, reach: float,
        push: float, hits: int) -> SonicWeapon:
    var weapon := SonicWeapon.new()
    weapon.kind = weapon_kind
    weapon.display_name = weapon_name
    weapon.damage_mult = damage
    weapon.reach_mult = reach
    weapon.knockback = push
    weapon.durability = hits
    return weapon
