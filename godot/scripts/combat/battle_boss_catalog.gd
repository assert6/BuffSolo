class_name BattleBossCatalog
extends RefCounted
## Bosses use enemy skeletons only. Floor selection is stable across retries.

const WARLORD: String = "skeleton_warlord"
const ARBALIST: String = "skeleton_arbalist"
const DEFINITIONS: Dictionary = {
	WARLORD: {"id": WARLORD, "name": "骸骨督军", "health": 8000.0, "attack": 120.0, "range": 2.2, "interval": 1.5, "phase_two_interval": 1.275, "windup": 0.4, "model": "warrior"},
	ARBALIST: {"id": ARBALIST, "name": "骸骨弩王", "health": 6800.0, "attack": 90.0, "range": 7.0, "interval": 1.8, "phase_two_interval": 1.8, "windup": 0.5, "model": "rogue"},
}

static func for_floor(floor_number: int) -> Dictionary:
	return definition(WARLORD if posmod(maxi(1, floor_number) - 1, 2) == 0 else ARBALIST)

static func definition(id: String) -> Dictionary:
	return DEFINITIONS.get(id, DEFINITIONS[WARLORD]).duplicate(true)

static func is_arbalist(unit: Dictionary) -> bool:
	return unit.get("kind", "") == "boss" and unit.get("boss_id", WARLORD) == ARBALIST
