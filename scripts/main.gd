extends Node2D

const GameTypes := preload("res://scripts/enums.gd")
const UITheme := preload("res://scripts/ui_theme.gd")

const STAGE_PATHS: Array[String] = [
	"res://scenes/stages/Stage1.tscn",
	"res://scenes/stages/Stage2.tscn",
	"res://scenes/stages/Stage3.tscn",
	"res://scenes/stages/Stage4.tscn",
	"res://scenes/stages/Stage5.tscn",
	"res://scenes/stages/Stage6.tscn",
]

@onready var stage_container: Node2D = $StageContainer
@onready var player: CharacterBody2D = $Player

@onready var stage_badge: PanelContainer = $HUD/TopBar/StageBadge
@onready var stage_label: Label = $HUD/TopBar/StageBadge/StageLabel
@onready var shape_badge: PanelContainer = $HUD/TopBar/ShapeBadge
@onready var shape_label: Label = $HUD/TopBar/ShapeBadge/ShapeLabel
@onready var material_pill: PanelContainer = $HUD/TopBar/MaterialPill
@onready var material_label: Label = $HUD/TopBar/MaterialPill/MaterialLabel
@onready var reset_button: Button = $HUD/TopBar/ResetButton
@onready var menu_button: Button = $HUD/TopBar/MenuButton

@onready var controls_pill: PanelContainer = $HUD/ControlsPill
@onready var controls_label: Label = $HUD/ControlsPill/ControlsLabel
@onready var status_label: Label = $HUD/StatusLabel

@onready var stage_clear_panel: PanelContainer = $HUD/StageClearPanel
@onready var clear_title_label: Label = $HUD/StageClearPanel/VBox/ClearTitle
@onready var clear_subtitle_label: Label = $HUD/StageClearPanel/VBox/ClearSubtitle
@onready var next_stage_button: Button = $HUD/StageClearPanel/VBox/Buttons/NextStageButton
@onready var replay_button: Button = $HUD/StageClearPanel/VBox/Buttons/ReplayButton
@onready var clear_menu_button: Button = $HUD/StageClearPanel/VBox/Buttons/ClearMenuButton

@onready var fade_rect: ColorRect = $TransitionLayer/FadeRect

var current_stage_index: int = 0
var current_stage: Node2D = null
var _is_transitioning: bool = false
var _status_timer: float = 0.0
var _generation: int = 0


func _ready() -> void:
	_ensure_input_actions()
	_apply_light_hud_theme()

	player.state_changed.connect(_on_player_state_changed)
	player.material_absorbed.connect(_on_material_absorbed)
	player.status_notice.connect(_on_status_notice)
	player.died.connect(_on_player_died)

	reset_button.pressed.connect(_restart_current_stage)
	menu_button.pressed.connect(_return_to_main_menu)
	next_stage_button.pressed.connect(_on_next_stage_pressed)
	replay_button.pressed.connect(_on_replay_pressed)
	clear_menu_button.pressed.connect(_return_to_main_menu)

	stage_clear_panel.visible = false
	controls_label.text = "Move: A/D  |  Jump: Space/W  |  Shape: 1/2/3  |  Material: 4/5/6 or Q  |  Absorb: Hold E/F  |  Reset: R"

	var audio := get_node_or_null("/root/AudioManager")
	var start_idx := 0
	if audio != null:
		start_idx = clampi(int(audio.get("selected_stage_index")), 0, STAGE_PATHS.size() - 1)

	fade_rect.color = Color(0.97, 0.96, 0.94, 1.0)
	_load_stage(start_idx)
	_fade_in()


func _apply_light_hud_theme() -> void:
	stage_badge.add_theme_stylebox_override("panel", UITheme.make_card_style(UITheme.CARD_BG, UITheme.CARD_BORDER, 10, 2, 12, 7))
	shape_badge.add_theme_stylebox_override("panel", UITheme.make_card_style(Color("#F0F4F8"), UITheme.CARD_BORDER, 10, 2, 12, 7))
	controls_pill.add_theme_stylebox_override("panel", UITheme.make_card_style(Color(0.99, 0.98, 0.96, 0.90), Color("#CBD5E1"), 10, 1, 12, 6))
	stage_clear_panel.add_theme_stylebox_override("panel", UITheme.make_card_style(UITheme.CARD_BG, UITheme.CARD_BORDER, 16, 2, 28, 24))

	var audio := get_node_or_null("/root/AudioManager")
	UITheme.style_light_button(reset_button, Color("#F5ECD9"))
	UITheme.style_light_button(menu_button, Color("#EEF2F6"))
	UITheme.style_light_button(next_stage_button, Color("#D6EFEA"))
	UITheme.style_light_button(replay_button, Color("#DCEBF7"))
	UITheme.style_light_button(clear_menu_button, Color("#F5F2EB"))

	for btn in [reset_button, menu_button, next_stage_button, replay_button, clear_menu_button]:
		UITheme.attach_button_bounce(btn, audio)


