extends CharacterBody2D

const GameTypes := preload("res://scripts/enums.gd")

signal state_changed(shape: GameTypes.Shape, material_type: GameTypes.MaterialType)
signal material_absorbed(material_type: GameTypes.MaterialType)
signal status_notice(message: String)
signal died(reason: String)

const BURN_DURATION := 2.5
const ABSORB_DURATION := 2.0
const BASE_GRAVITY := 1180.0
const BASE_SPEED := 295.0
const BASE_ACCEL := 1950.0
const BASE_FRICTION := 2000.0
const BASE_JUMP := -545.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER_TIME := 0.10

@export var current_shape: GameTypes.Shape = GameTypes.Shape.SPHERE
@export var current_material: GameTypes.MaterialType = GameTypes.MaterialType.STEEL

@onready var visual_pivot: Node2D = $VisualPivot
@onready var visual_sprite: Sprite2D = $VisualPivot/VisualSprite
@onready var visual_polygon: Polygon2D = $VisualPivot/VisualPolygon
@onready var visual_overlay: Node2D = $VisualPivot/VisualOverlay
@onready var hud_overlay: Node2D = $HudOverlay
@onready var dust_particles: CPUParticles2D = $DustParticles
@onready var burn_particles: CPUParticles2D = $BurnParticles
@onready var splash_particles: CPUParticles2D = $SplashParticles
@onready var death_particles: CPUParticles2D = $DeathParticles
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var camera: Camera2D = $Camera2D

var burn_timer: float = 0.0
var drown_timer: float = 0.0
var absorb_timer: float = 0.0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var magnet_release_timer: float = 0.0
var spike_knockback_cooldown: float = 0.0
var _stick_cooldown: float = 0.0
var _axe_cooldown: float = 0.0
var _electric_cooldown: float = 0.0

var is_floating: bool = false
var is_magnet_held: bool = false
var is_stuck_to_wood: bool = false
var _stick_normal: Vector2 = Vector2.ZERO
var _grabbed_axe: Node = null
var _is_dead: bool = false
var _was_on_floor: bool = false
var _was_in_water: bool = false
var _prev_space_held: bool = false
var _prev_velocity_y: float = 0.0
var _fall_death_y: float = 820.0
var _active_polygon_points: PackedVector2Array = PackedVector2Array()

# Animation, Tween, & Camera Shake state
var _elapsed: float = 0.0
var _visual_angle: float = 0.0
var _scale_tween: Tween = null
var _absorb_flash_timer: float = 0.0
var _dust_timer: float = 0.0
var _shake_intensity: float = 0.0
var _shake_duration: float = 0.0
var _shake_timer: float = 0.0
var _particles: Array[Dictionary] = []

var active_fires: Array[Node] = []
var active_waters: Array[Node] = []
var active_spikes: Array[Node] = []
var active_magnets: Array[Node] = []
var active_sources: Array[Node] = []
var _current_absorb_source: Node = null


func _ready() -> void:
	add_to_group("player")
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 8.0
	visual_overlay.draw.connect(_on_overlay_draw)
	hud_overlay.draw.connect(_on_hud_overlay_draw)
	_apply_shape_and_material()


func set_fall_death_y(y_limit: float) -> void:
	_fall_death_y = y_limit


func reset_to_spawn(spawn_pos: Vector2, shape: GameTypes.Shape, material_type: GameTypes.MaterialType) -> void:
	_is_dead = false
	modulate = Color.WHITE
	visual_pivot.visible = true
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_prev_velocity_y = 0.0
	_was_on_floor = false
	_was_in_water = false
	_prev_space_held = false
	burn_timer = 0.0
	drown_timer = 0.0
	absorb_timer = 0.0
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	magnet_release_timer = 0.0
	spike_knockback_cooldown = 0.0
	_stick_cooldown = 0.0
	_axe_cooldown = 0.0
	_electric_cooldown = 0.0
	_absorb_flash_timer = 0.0
	_visual_angle = 0.0
	_shake_timer = 0.0
	_shake_intensity = 0.0
	if camera:
		camera.offset = Vector2.ZERO
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	_particles.clear()
	visual_pivot.rotation = 0.0
	visual_pivot.position = Vector2.ZERO
	visual_pivot.scale = Vector2.ONE
	if burn_particles:
		burn_particles.emitting = false
	is_floating = false
	is_magnet_held = false
	is_stuck_to_wood = false
	_stick_normal = Vector2.ZERO
	_grabbed_axe = null
	active_fires.clear()
	active_waters.clear()
	active_spikes.clear()
	active_magnets.clear()
	active_sources.clear()
	_current_absorb_source = null
	current_shape = shape
	current_material = material_type
	_apply_shape_and_material()
	visual_overlay.queue_redraw()
	hud_overlay.queue_redraw()


func set_camera_limits(left: int, top: int, right: int, bottom: int) -> void:
	if camera:
		camera.limit_left = left
		camera.limit_top = top
		camera.limit_right = right
		camera.limit_bottom = bottom


func shake_camera(intensity: float, duration: float) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(_shake_duration, duration)
	_shake_timer = maxf(_shake_timer, duration)


func _tween_scale(start_scale: Vector2, duration: float = 0.22) -> void:
	if _scale_tween and _scale_tween.is_valid():
		_scale_tween.kill()
	visual_pivot.scale = start_scale
	_scale_tween = create_tween()
	_scale_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(visual_pivot, "scale", Vector2.ONE, duration)


