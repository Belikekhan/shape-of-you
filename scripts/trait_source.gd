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
var _prop_tex: Texture2D


func _ready() -> void:
	var circle := CircleShape2D.new()
	circle.radius = interact_radius
	collision_shape.shape = circle
	collision_shape.position = Vector2(0.0, -34.0)

	var mat_key := GameTypes.material_name(trait_material).to_lower()
	_prop_tex = load("res://assets/art/source_%s.png" % mat_key) as Texture2D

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
		prompt_label.modulate = Color(1, 1, 1, 0.82)
	elif _player_matches_trait:
		prompt_label.text = "%s (Active)" % mat_name
		prompt_label.modulate = Color(1, 1, 1, 0.92)
	elif _is_absorbing:
		prompt_label.text = "Absorbing %s... %d%%" % [mat_name, int(_absorb_progress * 100.0)]
		prompt_label.modulate = Color(1, 1, 1, 1.0)
	else:
		prompt_label.text = "Hold [E]/[F] -> %s (2s)" % mat_name
		prompt_label.modulate = Color(1, 1, 1, 1.0)


func _draw() -> void:
	var colors := GameTypes.material_colors(trait_material)
	var mat_fill: Color = colors["fill"]
	var mat_accent: Color = colors["accent"]
	var center := Vector2(0.0, -38.0)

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

	# Soft ground shadow
	draw_circle(Vector2(3.0, -2.0), 22.0, Color(0.14, 0.18, 0.25, 0.12))

	# Draw Claymation prop texture anchored at (0, 0)
	if _prop_tex != null:
		var tex_sz := _prop_tex.get_size()
		var target_h := 96.0 if trait_material != GameTypes.MaterialType.RUBBER else 68.0
		var target_w := target_h * (tex_sz.x / tex_sz.y)
		var dst_rect := Rect2(Vector2(-target_w * 0.5, -target_h) + shake, Vector2(target_w, target_h))
		draw_texture_rect(_prop_tex, dst_rect, false)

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

		draw_arc(center, 46.0, -PI * 0.5, -PI * 0.5 + TAU * _absorb_progress, 36, mat_fill, 4.5, true)

	# Completion burst ring
	if _burst_timer > 0.0:
		var bt := 1.0 - (_burst_timer / 0.5)
		var br := lerpf(24.0, interact_radius * 1.25, bt)
		draw_arc(center, br, 0.0, TAU, 40, Color(mat_fill.r, mat_fill.g, mat_fill.b, 1.0 - bt), 4.0 * (1.0 - bt), true)
