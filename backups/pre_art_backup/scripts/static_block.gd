extends StaticBody2D

@export var block_size: Vector2 = Vector2(200.0, 40.0)
@export var fill_color: Color = Color("#DEDAD0")
@export var top_color: Color = Color("#B5B0A3")
@export var border_color: Color = Color("#2D3748")

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var rect := RectangleShape2D.new()
	rect.size = block_size
	collision_shape.shape = rect
	queue_redraw()


func _draw() -> void:
	var half := block_size * 0.5
	var rect := Rect2(-half, block_size)
	# Soft drop shadow
	draw_rect(Rect2(-half + Vector2(6.0, 8.0), block_size), Color(0.14, 0.18, 0.25, 0.10), true)
	# Main block & crisp top trim
	draw_rect(rect, fill_color, true)
	draw_rect(Rect2(-half, Vector2(block_size.x, minf(8.0, block_size.y))), top_color, true)
	draw_rect(rect, border_color, false, 2.0)