func _play_sfx(sfx_name: String, volume_db: float = 0.0) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx(sfx_name, volume_db)


func set_shape(new_shape: GameTypes.Shape) -> void:
	if current_shape == new_shape:
		return
	current_shape = new_shape
	if current_shape != GameTypes.Shape.TRIANGLE:
		is_stuck_to_wood = false
	_visual_angle = 0.0
	_apply_shape_and_material()
	_tween_scale(Vector2(1.22, 1.22), 0.18)
	_play_sfx("switch")


func set_material_type(new_material: GameTypes.MaterialType, play_feedback: bool = true) -> void:
	if current_material == new_material:
		return
	current_material = new_material
	if current_material != GameTypes.MaterialType.WOOD:
		burn_timer = 0.0
		if burn_particles:
			burn_particles.emitting = false
	if current_material != GameTypes.MaterialType.STEEL:
		drown_timer = 0.0
		if _grabbed_axe != null:
			_grabbed_axe = null
			_axe_cooldown = 0.4
	_apply_shape_and_material()
	if play_feedback:
		_tween_scale(Vector2(1.22, 1.22), 0.18)
		_play_sfx("switch")


func cycle_material(step: int) -> void:
	var next_idx := posmod(int(current_material) + step, 3)
	set_material_type(next_idx as GameTypes.MaterialType)


func _unhandled_input(event: InputEvent) -> void:
	if _is_dead:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				set_shape(GameTypes.Shape.SPHERE)
			KEY_2:
				set_shape(GameTypes.Shape.SQUARE)
			KEY_3:
				set_shape(GameTypes.Shape.TRIANGLE)
			KEY_4:
				set_material_type(GameTypes.MaterialType.STEEL)
			KEY_5:
				set_material_type(GameTypes.MaterialType.WOOD)
			KEY_6:
				set_material_type(GameTypes.MaterialType.RUBBER)
			KEY_Q:
				cycle_material(1)


