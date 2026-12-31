class_name RhythmTypes
extends RefCounted

enum Judgement { NONE, PERFECT, GOOD, MISS }


static func judgement_text(judgement: Judgement) -> String:
    match judgement:
        Judgement.PERFECT:
            return "¡PERFECTO!"
        Judgement.GOOD:
            return "Bien"
        Judgement.MISS:
            return "Fuera de ritmo"
        _:
            return ""
