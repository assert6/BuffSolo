class_name BattleEffectRegistry
extends RefCounted
## New mechanics register an effect handler. Skills describe effects; cards only modify stats.
## UI and world orchestration never branch on a skill/card display name or identifier.

var handlers: Dictionary = {}

func _init() -> void:
	register("area_damage", _area_damage)
	register("attack_buff", _attack_buff)
	register("dash_damage", _dash_damage)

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