func _process(delta: float) -> void:
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if camera:
			var decay := _shake_timer / maxf(0.001, _shake_duration)
			var mag := _shake_intensity * decay
			camera.offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
		if _shake_timer == 0.0:
			_shake_intensity = 0.0
			_shake_duration = 0.0
			if camera:
				camera.offset = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if _is_dead:
		_update_particles(delta)
		hud_overlay.queue_redraw()
		return

	_elapsed += delta
	_prune_invalid_hazards()
	_update_particles(delta)

	if magnet_release_timer > 0.0:
		magnet_release_timer = maxf(0.0, magnet_release_timer - delta)
	if spike_knockback_cooldown > 0.0:
		spike_knockback_cooldown = maxf(0.0, spike_knockback_cooldown - delta)
	if _stick_cooldown > 0.0:
		_stick_cooldown = maxf(0.0, _stick_cooldown - delta)
	if _axe_cooldown > 0.0:
		_axe_cooldown = maxf(0.0, _axe_cooldown - delta)
	if _electric_cooldown > 0.0:
		_electric_cooldown = maxf(0.0, _electric_cooldown - delta)
	if _absorb_flash_timer > 0.0:
		_absorb_flash_timer = maxf(0.0, _absorb_flash_timer - delta)

	var move_input := Input.get_axis("move_left", "move_right")
	var space_held := Input.is_key_pressed(KEY_SPACE)
	var space_just_pressed := space_held and not _prev_space_held
	_prev_space_held = space_held
	var jump_pressed := Input.is_action_just_pressed("jump")
	var jump_held := Input.is_action_pressed("jump")

	# --- 0a. Chain Axe Cling & Jump override (Steel stays on axe until jumping) ---
	if _grabbed_axe != null:
		if not is_instance_valid(_grabbed_axe):
			_grabbed_axe = null
		else:
			global_position = _grabbed_axe.call("get_axe_head_global_position") + Vector2(0.0, 14.0)
			velocity = Vector2.ZERO
			visual_pivot.rotation = 0.0
			visual_pivot.position = Vector2.ZERO

			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				_grabbed_axe = null
				_axe_cooldown = 0.55
				velocity = Vector2(move_input * 180.0, 140.0)
			elif jump_pressed:
				var tv: Vector2 = _grabbed_axe.get("throw_velocity")
				if move_input < -0.1:
					velocity = Vector2(-460.0, -520.0)
				else:
					velocity = tv
				_grabbed_axe = null
				_axe_cooldown = 0.65
				_tween_scale(Vector2(0.82, 1.22), 0.22)
				_play_sfx("jump")
				_spawn_dust(Vector2.ZERO, 10, Color("#C6D0DA"), 150.0)
			visual_overlay.queue_redraw()
			hud_overlay.queue_redraw()
			return

	# --- 0b. Trait Absorption Check (Hold E or F for 2.0s) ---
	_process_absorption(delta)

	# --- 0c. Triangle Stuck to Wooden Platform ---
	if is_stuck_to_wood:
		velocity = Vector2.ZERO
		_visual_angle = (-_stick_normal).angle() + PI * 0.5
		visual_pivot.rotation = _visual_angle
		visual_pivot.position = Vector2.ZERO

		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			is_stuck_to_wood = false
			_stick_cooldown = 0.25
			velocity = Vector2(move_input * 150.0, 130.0)
		elif jump_pressed:
			is_stuck_to_wood = false
			_stick_cooldown = 0.25
			if _stick_normal.y > 0.4:
				velocity = Vector2(move_input * 380.0, 150.0)
			else:
				velocity = _stick_normal * 260.0 + Vector2(move_input * 260.0, -520.0)
			_tween_scale(Vector2(0.82, 1.20), 0.22)
			_play_sfx("jump")
			_spawn_dust(Vector2.ZERO, 6, Color("#C98E56"), 100.0)

		visual_overlay.queue_redraw()
		hud_overlay.queue_redraw()
		return

	if jump_pressed:
		jump_buffer_timer = JUMP_BUFFER_TIME
	elif jump_buffer_timer > 0.0:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)

	var stats := _get_physics_stats()
	var gravity: float = stats["gravity"]
	var max_speed: float = stats["speed"]
	var accel: float = stats["accel"]
	var friction: float = stats["friction"]
	var jump_vel: float = stats["jump"]

	# --- 1. Magnet interaction (Steel only: 360-degree movement around magnet) ---
	is_magnet_held = false
	if current_material == GameTypes.MaterialType.STEEL and active_magnets.size() > 0 and magnet_release_timer <= 0.0:
		var magnet := _get_nearest_node(active_magnets)
		if magnet != null:
			is_magnet_held = true
			var core_point: Vector2 = magnet.call("get_core_point") if magnet.has_method("get_core_point") else magnet.global_position
			var offset := global_position - core_point
			var dist := offset.length()

			var vert_input := 0.0
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
				vert_input -= 1.0
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				vert_input += 1.0

			var radial_vel := Vector2.ZERO
			if dist > 44.0:
				radial_vel = -offset.normalized() * clampf((dist - 40.0) * 7.5, 0.0, 440.0)
			elif dist < 34.0 and dist > 0.01:
				radial_vel = offset.normalized() * ((34.0 - dist) * 8.0)

			var steer_vel := Vector2(move_input * 265.0, vert_input * 235.0)
			var desired_vel := radial_vel + steer_vel
			if desired_vel.length() > 540.0:
				desired_vel = desired_vel.normalized() * 540.0
			velocity = velocity.lerp(desired_vel, clampf(delta * 13.0, 0.0, 1.0))

			if space_just_pressed:
				magnet_release_timer = 0.42
				is_magnet_held = false
				jump_buffer_timer = 0.0
				if vert_input > 0.5:
					velocity = Vector2(move_input * 220.0, 180.0)
				else:
					velocity = Vector2(move_input * 310.0, -455.0)
				_tween_scale(Vector2(0.82, 1.20), 0.22)
				_play_sfx("jump")
				_spawn_dust(Vector2.ZERO, 5, Color(0.49, 0.54, 0.60, 0.7))

	# --- 2. Water interaction ---
	is_floating = false
	var in_water := active_waters.size() > 0
	if in_water and not _was_in_water:
		_trigger_splash()
	_was_in_water = in_water

	if in_water and not is_magnet_held:
		var pool := active_waters[0]
		var surface_y: float = pool.call("get_surface_y")
		var bottom_y: float = pool.call("get_bottom_y")

		if current_material == GameTypes.MaterialType.STEEL:
			velocity.y = move_toward(velocity.y, 260.0, 950.0 * delta)
			velocity.x = move_toward(velocity.x, move_input * max_speed * 0.52, accel * 0.65 * delta)
			if global_position.y >= surface_y + 18.0:
				drown_timer += delta
			if global_position.y >= bottom_y - 24.0 or drown_timer >= 0.85:
				_trigger_death("Sank and drowned in water (Steel)")
				return
		else:
			drown_timer = 0.0
			var float_y := surface_y - 4.0
			if global_position.y >= float_y - 10.0:
				is_floating = true
			if global_position.y > float_y and velocity.y > -120.0:
				var depth := global_position.y - float_y
				velocity.y -= (1900.0 + depth * 42.0) * delta
				velocity.y *= exp(-6.5 * delta)
			elif not is_floating:
				velocity.y += gravity * delta
			else:
				velocity.y += gravity * 0.45 * delta
				velocity.y = clampf(velocity.y, -700.0, 140.0)
	else:
		drown_timer = 0.0

	# --- 3. Standard Gravity & Horizontal Movement ---
	var jumped_this_frame := false
	if not is_magnet_held:
		if not in_water:
			if not is_on_floor():
				var grav_mult := 1.0
				if velocity.y < 0.0 and not jump_held:
					grav_mult = 1.45
				velocity.y += gravity * grav_mult * delta
				velocity.y = minf(velocity.y, 920.0)

		if not (in_water and current_material == GameTypes.MaterialType.STEEL):
			var target_speed := move_input * max_speed
			var air_factor := 1.0 if (is_on_floor() or is_floating) else 0.78
			if absf(move_input) > 0.01:
				velocity.x = move_toward(velocity.x, target_speed, accel * air_factor * delta)
			else:
				var slope_grip := 1.0
				if is_on_floor() and absf(get_floor_normal().x) > 0.12:
					if current_shape == GameTypes.Shape.SQUARE:
						slope_grip = 1.65
					elif current_material == GameTypes.MaterialType.STEEL or current_shape == GameTypes.Shape.SPHERE:
						slope_grip = 0.12
				velocity.x = move_toward(velocity.x, 0.0, friction * air_factor * slope_grip * delta)

			# Tilted slope gravity pull (Steel & Sphere roll/slide downhill faster)
			if is_on_floor() and absf(get_floor_normal().x) > 0.12:
				var nx := get_floor_normal().x
				if current_material == GameTypes.MaterialType.STEEL:
					velocity.x = clampf(velocity.x + nx * 560.0 * delta, -640.0, 640.0)
				elif current_shape == GameTypes.Shape.SPHERE:
					velocity.x = clampf(velocity.x + nx * 360.0 * delta, -520.0, 520.0)

		if is_on_floor() or is_floating:
			coyote_timer = COYOTE_TIME
		elif coyote_timer > 0.0:
			coyote_timer = maxf(0.0, coyote_timer - delta)

		if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
			velocity.y = jump_vel
			jump_buffer_timer = 0.0
			coyote_timer = 0.0
			if is_floating:
				_trigger_splash()
			is_floating = false
			jumped_this_frame = true
			_tween_scale(Vector2(0.82, 1.20), 0.22)
			_trigger_dust_burst(false)
			_play_sfx("jump")

	_prev_velocity_y = velocity.y
	var pre_slide_vel := velocity
	move_and_slide()

	# BreakableGlass high-impact shatter (Steel high jump / slam / slope smash)
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider is Node and collider.is_in_group("breakable_glass"):
			var impact_speed := absf(pre_slide_vel.dot(col.get_normal()))
			if current_material == GameTypes.MaterialType.STEEL and impact_speed >= 370.0:
				collider.call("shatter")
				velocity = pre_slide_vel * 0.75
				shake_camera(8.0, 0.18)
				_tween_scale(Vector2(1.25, 0.80), 0.18)
				_play_sfx("land", 3.0)
				status_notice.emit("SHATTER! Steel broke the Glass!")
				break
			elif impact_speed >= 260.0:
				collider.call("bump_no_break")
				if current_material != GameTypes.MaterialType.STEEL:
					status_notice.emit("Glass! Need Steel high jump or speed to break")
				else:
					status_notice.emit("Jump higher or build speed as Steel to break Glass!")

	# Triangle sticking to WoodenPlatform sides or underside
	if current_shape == GameTypes.Shape.TRIANGLE and _stick_cooldown <= 0.0 and not is_stuck_to_wood and not is_magnet_held:
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			var collider := col.get_collider()
			var n := col.get_normal()
			if collider is Node and collider.is_in_group("wooden_platform") and n.y > -0.45:
				is_stuck_to_wood = true
				_stick_normal = n
				velocity = Vector2.ZERO
				_tween_scale(Vector2(1.22, 0.80), 0.20)
				_spawn_dust(Vector2.ZERO, 8, Color("#C98E56"), 90.0)
				_play_sfx("land")
				status_notice.emit("Triangle Stuck! Space/W to launch, S to drop")
				break

	# Landing impact squash, CPUParticles2D dust burst & Steel thud shake
	if is_on_floor() and not _was_on_floor and not jumped_this_frame and _prev_velocity_y > 120.0:
		_tween_scale(Vector2(1.25, 0.78), 0.22)
		_trigger_dust_burst(true)
		if current_material == GameTypes.MaterialType.STEEL and _prev_velocity_y > 380.0:
			shake_camera(5.0, 0.14)
			_play_sfx("land", 2.0)
		else:
			_play_sfx("land", -2.5)

	if is_on_floor() and current_material == GameTypes.MaterialType.RUBBER and _prev_velocity_y > 410.0 and not Input.is_key_pressed(KEY_S) and not Input.is_key_pressed(KEY_DOWN):
		var floor_n := get_floor_normal()
		if absf(floor_n.x) > 0.15:
			velocity = pre_slide_vel.bounce(floor_n) * 0.62
		else:
			velocity.y = -_prev_velocity_y * 0.34
		_tween_scale(Vector2(0.84, 1.20), 0.20)
		_play_sfx("jump", -3.0)

	_was_on_floor = is_on_floor()

	# --- 4. Shape Rotation Animation ---
	_update_shape_animation(delta)

	# --- 5. Fire hazard check & BurnParticles ---
	if active_fires.size() > 0:
		match current_material:
			GameTypes.MaterialType.RUBBER:
				if burn_particles:
					burn_particles.emitting = false
				_trigger_death("Melted instantly in fire (Rubber)")
				return
			GameTypes.MaterialType.WOOD:
				if burn_particles:
					burn_particles.emitting = true
				var max_burn_rate := 1.0
				for f in active_fires:
					if is_instance_valid(f) and f.has_method("get_burn_rate"):
						max_burn_rate = maxf(max_burn_rate, float(f.call("get_burn_rate")))
				burn_timer += delta * max_burn_rate
				if burn_timer >= BURN_DURATION:
					if burn_particles:
						burn_particles.emitting = false
					_trigger_death("Burned up in fire (Wood)")
					return
			GameTypes.MaterialType.STEEL:
				if burn_particles:
					burn_particles.emitting = false
				burn_timer = 0.0
	else:
		if burn_particles:
			burn_particles.emitting = false
		burn_timer = 0.0

	# --- 6. Spikes / Horns check ---
	if active_spikes.size() > 0:
		match current_material:
			GameTypes.MaterialType.RUBBER:
				_trigger_death("Popped on spikes (Rubber)")
				return
			GameTypes.MaterialType.WOOD:
				if spike_knockback_cooldown <= 0.0:
					var spike := _get_nearest_node(active_spikes)
					var push_dir := 1.0
					if spike != null and global_position.x < spike.global_position.x:
						push_dir = -1.0
					velocity.y = -250.0
					velocity.x = push_dir * 165.0
					spike_knockback_cooldown = 0.35
					_tween_scale(Vector2(0.85, 1.18), 0.18)
			GameTypes.MaterialType.STEEL:
				pass

	if global_position.y > _fall_death_y:
		_trigger_death("Fell out of bounds")
		return

	visual_overlay.queue_redraw()
	hud_overlay.queue_redraw()


