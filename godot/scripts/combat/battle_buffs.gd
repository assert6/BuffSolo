class_name BattleBuffs
extends RefCounted
## Per-run statuses keyed by definition ID. Definitions and card modifiers stay immutable.

var active: Dictionary = {}

func clear() -> void:
	active.clear()

func apply(definition: Dictionary, effect: Dictionary, max_hp: float, shield_bonus: float) -> void:
	var id: String = str(definition.id)
	var duration: float = float(effect.duration)
	var state: Dictionary = {"id": id, "name": definition.name, "type": effect.type, "remaining": duration, "duration": duration, "amount": float(effect.amount)}
	match str(effect.type):
		"shield_buff":
			state.amount = max_hp * float(effect.amount) * (1.0 + shield_bonus)
			state["shield"] = state.amount
			state["shield_max"] = state.amount
		"skill_charge":
			state["charges"] = 1
			state["slot"] = effect.slot
		"periodic_heal":
			state.amount = max_hp * float(effect.amount)
			state["interval"] = float(effect.interval)
			state["next_tick"] = float(effect.interval)
			state["ticks_left"] = int(effect.ticks)
	# Recasting the same status refreshes/replaces its value; it never stacks charges.
	active[id] = state

func advance(delta: float) -> Dictionary:
	var healing: Array[Dictionary] = []
	var stats_changed: bool = false
	for id: String in active.keys():
		var state: Dictionary = active[id]
		if float(state.duration) < 0.0:
			continue
		var elapsed: float = minf(delta, maxf(0.0, float(state.remaining)))
		if state.type == "periodic_heal":
			state.next_tick = float(state.next_tick) - elapsed
			while float(state.next_tick) <= 0.000001 and int(state.ticks_left) > 0:
				healing.append({"id": id, "amount": state.amount})
				state.ticks_left = int(state.ticks_left) - 1
				state.next_tick = float(state.next_tick) + float(state.interval)
		state.remaining = maxf(0.0, float(state.remaining) - delta)
		if float(state.remaining) <= 0.000001:
			stats_changed = stats_changed or state.type == "attack_speed_buff"
			active.erase(id)
	return {"healing": healing, "stats_changed": stats_changed}

func consume_skill_charge(slot: String) -> float:
	var multiplier: float = 1.0
	for id: String in active.keys():
		var state: Dictionary = active[id]
		if state.type == "skill_charge" and state.slot == slot:
			multiplier *= float(state.amount)
			active.erase(id)
	return multiplier

func bonus(effect_type: String) -> float:
	var amount: float = 0.0
	for state: Dictionary in active.values():
		if state.type == effect_type:
			amount += float(state.amount)
	return amount

func healing_from_damage(life_damage: float) -> Array[Dictionary]:
	var healing: Array[Dictionary] = []
	for state: Dictionary in active.values():
		if state.type == "lifesteal_buff" and life_damage > 0.0:
			healing.append({"id": state.id, "amount": life_damage * float(state.amount)})
	return healing

func absorb(damage: float) -> float:
	var absorbed: float = 0.0
	var shields: Array[Dictionary] = []
	for state: Dictionary in active.values():
		if state.type == "shield_buff":
			shields.append(state)
	shields.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.remaining) < float(b.remaining))
	for shield: Dictionary in shields:
		var amount: float = minf(maxf(0.0, damage - absorbed), float(shield.shield))
		shield.shield = maxf(0.0, float(shield.shield) - amount)
		absorbed += amount
		if float(shield.shield) <= 0.0:
			active.erase(str(shield.id))
	return absorbed

func shield_total() -> float:
	var amount: float = 0.0
	for state: Dictionary in active.values():
		amount += float(state.get("shield", 0.0))
	return amount

func shield_capacity() -> float:
	var amount: float = 0.0
	for state: Dictionary in active.values():
		amount += float(state.get("shield_max", 0.0))
	return amount

func snapshot() -> Dictionary:
	return active.duplicate(true)
