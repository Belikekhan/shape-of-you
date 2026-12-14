extends Area2D

const MotionHelper := preload("res://scripts/motion_helper.gd")

@export var move_offset: Vector2 = Vector2.ZERO
@export var move_speed: float = 1.0
@export var pull_radius: float = 175.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _origin: Vector2
var _elapsed: float = 0.0
var _zone_offset := Vector2(0.0, 18.0)
var _tex: Texture2D


func _ready() -> void:
	_origin = position
	_tex = load("res://assets/art/magnet.png") as Texture2D
	var circle := CircleShape2D.new()
	circle.radius = pull_radius
	collision_shape.shape = circle
	collision_shape.position = _zone_offset
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if move_offset != Vector2.ZERO:
		position = MotionHelper.compute_oscillation_position(_origin, move_offset, move_speed, _elapsed)


func get_core_point() -> Vector2:
	return global_position + Vector2(0.0, 4.0)


func get_hold_point() -> Vector2:
	return get_core_point()


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("enter_magnet"):
		body.enter_magnet(self)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method("exit_magnet"):
		body.exit_magnet(self)


func _draw() -> void:
	# Soft drop shadow + Claymation horseshoe magnet (magnetic field stays invisible)
	draw_circle(Vector2(3.0, 6.0), 24.0, Color(0.14, 0.18, 0.25, 0.12))
	if _tex != null:
		var tex_sz := _tex.get_size()
		var h := 54.0
		var w := h * (tex_sz.x / tex_sz.y)
		draw_texture_rect(_tex, Rect2(Vector2(-w * 0.5, -h * 0.5 + 3.0), Vector2(w, h)), false)
	else:
		draw_rect(Rect2(Vector2(-24, -18), Vector2(48, 42)), Color("#E04F54"), true)