func _trigger_dust_burst(is_landing: bool) -> void:
	if not dust_particles:
		return
	var is_steel := (current_material == GameTypes.MaterialType.STEEL)
	if is_landing and is_steel:
		dust_particles.amount = 16
		dust_particles.initial_velocity_min = 70.0
		dust_particles.initial_velocity_max = 170.0
		dust_particles.scale_amount_min = 4.0
		dust_particles.scale_amount_max = 7.5
	else:
		dust_particles.amount = 8 if is_landing else 6
		dust_particles.initial_velocity_min = 40.0
		dust_particles.initial_velocity_max = 110.0
		dust_particles.scale_amount_min = 3.0
		dust_particles.scale_amount_max = 5.5
	dust_particles.restart()
	dust_particles.emitting = true


func _trigger_splash() -> void:
	if splash_particles:
		splash_particles.restart()
		splash_particles.emitting = true


func _process_absorption(delta: float) -> void:
	var nearest := _get_nearest_node(active_sources)
	var holding := Input.is_action_pressed("absorb")

	if _current_absorb_source != null and is_instance_valid(_current_absorb_source) and _current_absorb_source != nearest:
		_current_absorb_source.call("set_absorb_state", false, 0.0, global_position, false)
		absorb_timer = 0.0
	_current_absorb_source = nearest

	if nearest == null:
		absorb_timer = maxf(0.0, absorb_timer - delta * 3.0)
		if visual_sprite:
			visual_sprite.modulate = Color.WHITE
		return

	var target_mat: GameTypes.MaterialType = nearest.get("trait_material")
	var matches := (target_mat == current_material)

	if matches or not holding:
		absorb_timer = maxf(0.0, absorb_timer - delta * 2.5)
		if visual_sprite:
			visual_sprite.modulate = Color.WHITE
		nearest.call("set_absorb_state", false, absorb_timer / ABSORB_DURATION, global_position, matches)
		return

	absorb_timer += delta
	var progress := clampf(absorb_timer / ABSORB_DURATION, 0.0, 1.0)
	nearest.call("set_absorb_state", true, progress, global_position, false)

	var target_col: Color = GameTypes.material_colors(target_mat)["fill"]
	var pulse := 0.5 + 0.5 * sin(_elapsed * 18.0)
	if visual_sprite:
		visual_sprite.modulate = Color.WHITE.lerp(target_col.lightened(0.25), progress * (0.45 + 0.35 * pulse))

	if absorb_timer >= ABSORB_DURATION:
		absorb_timer = 0.0
		nearest.call("trigger_complete_burst")
		set_material_type(target_mat, false)
		_absorb_flash_timer = 0.45
		_tween_scale(Vector2(1.28, 1.28), 0.24)
		_play_sfx("switch")
		_spawn_dust(Vector2.ZERO, 14, target_col, 150.0)
		material_absorbed.emit(target_mat)


