class_name LobbySkillCatalog
extends RefCounted
## Browse-only descriptions live outside combat definitions. A preview never changes loadout.

const Combat = preload("res://scripts/combat/battle_catalog.gd")

static func slot_items(slot: String, profession_id: String = "warrior") -> Array[Dictionary]:
	match slot:
		"passive":
			return [_passive(profession_id)]
		"buff":
			return [_current("rage"),
				{"id": "shield", "name": "护盾", "icon": "shield", "badge": "20% 最大生命", "tags": ["防护", "自身"], "stats": "持续 6 秒  ·  冷却 10 秒", "description": "获得护盾，吸收即将受到的伤害。", "preview": true},
				{"id": "mana_surge", "name": "法力涌动", "rune": 6, "badge": "1.5 倍技能伤害", "tags": ["强化", "爆发"], "stats": "保留 8 秒  ·  冷却 10 秒", "description": "强化下一次伤害技能及其持续伤害。", "preview": true}]
		"mobility":
			return [_current("flying_kick"),
				{"id": "flash", "name": "闪现", "icon": "flash", "badge": "瞬间位移", "tags": ["机动", "落点"], "stats": "最远 4 码  ·  冷却 10 秒", "description": "瞬间移动到指定的可到达位置。", "preview": true},
				{"id": "roll", "name": "翻滚", "icon": "roll", "badge": "0.2 秒无敌", "tags": ["闪避", "位移"], "stats": "距离 3 码  ·  冷却 7 秒", "description": "朝指定方向翻滚，起步时短暂无敌。", "preview": true}]
		_:
			return [_current("whirlwind"),
				{"id": "ice_arrow", "name": "寒冰箭", "icon": "ice_arrow", "badge": "140% 攻击力", "tags": ["单体", "控制"], "stats": "射程 10 码  ·  冷却 6 秒", "description": "命中首个敌人，并冻结 1.5 秒。", "preview": true},
				{"id": "fireball", "name": "火球术", "icon": "fireball", "badge": "180% 攻击力", "tags": ["单体", "持续"], "stats": "射程 9 码  ·  冷却 5 秒", "description": "命中首个敌人，附加 2 秒点燃。", "preview": true}]

static func current_slot(slot: String, profession_id: String = "warrior") -> Dictionary:
	return slot_items(slot, profession_id)[0]

static func _passive(profession_id: String) -> Dictionary:
	var rules: Dictionary = ProfessionCatalog.definition(profession_id)
	var params: Dictionary = rules.passive_params
	var entry: Dictionary = {"id": str(rules.passive_id), "name": str(rules.passive), "preview": false}
	match profession_id:
		"assassin":
			entry.merge({"icon": "daggers", "badge": "必定暴击", "tags": ["普攻", "爆发"], "stats": "脱战 %s 秒  ·  下次有效普攻" % _number(params.quiet_duration), "description": "连续 %s 秒未造成且未受到敌方伤害，下次有效普攻必定暴击。" % _number(params.quiet_duration)})
		"mage":
			var increment: int = roundi(float(params.bonus_per_stack) * 100.0)
			var maximum: int = increment * int(params.max_stacks)
			entry.merge({"icon": "wand", "badge": "+%d%% 上限" % maximum, "tags": ["叠加", "增伤"], "stats": "每层 +%d%%  ·  持续 %s 秒" % [increment, _number(params.duration)], "description": "直接命中同一非建筑目标后，每层增伤 %d%%，最多 %d%%；%s 秒未命中清空。" % [increment, maximum, _number(params.duration)]})
		"archer":
			var penetration: int = roundi(float(params.armor_ignore) * 100.0)
			entry.merge({"icon": "bow", "badge": "%d%% 护甲穿透" % penetration, "tags": ["普攻", "穿透"], "stats": "每第 %d 次有效普攻触发" % int(params.hit_interval), "description": "对非建筑敌人每第 %d 次有效普攻忽略 %d%% 护甲；换目标保留计数。" % [int(params.hit_interval), penetration]})
		_:
			entry.id = "blood"
			entry.merge({"icon": "blood", "badge": "%d%% 已损生命" % roundi(float(params.heal_missing) * 100.0), "tags": ["回复", "普攻"], "stats": "普攻命中  ·  恢复生命", "description": "普攻对非建筑敌人造成生命伤害后，恢复已损生命的 %d%%。" % roundi(float(params.heal_missing) * 100.0)})
	return entry

static func _current(id: String) -> Dictionary:
	var skill: Dictionary = Combat.skill(id)
	var effect: Dictionary = skill.effects[0]
	var entry: Dictionary = {"id": id, "name": skill.name, "icon": id, "preview": false}
	match id:
		"whirlwind":
			entry.merge({"badge": "%d%% 攻击力" % roundi(float(effect.coefficient) * 100.0), "tags": ["范围", "爆发"], "stats": "半径 %s 码  ·  冷却 %s 秒" % [_number(skill.radius), _number(skill.cooldown)], "description": "对周围敌人造成一次伤害。"})
		"rage":
			entry.merge({"badge": "+%d%% 攻击力" % roundi(float(effect.amount) * 100.0), "tags": ["增益", "友军"], "stats": "持续 %s 秒  ·  冷却 %s 秒" % [_number(effect.duration), _number(skill.cooldown)], "description": "强化自身与周围 %s 码内的友军。" % _number(skill.radius)})
		"flying_kick":
			entry.merge({"badge": "%d%% 攻击力" % roundi(float(effect.coefficient) * 100.0), "tags": ["突进", "击退"], "stats": "最远 %s 码  ·  冷却 %s 秒" % [_number(skill.range), _number(skill.cooldown)], "description": "向前飞踢，命中敌人并击退。"})
	return entry

static func _number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value
