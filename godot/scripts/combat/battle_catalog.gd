class_name BattleCatalog
extends RefCounted
## Immutable templates: callers always receive copies. Definitions never hold combat state.

const SKILLS: Dictionary = {
	"whirlwind": {"id": "whirlwind", "visual": "whirlwind", "name": "旋风斩", "slot": "damage", "cooldown": 6.0, "windup": 0.15, "cast_while_moving": true, "radius": 2.5, "range": 0.0, "tags": ["area", "physical"], "effects": [{"type": "area_damage", "coefficient": 1.5}]},
	"fireball": {"id": "fireball", "visual": "fireball", "name": "火球术", "slot": "damage", "shape": "line", "cooldown": 5.0, "windup": 0.15, "cast_while_moving": true, "radius": 0.35, "range": 9.0, "tags": ["area", "projectile", "fire"], "effects": [{"type": "piercing_projectile", "coefficient": 1.8, "falloff": 0.8, "speed": 12.0}]},
	"chain_lightning": {"id": "chain_lightning", "visual": "chain_lightning", "name": "闪电链", "slot": "damage", "shape": "chain", "cooldown": 8.0, "windup": 0.15, "cast_while_moving": true, "radius": 3.0, "range": 8.0, "tags": ["area", "targeted", "lightning"], "effects": [{"type": "chain_damage", "coefficient": 1.4, "bounce_coefficient": 0.9, "bounces": 3}]},
	"plague": {"id": "plague", "visual": "plague", "name": "毒疫", "slot": "damage", "shape": "ground", "cooldown": 8.0, "windup": 0.15, "cast_while_moving": true, "radius": 2.5, "range": 8.0, "tags": ["area", "periodic", "poison", "slow"], "effects": [{"type": "damage_zone", "coefficient": 0.4, "duration": 3.0, "interval": 0.5, "ticks": 6, "slow": 0.3, "direct": false}]},
	"earth_slash": {"id": "earth_slash", "visual": "earth_slash", "name": "地裂斩", "slot": "damage", "shape": "cone", "angle": 70.0, "cooldown": 8.0, "windup": 0.15, "cast_while_moving": true, "radius": 4.0, "range": 0.0, "tags": ["area", "physical", "control"], "effects": [{"type": "cone_damage", "coefficient": 1.6, "stun": 2.0}]},
	"rage": {"id": "rage", "visual": "rage", "name": "狂暴", "slot": "buff", "cooldown": 12.0, "windup": 0.0, "radius": 4.0, "range": 0.0, "tags": ["ally_buff"], "effects": [{"type": "attack_buff", "amount": 0.3, "duration": 5.0}]},
	"shield": {"id": "shield", "visual": "shield", "name": "护盾", "slot": "buff", "cooldown": 10.0, "windup": 0.0, "radius": 0.0, "range": 0.0, "tags": ["self_buff", "shield"], "effects": [{"type": "shield_buff", "amount": 0.2, "duration": 6.0}]},
	"empower": {"id": "empower", "visual": "empower", "name": "强化", "slot": "buff", "cooldown": 10.0, "windup": 0.0, "radius": 0.0, "range": 0.0, "tags": ["self_buff", "skill_empower"], "effects": [{"type": "skill_charge", "amount": 1.5, "duration": -1.0, "slot": "damage"}]},
	"regeneration": {"id": "regeneration", "visual": "regeneration", "name": "再生", "slot": "buff", "cooldown": 15.0, "windup": 0.0, "radius": 0.0, "range": 0.0, "tags": ["self_buff", "healing"], "effects": [{"type": "periodic_heal", "amount": 0.03, "interval": 1.0, "ticks": 5, "duration": 5.0}]},
	"rapid_strikes": {"id": "rapid_strikes", "visual": "rapid_strikes", "name": "速击", "slot": "buff", "cooldown": 10.0, "windup": 0.0, "radius": 0.0, "range": 0.0, "tags": ["self_buff", "attack_speed"], "effects": [{"type": "attack_speed_buff", "amount": 0.6, "duration": 4.0}]},
	"bloodlust": {"id": "bloodlust", "visual": "bloodlust", "name": "渴血", "slot": "buff", "cooldown": 10.0, "windup": 0.0, "radius": 0.0, "range": 0.0, "tags": ["self_buff", "lifesteal"], "effects": [{"type": "lifesteal_buff", "amount": 0.3, "duration": 3.0}]},
	"flying_kick": {"id": "flying_kick", "visual": "flying_kick", "name": "飞踢", "slot": "mobility", "cooldown": 8.0, "windup": 0.0, "radius": 0.65, "range": 4.0, "tags": ["dash", "physical"], "effects": [{"type": "dash_damage", "coefficient": 0.8, "knockback": 1.0}]},
	"flash": {"id": "flash", "visual": "flash", "name": "闪现", "slot": "mobility", "cooldown": 10.0, "windup": 0.0, "radius": 0.0, "range": 10.0, "movement": "teleport", "tags": ["teleport"], "effects": [{"type": "blink"}]},
	"shadow_step": {"id": "shadow_step", "visual": "shadow_step", "name": "回溯", "slot": "mobility", "cooldown": 12.0, "windup": 0.0, "radius": 0.0, "range": 3.0, "movement": "teleport", "tags": ["teleport", "return"], "effects": [{"type": "blink", "return_window": 2.0}]},
	"leap_strike": {"id": "leap_strike", "visual": "leap_strike", "name": "跳斩", "slot": "mobility", "cooldown": 10.0, "windup": 0.0, "radius": 2.0, "range": 3.0, "movement": "leap", "tags": ["leap", "area", "control"], "effects": [{"type": "leap_control", "duration": 0.35, "stun": 1.0}]},
	"shadow_veil": {"id": "shadow_veil", "visual": "shadow_veil", "name": "影遁", "slot": "mobility", "cooldown": 9.0, "windup": 0.0, "radius": 0.0, "range": 4.0, "movement": "teleport", "default_direction": "backward", "tags": ["teleport", "stealth"], "effects": [{"type": "blink"}, {"type": "stealth", "duration": 1.5}]},
}

