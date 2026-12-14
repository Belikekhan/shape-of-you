extends Area2D

@export var launch_velocity: Vector2 = Vector2(0.0, -900.0)
@export var pad_width: float = 68.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _spring_anim: float = 0.0
var _cooldown: float = 0.0
var _tex: Texture2D


func _ready() -> void:
	_tex = load("res://assets/art/spring_pad.png") as Texture2D
	var rect := RectangleShape2D.new()
	rect.size = Vector2(pad_width, 28.0)
	collision_shape.shape = rect
	collision_shape.position = Vector2(0.0, -14.0)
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
	var stretch := 1.0 + sin(_spring_anim * PI) * 0.45
	var base_h := 44.0 * stretch

	# Soft ground shadow
	draw_rect(Rect2(Vector2(-half_w + 4.0, -4.0), Vector2(pad_width, 6.0)), Color(0.14, 0.18, 0.25, 0.14), true)

	if _tex != null:
		draw_texture_rect(_tex, Rect2(Vector2(-half_w, -base_h + 2.0), Vector2(pad_width, base_h)), false)
	else:
		draw_rect(Rect2(Vector2(-half_w, -base_h), Vector2(pad_width, base_h)), Color("#FF6B35"), true)

	# Upward chevron hint
	var arrow_y := -base_h - 6.0
	draw_polyline(PackedVector2Array([
		Vector2(-8.0, arrow_y),
		Vector2(0.0, arrow_y - 8.0),
		Vector2(8.0, arrow_y),
	]), Color("#FF6B35"), 2.5, true)
