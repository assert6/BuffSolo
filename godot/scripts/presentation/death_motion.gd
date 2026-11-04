class_name DeathMotion
extends RefCounted
## Presentation only. The simulation has already removed targeting and collision.

const DURATION: float = 1.55

static func apply(body: Node3D, base: Transform3D, elapsed: float, clearance: float = 0.26) -> void:
	var fall: float = smoothstep(0.0, 0.65, elapsed)
	var sink: float = smoothstep(1.10, DURATION, elapsed)
	body.transform = base
	body.basis = base.basis * Basis(Vector3.RIGHT, PI * 0.5 * fall)
	body.position += Vector3.UP * (clearance * fall - (clearance + 0.55) * sink)
	body.visible = elapsed < DURATION
