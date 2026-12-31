class_name ArsenalCatalog
extends RefCounted
## Las 22 habilidades del Arsenal del Protagonista con EFECTOS REALES.
## Cooldowns, costes y números son un balance inicial: ajústalos aquí.


static func build_database() -> AbilityDatabase:
    var database := AbilityDatabase.new()
    var list: Array[AbilityData] = []
    list.append_array(_purpura())
    list.append_array(_azul())
    list.append_array(_celeste())
    list.append_array(_verde())
    list.append_array(_amarillo())
    list.append_array(_naranja())
    list.append_array(_rojo())
    list.append_array(_rosa())
    database.abilities = list
    return database


# ====================================================================== PÚRPURA
static func _purpura() -> Array[AbilityData]:
    var list: Array[AbilityData] = []
    var domain: Domains.Id = Domains.Id.NEON_GLITCH

    var glitch: AbilityData = _ability(&"glitch_de_forma", "Glitch de Forma", domain,
        "Altera la estructura de los enemigos cercanos: se vuelven erráticos y se infligen daño entre ellos.",
        ["aoe"], 8.0, 20.0,
        [_area(170.0, CombatTypes.Status.CONFUSED, 4.0, 0.0, 0.0, false, Color("a64dff"))])
    glitch.drawback_description = "Vulnerable a ataques físicos frontales 2 s"
    glitch.drawback_duration = 2.0
    glitch.drawback_buffs = [BuffData.make(
        &"glitch_expuesto", "Expuesto de frente", 2.0, {"front_taken_mult": 1.8}, [], true)]
    list.append(glitch)

    var retorno: AbilityData = _ability(&"retorno_residual", "Retorno Residual", domain,
        "Automática: ante un golpe mortal revives con 25% de vida y un impulso masivo de fuerza y resistencia 10 s.",
        [], 90.0, 0.0,
        [_set_health(0.25),
         _buff_effect(BuffData.make(&"retorno_impulso", "Impulso residual", 10.0,
            {"damage_dealt_mult": 1.6, "damage_taken_mult": 0.5, "move_speed_mult": 1.2}), false)])
    retorno.trigger = AbilityTypes.Trigger.ON_LETHAL_HIT
    retorno.drawback_description = "Colapso: velocidad a la mitad 5 s cuando acaba el impulso"
    retorno.drawback_duration = 5.0
    var colapso: BuffData = BuffData.make(
        &"retorno_colapso", "Colapso temporal", 5.0, {"move_speed_mult": 0.5}, [], true)
    colapso.start_delay = 10.0
    retorno.drawback_buffs = [colapso]
    list.append(retorno)

    var infiltracion: AbilityData = _ability(&"infiltracion_de_codigo", "Infiltración de Código", domain,
        "Te fundes dentro de una estructura u oponente de naturaleza mecánica y lo destruyes desde el interior.",
        ["melee"], 10.0, 30.0, [EffectInfiltrate.new()])
    infiltracion.requirement = AbilityTypes.Requirement.MECHANICAL_NEAR
    infiltracion.requirement_value = 260.0
    infiltracion.blocked_if_flag = &"phased"
    infiltracion.drawback_description = "Un solo objetivo a la vez; consume una barra interna que tarda en recargarse"
    infiltracion.drawback_duration = 5.0
    infiltracion.drawback_buffs = [BuffData.make(
        &"codigo_recarga", "Energía bloqueada", 5.0, {"energy_regen_mult": 0.25}, [], true)]
    list.append(infiltracion)
    return list


