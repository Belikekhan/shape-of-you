extends AnimatableBody2D

const MotionHelper := preload("res://scripts/motion_helper.gd")

@export var move_offset: Vector2 = Vector2.ZERO
@export var move_speed: float = 1.0
@export var platform_size: Vector2 = Vector2(140.0, 24.0)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _origin: Vector2
var _elapsed: float = 0.0


func _ready() -> void:
	sync_to_physics = true
	_origin = position
	var rect := RectangleShape2D.new()
	rect.size = platform_size
	collision_shape.shape = rect
	queue_redraw()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if move_offset != Vector2.ZERO:
		position = MotionHelper.compute_oscillation_position(_origin, move_offset, move_speed, _elapsed)


func _draw() -> void:
	var half := platform_size * 0.5
	var rect := Rect2(-half, platform_size)
	# Soft drop shadow
	draw_rect(Rect2(-half + Vector2(5.0, 7.0), platform_size), Color(0.14, 0.18, 0.25, 0.12), true)
	# Main platform
	draw_rect(rect, Color("#D6D1C5"), true)
	draw_rect(Rect2(-half, Vector2(platform_size.x, 6.0)), Color("#9BA5B4"), true)
	draw_rect(rect, Color("#2D3748"), false, 2.0)
