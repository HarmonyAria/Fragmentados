extends Node
## Adjunta a un Node en una escena de prueba y ejecútala (F6).
## Imprime cómo se comporta cada habilidad en los 8 dominios.


func _ready() -> void:
    var abilities: Array[AbilityData] = [_pulso_terminal(), _glitch_de_forma()]
    for ability: AbilityData in abilities:
        print("\n=== %s ===" % ability.display_name)
        for domain: DomainData in WorldManager.get_all_domains():
            print(WorldManager.preview_ability(ability, domain.id).describe())


func _pulso_terminal() -> AbilityData:
    var a := AbilityData.new()
    a.id = &"pulso_terminal"
    a.display_name = "Pulso Terminal"
    a.origin_domain = Domains.Id.TARTARUS
    a.tags = PackedStringArray(["aoe"])
    a.base_potency = 1.0
    a.base_cooldown = 60.0
    a.drawback_description = "Deja al 1% de vida y desactiva fragmentos 20 s"
    a.drawback_duration = 20.0
    return a


func _glitch_de_forma() -> AbilityData:
    var a := AbilityData.new()
    a.id = &"glitch_de_forma"
    a.display_name = "Glitch de Forma"
    a.origin_domain = Domains.Id.NEON_GLITCH
    a.tags = PackedStringArray(["aoe"])
    a.base_potency = 1.0
    a.base_cooldown = 8.0
    a.drawback_description = "Vulnerable a ataques frontales"
    a.drawback_duration = 2.0
    return a
