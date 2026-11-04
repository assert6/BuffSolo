class_name LobbySkillCatalog
extends RefCounted
## Browse-only descriptions live outside combat definitions. A preview never changes loadout.

const Combat = preload("res://scripts/combat/battle_catalog.gd")

static func slot_items(slot: String) -> Array[Dictionary]:
	match slot:
		"passive":
			return [{"id": "blood", "name": "嗜血", "icon": "blood", "badge": "2% 已损生命", "tags": ["回复", "普攻"], "stats": "普攻命中  ·  恢复生命", "description": "普攻对非建筑敌人造成生命伤害后回血。", "preview": false}]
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

static func current_slot(slot: String) -> Dictionary:
	return slot_items(slot)[0]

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
