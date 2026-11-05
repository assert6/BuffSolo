class_name LobbySkillCatalog
extends RefCounted
## Combat values drive equipped skill descriptions; future previews remain read-only.

const Combat = preload("res://scripts/combat/battle_catalog.gd")

static func slot_items(slot: String, profession_id: String = "warrior", loadout: Dictionary = {}) -> Array[Dictionary]:
	var items: Array[Dictionary] = _slot_items(slot, profession_id)
	# Lobby buff descriptions keep generic skill categories regardless of equipment.
	if slot == "buff":
		return items
	var skills: Dictionary = Combat.skills_for_loadout(Combat.sanitize_loadout(loadout))
	for item: Dictionary in items:
		item.description = Combat.format_description(str(item.get("description", "")), skills)
	return items

static func _slot_items(slot: String, profession_id: String) -> Array[Dictionary]:
	match slot:
		"passive":
			return [_passive(profession_id)]
		"buff":
			return [_current("rage"), _current("shield"), _current("empower"), _current("regeneration"), _current("rapid_strikes"), _current("bloodlust")]
		"mobility":
			return [_current("flying_kick"), _current("flash"), _current("shadow_step"), _current("leap_strike"), _current("shadow_veil")]
		_:
			return [_current("whirlwind"),
				_current("fireball"), _current("chain_lightning"), _current("plague"), _current("earth_slash")]

