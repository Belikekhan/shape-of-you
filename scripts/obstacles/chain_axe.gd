extends Node2D

@export var chain_length: float = 190.0
@export var swing_angle_deg: float = 55.0
@export var swing_speed: float = 2.0
@export var throw_velocity: Vector2 = Vector2(540.0, -560.0)

@onready var axe_head_area: Area2D = $AxeHeadArea
@onready var collision_shape: CollisionShape2D = $AxeHeadArea/CollisionShape2D

var _elapsed: float = 0.0
var _angle: float = 0.0
var _blade_tex: Texture2D


func _ready() -> void:
	_blade_tex = load("res://assets/art/axe_blade.png") as Texture2D
	var circle := CircleShape2D.new()
	circle.radius = 32.0
	collision_shape.shape = circle
	axe_head_area.body_entered.connect(_on_axe_body_entered)
	_update_axe_transform()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_angle = deg_to_rad(swing_angle_deg) * sin(_elapsed * swing_speed)
	_update_axe_transform()
	queue_redraw()


func _update_axe_transform() -> void:
	var head_pos := Vector2(sin(_angle), cos(_angle)) * chain_length
	axe_head_area.position = head_pos
	axe_head_area.rotation = -_angle


func get_axe_head_global_position() -> Vector2:
	return axe_head_area.global_position


func _on_axe_body_entered(body: Node2D) -> void:
	if body.has_method("on_hit_chain_axe"):
		body.on_hit_chain_axe(self)


func _draw() -> void:
	# Pivot bracket at ceiling
	draw_circle(Vector2.ZERO, 10.0, Color("#495057"))
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 16, Color("#2D3748"), 2.5, true)

	var head_pos := Vector2(sin(_angle), cos(_angle)) * chain_length
	var dir := head_pos.normalized()

	# Sculpted metal chain links
	var link_step := 16.0
	var num_links := maxi(2, int(chain_length / link_step))
	for i in range(num_links):
		var p0 := dir * (float(i) * link_step)
		var p1 := dir * minf(chain_length, float(i + 1) * link_step)
		var col := Color("#5C646D") if i % 2 == 0 else Color("#94A3B8")
		draw_line(p0, p1, col, 6.0, true)

	# Claymation double-headed axe blade rotated to match swing angle
	if _blade_tex != null:
		var tex_sz := _blade_tex.get_size()
		var bw := 88.0
		var bh := bw * (tex_sz.y / tex_sz.x)
		draw_set_transform(head_pos, -_angle)
		draw_texture_rect(_blade_tex, Rect2(Vector2(-bw * 0.5, -bh * 0.5), Vector2(bw, bh)), false)
		draw_set_transform(Vector2.ZERO, 0.0)
	else:
		draw_circle(head_pos, 26.0, Color("#8D99AE"))

	# Subtle throw-direction arrow near pivot
	var throw_dir := throw_velocity.normalized()
	var arrow_end := throw_dir * 34.0
	draw_line(Vector2.ZERO, arrow_end, Color("#E63946"), 2.4, true)
	draw_circle(arrow_end, 3.8, Color("#E63946"))
