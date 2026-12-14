extends Area2D

const MotionHelper := preload("res://scripts/motion_helper.gd")

@export var move_offset: Vector2 = Vector2.ZERO
@export var move_speed: float = 1.0
@export var area_size: Vector2 = Vector2(240.0, 110.0)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _origin: Vector2
var _elapsed: float = 0.0


func _ready() -> void:
	_origin = position
	var rect := RectangleShape2D.new()
	rect.size = area_size
	collision_shape.shape = rect
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if move_offset != Vector2.ZERO:
		position = MotionHelper.compute_oscillation_position(_origin, move_offset, move_speed, _elapsed)
	queue_redraw()


func get_surface_y() -> float:
	return global_position.y - area_size.y * 0.5


func get_bottom_y() -> float:
	return global_position.y + area_size.y * 0.5


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("enter_water"):
		body.enter_water(self)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method("exit_water"):
		body.exit_water(self)


func _draw() -> void:
	var half := area_size * 0.5
	# Translucent pastel sky-blue water gradient layers
	draw_rect(Rect2(-half, area_size), Color(0.28, 0.67, 0.94, 0.36), true)
	draw_rect(Rect2(Vector2(-half.x, -half.y * 0.15), Vector2(area_size.x, area_size.y * 0.575)), Color(0.18, 0.54, 0.86, 0.22), true)
	draw_rect(Rect2(Vector2(-half.x, half.y * 0.25), Vector2(area_size.x, area_size.y * 0.25)), Color(0.12, 0.42, 0.74, 0.22), true)

	# Gentle sine-wave surface ripple + bright foam crest
	var wave_pts := PackedVector2Array()
	var foam_pts := PackedVector2Array()
	var segments := maxi(10, int(area_size.x / 14.0))
	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var wx := lerpf(-half.x, half.x, t)
		var wy := -half.y + sin(_elapsed * 3.4 + wx * 0.055) * 2.8
		wave_pts.append(Vector2(wx, wy))
		foam_pts.append(Vector2(wx, wy - 2.0))

	draw_polyline(foam_pts, Color(0.92, 0.97, 1.0, 0.85), 2.0, true)
	draw_polyline(wave_pts, Color("#2589D8"), 3.0, true)