static func current_slot(slot: String, profession_id: String = "warrior", loadout: Dictionary = {}) -> Dictionary:
	var equipped: Dictionary = Combat.sanitize_loadout(loadout)
	var items: Array[Dictionary] = slot_items(slot, profession_id, equipped)
	for item: Dictionary in items:
		if item.id == equipped.get(slot, ""):
			return item
	return items[0]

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
			entry.merge({"icon": "bow", "badge": "%d%% 护甲穿透" % penetration, "tags": ["普攻", "穿透"], "stats": "每第 %d 次有效普攻触发" % int(params.hit_interval), "description": "对非建筑敌人每第 %d 次有效普攻忽略 %d%% 护甲。" % [int(params.hit_interval), penetration]})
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
			entry.merge({"badge": "%d%% 攻击力" % roundi(float(effect.coefficient) * 100.0), "tags": ["范围", "爆发"], "stats": "半径 %s 码  ·  冷却 %s 秒" % [_number(skill.radius), _number(skill.cooldown)], "description": "对周围敌人造成一次 %d%% 伤害。" % roundi(float(effect.coefficient) * 100.0)})
		"fireball":
			entry.merge({"badge": "首击 %d%%" % roundi(float(effect.coefficient) * 100.0), "tags": ["范围", "爆发"], "stats": "射程 %s 码  ·  冷却 %s 秒" % [_number(skill.range), _number(skill.cooldown)], "description": "直线穿透敌人，每穿透一次伤害降低 %d%%。" % roundi((1.0 - float(effect.falloff)) * 100.0)})
		"chain_lightning":
			entry.merge({"badge": "首击 %d%%" % roundi(float(effect.coefficient) * 100.0), "tags": ["范围", "爆发"], "stats": "射程 %s 码  ·  冷却 %s 秒" % [_number(skill.range), _number(skill.cooldown)], "description": "%s 码内弹射最多 %d 个不同敌人，后续为 %d%% 攻击力。" % [_number(skill.radius), int(effect.bounces), roundi(float(effect.bounce_coefficient) * 100.0)]})
		"plague":
			entry.merge({"badge": "合计 %d%%" % roundi(float(effect.coefficient) * int(effect.ticks) * 100.0), "tags": ["范围", "持续"], "stats": "半径 %s 码  ·  冷却 %s 秒" % [_number(skill.radius), _number(skill.cooldown)], "description": " %s 码内区域，%s 秒内 %d 次 %d%% 伤害，减速 %d%%。" % [_number(skill.range), _number(effect.duration), int(effect.ticks), roundi(float(effect.coefficient) * 100.0), roundi(float(effect.slow) * 100.0)]})
		"earth_slash":
			entry.merge({"badge": "%d%% 攻击力" % roundi(float(effect.coefficient) * 100.0), "tags": ["范围", "爆发"], "stats": "前方 %s 码  ·  冷却 %s 秒" % [_number(skill.radius), _number(skill.cooldown)], "description": "%s° 扇形造成 %d%% 伤害，眩晕 %s 秒。" % [_number(skill.angle), roundi(float(effect.coefficient) * 100.0), _number(effect.stun)]})
		"rage":
			entry.merge({"badge": "+%d%% 攻击力" % roundi(float(effect.amount) * 100.0), "tags": ["增益", "友军"], "stats": "持续 %s 秒  ·  冷却 %s 秒" % [_number(effect.duration), _number(skill.cooldown)], "description": "强化自身与周围 %s 码内的友军 %d%% 攻击力。" % [_number(skill.radius), roundi(float(effect.amount) * 100.0)]})
		"shield":
			entry.merge({"badge": "%d%% 生命" % roundi(float(effect.amount) * 100.0), "tags": ["护盾", "自身"], "stats": "持续 %s 秒  ·  冷却 %s 秒" % [_number(effect.duration), _number(skill.cooldown)], "description": "获得最大生命 %d%% 的护盾，持续 %s 秒。" % [roundi(float(effect.amount) * 100.0), _number(effect.duration)]})
		"empower":
			var increase: int = roundi((float(effect.amount) - 1.0) * 100.0)
			entry.merge({"badge": "+%d%% 伤害" % increase, "tags": ["强化", "一次"], "stats": "一次  ·  冷却 %s 秒" % _number(skill.cooldown), "description": "下一次伤害技能伤害提高 %d%%。" % increase})
		"regeneration":
			var total: float = float(effect.amount) * int(effect.ticks)
			entry.merge({"badge": "%d%% 生命" % roundi(total * 100.0), "tags": ["回复", "持续"], "stats": "持续 %s 秒  ·  冷却 %s 秒" % [_number(effect.duration), _number(skill.cooldown)], "description": "每秒恢复最大生命 %s%%，持续 %s 秒。。" % [_number(float(effect.amount) * 100.0), _number(effect.duration)]})
		"rapid_strikes":
			entry.merge({"badge": "+%d%% 攻速" % roundi(float(effect.amount) * 100.0), "tags": ["普攻", "加速"], "stats": "持续 %s 秒  ·  冷却 %s 秒" % [_number(effect.duration), _number(skill.cooldown)], "description": "攻速加成提高 %d%%，持续 %s 秒。" % [roundi(float(effect.amount) * 100.0), _number(effect.duration)]})
		"bloodlust":
			entry.merge({"badge": "%d%% 吸血" % roundi(float(effect.amount) * 100.0), "tags": ["伤害", "回复"], "stats": "持续 %s 秒  ·  冷却 %s 秒" % [_number(effect.duration), _number(skill.cooldown)], "description": "造成伤害时恢复伤害 %d%% 的生命，持续 %s 秒。" % [roundi(float(effect.amount) * 100.0), _number(effect.duration)]})
		"flying_kick":
			entry.merge({"badge": "%d%% 攻击力" % roundi(float(effect.coefficient) * 100.0), "tags": ["突进", "击退"], "stats": "最远 %s 码  ·  冷却 %s 秒" % [_number(skill.range), _number(skill.cooldown)], "description": "向前飞踢，命中敌人并击退。"})
		"flash":
			entry.merge({"badge": "瞬间位移", "tags": ["机动", "瞬移"], "stats": "最远 %s 码  ·  冷却 %s 秒" % [_number(skill.range), _number(skill.cooldown)], "description": "向前瞬移 %s 码，可拖动选择方向。" % _number(skill.range)})
		"shadow_step":
			entry.merge({"badge": "%s 秒内返回" % _number(effect.return_window), "tags": ["瞬移", "二段"], "stats": "最远 %s 码  ·  冷却 %s 秒" % [_number(skill.range), _number(skill.cooldown)], "description": "向前瞬移 %s 码，%s 秒内再按返回原位；首段开始冷却。" % [_number(skill.range), _number(effect.return_window)]})
		"leap_strike":
			entry.merge({"badge": "眩晕 %s 秒" % _number(effect.stun), "tags": ["跃进", "控制"], "stats": "前跳 %s 码  ·  冷却 %s 秒" % [_number(skill.range), _number(skill.cooldown)], "description": "%s 秒后落地，眩晕周围 %s 码敌人 %s 秒，不造成伤害。" % [_number(effect.duration), _number(skill.radius), _number(effect.stun)]})
		"shadow_veil":
			var duration: float = float(skill.effects[1].duration)
			entry.merge({"badge": "隐身 %s 秒" % _number(duration), "tags": ["后撤", "隐身"], "stats": "后撤 %s 码  ·  冷却 %s 秒" % [_number(skill.range), _number(skill.cooldown)], "description": "后撤 %s 码并隐身 %s 秒；攻击、施法或受伤会解除。" % [_number(skill.range), _number(duration)]})
	return entry

static func _number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else ("%.2f" % value).trim_suffix("0")
