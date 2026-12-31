class_name DomainRulesRegistry
extends RefCounted
## Devuelve las reglas de cada dominio. Aquí se irán registrando los demás.


static func create(domain: Domains.Id) -> DomainRules:
    match domain:
        Domains.Id.ACUOPOLIS:
            return AcuopolisRules.new()
        _:
            return DomainRules.new()
