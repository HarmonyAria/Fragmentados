class_name AbilityTypes
extends RefCounted

## Cómo se activa una habilidad.
enum Trigger {
    MANUAL,              # el jugador pulsa su slot
    ON_LETHAL_HIT,       # automática: al recibir un golpe mortal
    ON_LOW_HEALTH,       # automática: al bajar de cierto % de vida
    ON_MEASURE,          # automática: al empezar cada compás del reloj de ritmo
    ON_ENERGY_DEPLETED,  # automática: al agotar por completo la energía
    PASSIVE_STATE,       # pasiva continua: efecto mientras el fragmento está equipado
}

## Condición extra para poder usarla.
enum Requirement {
    NONE, WALL_NEAR, SCANNED_ENEMY, OVERDRIVE_ACTIVE, ENERGY_LOW,
    ENEMY_NEAR,       # hay algún enemigo en el radio
    MECHANICAL_NEAR,  # hay un enemigo mecánico o una estructura en el radio
    ANCHOR_NEAR,      # hay un punto de enganche (GrapplePoint) por encima, en el radio
}
