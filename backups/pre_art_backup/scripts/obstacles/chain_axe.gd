extends Node2D

@export var chain_length: float = 190.0
@export var swing_angle_deg: float = 55.0
@export var swing_speed: float = 2.0
@export var throw_velocity: Vector2 = Vector2(540.0, -560.0)

@onready var axe_head_area: Area2D = $AxeHeadArea
@onready var collision_shape: CollisionShape2D = $AxeHeadArea/CollisionShape2D

var _elapsed: float = 0.0
var _angle: float = 0.0


func _ready() -> void:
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
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 16, Color("#212529"), 2.5, true)

	var head_pos := Vector2(sin(_angle), cos(_angle)) * chain_length
	var dir := head_pos.normalized()
	var perp := dir.orthogonal()

	# Chain links from pivot to axe head
	var link_step := 16.0
	var num_links := maxi(2, int(chain_length / link_step))
	for i in range(num_links):
		var p0 := dir * (float(i) * link_step)
		var p1 := dir * minf(chain_length, float(i + 1) * link_step)
		var col := Color("#5C646D") if i % 2 == 0 else Color("#868E96")
		draw_line(p0, p1, col, 5.0, true)

	# Heavy curved Axe Blade at head_pos
	var blade_pts := PackedVector2Array([
		head_pos - dir * 12.0 - perp * 10.0,
		head_pos - dir * 6.0 + perp * 34.0,
		head_pos + dir * 24.0 + perp * 26.0,
		head_pos + dir * 28.0,
		head_pos + dir * 24.0 - perp * 26.0,
		head_pos - dir * 6.0 - perp * 34.0,
	])
	draw_colored_polygon(blade_pts, Color("#8D99AE"))
	var closed := PackedVector2Array(blade_pts)
	closed.append(blade_pts[0])
	draw_polyline(closed, Color("#2B2D42"), 2.5, true)

	# Sharp metallic edge highlight
	draw_polyline(PackedVector2Array([blade_pts[1], blade_pts[2], blade_pts[3], blade_pts[4], blade_pts[5]]), Color("#EDF2F4"), 2.2, true)
	draw_circle(head_pos, 7.0, Color("#343A40"))

	# Subtle throw-direction arrow near pivot
	var throw_dir := throw_velocity.normalized()
	var arrow_end := throw_dir * 34.0
	draw_line(Vector2.ZERO, arrow_end, Color("#E63946"), 2.2, true)
	draw_circle(arrow_end, 3.5, Color("#E63946"))
