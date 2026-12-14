extends Area2D

const MotionHelper := preload("res://scripts/motion_helper.gd")

@export var move_offset: Vector2 = Vector2.ZERO
@export var move_speed: float = 1.0
@export var area_size: Vector2 = Vector2(120.0, 44.0)
@export var pulse_enabled: bool = true
@export var pulse_period: float = 3.6
@export var pulse_phase_offset: float = 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _origin: Vector2
var _elapsed: float = 0.0
var _intensity: float = 0.5
var _fire_tex: Texture2D


func _ready() -> void:
	_origin = position
	_fire_tex = load("res://assets/art/fire.png") as Texture2D
	var rect := RectangleShape2D.new()
	rect.size = Vector2(maxf(12.0, area_size.x - 8.0), maxf(12.0, area_size.y - 6.0))
	collision_shape.shape = rect
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if move_offset != Vector2.ZERO:
		position = MotionHelper.compute_oscillation_position(_origin, move_offset, move_speed, _elapsed)

	if pulse_enabled and pulse_period > 0.0:
		var raw := 0.5 - 0.5 * cos((_elapsed + pulse_phase_offset) * TAU / pulse_period)
		_intensity = clampf((raw - 0.15) / 0.7, 0.0, 1.0)
	else:
		_intensity = 0.5

	var height_mult := lerpf(0.65, 1.70, _intensity)
	var active_h := maxf(14.0, (area_size.y - 6.0) * height_mult)
	var bottom_y := area_size.y * 0.5
	var rect := collision_shape.shape as RectangleShape2D
	if rect:
		rect.size = Vector2(maxf(12.0, area_size.x - 8.0), active_h)
		collision_shape.position = Vector2(0.0, bottom_y - active_h * 0.5)

	queue_redraw()


func get_burn_rate() -> float:
	return lerpf(0.75, 2.0, _intensity)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("enter_fire"):
		body.enter_fire(self)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method("exit_fire"):
		body.exit_fire(self)


func _draw() -> void:
	var half_w := area_size.x * 0.5
	var bottom_y := area_size.y * 0.5
	var current_h := area_size.y * lerpf(0.75, 1.75, _intensity)
	var top_y := bottom_y - current_h

	# Soft warm heat aura
	var glow_alpha := lerpf(0.14, 0.36, _intensity)
	draw_rect(Rect2(Vector2(-half_w, top_y - 4.0), Vector2(area_size.x, current_h + 4.0)), Color(1.0, 0.52, 0.15, glow_alpha), true)

	# Glowing ember base rail
	var base_col := Color("#D9480F").lerp(Color("#FF3B00"), _intensity)
	draw_rect(Rect2(Vector2(-half_w, bottom_y - 7.0), Vector2(area_size.x, 7.0)), base_col, true)

	if _fire_tex != null:
		var count := maxi(2, int(round(area_size.x / 52.0)))
		var step := area_size.x / float(count)
		for i in range(count):
			var fx := -half_w + float(i) * step
			var wobble := sin(_elapsed * (8.5 + 4.0 * _intensity) + float(i) * 1.9) * lerpf(3.0, 7.0, _intensity)
			var fh := current_h + wobble + 8.0
			var dst := Rect2(Vector2(fx - 4.0, bottom_y - fh + 2.0), Vector2(step + 8.0, fh))
			draw_texture_rect(_fire_tex, dst, false)
	else:
		draw_rect(Rect2(Vector2(-half_w, top_y), Vector2(area_size.x, current_h)), Color("#FF7B00"), true)

	# Rising ember sparks during high-intensity flares
	if _intensity > 0.5:
		for s in range(5):
			var sp_t := fmod(_elapsed * 1.9 + float(s) * 0.21, 1.0)
			var sx := lerpf(-half_w * 0.72, half_w * 0.72, fmod(float(s) * 0.37 + 0.15, 1.0)) + sin(_elapsed * 6.0 + float(s)) * 6.0
			var sy := lerpf(bottom_y - 10.0, top_y - 24.0, sp_t)
			draw_circle(Vector2(sx, sy), lerpf(3.4, 1.2, sp_t), Color(1.0, 0.78, 0.25, 1.0 - sp_t))
