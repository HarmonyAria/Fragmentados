class_name CombatTypes
extends RefCounted
## Enums compartidos del sistema de combate.

enum Status { NONE = -1, SLOW, CONFUSED, WEAKENED, DOT, FROZEN, EMPOWERED, ENRAGED, SCANNED, DRAIN }


static func is_negative(status: Status) -> bool:
	return status in [Status.SLOW, Status.CONFUSED, Status.WEAKENED, Status.DOT, Status.FROZEN, Status.DRAIN]


static func status_name(status: Status) -> String:
	var names: Dictionary[String, String] = {"CONFUSED": "CONFUNDIDO", "SLOW": "LENTO", "FROZEN": "ATURDIDO",
		"DOT": "DESINTEGRANDO", "DRAIN": "DRENADO", "WEAKENED": "DÉBIL", "SCANNED": "ESCANEADO",
		"EMPOWERED": "POTENCIADO", "ENRAGED": "FURIOSO"}
	var key: String = str(Status.find_key(status))
	return names.get(key, key)
