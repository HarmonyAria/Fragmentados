class_name EnemyFactory
extends RefCounted
## Crea enemigos por tipo. Cada tipo tiene su propia IA, estadísticas y forma.

enum Kind { DRONE, BRUTE, LEAPER, SHOOTER, SENTINEL, BOSS }


static func create(kind: Kind) -> Enemy:
    match kind:
        Kind.BRUTE:
            return BruteEnemy.new()
        Kind.LEAPER:
            return LeaperEnemy.new()
        Kind.SHOOTER:
            return ShooterEnemy.new()
        Kind.SENTINEL:
            return SentinelEnemy.new()
        Kind.BOSS:
            return BossColossus.new()
        _:
            return Enemy.new()