func _process(delta: float) -> void:
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer == 0.0:
			status_label.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			if stage_clear_panel.visible:
				_on_replay_pressed()
			else:
				_restart_current_stage()
		elif event.keycode == KEY_ESCAPE:
			_return_to_main_menu()


func _ensure_input_actions() -> void:
	_register_key_action("move_left", [KEY_A, KEY_LEFT])
	_register_key_action("move_right", [KEY_D, KEY_RIGHT])
	_register_key_action("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_register_key_action("absorb", [KEY_E, KEY_F])


func _register_key_action(action_name: String, keys: Array[Key]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		if not InputMap.action_has_event(action_name, ev):
			InputMap.action_add_event(action_name, ev)


func _fade_in() -> void:
	fade_rect.visible = true
	fade_rect.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	fade_rect.visible = false


func _fade_out() -> void:
	fade_rect.visible = true
	fade_rect.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished


func _load_stage(index: int) -> void:
	_generation += 1
	_is_transitioning = false
	stage_clear_panel.visible = false
	current_stage_index = clampi(index, 0, STAGE_PATHS.size() - 1)

	if current_stage != null and is_instance_valid(current_stage):
		current_stage.queue_free()
		current_stage = null

	var packed := load(STAGE_PATHS[current_stage_index]) as PackedScene
	current_stage = packed.instantiate()
	stage_container.add_child(current_stage)
	current_stage.stage_completed.connect(_on_stage_completed)

	player.set_camera_limits(
		current_stage.stage_left,
		current_stage.stage_top,
		current_stage.stage_width,
		current_stage.stage_height
	)
	player.set_fall_death_y(current_stage.fall_death_y)
	player.reset_to_spawn(
		current_stage.get_spawn_position(),
		current_stage.starting_shape,
		current_stage.starting_material
	)
	_update_hud()
	_show_status(current_stage.stage_title, 2.2)


func _restart_current_stage() -> void:
	if current_stage == null:
		return
	_generation += 1
	_is_transitioning = false
	stage_clear_panel.visible = false
	_load_stage(current_stage_index)
	_show_status("Stage Reset", 1.2)


func _on_player_state_changed(_shape: GameTypes.Shape, _material: GameTypes.MaterialType) -> void:
	_update_hud()


func _on_material_absorbed(material_type: GameTypes.MaterialType) -> void:
	_show_status("Absorbed %s!" % GameTypes.material_name(material_type), 1.6)


func _on_status_notice(message: String) -> void:
	_show_status(message, 1.8)


func _on_player_died(reason: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	var gen := _generation
	_show_status(reason, 1.8)
	await get_tree().create_timer(0.45).timeout
	if is_inside_tree() and gen == _generation:
		_restart_current_stage()


func _on_stage_completed() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	var audio := get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx("stage_win")

	var has_next := current_stage_index + 1 < STAGE_PATHS.size()
	clear_title_label.text = "Stage Clear!" if has_next else "All Stages Complete!"
	var title: String = current_stage.stage_title if current_stage != null else ""
	clear_subtitle_label.text = title
	next_stage_button.visible = has_next
	stage_clear_panel.visible = true
	stage_clear_panel.pivot_offset = stage_clear_panel.size * 0.5
	stage_clear_panel.scale = Vector2(0.86, 0.86)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(stage_clear_panel, "scale", Vector2.ONE, 0.28)


func _on_next_stage_pressed() -> void:
	if current_stage_index + 1 >= STAGE_PATHS.size():
		return
	var next_idx := current_stage_index + 1
	await _fade_out()
	if is_inside_tree():
		_load_stage(next_idx)
		_fade_in()


func _on_replay_pressed() -> void:
	await _fade_out()
	if is_inside_tree():
		_load_stage(current_stage_index)
		_fade_in()


func _return_to_main_menu() -> void:
	await _fade_out()
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _update_hud() -> void:
	var title: String = current_stage.stage_title if current_stage != null else ""
	stage_label.text = "Stage %d/%d — %s" % [current_stage_index + 1, STAGE_PATHS.size(), title]
	shape_label.text = "Shape: %s" % GameTypes.shape_name(player.current_shape)

	var mat: GameTypes.MaterialType = player.current_material
	var mat_name: String = GameTypes.material_name(mat)
	var mat_colors: Dictionary = GameTypes.material_colors(mat)
	var pill_bg: Color = mat_colors["fill"].lightened(0.28)
	material_pill.add_theme_stylebox_override("panel", UITheme.make_card_style(pill_bg, UITheme.CARD_BORDER, 999, 2, 14, 7))
	material_label.text = "Material: %s" % mat_name


func _show_status(msg: String, duration: float) -> void:
	status_label.text = msg
	_status_timer = duration
