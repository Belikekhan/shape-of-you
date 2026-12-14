extends StaticBody2D

@export var platform_size: Vector2 = Vector2(360.0, 34.0)
@export var slope_angle_deg: float = 20.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _tex: Texture2D


func _ready() -> void:
	add_to_group("slope_platform")
	_tex = load("res://assets/art/platform_moving.png") as Texture2D
	rotation_degrees = slope_angle_deg
	var rect := RectangleShape2D.new()
	rect.size = platform_size
	collision_shape.shape = rect
	queue_redraw()


func _draw() -> void:
	var half := platform_size * 0.5
	var rect := Rect2(-half, platform_size)
	# Soft shadow
	draw_rect(Rect2(-half + Vector2(4.0, 7.0), platform_size), Color(0.14, 0.18, 0.25, 0.12), true)

	if _tex != null:
		var count := maxi(1, int(ceil(platform_size.x / 180.0)))
		var seg_w := platform_size.x / float(count)
		for i in range(count):
			var sx := -half.x + float(i) * seg_w
			draw_texture_rect(_tex, Rect2(Vector2(sx, -half.y - 2.0), Vector2(seg_w, platform_size.y + 4.0)), false)
	else:
		draw_rect(rect, Color("#C6CDD6"), true)
		draw_rect(rect, Color("#2D3748"), false, 2.0)

	# Subtle directional slope chevrons
	var dir := 1.0 if slope_angle_deg >= 0.0 else -1.0
	var chev_count := maxi(2, int(platform_size.x / 110.0))
	for c in range(chev_count):
		var cx := lerpf(-half.x + 48.0, half.x - 48.0, float(c) / float(maxi(1, chev_count - 1)))
		draw_polyline(PackedVector2Array([
			Vector2(cx - dir * 6.0, -5.0),
			Vector2(cx + dir * 6.0, 0.0),
			Vector2(cx - dir * 6.0, 5.0),
		]), Color(0.18, 0.22, 0.30, 0.45), 2.2, true)
