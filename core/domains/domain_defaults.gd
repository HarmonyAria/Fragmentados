class_name DomainDefaults
extends RefCounted
## Genera los 8 dominios en código para que funcione sin crear .tres.
## Los valores son un balance INICIAL: ajústalos o migra a .tres cuando quieras.


static func build_all() -> Array[DomainData]:
    var list: Array[DomainData] = []

    list.append(_make(
        Domains.Id.NEON_GLITCH, "Neon Glitch", "Morado", Color("a64dff"),
        "El Síndrome del Círculo Vicioso", "Corrupción y caos",
        Domains.GameplayMode.STEALTH_MELEE,
        _curse({"melee_damage_mult": 1.1, "vision_mult": 0.9, "input_chaos": 0.05})))

    list.append(_make(
        Domains.Id.CIELO_NOCTURNO, "Cielo Nocturno", "Azul", Color("2b4cff"),
        "La Sombra de la Obsolescencia", "Soledad y aislamiento",
        Domains.GameplayMode.ISOLATION,
        _curse({"regen_mult": 0.7, "vision_mult": 0.75})))

    list.append(_make(
        Domains.Id.ACUOPOLIS, "Acuópolis", "Celeste", Color("5fd0ff"),
        "El Espejismo Sintético", "Ilusión y superficialidad",
        Domains.GameplayMode.ILLUSION,
        _curse({"melee_damage_mult": 0.9, "damage_taken_mult": 1.1})))

    list.append(_make(
        Domains.Id.NATURA_VERTICE, "Natura Vertice", "Verde", Color("3ddc6a"),
        "La Plaga de la Rivalidad", "Envidia y celos",
        Domains.GameplayMode.RIVALRY,
        _curse({"damage_taken_mult": 1.1, "regen_mult": 0.9})))

    list.append(_make(
        Domains.Id.CENIT_ABYSS, "Cénit Abyss", "Amarillo", Color("ffe14d"),
        "La Vorágine Cinética", "Ansiedad y descontrol",
        Domains.GameplayMode.KINETIC,
        _curse({"move_speed_mult": 1.25, "cooldown_mult": 0.85,
                "damage_taken_mult": 1.15, "input_chaos": 0.1})))

    list.append(_make(
        Domains.Id.ASTROPOLIS, "Astrópolis", "Naranja", Color("ff8a2b"),
        "La Fiebre del Colapso", "Impulsividad y agresión",
        Domains.GameplayMode.RANGED_HACK,
        _curse({"ranged_damage_mult": 1.15, "melee_damage_mult": 1.1,
                "damage_taken_mult": 1.2, "cooldown_mult": 0.9})))

    list.append(_make(
        Domains.Id.TARTARUS, "Tartarus", "Rojo", Color("e02424"),
        "El Pecado del Filo Oxidado", "Ira y venganza",
        Domains.GameplayMode.PURE_MELEE,
        _curse({"melee_damage_mult": 1.3, "ranged_damage_mult": 0.7,
                "damage_taken_mult": 1.1, "regen_mult": 0.8})))

    list.append(_make(
        Domains.Id.UMBRA_SANGUINEA, "Umbra Sanguinea", "Rosa", Color("ff5fa8"),
        "La Red del Sadismo", "Manipulación y crueldad",
        Domains.GameplayMode.SHAPESHIFT_RHYTHM,
        _curse({"melee_damage_mult": 1.1, "cooldown_mult": 1.1, "input_chaos": 0.05})))

    return list


static func _make(
        id: Domains.Id, display_name: String, color_name: String, color: Color,
        curse_name: String, curse_theme: String,
        mode: Domains.GameplayMode, curse: CurseModifiers) -> DomainData:
    var data := DomainData.new()
    data.id = id
    data.display_name = display_name
    data.color_name = color_name
    data.theme_color = color
    data.curse_name = curse_name
    data.curse_theme = curse_theme
    data.gameplay_mode = mode
    data.curse = curse
    return data


static func _curse(values: Dictionary) -> CurseModifiers:
    var c := CurseModifiers.new()
    for key: String in values:
        c.set(key, values[key])
    return c
