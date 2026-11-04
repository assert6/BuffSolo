class_name BattleModifiers
extends RefCounted
## Cards contribute typed modifiers; derived stats are rebuilt, never compounded in place.

const Professions = preload("res://scripts/combat/profession_catalog.gd")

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

func hero_stats(level: int, profession_id: String = "warrior") -> Dictionary:
	var base: Dictionary = Professions.level_stats(profession_id, level)
	var speed_multiplier: float = minf(1.8, 1.0 + bonus("move_speed"))
	return {
		"max_hp": float(base.max_hp) * (1.0 + bonus("health")),
		"base_attack": float(base.attack),
		"attack": float(base.attack) * (1.0 + bonus("attack")),
		"armor": float(base.armor) + bonus("armor"),
		"attack_speed": minf(3.0, float(base.attack_speed) * (1.0 + float(base.attack_speed_bonus) + bonus("attack_speed"))),
		"crit": minf(1.0, 0.05 + bonus("crit")),
		"crit_damage": 1.5 + bonus("crit_damage"),
		"move_speed_multiplier": speed_multiplier,
		"move_speed": float(base.move_speed) * speed_multiplier,
		"basic_range": float(base.basic_range),
	}
