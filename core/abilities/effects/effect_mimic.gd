class_name EffectMimic
extends AbilityEffect
## Mimetismo Genético: adoptas la forma física y UNA HABILIDAD MENOR de un enemigo
## previamente escaneado. La habilidad menor sustituye a tu ataque básico (J):
##   normal -> Embestida · mecánico -> Aplastar · tirador -> Disparo

@export var duration: float = 10.0
@export var scan_range: float = 420.0


func execute(ctx: AbilityContext) -> void:
    var player := ctx.caster as PlayerCharacter
    var target: Enemy = _nearest_scanned(ctx)
    if player == null or target == null:
        return

    var kind: StringName = &"embestida"
    match target.archetype_id:
        &"brute", &"boss":
            kind = &"aplastar"
        &"shooter", &"sentinel":
            kind = &"disparo"
    player.melee.mimic_kind = kind

    var form: BuffData = BuffData.make(
            &"mimetismo_forma", "Forma: %s" % String(kind), duration * ctx.duration_scale(),
            {"move_speed_mult": 1.1}, ["mimic"])
    ctx.buffs.apply(form, 1.0, 1.0)

    # El bloqueo al revertir empieza justo cuando acaba la forma (dure lo que dure).
    var revert: BuffData = BuffData.make(
            &"mimetismo_fin", "Revirtiendo forma", 1.5,
            {"damage_taken_mult": 1.5}, ["movement_locked"], true)
    revert.start_delay = form.duration
    ctx.buffs.apply(revert, ctx.resolution.drawback_duration_scale, ctx.resolution.drawback_intensity)

    var shell := MimicShell.new()
    shell.color = target.get_body_color()
    shell.buffs = ctx.buffs
    player.add_child(shell)
    ctx.spawn_ring(60.0, Color("3ddc6a"))


func _nearest_scanned(ctx: AbilityContext) -> Enemy:
    var best: Enemy = null
    var best_dist: float = scan_range
    for enemy: Enemy in ctx.get_enemies(scan_range):
        if not enemy.is_scanned():
            continue
        var d: float = ctx.caster.global_position.distance_to(enemy.global_position)
        if d < best_dist:
            best = enemy
            best_dist = d
    return best
