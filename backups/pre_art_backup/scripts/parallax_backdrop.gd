extends ParallaxBackground

var _elapsed: float = 0.0
var _grid_drawer: Node2D
var _shapes_drawer: Node2D

const DRIFT_SHAPES: Array[Dictionary] = [
	{"pos": Vector2(140, 150), "kind": 0, "size": 44.0, "col": Color(0.50, 0.72, 0.88, 0.13), "phase": 0.2},
	{"pos": Vector2(460, 260), "kind": 1, "size": 52.0, "col": Color(0.92, 0.56, 0.52, 0.11), "phase": 1.4},
	{"pos": Vector2(820, 140), "kind": 2, "size": 48.0, "col": Color(0.76, 0.62, 0.44, 0.11), "phase": 2.6},
	{"pos": Vector2(1110, 310), "kind": 0, "size": 36.0, "col": Color(0.45, 0.78, 0.70, 0.12), "phase": 3.5},
	{"pos": Vector2(310, 440), "kind": 2, "size": 40.0, "col": Color(0.50, 0.72, 0.88, 0.10), "phase": 4.2},
	{"pos": Vector2(960, 470), "kind": 1, "size": 38.0, "col": Color(0.92, 0.56, 0.52, 0.10), "phase": 5.1},
]


func _ready() -> void:
	layer = -20

	# Base warm off-white vertical gradient (fixed to viewport)
	var sky_layer := ParallaxLayer.new()
	sky_layer.motion_scale = Vector2.ZERO
	add_child(sky_layer)

	var sky_rect := TextureRect.new()
	sky_rect.size = Vector2(1280.0, 720.0)
	sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color("#FCFBF7"), Color("#EFECE3")])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0.5, 0.0)
	grad_tex.fill_to = Vector2(0.5, 1.0)
	grad_tex.width = 64
	grad_tex.height = 64
	sky_rect.texture = grad_tex
	sky_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky_layer.add_child(sky_rect)

	# Faint geometric grid layer
	var grid_layer := ParallaxLayer.new()
	grid_layer.motion_scale = Vector2(0.18, 0.18)
	grid_layer.motion_mirroring = Vector2(640.0, 720.0)
	add_child(grid_layer)

	_grid_drawer = Node2D.new()
	_grid_drawer.draw.connect(_on_draw_grid)
	grid_layer.add_child(_grid_drawer)
	_grid_drawer.queue_redraw()

	# Soft drifting pastel shapes layer
	var shapes_layer := ParallaxLayer.new()
	shapes_layer.motion_scale = Vector2(0.34, 0.25)
	shapes_layer.motion_mirroring = Vector2(1280.0, 720.0)
	add_child(shapes_layer)

	_shapes_drawer = Node2D.new()
	_shapes_drawer.draw.connect(_on_draw_shapes)
	shapes_layer.add_child(_shapes_drawer)


func _process(delta: float) -> void:
	_elapsed += delta
	if _shapes_drawer:
		_shapes_drawer.queue_redraw()


func _on_draw_grid() -> void:
	var grid_col := Color(0.22, 0.27, 0.35, 0.055)
	var step := 64.0
	for x in range(0, 641, int(step)):
		_grid_drawer.draw_line(Vector2(float(x), 0.0), Vector2(float(x), 720.0), grid_col, 1.0)
	for y in range(0, 721, int(step)):
		_grid_drawer.draw_line(Vector2(0.0, float(y)), Vector2(640.0, float(y)), grid_col, 1.0)


func _on_draw_shapes() -> void:
	for s in DRIFT_SHAPES:
		var phase: float = s["phase"]
		var drift := Vector2(sin(_elapsed * 0.35 + phase) * 14.0, cos(_elapsed * 0.45 + phase) * 10.0)
		var pos: Vector2 = Vector2(s["pos"]) + drift
		var sz: float = s["size"]
		var col: Color = s["col"]
		var rot := _elapsed * 0.15 + phase

		match int(s["kind"]):
			0:
				_shapes_drawer.draw_circle(pos, sz * 0.5, col)
			1:
				var half := sz * 0.5
				var pts := PackedVector2Array([
					pos + Vector2(-half, -half).rotated(rot),
					pos + Vector2(half, -half).rotated(rot),
					pos + Vector2(half, half).rotated(rot),
					pos + Vector2(-half, half).rotated(rot),
				])
				_shapes_drawer.draw_colored_polygon(pts, col)
			2:
				var r := sz * 0.55
				var pts := PackedVector2Array([
					pos + Vector2(0.0, -r).rotated(rot),
					pos + Vector2(r * 0.88, r * 0.72).rotated(rot),
					pos + Vector2(-r * 0.88, r * 0.72).rotated(rot),
				])
				_shapes_drawer.draw_colored_polygon(pts, col)
