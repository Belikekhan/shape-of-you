extends Area2D

@export var launch_velocity: Vector2 = Vector2(0.0, -900.0)
@export var pad_width: float = 68.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _spring_anim: float = 0.0
var _cooldown: float = 0.0


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(pad_width, 26.0)
	collision_shape.shape = rect
	collision_shape.position = Vector2(0.0, -13.0)
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if _spring_anim > 0.0:
		_spring_anim = maxf(0.0, _spring_anim - delta * 3.5)
		queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _cooldown > 0.0:
		return
	if body.has_method("launch_from_spring"):
		_cooldown = 0.22
		_spring_anim = 1.0
		body.launch_from_spring(launch_velocity)
		queue_redraw()


func _draw() -> void:
	var half_w := pad_width * 0.5
	var ext := sin(_spring_anim * PI) * 20.0
	var top_y := -22.0 - ext

	# Base plate
	draw_rect(Rect2(Vector2(-half_w, -6.0), Vector2(pad_width, 6.0)), Color("#495057"), true)

	# Coiled spring zigzag
	var coils := 4
	var prev := Vector2(-half_w * 0.45, -6.0)
	for i in range(1, coils + 1):
		var t := float(i) / float(coils)
		var sx := half_w * 0.45 * (1.0 if i % 2 == 1 else -1.0)
		var sy := lerpf(-6.0, top_y + 7.0, t)
		var curr := Vector2(sx, sy)
		draw_line(prev, curr, Color("#868E96"), 3.5, true)
		prev = curr

	# Top bouncy launch plate
	draw_rect(Rect2(Vector2(-half_w, top_y), Vector2(pad_width, 9.0)), Color("#FF6B35"), true)
	draw_rect(Rect2(Vector2(-half_w, top_y), Vector2(pad_width, 9.0)), Color("#9E2A0B"), false, 2.0)

	# Upward chevron hint
	var arrow_y := top_y - 8.0
	draw_polyline(PackedVector2Array([
		Vector2(-8.0, arrow_y),
		Vector2(0.0, arrow_y - 8.0),
		Vector2(8.0, arrow_y),
	]), Color("#FF6B35"), 2.5, true)