func _update_shape_animation(delta: float) -> void:
	if is_on_floor() and absf(velocity.x) > 150.0:
		_dust_timer += delta
		if _dust_timer >= 0.14:
			_dust_timer = 0.0
			_spawn_dust(Vector2(-signf(velocity.x) * 14.0, 19.0), 2, Color(0.55, 0.53, 0.48, 0.55), 45.0)
	else:
		_dust_timer = 0.1

	match current_shape:
		GameTypes.Shape.SPHERE:
			_visual_angle += (velocity.x / 20.0) * delta
			visual_pivot.rotation = _visual_angle
			visual_pivot.position.y = lerpf(visual_pivot.position.y, 0.0, clampf(delta * 20.0, 0.0, 1.0))

		GameTypes.Shape.SQUARE:
			if is_on_floor():
				if absf(velocity.x) > 18.0:
					_visual_angle += (velocity.x * (PI * 0.5) / 40.0) * delta
				else:
					var snap := roundf(_visual_angle / (PI * 0.5)) * (PI * 0.5)
					_visual_angle = lerpf(_visual_angle, snap, clampf(delta * 16.0, 0.0, 1.0))
				visual_pivot.position.y = _compute_floor_lift(_visual_angle)
			else:
				_visual_angle += (velocity.x * 0.0085) * delta
				visual_pivot.position.y = lerpf(visual_pivot.position.y, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			visual_pivot.rotation = _visual_angle

		GameTypes.Shape.TRIANGLE:
			if is_on_floor():
				if absf(velocity.x) > 18.0:
					_visual_angle += (velocity.x * (TAU / 3.0) / 42.0) * delta
				else:
					var snap := roundf(_visual_angle / (TAU / 3.0)) * (TAU / 3.0)
					_visual_angle = lerpf(_visual_angle, snap, clampf(delta * 16.0, 0.0, 1.0))
				visual_pivot.position.y = _compute_floor_lift(_visual_angle)
			else:
				_visual_angle += (velocity.x * 0.0115) * delta
				visual_pivot.position.y = lerpf(visual_pivot.position.y, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			visual_pivot.rotation = _visual_angle


func _compute_floor_lift(angle: float) -> float:
	if _active_polygon_points.is_empty():
		return 0.0
	var max_y := -INF
	for p in _active_polygon_points:
		max_y = maxf(max_y, p.rotated(angle).y)
	return 20.0 - max_y


func _spawn_dust(local_offset: Vector2, count: int, col: Color, speed_scale: float = 85.0) -> void:
	for i in range(count):
		var a := randf_range(-PI, 0.0) if speed_scale <= 90.0 else randf_range(0.0, TAU)
		var spd := randf_range(speed_scale * 0.35, speed_scale)
		_particles.append({
			"pos": local_offset + Vector2(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0)),
			"vel": Vector2(cos(a), sin(a)) * spd,
			"life": 0.0,
			"max_life": randf_range(0.24, 0.44),
			"size": randf_range(3.0, 5.5),
			"color": col,
		})


func _update_particles(delta: float) -> void:
	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["max_life"]):
			_particles.remove_at(i)
		else:
			p["pos"] = Vector2(p["pos"]) + Vector2(p["vel"]) * delta
			p["vel"] = Vector2(p["vel"]) * exp(-4.0 * delta)


