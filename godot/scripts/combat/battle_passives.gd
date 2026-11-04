class_name BattlePassives
extends RefCounted
## Profession behavior hooks; no skill IDs, presentation state, or global random draws.

var passive_id: String = ""
var params: Dictionary = {}
var quiet_time: float = 0.0
var shadow_ready: bool = false
var basic_hits: int = 0
var resonance: Dictionary = {}

func configure(definition: Dictionary) -> void:
	passive_id = definition.get("passive_id", "")
	params = definition.get("passive_params", {}).duplicate(true)
	reset()

func reset() -> void:
	quiet_time = 0.0
	shadow_ready = false
	basic_hits = 0
	resonance.clear()

func advance(delta: float) -> void:
	if passive_id == "shadow":
		quiet_time += delta
		if quiet_time + 0.000001 >= float(params.quiet_duration):
			shadow_ready = true
	if passive_id == "resonance":
		for id: int in resonance.keys():
			resonance[id].remaining = float(resonance[id].remaining) - delta
			if float(resonance[id].remaining) <= 0.000001:
				resonance.erase(id)

func force_basic_crit() -> bool:
	return passive_id == "shadow" and shadow_ready

func basic_armor_ignore(target: Dictionary) -> float:
	if passive_id == "piercing" and _eligible(target) and (basic_hits + 1) % int(params.hit_interval) == 0:
		return float(params.armor_ignore)
	return 0.0

func outgoing_bonus(target: Dictionary, context: Dictionary) -> float:
	if passive_id != "resonance" or not _eligible(target):
		return 0.0
	var state: Dictionary = resonance.get(int(target.id), {})
	if state.is_empty():
		return 0.0
	# All direct segments of one cast use its original stacks, independent of traversal.
	var hit_memory: Dictionary = context.get("passive_targets", {})
	var same_cast: bool = bool(context.get("direct", true)) and hit_memory.has(int(target.id))
	var stacks: int = int(hit_memory[int(target.id)]) if same_cast else int(state.get("stacks", 0))
	return stacks * float(params.bonus_per_stack)

func on_dealt_damage(target: Dictionary, life_damage: float, absorbed: float, context: Dictionary) -> float:
	if life_damage + absorbed <= 0.0 or int(target.get("team", 1)) != 1:
		return 0.0
	if passive_id == "shadow":
		quiet_time = 0.0
		if bool(context.get("basic", false)) and _eligible(target):
			shadow_ready = false
	if not _eligible(target):
		return 0.0
	if passive_id == "bloodthirst" and bool(context.get("basic", false)) and life_damage > 0.0:
		return float(params.heal_missing)
	if passive_id == "piercing" and bool(context.get("basic", false)):
		basic_hits = (basic_hits + 1) % int(params.hit_interval)
	if passive_id == "resonance" and bool(context.get("direct", true)):
		var id: int = int(target.id)
		var state: Dictionary = resonance.get(id, {"stacks": 0})
		if not context.has("passive_targets"):
			context["passive_targets"] = {}
		var hit_memory: Dictionary = context.passive_targets
		if not hit_memory.has(id):
			hit_memory[id] = int(state.stacks)
			state.stacks = mini(int(params.max_stacks), int(state.stacks) + 1)
		elif int(state.stacks) == 0:
			return 0.0
		state["remaining"] = float(params.duration)
		resonance[id] = state
	return 0.0

func on_received_damage(effective_damage: float) -> void:
	if effective_damage > 0.0 and passive_id == "shadow":
		quiet_time = 0.0

func snapshot() -> Dictionary:
	return {"id": passive_id, "shadow_ready": shadow_ready, "quiet_time": quiet_time, "basic_hits": basic_hits, "resonance": resonance.duplicate(true)}

func _eligible(target: Dictionary) -> bool:
	return target.get("kind", "") not in ["tower", "core"] and int(target.get("team", 1)) == 1
