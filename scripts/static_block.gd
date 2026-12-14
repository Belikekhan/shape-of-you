extends StaticBody2D

@export var block_size: Vector2 = Vector2(200.0, 40.0)
@export var fill_color: Color = Color("#E4DFD4")
@export var top_color: Color = Color("#B5B0A3")
@export var border_color: Color = Color("#6D675C")

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _stone_tex: Texture2D


func _ready() -> void:
	_stone_tex = load("res://assets/art/platform_stone.png") as Texture2D
	var rect := RectangleShape2D.new()
	rect.size = block_size
	collision_shape.shape = rect
	queue_redraw()


func _draw() -> void:
	var half := block_size * 0.5
	var rect := Rect2(-half, block_size)

	# Soft clay drop shadow
	draw_rect(Rect2(-half + Vector2(6.0, 8.0), block_size), Color(0.14, 0.18, 0.25, 0.10), true)

	# Base sculpted clay body
	draw_rect(rect, fill_color, true)
	draw_rect(rect, Color(0.28, 0.25, 0.22, 0.22), false, 2.0)

	# Tile sculpted clay stone platform crust along the top surface (for floors/ledges)
	if _stone_tex != null and block_size.x >= 70.0 and block_size.y >= 28.0:
		var crust_h := minf(44.0, block_size.y)
		var seg_w := minf(260.0, block_size.x)
		var count := maxi(1, int(ceil(block_size.x / seg_w)))
		var tile_w := block_size.x / float(count)
		for i in range(count):
			var tx := -half.x + float(i) * tile_w
			draw_texture_rect(_stone_tex, Rect2(Vector2(tx, -half.y - 2.0), Vector2(tile_w, crust_h + 2.0)), false)
	else:
		draw_rect(Rect2(-half, Vector2(block_size.x, minf(8.0, block_size.y))), top_color, true)
		draw_rect(rect, border_color, false, 2.0)