const CARDS: Array[Dictionary] = [
	{"id":"damage_haste","name":"伤害加速","stat":"damage_cooldown","operation":"multiply","amount":0.7,"limit":2,"description":"伤害技能冷却缩短 30%"},
	{"id":"mobility_haste","name":"位移加速","stat":"mobility_cooldown","operation":"multiply","amount":0.7,"limit":2,"description":"位移技能冷却缩短 30%"},
	{"id":"buff_haste","name":"增益加速","stat":"buff_cooldown","operation":"multiply","amount":0.75,"limit":2,"description":"增益技能冷却缩短 25%"},
	{"id":"global_haste","name":"全局冷却","stat":"global_cooldown","operation":"multiply","amount":0.9,"limit":2,"description":"三个技能冷却缩短 10%"},
	{"id":"area","name":"范围扩张","stat":"damage_radius","operation":"add","amount":0.5,"limit":2,"description":"伤害技能范围增加 50%","requires":"area"},
	{"id":"skill_damage","name":"技能强化","stat":"skill_damage","operation":"add","amount":0.3,"limit":3,"description":"伤害槽技能伤害增加 30%"},
	{"id":"attack","name":"攻击强化","stat":"attack","operation":"add","amount":0.15,"limit":4,"description":"攻击力增加 15%"},
	{"id":"basic_damage","name":"普攻强化","stat":"basic_damage","operation":"add","amount":0.25,"limit":3,"description":"普攻伤害增加 25%"},
	{"id":"attack_speed","name":"狂热","stat":"attack_speed","operation":"add","amount":0.2,"limit":3,"description":"攻速加成增加 20%"},
	{"id":"crit","name":"暴击专注","stat":"crit","operation":"add","amount":0.1,"limit":3,"description":"暴击率增加 10 个百分点"},
	{"id":"crit_damage","name":"致命打击","stat":"crit_damage","operation":"add","amount":0.3,"limit":3,"description":"暴击伤害增加 30 个百分点"},
	{"id":"health","name":"强健","stat":"health","operation":"add","amount":0.2,"limit":4,"description":"最大生命增加 20%，补充新增生命"},
	{"id":"armor","name":"坚甲","stat":"armor","operation":"add","amount":30.0,"limit":3,"description":"护甲增加 30"},
	{"id":"move_speed","name":"灵巧","stat":"move_speed","operation":"add","amount":0.2,"limit":2,"description":"移动速度增加 20%"},
	{"id":"shield","name":"护盾强化","stat":"shield","operation":"add","amount":0.4,"limit":2,"description":"护盾吸收量增加 40%","requires":"shield"},
	{"id":"burn","name":"持续灼烧","stat":"burn_duration","operation":"add","amount":1.0,"limit":2,"description":"点燃持续时间增加 1 秒","requires":"burn"},
]

static func skill(id: String) -> Dictionary:
	return SKILLS.get(id, {}).duplicate(true)

static func cards() -> Array[Dictionary]:
	return CARDS.duplicate(true)

static func warrior_loadout() -> Dictionary:
	return {"damage": "whirlwind", "buff": "rage", "mobility": "flying_kick"}

static func sanitize_loadout(requested: Dictionary) -> Dictionary:
	var output: Dictionary = warrior_loadout()
	for slot: String in output:
		var id: String = str(requested.get(slot, output[slot]))
		var definition: Dictionary = skill(id)
		if not definition.is_empty() and definition.get("slot", "") == slot:
			output[slot] = id
	return output

static func skills_for_loadout(loadout: Dictionary) -> Dictionary:
	var definitions: Dictionary = {}
	for slot: String in loadout:
		definitions[slot] = skill(str(loadout[slot]))
	return definitions

static func format_description(description: String, equipped_skills: Dictionary) -> String:
	# Resolve presentation text from slot definitions, never from profession or card ID.
	var slots: Dictionary = {"伤害槽技能": "damage", "伤害技能": "damage", "位移槽技能": "mobility", "位移技能": "mobility", "增益槽技能": "buff", "增益技能": "buff"}
	var pattern: RegEx = RegEx.new()
	pattern.compile("伤害槽技能|伤害技能|位移槽技能|位移技能|增益槽技能|增益技能")
	var output: String = ""
	var cursor: int = 0
	for match_result: RegExMatch in pattern.search_all(description):
		var term: String = match_result.get_string()
		var definition: Dictionary = equipped_skills.get(slots[term], {})
		var skill_name: String = str(definition.get("name", "")).strip_edges()
		output += description.substr(cursor, match_result.get_start() - cursor)
		output += skill_name if not skill_name.is_empty() else term
		cursor = match_result.get_end()
	return output + description.substr(cursor)
