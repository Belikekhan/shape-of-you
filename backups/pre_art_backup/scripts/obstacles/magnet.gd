extends Area2D

const GameTypes := preload("res://scripts/enums.gd")
const MotionHelper := preload("res://scripts/motion_helper.gd")

@export var move_offset: Vector2 = Vector2.ZERO
@export var move_speed: float = 1.0
@export var pull_radius: float = 175.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _origin: Vector2
var _elapsed: float = 0.0
var _zone_offset := Vector2(0.0, 18.0)
var _steel_nearby: bool = false


func _ready() -> void:
	_origin = position
	var circle := CircleShape2D.new()
	circle.radius = pull_radius
	collision_shape.shape = circle
	collision_shape.position = _zone_offset
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if move_offset != Vector2.ZERO:
		position = MotionHelper.compute_oscillation_position(_origin, move_offset, move_speed, _elapsed)

	_steel_nearby = false
	for p in get_tree().get_nodes_in_group("player"):
		if p is Node2D and is_instance_valid(p):
			if p.get("current_material") == GameTypes.MaterialType.STEEL:
				if global_position.distance_to(p.global_position) <= pull_radius + 95.0:
					_steel_nearby = true
					break
	queue_redraw()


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
	var pulse := 0.5 + 0.5 * sin(_elapsed * 4.5)
	var active_boost := 1.0 if _steel_nearby else 0.0
	var field_col := Color(0.22, 0.52, 0.88)

	# Soft pull zone aura
	draw_circle(_zone_offset, pull_radius, Color(field_col.r, field_col.g, field_col.b, 0.08 + 0.05 * pulse + 0.05 * active_boost))
	draw_arc(_zone_offset, pull_radius, 0.0, TAU, 48, Color(field_col.r, field_col.g, field_col.b, 0.35 + 0.25 * active_boost), 2.0, true)

	var core := Vector2(0.0, 4.0)
	# Pulsing dotted field arcs when Steel is nearby (and subtle inward waves otherwise)
	var arc_count := 3 if _steel_nearby else 2
	for i in range(arc_count):
		var phase := fmod(_elapsed * (1.35 if _steel_nearby else 0.9) + float(i) / float(arc_count), 1.0)
		var r := lerpf(pull_radius * 0.90, 30.0, phase)
		var alpha := (1.0 - phase) * (0.78 if _steel_nearby else 0.32)
		if _steel_nearby:
			var dot_count := 22
			for d in range(dot_count):
				var a := (TAU * float(d)) / float(dot_count) + _elapsed * 0.9
				var pt := core + Vector2(cos(a), sin(a)) * r
				draw_circle(pt, 2.6 + 0.8 * pulse, Color(0.18, 0.62, 0.96, alpha))
		else:
			draw_arc(core, r, 0.0, TAU, 36, Color(field_col.r, field_col.g, field_col.b, alpha), 1.8, true)

	# Soft drop shadow under U-magnet
	draw_rect(Rect2(Vector2(-21, -14), Vector2(48, 42)), Color(0.14, 0.18, 0.25, 0.12), true)

	# U-shaped magnet body
	draw_rect(Rect2(Vector2(-24, -18), Vector2(48, 16)), Color("#E04F54"), true)
	draw_rect(Rect2(Vector2(-24, -2), Vector2(14, 22)), Color("#E04F54"), true)
	draw_rect(Rect2(Vector2(10, -2), Vector2(14, 22)), Color("#E04F54"), true)
	# Metallic pole tips
	draw_rect(Rect2(Vector2(-24, 14), Vector2(14, 10)), Color("#D8DFE8"), true)
	draw_rect(Rect2(Vector2(10, 14), Vector2(14, 10)), Color("#D8DFE8"), true)
	# Crisp dark-slate outline
	draw_rect(Rect2(Vector2(-24, -18), Vector2(48, 42)), Color("#2D3748"), false, 2.2)
