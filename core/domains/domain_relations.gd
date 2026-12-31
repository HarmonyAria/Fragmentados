class_name DomainRelations
extends RefCounted
## Matriz de oposición entre dominios. Fuente única de verdad.
## Lectura: WEAK_TO[X] = lista de dominios cuyos fragmentos son EFECTIVOS contra X
## (tomado de las "Debilidades Globales" del Arsenal del Protagonista).

## Balance: cada dominio es débil ante 2 fragmentos y cada fragmento es fuerte contra 2.
## Cambios sobre el Arsenal: Naranja pierde Púrpura, Azul y Rosa; Rosa pierde Verde;
## Púrpura (que no tenía ninguna) gana Celeste y Verde.
const WEAK_TO: Dictionary = {
    Domains.Id.NEON_GLITCH: [Domains.Id.ACUOPOLIS, Domains.Id.NATURA_VERTICE],
    Domains.Id.CIELO_NOCTURNO: [Domains.Id.NEON_GLITCH, Domains.Id.CENIT_ABYSS],
    Domains.Id.ACUOPOLIS: [Domains.Id.TARTARUS, Domains.Id.ASTROPOLIS],
    Domains.Id.NATURA_VERTICE: [Domains.Id.NEON_GLITCH, Domains.Id.UMBRA_SANGUINEA],
    Domains.Id.CENIT_ABYSS: [Domains.Id.UMBRA_SANGUINEA, Domains.Id.CIELO_NOCTURNO],
    Domains.Id.ASTROPOLIS: [Domains.Id.NATURA_VERTICE, Domains.Id.CENIT_ABYSS],
    Domains.Id.TARTARUS: [Domains.Id.ASTROPOLIS, Domains.Id.ACUOPOLIS],
    Domains.Id.UMBRA_SANGUINEA: [Domains.Id.CIELO_NOCTURNO, Domains.Id.TARTARUS],
}


## ¿`domain` es débil ante los ataques de `attacker`?
static func is_weak_to(domain: Domains.Id, attacker: Domains.Id) -> bool:
    var list: Array = WEAK_TO.get(domain, [])
    return list.has(attacker)
