class_name AbilityDatabase
extends Resource
## Catálogo de habilidades. Guárdalo como un único .tres y arrastra ahí cada AbilityData.

@export var abilities: Array[AbilityData] = []

var _index: Dictionary[StringName, AbilityData] = {}


func get_ability(id: StringName) -> AbilityData:
	if _index.is_empty():
		_rebuild_index()
	return _index.get(id, null) as AbilityData


func get_by_domain(domain: Domains.Id) -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	for ability: AbilityData in abilities:
		if ability != null and ability.origin_domain == domain:
			result.append(ability)
	return result


func _rebuild_index() -> void:
	_index.clear()
	for ability: AbilityData in abilities:
		if ability != null and ability.id != &"":
			_index[ability.id] = ability
