extends "res://scripts/combat/pve_battle.gd"
## Pre-optimization scans retained only as an independent regression oracle.

func _begin_unit_queries() -> void:
	pass

func _end_unit_queries() -> void:
	pass

func _unit_target(unit: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_distance: float = INF
	var minion: bool = unit.kind in ["melee", "ranged"]
	# Minions compare all attackable enemies by distance, including buildings.
	# Towers still prefer in-range minions; Bosses still target mobile units.
	for candidate: Dictionary in units:
		if int(candidate.team) == int(unit.team) or float(candidate.hp) <= 0.0 or bool(candidate.get("invulnerable", false)) or _protected(candidate):
			continue
		if not minion and candidate.kind in ["tower", "core"]:
			continue
		var distance: float = unit.position.distance_to(candidate.position)
		if unit.kind == "tower" and distance > float(unit.range) + float(candidate.radius):
			continue
		if distance < best_distance:
			best = candidate
			best_distance = distance
	if int(unit.team) == 1 and hero_hp > 0.0 and _stealth_left <= 0.0:
		var distance: float = unit.position.distance_to(hero_position)
		if distance < best_distance and (unit.kind != "tower" or best.is_empty()) and (unit.kind != "tower" or distance <= float(unit.range) + 0.4):
			best = {"id": 0, "position": hero_position, "radius": 0.4, "hp": hero_hp}
	return best


func _separate_units() -> void:
	for index: int in range(units.size()):
		var unit: Dictionary = units[index]
		if float(unit.hp) <= 0.0 or unit.kind in ["tower", "core"]:
			continue
		for other_index: int in range(index + 1, units.size()):
			var other: Dictionary = units[other_index]
			if float(other.hp) <= 0.0 or other.kind in ["tower", "core"]:
				continue
			var gap: float = float(unit.radius) + float(other.radius)
			var away: Vector2 = unit.position - other.position
			if away.length_squared() >= gap * gap:
				continue
			var normal: Vector2 = away.normalized() if away.length_squared() > 0.00001 else Vector2.UP
			var push: Vector2 = normal * (gap - away.length()) * 0.5
			if unit.kind != "boss":
				unit.position = _clamp_point(unit.position + push, float(unit.radius))
			if other.kind != "boss":
				other.position = _clamp_point(other.position - push, float(other.radius))
	# Ordinary troops yield to player-controlled movement. Only the Boss keeps a
	# solid body: crowd separation must not move the hero or cancel walking inertia.
	for unit: Dictionary in units:
		if unit.kind == "boss" and float(unit.hp) > 0.0 and hero_hp > 0.0 and protection_left <= 0.0 and _mobility_state.is_empty():
			var away: Vector2 = hero_position - unit.position
			var gap: float = 0.4 + float(unit.radius)
			if away.length_squared() < gap * gap:
				var normal: Vector2 = away.normalized() if away.length_squared() > 0.00001 else Vector2.UP
				hero_position = _clamp_point(unit.position + normal * gap, 0.4)
				_motion_request = {"position": hero_position, "respawn": false}
	# Dynamic separation must never push a character back into a solid building.
	if hero_hp > 0.0:
		var corrected: Vector2 = _project_out_of_buildings(hero_position, 0.4)
		if not corrected.is_equal_approx(hero_position):
			hero_position = corrected
			_motion_request = {"position": hero_position, "respawn": false}
	for unit: Dictionary in units:
		if float(unit.hp) > 0.0 and unit.kind in ["melee", "ranged"]:
			unit.position = _project_out_of_buildings(unit.position, float(unit.radius))
			if hero_hp > 0.0 and protection_left <= 0.0 and _mobility_state.is_empty():
				unit.position = _project_minion_from_hero(unit.position, float(unit.radius), int(unit.id))

