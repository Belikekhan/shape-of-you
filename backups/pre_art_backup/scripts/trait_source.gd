extends Area2D

const GameTypes := preload("res://scripts/enums.gd")

@export var trait_material: GameTypes.MaterialType = GameTypes.MaterialType.WOOD
@export var interact_radius: float = 84.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var prompt_label: Label = $PromptLabel

var _elapsed: float = 0.0
var _player_in_range: bool = false
var _player_matches_trait: bool = false
var _is_absorbing: bool = false
var _absorb_progress: float = 0.0
var _absorb_target_global: Vector2 = Vector2.ZERO
var _burst_timer: float = 0.0


func _ready() -> void:
	var circle := CircleShape2D.new()
	circle.radius = interact_radius
	collision_shape.shape = circle
	collision_shape.position = Vector2(0.0, -34.0)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_update_prompt()
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _burst_timer > 0.0:
		_burst_timer = maxf(0.0, _burst_timer - delta)
	_update_prompt()
	queue_redraw()


func set_absorb_state(active: bool, progress: float, target_global: Vector2, matches_trait: bool = false) -> void:
	_is_absorbing = active
	_absorb_progress = clampf(progress, 0.0, 1.0)
	_absorb_target_global = target_global
	_player_matches_trait = matches_trait


func trigger_complete_burst() -> void:
	_burst_timer = 0.5
	_is_absorbing = false
	_absorb_progress = 0.0


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("enter_source"):
		_player_in_range = true
		body.enter_source(self)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method("exit_source"):
		_player_in_range = false
		_is_absorbing = false
		_absorb_progress = 0.0
		body.exit_source(self)


func _update_prompt() -> void:
	if not prompt_label:
		return
	var mat_name := GameTypes.material_name(trait_material)
	if not _player_in_range:
		prompt_label.text = mat_name
		prompt_label.modulate = Color(1, 1, 1, 0.78)
	elif _player_matches_trait:
		prompt_label.text = "%s (Active)" % mat_name
		prompt_label.modulate = Color(1, 1, 1, 0.9)
	elif _is_absorbing:
		prompt_label.text = "Absorbing %s... %d%%" % [mat_name, int(_absorb_progress * 100.0)]
		prompt_label.modulate = Color(1, 1, 1, 1.0)
	else:
		prompt_label.text = "Hold [E]/[F] -> %s (2s)" % mat_name
		prompt_label.modulate = Color(1, 1, 1, 1.0)


func _draw() -> void:
	var colors := GameTypes.material_colors(trait_material)
	var mat_fill: Color = colors["fill"]
	var mat_border: Color = colors["border"]
	var mat_accent: Color = colors["accent"]
	var center := Vector2(0.0, -34.0)

	# Interaction aura when player is in range or absorbing
	if _player_in_range or _burst_timer > 0.0:
		var pulse := 0.5 + 0.5 * sin(_elapsed * 5.0)
		var ring_alpha := 0.25 + 0.15 * pulse
		if _is_absorbing:
			ring_alpha = 0.45 + 0.2 * pulse
		draw_circle(center, interact_radius, Color(mat_fill.r, mat_fill.g, mat_fill.b, 0.07 + 0.05 * _absorb_progress))
		draw_arc(center, interact_radius, 0.0, TAU, 48, Color(mat_fill.r, mat_fill.g, mat_fill.b, ring_alpha), 2.0, true)

	# Subtle shake while absorbing
	var shake := Vector2.ZERO
	if _is_absorbing:
		shake = Vector2(sin(_elapsed * 38.0), cos(_elapsed * 31.0)) * (2.5 * _absorb_progress)

	# Draw prop by trait material
	match trait_material:
		GameTypes.MaterialType.WOOD:
			_draw_tree(shake, mat_fill, mat_border, mat_accent)
		GameTypes.MaterialType.STEEL:
			_draw_metal_pole(shake, mat_fill, mat_border, mat_accent)
		GameTypes.MaterialType.RUBBER:
			_draw_rubber_tire(shake, mat_fill, mat_border, mat_accent)

	# Energy stream particles flowing from prop to player during 2s absorption
	if _is_absorbing and _absorb_progress > 0.0:
		var target_local := to_local(_absorb_target_global)
		var orb_count := 8
		for i in range(orb_count):
			var t := fmod(_elapsed * 1.8 + float(i) / float(orb_count), 1.0)
			var arc_perp := (target_local - center).orthogonal().normalized()
			var wave := sin(t * PI) * 26.0 * (1.0 if i % 2 == 0 else -1.0)
			var pos := center.lerp(target_local, t) + arc_perp * wave
			var r := lerpf(6.5, 2.5, t) * (0.7 + 0.4 * _absorb_progress)
			draw_circle(pos, r + 2.0, Color(mat_accent.r, mat_accent.g, mat_accent.b, 0.35))
			draw_circle(pos, r, mat_fill)

		# Circular progress arc around prop center
		draw_arc(center, 44.0, -PI * 0.5, -PI * 0.5 + TAU * _absorb_progress, 36, mat_fill, 4.5, true)

	# Completion burst ring
	if _burst_timer > 0.0:
		var bt := 1.0 - (_burst_timer / 0.5)
		var br := lerpf(24.0, interact_radius * 1.25, bt)
		draw_arc(center, br, 0.0, TAU, 40, Color(mat_fill.r, mat_fill.g, mat_fill.b, 1.0 - bt), 4.0 * (1.0 - bt), true)


