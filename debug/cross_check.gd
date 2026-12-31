extends Node
## Comprobación del cruce de dominios e imprime la matriz 8x8.
## Uso: abre debug/cross_check.tscn y pulsa F6.


func _ready() -> void:
	var tartarus: Domains.Id = Domains.Id.TARTARUS
	var acuopolis: Domains.Id = Domains.Id.ACUOPOLIS
	assert(AbilityResolver.get_relation(tartarus, tartarus) == Domains.Relation.HOME)
	assert(AbilityResolver.get_relation(tartarus, acuopolis) == Domains.Relation.CONTESTED)
	assert(AbilityResolver.get_relation(Domains.Id.NEON_GLITCH, Domains.Id.CIELO_NOCTURNO) == Domains.Relation.SYNERGY)
	assert(AbilityResolver.get_relation(Domains.Id.CIELO_NOCTURNO, Domains.Id.NEON_GLITCH) == Domains.Relation.PENALTY)

	# Balance: cada fila tiene 2 ventajas y 2 castigos (contando las disputadas en ambos).
	for a in 8:
		var strong: int = 0
		var weak: int = 0
		for b in 8:
			strong += int(DomainRelations.is_weak_to(b as Domains.Id, a as Domains.Id))
			weak += int(DomainRelations.is_weak_to(a as Domains.Id, b as Domains.Id))
		assert(strong == 2 and weak == 2, Domains.name_of(a as Domains.Id))

	print("Filas = fragmento, columnas = dominio (0 a 7). P propio, + sinergia, - castigo, x disputada, . neutral")
	var symbols: PackedStringArray = ["P", "+", "-", "x", "."]
	for origin in 8:
		var row: String = ""
		for domain in 8:
			row += symbols[AbilityResolver.get_relation(origin as Domains.Id, domain as Domains.Id)] + " "
		print("%-16s %s" % [Domains.name_of(origin as Domains.Id), row])
	get_tree().quit()