# ====================================================================== AZUL
static func _azul() -> Array[AbilityData]:
    var list: Array[AbilityData] = []
    var domain: Domains.Id = Domains.Id.CIELO_NOCTURNO

    var pulso: AbilityData = _ability(&"pulso_de_obsolescencia", "Pulso de Obsolescencia", domain,
        "Automática al bajar del 15% de vida: onda fría que empuja y un pico aleatorio de velocidad, fuerza o resistencia.",
        ["aoe"], 45.0, 0.0,
        [_area(210.0, CombatTypes.Status.NONE, 0.0, 8.0, 460.0, false, Color("2b4cff")),
         _random_buff([
            BuffData.make(&"pulso_velocidad", "Pico de velocidad", 8.0, {"move_speed_mult": 1.5}),
            BuffData.make(&"pulso_fuerza", "Pico de fuerza", 8.0, {"damage_dealt_mult": 1.6}),
            BuffData.make(&"pulso_resistencia", "Pico de resistencia", 8.0, {"damage_taken_mult": 0.5}),
         ])])
    pulso.trigger = AbilityTypes.Trigger.ON_LOW_HEALTH
    pulso.trigger_threshold = 0.15
    pulso.drawback_description = "Sobrecarga: sin regeneración pasiva 30 s"
    pulso.drawback_duration = 30.0
    pulso.drawback_buffs = [BuffData.make(
        &"pulso_sobrecarga", "Sin regeneración", 30.0, {"regen_mult": 0.0}, [], true)]
    list.append(pulso)

    var cinetica: AbilityData = _ability(&"cinetica_urbana", "Cinética Urbana", domain,
        "Salto potenciado y escalada de paredes y TECHOS: mantén Espacio contra la pared; en el techo, camina y salta para soltarte.",
        ["mobility"], 4.0, 12.0,
        [_launch(Vector2(0.0, -620.0)),
         _buff_effect(BuffData.make(&"cinetica_escalada", "Escalada", 4.0, {}, ["wall_climb"]))])
    cinetica.requirement = AbilityTypes.Requirement.WALL_NEAR
    cinetica.requirement_value = 36.0
    cinetica.drawback_description = "No se puede usar en áreas abiertas sin paredes cerca"
    list.append(cinetica)

    var anclaje: AbilityData = _ability(&"anclaje_de_red_cinetica", "Anclaje de Red Cinética", domain,
        "Lanza un cable de energía azul a un punto de enganche del entorno y te balanceas; ralentiza 3 s a los enemigos que toca el cable. Salta para soltarte.",
        ["mobility"], 6.0, 15.0, [EffectGrapple.new()])
    anclaje.requirement = AbilityTypes.Requirement.ANCHOR_NEAR
    anclaje.requirement_value = 360.0
    anclaje.drawback_description = "Reutilización estricta de 6 s por cada enganche"
    list.append(anclaje)
    return list


# ====================================================================== CELESTE
static func _celeste() -> Array[AbilityData]:
    var list: Array[AbilityData] = []
    var domain: Domains.Id = Domains.Id.ACUOPOLIS

    var sintonizador: AbilityData = _ability(&"sintonizador_acustico", "Sintonizador Acústico", domain,
        "Pasiva: cada compás del entorno te da un bonus rotativo (daño, defensa o sigilo). "
        + "Un golpe crítico rompe el ritmo y lo invierte en penalización.",
        [], 0.0, 0.0, [_rhythm_cycle()])
    sintonizador.trigger = AbilityTypes.Trigger.ON_MEASURE
    sintonizador.break_hit_ratio = 0.15
    sintonizador.break_duration = 6.0
    sintonizador.drawback_description = "Un golpe de 15% de tu vida invierte el beneficio 6 s"
    list.append(sintonizador)

    var armonia: AbilityData = _ability(&"armonia_sonica", "Armonía Sónica", domain,
        "Materializa armas de corto alcance con la esencia musical de los enemigos cercanos (espada, martillo o lanza según el enemigo). Tu ataque (J) usa la primera arma.",
        ["melee"], 12.0, 25.0, [EffectSonicWeapons.new()])
    armonia.requirement = AbilityTypes.Requirement.ENEMY_NEAR
    armonia.requirement_value = 300.0
    armonia.drawback_description = "Durabilidad extremadamente baja: se desintegran tras pocos impactos"
    list.append(armonia)

    var estela: AbilityData = _ability(&"estela_liquida", "Estela Líquida", domain,
        "Estela líquida con notas musicales: desorienta a los rastreadores y te permite infiltrarte sin emitir sonido.",
        ["mobility"], 15.0, 20.0, [EffectSoundTrail.new()])
    estela.drawback_description = "Sin protección defensiva; chocar con un enemigo disipa el camuflaje"
    list.append(estela)
    return list


