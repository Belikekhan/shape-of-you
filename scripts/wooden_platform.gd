extends StaticBody2D

@export var block_size: Vector2 = Vector2(200.0, 32.0)

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _tex: Texture2D


func _ready() -> void:
	add_to_group("wooden_platform")
	_tex = load("res://assets/art/platform_wood.png") as Texture2D
	var rect := RectangleShape2D.new()
	rect.size = block_size
	collision_shape.shape = rect
	queue_redraw()


func _draw() -> void:
	var half := block_size * 0.5
	# Soft drop shadow
	draw_rect(Rect2(-half + Vector2(5.0, 7.0), block_size), Color(0.14, 0.18, 0.25, 0.11), true)

	if _tex != null:
		if block_size.y > block_size.x:
			# Vertical wooden wall: rotate horizontal plank 90 degrees so wood grain stays crisp
			draw_set_transform(Vector2.ZERO, PI * 0.5)
			var rot_size := Vector2(block_size.y + 4.0, block_size.x + 6.0)
			draw_texture_rect(_tex, Rect2(-rot_size * 0.5, rot_size), false)
			draw_set_transform(Vector2.ZERO, 0.0)
		else:
			draw_texture_rect(_tex, Rect2(-half - Vector2(2.0, 2.0), block_size + Vector2(4.0, 4.0)), false)
	else:
		var rect := Rect2(-half, block_size)
		draw_rect(rect, Color("#B47944"), true)
		draw_rect(rect, Color("#5E3818"), false, 2.5)
