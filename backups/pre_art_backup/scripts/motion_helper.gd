extends RefCounted

## Computes ping-pong oscillation position between origin and origin + move_offset.
static func compute_oscillation_position(origin: Vector2, move_offset: Vector2, move_speed: float, elapsed: float) -> Vector2:
	if move_offset == Vector2.ZERO or move_speed <= 0.0:
		return origin
	var t := 0.5 - 0.5 * cos(elapsed * move_speed * PI)
	return origin + move_offset * t