# ====================================================================== VERDE
static func _verde() -> Array[AbilityData]:
    var list: Array[AbilityData] = []
    var domain: Domains.Id = Domains.Id.NATURA_VERTICE

    var mimetismo: AbilityData = _ability(&"mimetismo_genetico", "Mimetismo Genético", domain,
        "Adoptas la forma de un enemigo escaneado y una habilidad menor suya, que sustituye a tu ataque (J): embestida, aplastar o disparo.",
        [], 18.0, 25.0, [EffectMimic.new()])
    mimetismo.requirement = AbilityTypes.Requirement.SCANNED_ENEMY
    mimetismo.requirement_value = 420.0
    mimetismo.drawback_description = "Inmovilizado y vulnerable 1.5 s al transformarte y 1.5 s al volver"
    mimetismo.drawback_duration = 3.0
    mimetismo.drawback_buffs = [
        BuffData.make(&"mimetismo_inicio", "Transformándote", 1.5,
            {"damage_taken_mult": 1.5}, ["movement_locked"], true),
    ]
    list.append(mimetismo)

    var evolucion: AbilityData = _ability(&"evolucion_suprema", "Evolución Suprema", domain,
        "Potencia drásticamente a los enemigos menores cercanos (se enfrentan entre sí). Al expirar se curan y se vuelven más agresivos contigo.",
        ["aoe"], 20.0, 30.0,
        [_area(260.0, CombatTypes.Status.EMPOWERED, 6.0, 0.0, 0.0, false, Color("3ddc6a"))])
    evolucion.drawback_description = "Al expirar recuperan vida y se vuelven más agresivos hacia ti"
    list.append(evolucion)

    var escaneo: AbilityData = _ability(&"escaneo_de_campo", "Escaneo de Campo", domain,
        "Analiza a los adversarios y revela sus debilidades ocultas: ves contra qué fragmentos son débiles y reciben +25% de daño.",
        ["aoe"], 10.0, 10.0,
        [_area(420.0, CombatTypes.Status.SCANNED, 10.0, 0.0, 0.0, false, Color("3ddc6a"))])
    escaneo.drawback_description = "Visión periférica reducida 3 s por la estática verde"
    escaneo.drawback_duration = 3.0
    escaneo.drawback_buffs = [BuffData.make(
        &"escaneo_estatica", "Estática verde", 3.0, {"vision_mult": 0.7}, [], true)]
    list.append(escaneo)
    return list


# ====================================================================== AMARILLO
static func _amarillo() -> Array[AbilityData]:
    var list: Array[AbilityData] = []
    var domain: Domains.Id = Domains.Id.CENIT_ABYSS

    var fatiga: BuffData = BuffData.make(
        &"sobrecarga_fatiga", "Fatiga severa", 3.0, {}, ["movement_locked"], true)
    var overdrive: BuffData = BuffData.make(&"overdrive", "Sobrecarga cinética", 30.0,
        {"move_speed_mult": 1.8, "energy_drain_per_sec": 15.0}, ["overdrive"])
    overdrive.on_deplete = fatiga

    var sobrecarga: AbilityData = _ability(&"sobrecarga_cinetica", "Sobrecarga Cinética", domain,
        "Velocidad de movimiento y de ataque sobrehumanas mientras dure la barra de energía.",
        ["mobility"], 1.0, 10.0, [_buff_effect(overdrive, false)])
    sobrecarga.blocked_if_flag = &"overdrive"
    sobrecarga.drawback_description = "Al vaciarse la barra: fatiga severa, paralizado y sin correr 3 s"
    sobrecarga.drawback_duration = 3.0
    list.append(sobrecarga)

    var detonacion: AbilityData = _ability(&"detonacion_esmeralda", "Detonación Esmeralda", domain,
        "Desactivas la Sobrecarga antes de vaciarla: onda que congela a los enemigos y te da un pico de fuerza.",
        ["aoe"], 8.0, 0.0,
        [_clear_buff(&"overdrive"),
         _area(270.0, CombatTypes.Status.FROZEN, 2.5, 12.0, 0.0, false, Color("ffe14d")),
         _buff_effect(BuffData.make(&"detonacion_fuerza", "Pico de fuerza", 5.0, {"damage_dealt_mult": 1.7}))])
    detonacion.requirement = AbilityTypes.Requirement.OVERDRIVE_ACTIVE
    detonacion.drawback_description = "La barra de energía se recarga al doble de lento"
    detonacion.drawback_duration = 10.0
    detonacion.drawback_buffs = [BuffData.make(
        &"detonacion_vacio", "Barra inhabilitada", 10.0, {"energy_regen_mult": 0.5}, [], true)]
    list.append(detonacion)

    var resonancia: AbilityData = _ability(&"resonancia_oculta", "Resonancia Oculta", domain,
        "Automática: al agotar por completo la energía bajo presión, convoca 3 criptidos que distraen a las hordas.",
        ["aoe"], 25.0, 0.0, [_summon(3, 7.0, 9.0)])
    resonancia.trigger = AbilityTypes.Trigger.ON_ENERGY_DEPLETED
    resonancia.requirement = AbilityTypes.Requirement.ENEMY_NEAR
    resonancia.requirement_value = 450.0
    resonancia.drawback_description = "Los criptidos son incontrolables: atacan al azar enemigos y entorno"
    list.append(resonancia)
    return list


