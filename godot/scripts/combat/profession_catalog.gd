class_name ProfessionCatalog
extends RefCounted
## Shared immutable profession definitions. Runtime counters belong to BattlePassives.

const DEFINITIONS: Dictionary = {
	"warrior": {
		"id": "warrior", "name": "战士", "profile": "近战，持续换血", "description": "近战，持续换血",
		"passive_id": "bloodthirst", "passive": "嗜血", "passive_name": "嗜血",
		"passive_description": "普攻对非建筑敌人造成生命伤害后，恢复已损生命的 2%。",
		"passive_params": {"heal_missing": 0.02}, "basic_visual": "sword",
		"base": {"max_hp": 1100.0, "attack": 90.0, "armor": 80.0, "attack_speed": 1.0, "move_speed": 4.0, "basic_range": 1.8},
		"growth": {"max_hp": 90.0, "attack": 7.0, "armor": 5.0, "attack_speed": 0.01},
	},
	"assassin": {
		"id": "assassin", "name": "刺客", "profile": "近战，接近与爆发", "description": "近战，接近与爆发",
		"passive_id": "shadow", "passive": "暗影", "passive_name": "暗影",
		"passive_description": "连续 3 秒未造成或受到敌方伤害，下次有效普攻必定暴击；技能和未命中不消耗。",
		"passive_params": {"quiet_duration": 3.0}, "basic_visual": "sword",
		"base": {"max_hp": 800.0, "attack": 105.0, "armor": 50.0, "attack_speed": 1.15, "move_speed": 4.4, "basic_range": 1.8},
		"growth": {"max_hp": 55.0, "attack": 9.0, "armor": 3.0, "attack_speed": 0.015},
	},
	"mage": {
		"id": "mage", "name": "法师", "profile": "远程，技能连击", "description": "远程，技能连击",
		"passive_id": "resonance", "passive": "共鸣", "passive_name": "共鸣",
		"passive_description": "直接命中非建筑目标后，对其后续伤害 +5%，最多 +25%；同次施法只叠一次，3 秒无直接命中清空。",
		"passive_params": {"bonus_per_stack": 0.05, "max_stacks": 5, "duration": 3.0}, "basic_visual": "projectile",
		"base": {"max_hp": 850.0, "attack": 95.0, "armor": 50.0, "attack_speed": 0.9, "move_speed": 4.0, "basic_range": 6.0},
		"growth": {"max_hp": 60.0, "attack": 8.0, "armor": 3.0, "attack_speed": 0.005},
	},
	"archer": {
		"id": "archer", "name": "射手", "profile": "远程，持续普攻", "description": "远程，持续普攻",
		"passive_id": "piercing", "passive": "穿透", "passive_name": "穿透",
		"passive_description": "对非建筑敌人每第 3 次有效普攻忽略 30% 护甲；未命中不计数，换目标保留，死亡重置。",
		"passive_params": {"hit_interval": 3, "armor_ignore": 0.3}, "basic_visual": "projectile",
		"base": {"max_hp": 900.0, "attack": 85.0, "armor": 60.0, "attack_speed": 1.25, "move_speed": 4.1, "basic_range": 6.5},
		"growth": {"max_hp": 65.0, "attack": 6.0, "armor": 3.0, "attack_speed": 0.02},
	},
}

static func supports(id: String) -> bool:
	return DEFINITIONS.has(id)

static func is_available(id: String) -> bool:
	return supports(id)

static func ids() -> Array[String]:
	return ["warrior", "assassin", "mage", "archer"]

static func definition(id: String) -> Dictionary:
	return DEFINITIONS.get(id, DEFINITIONS.warrior).duplicate(true)

static func level_stats(id: String, level: int) -> Dictionary:
	var data: Dictionary = definition(id)
	var output: Dictionary = data.base.duplicate()
	var growth_levels: int = maxi(0, level - 1)
	for stat: String in data.growth:
		if stat != "attack_speed":
			output[stat] = float(output[stat]) + float(data.growth[stat]) * growth_levels
	output["attack_speed_bonus"] = float(data.growth.attack_speed) * growth_levels
	return output