func _draw_tree(offset: Vector2, wood_fill: Color, wood_border: Color, wood_accent: Color) -> void:
	# Trunk
	var trunk := Rect2(Vector2(-10.0, -48.0) + offset, Vector2(20.0, 48.0))
	draw_rect(trunk, wood_fill, true)
	draw_rect(trunk, wood_border, false, 2.5)
	draw_line(Vector2(-3.0, -40.0) + offset, Vector2(-3.0, -8.0) + offset, wood_border, 1.5)
	draw_line(Vector2(4.0, -34.0) + offset, Vector2(4.0, -14.0) + offset, wood_accent, 1.5)

	# Layered leafy canopy with warm wood-amber highlights
	var sway := sin(_elapsed * 2.2) * 2.0
	draw_circle(Vector2(-18.0 + sway, -56.0) + offset, 22.0, Color("#498E47"))
	draw_circle(Vector2(18.0 + sway, -56.0) + offset, 22.0, Color("#498E47"))
	draw_circle(Vector2(0.0 + sway, -74.0) + offset, 26.0, Color("#5EA95B"))
	draw_arc(Vector2(0.0 + sway, -74.0) + offset, 26.0, 0.0, TAU, 24, Color("#2E602D"), 2.0, true)
	# Glowing amber wood sap core
	draw_circle(Vector2(0.0, -46.0) + offset, 6.0, wood_accent)


func _draw_metal_pole(offset: Vector2, steel_fill: Color, steel_border: Color, steel_accent: Color) -> void:
	# Base plate
	var base := Rect2(Vector2(-18.0, -10.0) + offset, Vector2(36.0, 10.0))
	draw_rect(base, steel_border, true)
	# Pole shaft
	var shaft := Rect2(Vector2(-8.0, -84.0) + offset, Vector2(16.0, 74.0))
	draw_rect(shaft, steel_fill, true)
	draw_rect(shaft, steel_border, false, 2.5)
	# Metallic shine & rivets
	draw_line(Vector2(-3.0, -78.0) + offset, Vector2(-3.0, -16.0) + offset, steel_accent, 2.5)
	draw_circle(Vector2(0.0, -86.0) + offset, 11.0, steel_fill)
	draw_arc(Vector2(0.0, -86.0) + offset, 11.0, 0.0, TAU, 20, steel_border, 2.5, true)
	draw_circle(Vector2(-3.0, -89.0) + offset, 3.5, steel_accent)


func _draw_rubber_tire(offset: Vector2, rubber_fill: Color, rubber_border: Color, rubber_accent: Color) -> void:
	var c := Vector2(0.0, -26.0) + offset
	# Outer vibrant coral-red rubber ring
	draw_circle(c, 26.0, rubber_fill)
	draw_arc(c, 26.0, 0.0, TAU, 32, rubber_border, 3.0, true)
	# Tread notches
	for i in range(8):
		var a := float(i) * (TAU / 8.0)
		var p0 := c + Vector2(cos(a), sin(a)) * 21.0
		var p1 := c + Vector2(cos(a), sin(a)) * 26.0
		draw_line(p0, p1, rubber_border, 2.5)
	# Inner rim
	draw_circle(c, 13.0, Color("#343A40"))
	draw_circle(c, 7.0, Color("#CED4DA"))
	draw_arc(c, 18.0, -2.2, -0.8, 10, rubber_accent, 2.5, true)