# ====================================================================== NARANJA
static func _naranja() -> Array[AbilityData]:
    var list: Array[AbilityData] = []
    var domain: Domains.Id = Domains.Id.ASTROPOLIS

    var rafaga: AbilityData = _ability(&"rafaga_estelar", "Ráfaga Estelar", domain,
        "Proyectil de energía de corto alcance que aturde y empuja.",
        ["ranged"], 1.5, 15.0,
        [_projectile(700.0, 280.0, 26.0, 320.0, 260.0, CombatTypes.Status.FROZEN, 0.4, Color("ff8a2b"))])
    rafaga.drawback_description = "Corto alcance y retroceso al disparar"
    list.append(rafaga)

    var baluarte: AbilityData = _ability(&"baluarte_de_brasa", "Baluarte de Brasa", domain,
        "Escudo frontal 6 s: bloquea los proyectiles que vengan de frente.",
        [], 14.0, 20.0,
        [_buff_effect(BuffData.make(&"baluarte_escudo", "Baluarte de brasa", 6.0, {}, ["shield_front"]), false)])
    baluarte.drawback_description = "Espalda y flancos desprotegidos (x1.8 de daño)"
    baluarte.drawback_duration = 6.0
    baluarte.drawback_buffs = [BuffData.make(
        &"baluarte_flancos", "Flancos expuestos", 6.0, {"back_taken_mult": 1.8}, [], true)]
    list.append(baluarte)
    return list


# ====================================================================== ROJO
static func _rojo() -> Array[AbilityData]:
    var list: Array[AbilityData] = []
    var domain: Domains.Id = Domains.Id.TARTARUS

    var artilleria: AbilityData = _ability(&"artilleria_de_sangre", "Artillería de Sangre", domain,
        "Disparo de largo alcance: más daño y más coste de vida (2%) por cada estado negativo del objetivo.",
        ["ranged"], 2.5, 0.0, [EffectBloodShot.new()])
    artilleria.drawback_description = "Con menos del 10% de vida el coste puede matarte"
    list.append(artilleria)

    var frenesi: AbilityData = _ability(&"frenesi_hibrido", "Frenesí Híbrido", domain,
        "10 s: tu daño cuerpo a cuerpo crece con el daño que has recibido hace poco.",
        ["melee"], 20.0, 15.0,
        [_buff_effect(BuffData.make(&"frenesi", "Frenesí híbrido", 10.0, {}, ["frenzy"]), false)])
    frenesi.drawback_description = "Defensa reducida: recibes el doble de daño"
    frenesi.drawback_duration = 10.0
    frenesi.drawback_buffs = [BuffData.make(
        &"frenesi_fragil", "Defensa rota", 10.0, {"damage_taken_mult": 2.0}, [], true)]
    list.append(frenesi)

    var terminal: AbilityData = _ability(&"pulso_terminal", "Pulso Terminal", domain,
        "Automática al bajar del 8% de vida: onda de lentitud, confusión y desintegración.",
        ["aoe"], 60.0, 0.0,
        [_area(300.0, CombatTypes.Status.SLOW, 6.0, 0.0, 0.0, false, Color("e02424")),
         _area(300.0, CombatTypes.Status.CONFUSED, 6.0, 0.0, 0.0, false, Color("e02424")),
         _area(300.0, CombatTypes.Status.DOT, 6.0, 0.0, 0.0, false, Color("e02424"), 1.5),
         _set_health(0.01)])
    terminal.trigger = AbilityTypes.Trigger.ON_LOW_HEALTH
    terminal.trigger_threshold = 0.08
    terminal.drawback_description = "Te deja al 1% de vida y desactiva los fragmentos 20 s"
    terminal.drawback_duration = 20.0
    terminal.drawback_buffs = [BuffData.make(
        &"terminal_agotado", "Fragmentos desactivados", 20.0, {}, ["fragments_disabled"], true)]
    list.append(terminal)
    return list


