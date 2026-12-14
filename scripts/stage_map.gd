extends Control

signal stage_selected(stage_index: int)

const NODES: Array[Dictionary] = [
	{
		"pos": Vector2(115.0, 62.0),
		"title": "1. The Forge",
		"shape": "Sphere",
		"tex": "res://assets/art/steel_sphere.png",
		"accent": Color("#8D99AE"),
	},
	{
		"pos": Vector2(350.0, 44.0),
		"title": "2. Flooded Ruins",
		"shape": "Square",
		"tex": "res://assets/art/wood_square.png",
		"accent": Color("#B47944"),
	},
	{
		"pos": Vector2(585.0, 62.0),
		"title": "3. The Gauntlet",
		"shape": "Triangle",
		"tex": "res://assets/art/rubber_triangle.png",
		"accent": Color("#EC5053"),
	},
	{
		"pos": Vector2(585.0, 206.0),
		"title": "4. Glass Tower ↑",
		"shape": "Triangle",
		"tex": "res://assets/art/steel_triangle.png",
		"accent": Color("#5BA4CF"),
	},
	{
		"pos": Vector2(350.0, 188.0),
		"title": "5. Tilted Gravity ↘",
		"shape": "Sphere",
		"tex": "res://assets/art/rubber_sphere.png",
		"accent": Color("#E07A5F"),
	},
	{
		"pos": Vector2(115.0, 206.0),
		"title": "6. The Deep Drop ↓",
		"shape": "Square",
		"tex": "res://assets/art/wood_square.png",
		"accent": Color("#2A9D8F"),
	},
]

const HIT_RADIUS := 38.0

var _textures: Array[Texture2D] = []
var _node_scales: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
var _hovered_index: int = -1
var _elapsed: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(700.0, 286.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for n in NODES:
		var tex := load(n["tex"]) as Texture2D
		_textures.append(tex)
	mouse_exited.connect(func(): _set_hovered(-1))


func _process(delta: float) -> void:
	_elapsed += delta
	for i in range(NODES.size()):
		var target := 1.15 if i == _hovered_index else 1.0
		_node_scales[i] = lerpf(_node_scales[i], target, clampf(delta * 14.0, 0.0, 1.0))
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_hover(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_update_hover(event.position)
		if _hovered_index >= 0:
			var audio := get_node_or_null("/root/AudioManager")
			if audio and audio.has_method("play_sfx"):
				audio.play_sfx("ui_click")
			stage_selected.emit(_hovered_index)


func _update_hover(mouse_pos: Vector2) -> void:
	var best := -1
	for i in range(NODES.size()):
		var p: Vector2 = NODES[i]["pos"]
		if mouse_pos.distance_to(p) <= HIT_RADIUS:
			best = i
			break
	_set_hovered(best)


func _set_hovered(idx: int) -> void:
	if _hovered_index == idx:
		return
	_hovered_index = idx
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if idx >= 0 else Control.CURSOR_ARROW


func _sample_bezier(p0: Vector2, c0: Vector2, c1: Vector2, p1: Vector2, steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var u := 1.0 - t
		var pt := (u * u * u) * p0 + 3.0 * (u * u * t) * c0 + 3.0 * (u * t * t) * c1 + (t * t * t) * p1
		pts.append(pt)
	return pts


func _append_segment(target: PackedVector2Array, seg: PackedVector2Array) -> void:
	for j in range(1, seg.size()):
		target.append(seg[j])


func _draw() -> void:
	var p0: Vector2 = NODES[0]["pos"]
	var p1: Vector2 = NODES[1]["pos"]
	var p2: Vector2 = NODES[2]["pos"]
	var p3: Vector2 = NODES[3]["pos"]
	var p4: Vector2 = NODES[4]["pos"]
	var p5: Vector2 = NODES[5]["pos"]

	var full_path := _sample_bezier(p0, p0 + Vector2(80, -34), p1 + Vector2(-80, -16), p1, 20)
	_append_segment(full_path, _sample_bezier(p1, p1 + Vector2(80, -16), p2 + Vector2(-80, -34), p2, 20))
	_append_segment(full_path, _sample_bezier(p2, p2 + Vector2(96, 26), p3 + Vector2(96, -26), p3, 22))
	_append_segment(full_path, _sample_bezier(p3, p3 + Vector2(-80, 30), p4 + Vector2(80, 14), p4, 20))
	_append_segment(full_path, _sample_bezier(p4, p4 + Vector2(-80, 14), p5 + Vector2(80, 30), p5, 20))

	# Soft path drop shadow
	var shadow_path := PackedVector2Array()
	for pt in full_path:
		shadow_path.append(pt + Vector2(0.0, 4.0))
	draw_polyline(shadow_path, Color(0.15, 0.19, 0.26, 0.12), 13.0, true)

	# Outer slate border & warm pastel clay trail
	draw_polyline(full_path, Color("#6D675C"), 12.0, true)
	draw_polyline(full_path, Color("#EDE7DA"), 8.0, true)

	# Animated stepping-stone dots along the connecting line
	for k in range(2, full_path.size() - 2, 4):
		var dot_pulse := 0.5 + 0.5 * sin(_elapsed * 3.5 - float(k) * 0.45)
		draw_circle(full_path[k], 2.8 + 0.7 * dot_pulse, Color(0.55, 0.50, 0.43, 0.65))

	var font := ThemeDB.fallback_font
	for i in range(NODES.size()):
		var node: Dictionary = NODES[i]
		var center: Vector2 = node["pos"]
		var sc: float = _node_scales[i]
		var is_hover := (i == _hovered_index)
		var accent: Color = node["accent"]
		var bob := sin(_elapsed * 2.6 + float(i) * 1.2) * (2.5 if is_hover else 1.2)
		var c := center + Vector2(0.0, bob)

		draw_circle(center + Vector2(0.0, 5.0), 30.0 * sc, Color(0.14, 0.18, 0.25, 0.14))
		if is_hover:
			draw_circle(c, 35.0 * sc, Color(accent.r, accent.g, accent.b, 0.24))
		draw_circle(c, 29.0 * sc, Color("#FCFBF8"))
		draw_arc(c, 29.0 * sc, 0.0, TAU, 36, Color("#2D3748") if not is_hover else accent, 2.8, true)

		var tex: Texture2D = _textures[i] if i < _textures.size() else null
		if tex != null:
			var icon_sz := Vector2(38.0, 38.0) * sc
			draw_texture_rect(tex, Rect2(c - icon_sz * 0.5, icon_sz), false)

		var badge_pos := c + Vector2(20.0, -20.0) * sc
		draw_circle(badge_pos, 10.0, accent)
		draw_arc(badge_pos, 10.0, 0.0, TAU, 20, Color("#2D3748"), 1.8, true)
		draw_string(font, badge_pos + Vector2(-4.0, 4.5), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#FFFFFF"))

		var title_str: String = node["title"]
		var label_pos := center + Vector2(-80.0, 46.0)
		draw_string(font, label_pos, title_str, HORIZONTAL_ALIGNMENT_CENTER, 160.0, 13, Color("#1F2937"))
		var shape_sub: String = "(%s)" % String(node["shape"])
		draw_string(font, label_pos + Vector2(0.0, 15.0), shape_sub, HORIZONTAL_ALIGNMENT_CENTER, 160.0, 11, Color("#5A6577"))
