extends StaticBody2D

@export var block_size: Vector2 = Vector2(200.0, 32.0)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("wooden_platform")
	var rect := RectangleShape2D.new()
	rect.size = block_size
	collision_shape.shape = rect
	queue_redraw()


func _draw() -> void:
	var half := block_size * 0.5
	var rect := Rect2(-half, block_size)
	# Soft drop shadow
	draw_rect(Rect2(-half + Vector2(5.0, 7.0), block_size), Color(0.14, 0.18, 0.25, 0.11), true)
	# Warm wooden plank fill + darker slate/wood border
	draw_rect(rect, Color("#B47944"), true)
	draw_rect(Rect2(-half, Vector2(block_size.x, minf(6.0, block_size.y))), Color("#CF9760"), true)
	draw_rect(rect, Color("#5E3818"), false, 2.5)

	var step := 48.0
	var count := maxi(1, int(floor(block_size.x / step)))
	for i in range(1, count):
		var lx := -half.x + float(i) * (block_size.x / float(count))
		draw_line(Vector2(lx, -half.y + 3.0), Vector2(lx, half.y - 3.0), Color(0.37, 0.22, 0.09, 0.45), 1.5)
	draw_line(Vector2(-half.x + 8.0, 0.0), Vector2(half.x - 8.0, 0.0), Color(0.37, 0.22, 0.09, 0.35), 1.5)
