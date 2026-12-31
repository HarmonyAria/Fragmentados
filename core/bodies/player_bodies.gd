class_name PlayerBodies
extends RefCounted
## Los 4 cuerpos entre los que elige el jugador. El orden es el de las teclas 7, 8, 9 y 0.
## Ajusta aquí los números (balance inicial).


static func build_all() -> Array[PlayerBodyData]:
    var list: Array[PlayerBodyData] = []

    list.append(_make(&"agil", "Ágil", Color("5fe0ff"), Vector2(18.0, 36.0),
        "Delgado, veloz y aéreo (doble salto extra). Frágil: poca vida y golpes débiles pero rápidos.",
        {"health_mult": 0.7, "move_speed_mult": 1.3, "jump_mult": 1.12, "air_jumps": 2,
         "gravity_mult": 0.95, "melee_damage_mult": 0.85, "melee_cooldown_mult": 0.75}))

    list.append(_make(&"neutral", "Neutral", Color("e8e8f0"), Vector2(24.0, 40.0),
        "Equilibrado en todo. Sin fortalezas ni debilidades."
        , {}))

    list.append(_make(&"robusto", "Robusto", Color("ff9d4d"), Vector2(32.0, 48.0),
        "Pesado y resistente: mucha vida, más daño y recibes menos. Lento, con golpes lentos y salto corto.",
        {"health_mult": 1.6, "damage_taken_mult": 0.85, "move_speed_mult": 0.78,
         "jump_mult": 0.9, "gravity_mult": 1.15, "melee_damage_mult": 1.4,
         "melee_cooldown_mult": 1.3}))

    list.append(_make(&"canalizador", "Canalizador", Color("b07cff"), Vector2(24.0, 40.0),
        "Pensado para los fragmentos: más energía y se recarga antes, habilidades más potentes y con menos "
        + "cooldown. Cuerpo débil: poca vida y golpes flojos.",
        {"health_mult": 0.85, "damage_taken_mult": 1.1, "energy_mult": 1.6, "energy_regen_mult": 1.6,
         "melee_damage_mult": 0.8, "ability_power_mult": 1.2, "ability_cooldown_mult": 0.8}))

    return list


static func _make(
        id: StringName, display_name: String, tint: Color, size: Vector2,
        description: String, values: Dictionary) -> PlayerBodyData:
    var body := PlayerBodyData.new()
    body.id = id
    body.display_name = display_name
    body.tint = tint
    body.size = size
    body.description = description
    for key: String in values:
        body.set(key, values[key])
    return body
