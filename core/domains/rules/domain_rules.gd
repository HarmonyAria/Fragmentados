class_name DomainRules
extends RefCounted
## Strategy: las reglas de jugabilidad propias de un dominio.
## La clase base no cambia nada (comportamiento "normal"). Cada dominio la extiende.
## WorldManager guarda la instancia activa en WorldManager.rules.


func on_enter(_conductor: RhythmConductor) -> void:
    pass


func on_exit(_conductor: RhythmConductor) -> void:
    pass


# --- Ritmo del jugador ------------------------------------------------------------

## ¿Es un dominio de combate rítmico? (HUD resaltado, fondo que late, cámara que rebota)
func uses_rhythm_hud() -> bool:
    return false


func judge_action(_conductor: RhythmConductor) -> RhythmTypes.Judgement:
    return RhythmTypes.Judgement.NONE


func power_multiplier(_judgement: RhythmTypes.Judgement) -> float:
    return 1.0


func cooldown_multiplier(_judgement: RhythmTypes.Judgement) -> float:
    return 1.0


## Los golpes a tempo encadenan combo y el 4º es un remate.
func uses_combo() -> bool:
    return false


## El jugador puede parar (tecla K) los golpes enemigos a tempo.
func allows_parry() -> bool:
    return false


# --- Ritmo de los enemigos ----------------------------------------------------------

func enemy_move_factor(_conductor: RhythmConductor) -> float:
    return 1.0


## true = los enemigos atacan en el compás (aviso en el pulso 4, golpe en el tiempo fuerte)
## en lugar de hacer daño continuo por contacto.
func enemy_uses_beat_attacks() -> bool:
    return false


func enemy_can_hit(_conductor: RhythmConductor) -> bool:
    return true


func enemy_can_shoot(_conductor: RhythmConductor) -> bool:
    return true


func enemy_is_telegraphing(_conductor: RhythmConductor) -> bool:
    return false