func _get_physics_stats() -> Dictionary:
	var gravity := BASE_GRAVITY
	var speed := BASE_SPEED
	var accel := BASE_ACCEL
	var friction := BASE_FRICTION
	var jump := BASE_JUMP

	match current_shape:
		GameTypes.Shape.SPHERE:
			speed *= 1.04
			accel *= 1.0
			friction *= 0.72
		GameTypes.Shape.SQUARE:
			speed *= 0.92
			accel *= 0.92
			friction *= 1.55
			jump *= 0.95
			gravity *= 1.06
		GameTypes.Shape.TRIANGLE:
			speed *= 1.12
			accel *= 1.48
			friction *= 1.15
			jump *= 1.12
			gravity *= 0.96

	match current_material:
		GameTypes.MaterialType.STEEL:
			gravity *= 1.20
			jump *= 0.92
			speed *= 0.95
		GameTypes.MaterialType.WOOD:
			pass
		GameTypes.MaterialType.RUBBER:
			gravity *= 0.90
			jump *= 1.26
			speed *= 1.06

	return {
		"gravity": gravity,
		"speed": speed,
		"accel": accel,
		"friction": friction,
		"jump": jump,
	}


func _apply_shape_and_material() -> void:
	if not is_node_ready():
		return

	var pts := PackedVector2Array()
	match current_shape:
		GameTypes.Shape.SPHERE:
			var count := 24
			var r := 20.0
			for i in range(count):
				var angle := (TAU * float(i)) / float(count)
				pts.append(Vector2(cos(angle) * r, sin(angle) * r))
			var circle := CircleShape2D.new()
			circle.radius = r
			collision_shape.shape = circle
		GameTypes.Shape.SQUARE:
			pts = PackedVector2Array([
				Vector2(-20.0, -20.0),
				Vector2(20.0, -20.0),
				Vector2(20.0, 20.0),
				Vector2(-20.0, 20.0),
			])
			var rect := RectangleShape2D.new()
			rect.size = Vector2(40.0, 40.0)
			collision_shape.shape = rect
		GameTypes.Shape.TRIANGLE:
			pts = PackedVector2Array([
				Vector2(0.0, -22.0),
				Vector2(22.0, 20.0),
				Vector2(-22.0, 20.0),
			])
			var poly := ConvexPolygonShape2D.new()
			poly.points = pts
			collision_shape.shape = poly

	_active_polygon_points = pts
	visual_polygon.polygon = pts
	var colors := GameTypes.material_colors(current_material)
	visual_polygon.color = colors["fill"]

	if visual_sprite:
		var mat_key := GameTypes.material_name(current_material).to_lower()
		var shape_key := GameTypes.shape_name(current_shape).to_lower()
		var tex_path := "res://assets/art/%s_%s.png" % [mat_key, shape_key]
		var tex := load(tex_path) as Texture2D
		if tex != null:
			visual_sprite.texture = tex
			visual_sprite.modulate = Color.WHITE
			var tex_sz := tex.get_size()
			var target_sz := Vector2(46.0, 44.0) if current_shape == GameTypes.Shape.TRIANGLE else Vector2(42.0, 42.0)
			visual_sprite.scale = Vector2(target_sz.x / tex_sz.x, target_sz.y / tex_sz.y)
			visual_sprite.position = Vector2(0.0, -1.0) if current_shape == GameTypes.Shape.TRIANGLE else Vector2.ZERO
			visual_sprite.visible = true
			visual_polygon.visible = false
			visual_overlay.visible = false
		else:
			visual_sprite.visible = false
			visual_polygon.visible = true
			visual_overlay.visible = true

	visual_overlay.queue_redraw()
	hud_overlay.queue_redraw()
	state_changed.emit(current_shape, current_material)


