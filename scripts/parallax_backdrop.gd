extends ParallaxBackground


func _ready() -> void:
	layer = -20

	# Solid warm off-white base behind parallax
	var base_layer := ParallaxLayer.new()
	base_layer.motion_scale = Vector2.ZERO
	add_child(base_layer)

	var base_rect := ColorRect.new()
	base_rect.size = Vector2(1280.0, 720.0)
	base_rect.color = Color("#FAF8F2")
	base_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_layer.add_child(base_rect)

	# Claymation stage 1 background with mirrored horizontal seamless tiling
	var bg_tex := load("res://assets/art/bg_stage1.png") as Texture2D
	if bg_tex != null:
		var bg_layer := ParallaxLayer.new()
		bg_layer.motion_scale = Vector2(0.25, 0.0)
		bg_layer.motion_mirroring = Vector2(2560.0, 0.0)
		add_child(bg_layer)

		var tex_sz := bg_tex.get_size()
		var sx := 1280.0 / tex_sz.x
		var sy := 720.0 / tex_sz.y

		var s1 := Sprite2D.new()
		s1.texture = bg_tex
		s1.centered = false
		s1.position = Vector2(0.0, 0.0)
		s1.scale = Vector2(sx, sy)
		bg_layer.add_child(s1)

		var s2 := Sprite2D.new()
		s2.texture = bg_tex
		s2.centered = false
		s2.flip_h = true
		s2.position = Vector2(1280.0, 0.0)
		s2.scale = Vector2(sx, sy)
		bg_layer.add_child(s2)
