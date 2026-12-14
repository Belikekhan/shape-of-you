extends Area2D

const MotionHelper := preload("res://scripts/motion_helper.gd")

@export var move_offset: Vector2 = Vector2.ZERO
@export var move_speed: float = 1.0
@export var area_size: Vector2 = Vector2(96.0, 32.0)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _origin: Vector2
var _elapsed: float = 0.0


func _ready() -> void:
	_origin = position
	var rect := RectangleShape2D.new()
	rect.size = Vector2(maxf(12.0, area_size.x - 6.0), maxf(12.0, area_size.y - 4.0))
	collision_shape.shape = rect
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if move_offset != Vector2.ZERO:
		position = MotionHelper.compute_oscillation_position(_origin, move_offset, move_speed, _elapsed)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("enter_spikes"):
		body.enter_spikes(self)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method("exit_spikes"):
		body.exit_spikes(self)


func _draw() -> void:
	var half := area_size * 0.5
	var spike_w := 24.0
	var count := maxi(1, int(floor(area_size.x / spike_w)))
	var step := area_size.x / float(count)

	# Dark-slate mounting rail
	draw_rect(Rect2(Vector2(-half.x, half.y - 6.0), Vector2(area_size.x, 6.0)), Color("#2D3748"), true)

	for i in range(count):
		var x0 := -half.x + float(i) * step
		var x_mid := x0 + step * 0.5
		var x1 := x0 + step
		var tip := Vector2(x_mid, -half.y)
		var pts := PackedVector2Array([
			Vector2(x0 + 1.0, half.y - 3.0),
			tip,
			Vector2(x1 - 1.0, half.y - 3.0),
		])
		# Metallic silhouette + crisp metallic tip highlight
		draw_colored_polygon(pts, Color("#64748B"))
		var right_facet := PackedVector2Array([
			Vector2(x_mid, half.y - 3.0),
			tip,
			Vector2(x1 - 1.0, half.y - 3.0),
		])
		draw_colored_polygon(right_facet, Color("#475569"))
		var tip_cap := PackedVector2Array([
			tip.lerp(pts[0], 0.34),
			tip,
			tip.lerp(pts[2], 0.34),
		])
		draw_colored_polygon(tip_cap, Color("#E2E8F0"))
		draw_polyline(PackedVector2Array([pts[0], tip, pts[2]]), Color("#2D3748"), 2.0, true)