func _on_overlay_draw() -> void:
	if _active_polygon_points.size() < 3:
		return

	var colors := GameTypes.material_colors(current_material)
	var border_col := Color("#2D3748")
	var accent_col: Color = colors["accent"]
	var grain_col: Color = colors["border"]

	# Crisp dark-slate polygon outline (rotates with VisualPivot)
	var closed := PackedVector2Array(_active_polygon_points)
	closed.append(_active_polygon_points[0])
	visual_overlay.draw_polyline(closed, border_col, 3.0, true)

	# Shape rotation cue
	if current_shape == GameTypes.Shape.SPHERE:
		visual_overlay.draw_line(Vector2(-13.0, 0.0), Vector2(13.0, 0.0), Color(0.18, 0.22, 0.28, 0.25), 1.8)

	# Material surface details
	match current_material:
		GameTypes.MaterialType.STEEL:
			# Diagonal brushed silver shine + subtle corner rivets
			visual_overlay.draw_line(Vector2(-10.0, -7.0), Vector2(4.0, -14.0), accent_col, 2.8, true)
			visual_overlay.draw_line(Vector2(-7.0, 0.0), Vector2(8.0, -7.0), accent_col, 1.8, true)
			var rivets: Array[Vector2] = []
			match current_shape:
				GameTypes.Shape.SQUARE:
					rivets = [Vector2(-13, -13), Vector2(13, -13), Vector2(13, 13), Vector2(-13, 13)]
				GameTypes.Shape.SPHERE:
					rivets = [Vector2(0, -13), Vector2(13, 0), Vector2(0, 13), Vector2(-13, 0)]
				GameTypes.Shape.TRIANGLE:
					rivets = [Vector2(0, -12), Vector2(12, 13), Vector2(-12, 13)]
			for rv in rivets:
				visual_overlay.draw_circle(rv, 2.3, grain_col)
				visual_overlay.draw_circle(rv + Vector2(-0.5, -0.5), 1.0, accent_col)

		GameTypes.MaterialType.WOOD:
			# 3 subtle oak wood-grain lines
			visual_overlay.draw_line(Vector2(-10.0, -7.0), Vector2(9.0, -7.0), grain_col * Color(1, 1, 1, 0.55), 1.6, true)
			visual_overlay.draw_line(Vector2(-12.0, 0.5), Vector2(11.0, 0.5), grain_col * Color(1, 1, 1, 0.55), 1.6, true)
			visual_overlay.draw_line(Vector2(-8.0, 8.0), Vector2(10.0, 8.0), grain_col * Color(1, 1, 1, 0.55), 1.6, true)

		GameTypes.MaterialType.RUBBER:
			# Glossy curved highlight
			visual_overlay.draw_arc(Vector2(0.0, 0.0), 11.5, -2.55, -0.85, 10, accent_col, 3.0, true)
			visual_overlay.draw_circle(Vector2(6.5, -8.5), 2.2, Color(1.0, 0.94, 0.94, 0.9))


