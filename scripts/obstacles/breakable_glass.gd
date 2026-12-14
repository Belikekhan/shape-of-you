extends StaticBody2D

@export var block_size: Vector2 = Vector2(200.0, 28.0)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var shatter_particles: CPUParticles2D = $ShatterParticles

var is_broken: bool = false
var _crack_flash: float = 0.0


func _ready() -> void:
	add_to_group("breakable_glass")
	var rect := RectangleShape2D.new()
	rect.size = block_size
	collision_shape.shape = rect
	queue_redraw()


func _process(delta: float) -> void:
	if _crack_flash > 0.0:
		_crack_flash = maxf(0.0, _crack_flash - delta)
		queue_redraw()


func shatter() -> void:
	if is_broken:
		return
	is_broken = true
	collision_shape.set_deferred("disabled", true)
	if shatter_particles:
		shatter_particles.emission_rect_extents = block_size * 0.45
		shatter_particles.restart()
		shatter_particles.emitting = true
	queue_redraw()


func bump_no_break() -> void:
	_crack_flash = 0.35
	queue_redraw()


func _draw() -> void:
	if is_broken:
		return

	var half := block_size * 0.5
	var rect := Rect2(-half, block_size)

	# Soft drop shadow
	draw_rect(Rect2(-half + Vector2(4.0, 6.0), block_size), Color(0.14, 0.18, 0.25, 0.10), true)

	# Translucent pastel sky-ice glass pane
	var glass_col := Color(0.70, 0.90, 0.98, 0.62)
	if _crack_flash > 0.0:
		glass_col = glass_col.lerp(Color(0.95, 0.99, 1.0, 0.85), _crack_flash / 0.35)
	draw_rect(rect, glass_col, true)

	# Glossy diagonal reflection streaks
	var streak_count := maxi(2, int(block_size.x / 55.0))
	for i in range(streak_count):
		var sx := lerpf(-half.x + 12.0, half.x - 16.0, float(i) / float(maxi(1, streak_count - 1)))
		var p0 := Vector2(sx, -half.y + 3.0)
		var p1 := Vector2(sx + minf(18.0, block_size.y * 0.6), half.y - 3.0)
		draw_line(p0, p1, Color(1.0, 1.0, 1.0, 0.65), 3.0, true)

	# Subtle fracture hints so player recognizes breakable glass
	draw_line(Vector2(-6.0, -half.y + 4.0), Vector2(2.0, 0.0), Color(0.22, 0.42, 0.56, 0.45), 1.5)
	draw_line(Vector2(2.0, 0.0), Vector2(-4.0, half.y - 4.0), Color(0.22, 0.42, 0.56, 0.45), 1.5)
	draw_line(Vector2(2.0, 0.0), Vector2(10.0, -2.0), Color(0.22, 0.42, 0.56, 0.45), 1.5)

	# Crisp dark-slate / steel-blue glass frame
	draw_rect(rect, Color("#3B6B88"), false, 2.5)
