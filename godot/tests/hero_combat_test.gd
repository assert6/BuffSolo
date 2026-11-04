extends SceneTree

var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	for style: String in ["fresh_adventure", "dark_epic"]:
		var hero: HeroView = HeroView.new()
		root.add_child(hero)
		hero.set_process(false)
		hero.set_style(style)
		hero.reset_pose()
		var rig: Node3D = hero._kaykit if style == "fresh_adventure" else hero._crimson
		var skeleton: Skeleton3D = rig.skeleton
		var arm: int = skeleton.find_bone("upperarm.r" if style == "fresh_adventure" else "RBicep")
		var hand: int = skeleton.find_bone("handslot.r" if style == "fresh_adventure" else "RHand")
		var weapon: int = skeleton.find_bone("handslot.r" if style == "fresh_adventure" else "bone")
		var leg: int = skeleton.find_bone("upperleg.r" if style == "fresh_adventure" else "RThigh")
		var original_arm: Transform3D = skeleton.get_bone_global_pose(arm)
		var original_weapon: Transform3D = skeleton.get_bone_global_pose(weapon)
		var original_leg: Transform3D = skeleton.get_bone_pose(leg)
		var original_root: Transform3D = hero.transform
		
		hero.play_combat({"kind": "attack_start", "visual": "sword", "direction": Vector2.RIGHT, "duration": 0.3})
		hero._process(0.18)
		check(not skeleton.get_bone_global_pose(arm).basis.is_equal_approx(original_arm.basis), style + " windup must move sword arm")
		check(not skeleton.get_bone_global_pose(weapon).origin.is_equal_approx(original_weapon.origin), style + " sword must travel with windup")
		var windup_weapon: Transform3D = skeleton.get_bone_global_pose(weapon)
		var sampled_base: Array[Transform3D] = rig._combat_base.duplicate()
		hero.play_combat({"kind": "action_cancel"})
		for bone: int in range(skeleton.get_bone_count()):
			check(skeleton.get_bone_pose(bone).is_equal_approx(sampled_base[bone]), style + " cancel leaked bone pose " + skeleton.get_bone_name(bone))
		hero.play_combat({"kind": "attack", "visual": "sword", "direction": Vector2.RIGHT, "duration": 0.3})
		hero._process(0.12)
		check(skeleton.get_bone_global_pose(weapon).origin.distance_to(windup_weapon.origin) > (0.1 if style == "fresh_adventure" else 0.02), style + " swing did not sweep the weapon")
		if style == "dark_epic":
			var current_grip: Transform3D = skeleton.get_bone_global_pose(hand).affine_inverse() * skeleton.get_bone_global_pose(weapon)
			var sampled_grip: Transform3D = rig._combat_global[hand].affine_inverse() * rig._combat_global[weapon]
			check(current_grip.origin.distance_to(sampled_grip.origin) < 0.00001 and current_grip.basis.is_equal_approx(sampled_grip.basis), "Detached Crimson sword must stay in the hand")
		hero._process(0.3)
		check(hero._combat_visual.is_empty() and rig._combat_base.is_empty(), style + " swing did not recover")
		hero.play_combat({"kind": "cast", "visual": "whirlwind", "duration": 0.5})
		hero._process(0.25)
		check(absf(angle_difference(hero._facing_yaw, hero._body.rotation.y)) > 2.0, style + " whirlwind lacks body rotation")
		check(not skeleton.get_bone_global_pose(arm).basis.is_equal_approx(original_arm.basis), style + " whirlwind lacks extended sword arm")
		hero.play_combat({"kind": "cast", "visual": "flying_kick", "duration": 0.4, "start_position": Vector2(-4, 0), "position": Vector2.ZERO})
		hero._process(0.06)
		check(hero._body.position.x < -2.5 and hero._body.position.x > -4.0, style + " kick should visibly traverse the accepted dash path")
		hero._process(0.14)
		check(hero._body.position.y > 0.2, style + " kick lacks visible leap")
		check(not skeleton.get_bone_pose(leg).basis.is_equal_approx(original_leg.basis), style + " kick must extend a real leg")
		check(hero.transform.is_equal_approx(original_root), style + " presentation changed simulation position")
		var frozen_leg: Transform3D = skeleton.get_bone_pose(leg)
		var frozen_time: float = hero._combat_time
		paused = true
		hero._process(0.2)
		check(skeleton.get_bone_pose(leg).is_equal_approx(frozen_leg) and hero._combat_time == frozen_time, style + " pause did not freeze combat pose")
		paused = false
		hero.reset_pose()
		check(hero._body.position.is_zero_approx() and hero._combat_visual.is_empty(), style + " reset left action transform")
		check(skeleton.get_bone_pose(leg).is_equal_approx(original_leg), style + " reset did not restore baseline legs")
		for cycle: int in range(30):
			hero.play_combat({"kind": "cast", "visual": "rage", "duration": 0.4})
			hero._process(0.2)
			hero.cancel_combat()
			hero.reset_pose()
		check(skeleton.get_bone_global_pose(weapon).is_equal_approx(original_weapon), style + " repeated casts accumulated weapon drift")
		hero.queue_free()
		await process_frame
	print("HERO COMBAT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
