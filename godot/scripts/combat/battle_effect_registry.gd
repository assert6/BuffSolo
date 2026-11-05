class_name BattleEffectRegistry
extends RefCounted
## New mechanics register an effect handler. Skills describe effects; cards only modify stats.
## UI and world orchestration never branch on a skill/card display name or identifier.

var handlers: Dictionary = {}

func _init() -> void:
	register("area_damage", _area_damage)
	register("attack_buff", _attack_buff)
	register("dash_damage", _dash_damage)
	register("blink", _blink)
	register("leap_control", _leap_control)
	register("stealth", _stealth)
	register("piercing_projectile", _piercing_projectile)
	register("chain_damage", _chain_damage)
	register("damage_zone", _damage_zone)
	register("cone_damage", _cone_damage)
	for effect_type: String in ["shield_buff", "skill_charge", "periodic_heal", "attack_speed_buff", "lifesteal_buff"]:
		register(effect_type, _status_buff)

func register(effect_type: String, handler: Callable) -> void:
	handlers[effect_type] = handler

func execute(world: RefCounted, context: Dictionary) -> void:
	for effect: Dictionary in context.definition.effects:
		var handler: Callable = handlers.get(effect.type, Callable())
		if handler.is_valid():
			handler.call(world, context, effect)

func _area_damage(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_area_effect(context, effect)

func _attack_buff(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_buff_effect(context, effect)

func _dash_damage(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_dash_effect(context, effect)

func _status_buff(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_status_effect(context, effect)

func _blink(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_blink_effect(context, effect)

func _leap_control(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_leap_effect(context, effect)

func _stealth(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_stealth_effect(context, effect)

func _piercing_projectile(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_projectile_effect(context, effect)

func _chain_damage(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_chain_effect(context, effect)

func _damage_zone(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_zone_effect(context, effect)

func _cone_damage(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	world.apply_cone_effect(context, effect)