func _on_hud_overlay_draw() -> void:
	# Soft contact shadow under player when grounded
	if is_on_floor() and not _is_dead:
		hud_overlay.draw_rect(Rect2(Vector2(-16.0, 20.0), Vector2(32.0, 4.0)), Color(0.14, 0.18, 0.25, 0.14), true)

	for p in _particles:
		var life_ratio := 1.0 - (float(p["life"]) / float(p["max_life"]))
		var c: Color = p["color"]
		hud_overlay.draw_circle(p["pos"], float(p["size"]) * life_ratio, Color(c.r, c.g, c.b, c.a * life_ratio))

	if _absorb_flash_timer > 0.0:
		var ft := 1.0 - (_absorb_flash_timer / 0.45)
		var col: Color = GameTypes.material_colors(current_material)["fill"]
		hud_overlay.draw_arc(Vector2.ZERO, lerpf(22.0, 54.0, ft), 0.0, TAU, 32, Color(col.r, col.g, col.b, 1.0 - ft), 3.5, true)

	# 2.0s Absorption progress bar above player
	if absorb_timer > 0.0 and _current_absorb_source != null and is_instance_valid(_current_absorb_source):
		var target_mat: GameTypes.MaterialType = _current_absorb_source.get("trait_material")
		var mat_col: Color = GameTypes.material_colors(target_mat)["fill"]
		var ratio := clampf(absorb_timer / ABSORB_DURATION, 0.0, 1.0)
		var bar_w := 48.0
		var bar_h := 7.0
		var bar_pos := Vector2(-bar_w * 0.5, -46.0)
		hud_overlay.draw_rect(Rect2(bar_pos - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color("#2D3748"), true)
		hud_overlay.draw_rect(Rect2(bar_pos, Vector2(bar_w * ratio, bar_h)), mat_col, true)

	# Burn progress bar above player when Wood is burning
	if current_material == GameTypes.MaterialType.WOOD and burn_timer > 0.0:
		var ratio := clampf(burn_timer / BURN_DURATION, 0.0, 1.0)
		var bar_w := 44.0
		var bar_h := 7.0
		var bar_pos := Vector2(-bar_w * 0.5, -36.0)
		hud_overlay.draw_rect(Rect2(bar_pos - Vector2(1, 1), Vector2(bar_w + 2, bar_h + 2)), Color("#2D3748"), true)
		var fill_col := Color("#FF9F1C").lerp(Color("#E63946"), ratio)
		hud_overlay.draw_rect(Rect2(bar_pos, Vector2(bar_w * ratio, bar_h)), fill_col, true)


func _trigger_death(reason: String) -> void:
	if _is_dead:
		return
	_is_dead = true
	burn_timer = 0.0
	absorb_timer = 0.0
	if burn_particles:
		burn_particles.emitting = false
	visual_pivot.visible = false
	if death_particles:
		death_particles.color = GameTypes.material_colors(current_material)["fill"]
		death_particles.restart()
		death_particles.emitting = true
	shake_camera(11.0, 0.24)
	_play_sfx("death")
	_trigger_hitstop(0.05)
	visual_overlay.queue_redraw()
	hud_overlay.queue_redraw()
	died.emit(reason)


func _trigger_hitstop(duration_sec: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration_sec, true, false, true).timeout
	Engine.time_scale = 1.0


func _prune_invalid_hazards() -> void:
	active_fires = active_fires.filter(func(n): return is_instance_valid(n))
	active_waters = active_waters.filter(func(n): return is_instance_valid(n))
	active_spikes = active_spikes.filter(func(n): return is_instance_valid(n))
	active_magnets = active_magnets.filter(func(n): return is_instance_valid(n))
	active_sources = active_sources.filter(func(n): return is_instance_valid(n))


func _get_nearest_node(nodes: Array[Node]) -> Node2D:
	var best: Node2D = null
	var best_dist := INF
	for n in nodes:
		if n is Node2D and is_instance_valid(n):
			var d := global_position.distance_squared_to(n.global_position)
			if d < best_dist:
				best_dist = d
				best = n
	return best


func enter_fire(node: Node) -> void:
	if not active_fires.has(node):
		active_fires.append(node)


func exit_fire(node: Node) -> void:
	active_fires.erase(node)


func enter_water(node: Node) -> void:
	if not active_waters.has(node):
		active_waters.append(node)


func exit_water(node: Node) -> void:
	active_waters.erase(node)


func enter_spikes(node: Node) -> void:
	if not active_spikes.has(node):
		active_spikes.append(node)


func exit_spikes(node: Node) -> void:
	active_spikes.erase(node)


func enter_magnet(node: Node) -> void:
	if not active_magnets.has(node):
		active_magnets.append(node)


func exit_magnet(node: Node) -> void:
	active_magnets.erase(node)


func enter_source(node: Node) -> void:
	if not active_sources.has(node):
		active_sources.append(node)


func exit_source(node: Node) -> void:
	active_sources.erase(node)


func launch_from_spring(launch_vel: Vector2) -> void:
	is_stuck_to_wood = false
	is_magnet_held = false
	velocity = launch_vel
	_tween_scale(Vector2(0.82, 1.24), 0.24)
	_play_sfx("jump", 1.5)
	_spawn_dust(Vector2(0.0, 18.0), 7, Color("#FF6B35"), 110.0)


func on_hit_chain_axe(axe: Node) -> void:
	if _is_dead:
		return
	match current_material:
		GameTypes.MaterialType.RUBBER:
			_trigger_death("Punctured by Chain Axe (Rubber)")
		GameTypes.MaterialType.WOOD:
			if _axe_cooldown <= 0.0:
				_axe_cooldown = 0.45
				var tv: Vector2 = axe.get("throw_velocity")
				var push_dir := -signf(tv.x) if absf(tv.x) > 1.0 else -1.0
				velocity = Vector2(push_dir * 260.0, -320.0)
				_tween_scale(Vector2(0.84, 1.20), 0.20)
				status_notice.emit("Axe Knockback! Need Steel to ride & throw")
		GameTypes.MaterialType.STEEL:
			if _axe_cooldown <= 0.0 and _grabbed_axe == null:
				_grabbed_axe = axe
				is_stuck_to_wood = false
				is_magnet_held = false
				_tween_scale(Vector2(1.22, 0.82), 0.20)
				_play_sfx("land")
				_spawn_dust(Vector2.ZERO, 10, Color("#FFD166"), 160.0)
				status_notice.emit("Clinging to Axe! Press Space/W to Launch Off")


func on_touch_electric_terminal(circuit: Node) -> void:
	if _is_dead:
		return
	match current_material:
		GameTypes.MaterialType.STEEL:
			circuit.call("break_circuit")
			_spawn_dust(Vector2.ZERO, 16, Color("#FFD60A"), 180.0)
			_tween_scale(Vector2(1.25, 0.80), 0.22)
			shake_camera(6.0, 0.16)
			_play_sfx("switch")
			status_notice.emit("Short-Circuited! Electric Gate Broken!")
		GameTypes.MaterialType.RUBBER:
			status_notice.emit("Rubber insulates wire! Need Steel to short-circuit")
		GameTypes.MaterialType.WOOD:
			if _electric_cooldown <= 0.0:
				_electric_cooldown = 0.45
				velocity = Vector2(-180.0, -240.0)
				status_notice.emit("Live Wire Zap! Use Steel to short-circuit")


func on_touch_electric_gate(_circuit: Node) -> void:
	if _is_dead:
		return
	if current_material == GameTypes.MaterialType.STEEL:
		status_notice.emit("Touch exposed wire pool to short-circuit gate!")
	elif _electric_cooldown <= 0.0:
		_electric_cooldown = 0.45
		velocity = Vector2(-220.0, -250.0)
		status_notice.emit("Electric Gate! Short-circuit wire pool with Steel")
