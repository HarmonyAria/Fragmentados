class_name Domains
extends RefCounted
## Enums compartidos por todo el proyecto. Sin lógica de juego aquí.

enum Id {
    NONE = -1,
    NEON_GLITCH,      # Morado
    CIELO_NOCTURNO,   # Azul
    ACUOPOLIS,        # Celeste
    NATURA_VERTICE,   # Verde
    CENIT_ABYSS,      # Amarillo
    ASTROPOLIS,       # Naranja
    TARTARUS,         # Rojo
    UMBRA_SANGUINEA,  # Rosa
}

enum GameplayMode {
    STEALTH_MELEE,      # Neon Glitch: exploración, melee y sigilo
    ISOLATION,          # Cielo Nocturno: soledad y aislamiento
    ILLUSION,           # Acuópolis: ilusión y superficialidad
    RIVALRY,            # Natura Vertice: envidia y celos
    KINETIC,            # Cénit Abyss: velocidad y descontrol
    RANGED_HACK,        # Astrópolis: distancia / hackeo
    PURE_MELEE,         # Tartarus: full cuerpo a cuerpo
    SHAPESHIFT_RHYTHM,  # Umbra Sanguinea: cambio de forma / rítmico
}

## Resultado de comparar el dominio de origen de una habilidad con el dominio activo.
enum Relation { HOME, SYNERGY, PENALTY, CONTESTED, NEUTRAL }


static func name_of(id: Id) -> String:
    return str(Id.find_key(id))


static func relation_name(relation: Relation) -> String:
    return str(Relation.find_key(relation))