# ====================================================================== ROSA
static func _rosa() -> Array[AbilityData]:
    var list: Array[AbilityData] = []
    var domain: Domains.Id = Domains.Id.UMBRA_SANGUINEA

    var latigo: AbilityData = _ability(&"latigo_carmesi", "Látigo Carmesí", domain,
        "Azote frontal que hiere y deja un hilo que te cura mientras drena al enemigo.",
        ["melee"], 6.0, 20.0,
        [_area(190.0, CombatTypes.Status.DRAIN, 4.0, 22.0, 0.0, true, Color("ff5fa8"))])
    list.append(latigo)
    var hilos: AbilityData = _ability(&"hilos_de_marioneta", "Hilos de Marioneta", domain,
        "Manipulas a los enemigos cercanos: atacan a sus aliados y reciben más daño.",
        ["aoe"], 14.0, 30.0,
        [_area(240.0, CombatTypes.Status.CONFUSED, 5.0, 0.0, 0.0, false, Color("ff5fa8")),
         _area(240.0, CombatTypes.Status.WEAKENED, 5.0, 0.0, 0.0, false, Color("ff5fa8"))])
    hilos.drawback_description = "Sostener los hilos te frena 2 s"
    hilos.drawback_duration = 2.0
    hilos.drawback_buffs = [BuffData.make(
        &"hilos_tension", "Tensando hilos", 2.0, {"move_speed_mult": 0.6}, [], true)]
    list.append(hilos)
    var vinculo: AbilityData = _ability(&"vinculo_malicioso", "Vínculo Malicioso", domain,
        "Pasiva: una cadena de 3 golpes seguidos a un mismo enemigo le inflige un estado aleatorio (confusión, lentitud, debilidad o drenaje de vida).",
        ["melee"], 0.0, 0.0, [])
    vinculo.trigger = AbilityTypes.Trigger.PASSIVE_STATE
    vinculo.persistent_buff = BuffData.make(&"vinculo_cadena", "Vínculo malicioso", 99999.0, {}, ["chain_bond"])
    vinculo.drawback_description = "Fallar un golpe reinicia la cadena y causa un leve daño mental"
    list.append(vinculo)

    var reserva_buff: BuffData = BuffData.make(
        &"reserva_bruto", "Reserva de bruto", 99999.0, {"damage_dealt_mult": 1.6})
    reserva_buff.start_delay = 3.0
    var reserva: AbilityData = _ability(&"reserva_de_bruto", "Reserva de Bruto", domain,
        "Pasiva: aumenta tu fuerza física mientras tengas el fragmento. Al cambiar de fragmento y regresar, la bonificación se aplica con 3 s de retraso.",
        ["melee"], 0.0, 0.0, [])
    reserva.trigger = AbilityTypes.Trigger.PASSIVE_STATE
    reserva.persistent_buff = reserva_buff
    reserva.enter_drawback = BuffData.make(
        &"reserva_pesadez", "Carga pesada", 3.0, {"move_speed_mult": 0.35}, [], true)
    reserva.drawback_description = "Durante el retraso de activación tu velocidad queda severamente castigada"
    list.append(reserva)
    return list


