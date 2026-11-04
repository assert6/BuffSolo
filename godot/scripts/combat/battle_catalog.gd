class_name BattleCatalog
extends RefCounted
## Immutable templates: callers always receive copies. Definitions never hold combat state.

const SKILLS: Dictionary = {
	"whirlwind": {"id": "whirlwind", "visual": "whirlwind", "name": "旋风斩", "slot": "damage", "cooldown": 6.0, "windup": 0.15, "cast_while_moving": true, "radius": 2.5, "range": 0.0, "tags": ["area", "physical"], "effects": [{"type": "area_damage", "coefficient": 1.5}]},
	"rage": {"id": "rage", "visual": "rage", "name": "狂暴", "slot": "buff", "cooldown": 12.0, "windup": 0.0, "radius": 4.0, "range": 0.0, "tags": ["ally_buff"], "effects": [{"type": "attack_buff", "amount": 0.3, "duration": 5.0}]},
	"flying_kick": {"id": "flying_kick", "visual": "flying_kick", "name": "飞踢", "slot": "mobility", "cooldown": 8.0, "windup": 0.0, "radius": 0.65, "range": 4.0, "tags": ["dash", "physical"], "effects": [{"type": "dash_damage", "coefficient": 0.8, "knockback": 1.0}]},
}

const CARDS: Array[Dictionary] = [
	{"id":"damage_haste","name":"伤害加速","stat":"damage_cooldown","operation":"multiply","amount":0.7,"limit":2,"description":"伤害技能冷却缩短 30%"},
	{"id":"mobility_haste","name":"位移加速","stat":"mobility_cooldown","operation":"multiply","amount":0.7,"limit":2,"description":"位移技能冷却缩短 30%"},
	{"id":"buff_haste","name":"增益加速","stat":"buff_cooldown","operation":"multiply","amount":0.75,"limit":2,"description":"增益技能冷却缩短 25%"},
	{"id":"global_haste","name":"全局冷却","stat":"global_cooldown","operation":"multiply","amount":0.9,"limit":2,"description":"三个技能冷却缩短 10%"},
	{"id":"area","name":"范围扩张","stat":"damage_radius","operation":"add","amount":0.5,"limit":2,"description":"伤害技能尺寸增加基础值的 50%","requires":"area"},
	{"id":"skill_damage","name":"技能强化","stat":"skill_damage","operation":"add","amount":0.3,"limit":3,"description":"伤害槽技能伤害增加 30%"},
	{"id":"attack","name":"攻击强化","stat":"attack","operation":"add","amount":0.15,"limit":4,"description":"攻击力增加 15%"},
	{"id":"basic_damage","name":"普攻强化","stat":"basic_damage","operation":"add","amount":0.25,"limit":3,"description":"普攻伤害增加 25%"},
	{"id":"attack_speed","name":"狂热","stat":"attack_speed","operation":"add","amount":0.2,"limit":3,"description":"攻速加成增加 20%"},
	{"id":"crit","name":"暴击专注","stat":"crit","operation":"add","amount":0.1,"limit":3,"description":"暴击率增加 10 个百分点"},
	{"id":"crit_damage","name":"致命打击","stat":"crit_damage","operation":"add","amount":0.3,"limit":3,"description":"暴击伤害增加 30 个百分点"},
	{"id":"elite_damage","name":"猎杀精英","stat":"elite_damage","operation":"add","amount":0.2,"limit":3,"description":"对精英和 Boss 的伤害增加 20%"},
	{"id":"health","name":"强健","stat":"health","operation":"add","amount":0.2,"limit":4,"description":"最大生命增加 20%，补充新增生命"},
	{"id":"armor","name":"坚甲","stat":"armor","operation":"add","amount":30.0,"limit":3,"description":"护甲增加 30"},
	{"id":"resistance","name":"抗性","stat":"resistance","operation":"add","amount":20.0,"limit":3,"description":"全抗增加 20"},
	{"id":"move_speed","name":"灵巧","stat":"move_speed","operation":"add","amount":0.1,"limit":2,"description":"移动速度增加 10%"},
	{"id":"shield","name":"护盾强化","stat":"shield","operation":"add","amount":0.4,"limit":2,"description":"护盾吸收量增加 40%","requires":"shield"},
	{"id":"burn","name":"持续灼烧","stat":"burn_duration","operation":"add","amount":1.0,"limit":2,"description":"点燃持续时间增加 1 秒","requires":"burn"},
]

static func skill(id: String) -> Dictionary:
	return SKILLS.get(id, {}).duplicate(true)

static func cards() -> Array[Dictionary]:
	return CARDS.duplicate(true)

static func warrior_loadout() -> Dictionary:
	return {"damage": "whirlwind", "buff": "rage", "mobility": "flying_kick"}
