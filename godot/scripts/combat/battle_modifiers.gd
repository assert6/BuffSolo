class_name BattleModifiers
extends RefCounted
## Cards contribute typed modifiers; derived stats are rebuilt, never compounded in place.

var counts: Dictionary = {}
var values: Dictionary = {}

func rebuild(card_definitions: Array[Dictionary]) -> void:
	values.clear()
	for card: Dictionary in card_definitions:
		var count: int = int(counts.get(card.id, 0))
		if count <= 0:
			continue
		var stat: String = card.stat
		if card.operation == "multiply":
			values[stat] = float(values.get(stat, 1.0)) * pow(float(card.amount), count)
		else:
			values[stat] = float(values.get(stat, 0.0)) + float(card.amount) * count

func bonus(stat: String) -> float:
	return float(values.get(stat, 0.0))

func multiplier(stat: String) -> float:
	return float(values.get(stat, 1.0))

func cooldown(slot: String, base: float) -> float:
	return maxf(0.5, base * maxf(0.25, multiplier("global_cooldown") * multiplier(slot + "_cooldown")))

func hero_stats(level: int) -> Dictionary:
	return {
		"max_hp": (1100.0 + 90.0 * (level - 1)) * (1.0 + bonus("health")),
		"attack": (90.0 + 7.0 * (level - 1)) * (1.0 + bonus("attack")),
		"armor": 80.0 + 5.0 * (level - 1) + bonus("armor"),
		"resistance": 50.0 + 3.0 * (level - 1) + bonus("resistance"),
		"attack_speed": minf(3.0, 1.0 + 0.01 * (level - 1) + bonus("attack_speed")),
		"crit": minf(1.0, 0.05 + bonus("crit")),
		"crit_damage": 1.5 + bonus("crit_damage"),
		"move_speed_multiplier": minf(1.8, 1.0 + bonus("move_speed")),
	}
