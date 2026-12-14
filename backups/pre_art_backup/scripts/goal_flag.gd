extends Area2D

signal goal_reached

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var goal_particles: CPUParticles2D = $GoalParticles

var _elapsed: float = 0.0
var _triggered: bool = false


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44.0, 76.0)
	collision_shape.shape = rect
	collision_shape.position = Vector2(0.0, -38.0)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _triggered:
		return
	if body.is_in_group("player"):
		_triggered = true
		if goal_particles:
			goal_particles.restart()
			goal_particles.emitting = true
		goal_reached.emit()


func _draw() -> void:
	# Soft ground shadow
	draw_circle(Vector2(3.0, 0.0), 10.0, Color(0.14, 0.18, 0.25, 0.14))
	# Flagpole
	draw_rect(Rect2(Vector2(-3, -76), Vector2(6, 76)), Color("#2D3748"), true)
	draw_circle(Vector2(0, -78), 5.5, Color("#F4A261"))
	draw_arc(Vector2(0, -78), 5.5, 0.0, TAU, 14, Color("#2D3748"), 1.8, true)

	# Waving pennant flag
	var wave := sin(_elapsed * 5.0) * 4.0
	var flag_pts := PackedVector2Array([
		Vector2(3, -72),
		Vector2(44, -61 + wave),
		Vector2(3, -46),
	])
	draw_colored_polygon(flag_pts, Color("#2A9D8F"))
	draw_polyline(PackedVector2Array([flag_pts[0], flag_pts[1], flag_pts[2], flag_pts[0]]), Color("#2D3748"), 2.0, true)