# ====================================================================== helpers
static func _ability(
        id: StringName, display_name: String, origin: Domains.Id, description: String,
        tags: Array[String], cooldown: float, cost: float,
        effects: Array[AbilityEffect]) -> AbilityData:
    var ability := AbilityData.new()
    ability.id = id
    ability.display_name = display_name
    ability.origin_domain = origin
    ability.description = description
    ability.tags = PackedStringArray(tags)
    ability.base_cooldown = cooldown
    ability.base_cost = cost
    ability.effects = effects
    return ability


static func _delayed(buff: BuffData, delay: float) -> BuffData:
    buff.start_delay = delay
    return buff


static func _area(
        radius: float, status: CombatTypes.Status = CombatTypes.Status.NONE,
        status_duration: float = 3.0, damage: float = 0.0, knockback: float = 0.0,
        front_only: bool = false, ring_color: Color = Color(1.0, 1.0, 1.0, 0.6),
        intensity: float = 1.0) -> EffectArea:
    var effect := EffectArea.new()
    effect.radius = radius
    effect.status = status
    effect.status_duration = status_duration
    effect.damage = damage
    effect.knockback = knockback
    effect.front_only = front_only
    effect.ring_color = ring_color
    effect.status_intensity = intensity
    return effect


static func _projectile(
        speed: float, max_distance: float, damage: float, knockback: float, recoil: float,
        status: CombatTypes.Status, status_duration: float, color: Color) -> EffectProjectile:
    var effect := EffectProjectile.new()
    effect.speed = speed
    effect.max_distance = max_distance
    effect.damage = damage
    effect.knockback = knockback
    effect.recoil = recoil
    effect.status = status
    effect.status_duration = status_duration
    effect.color = color
    return effect


static func _single_target(max_range: float, damage: float, mechanical_mult: float) -> EffectSingleTarget:
    var effect := EffectSingleTarget.new()
    effect.max_range = max_range
    effect.damage = damage
    effect.mechanical_mult = mechanical_mult
    return effect


static func _buff_effect(buff: BuffData, scale_duration: bool = true) -> EffectSelfBuff:
    var effect := EffectSelfBuff.new()
    effect.buff = buff
    effect.scale_duration = scale_duration
    return effect


static func _random_buff(options: Array[BuffData]) -> EffectRandomSelfBuff:
    var effect := EffectRandomSelfBuff.new()
    effect.options = options
    return effect


static func _launch(velocity: Vector2) -> EffectLaunch:
    var effect := EffectLaunch.new()
    effect.velocity = velocity
    return effect


static func _set_health(ratio: float) -> EffectSetHealth:
    var effect := EffectSetHealth.new()
    effect.ratio = ratio
    return effect


static func _summon(count: int, lifetime: float, damage: float) -> EffectSummonCryptids:
    var effect := EffectSummonCryptids.new()
    effect.count = count
    effect.lifetime = lifetime
    effect.damage = damage
    return effect


static func _clear_buff(buff_id: StringName) -> EffectClearBuff:
    var effect := EffectClearBuff.new()
    effect.buff_id = buff_id
    return effect


static func _rhythm_cycle() -> EffectRhythmBuff:
    var effect := EffectRhythmBuff.new()
    effect.cycle = [
        BuffData.make(&"sintonia", "Sintonía: daño", 1.0, {"damage_dealt_mult": 1.35}),
        BuffData.make(&"sintonia", "Sintonía: defensa", 1.0, {"damage_taken_mult": 0.7}),
        BuffData.make(&"sintonia", "Sintonía: sigilo", 1.0, {}, ["stealth"]),
    ]
    effect.broken_cycle = [
        BuffData.make(&"sintonia", "Ritmo roto: daño", 1.0, {"damage_dealt_mult": 0.7}, [], true),
        BuffData.make(&"sintonia", "Ritmo roto: defensa", 1.0, {"damage_taken_mult": 1.4}, [], true),
        BuffData.make(&"sintonia", "Ritmo roto: ruido", 1.0, {}, ["loud"], true),
    ]
    return effect
