extends Control

const UITheme := preload("res://scripts/ui_theme.gd")

@onready var menu_card: PanelContainer = $Center/VBox/MenuCard
@onready var play_button: Button = $Center/VBox/MenuCard/CardVBox/MenuButtons/PlayButton
@onready var stage_select_button: Button = $Center/VBox/MenuCard/CardVBox/MenuButtons/StageSelectButton
@onready var controls_button: Button = $Center/VBox/MenuCard/CardVBox/MenuButtons/ControlsButton

@onready var stage_select_panel: PanelContainer = $Center/VBox/StageSelectPanel
@onready var stage1_btn: Button = $Center/VBox/StageSelectPanel/VBox/StagesRow/Stage1Button
@onready var stage2_btn: Button = $Center/VBox/StageSelectPanel/VBox/StagesRow/Stage2Button
@onready var stage3_btn: Button = $Center/VBox/StageSelectPanel/VBox/StagesRow/Stage3Button

@onready var controls_panel: PanelContainer = $Center/VBox/ControlsPanel
@onready var fade_rect: ColorRect = $TransitionLayer/FadeRect

var _is_starting: bool = false


func _ready() -> void:
	_apply_theme()

	play_button.pressed.connect(func(): _start_stage(0))
	stage1_btn.pressed.connect(func(): _start_stage(0))
	stage2_btn.pressed.connect(func(): _start_stage(1))
	stage3_btn.pressed.connect(func(): _start_stage(2))

	stage_select_button.pressed.connect(func():
		stage_select_panel.visible = not stage_select_panel.visible
		if stage_select_panel.visible:
			controls_panel.visible = false
	)
	controls_button.pressed.connect(func():
		controls_panel.visible = not controls_panel.visible
		if controls_panel.visible:
			stage_select_panel.visible = false
	)

	stage_select_panel.visible = false
	controls_panel.visible = false
	_fade_in()


func _apply_theme() -> void:
	menu_card.add_theme_stylebox_override("panel", UITheme.make_card_style(UITheme.CARD_BG, UITheme.CARD_BORDER, 18, 2, 34, 28))
	stage_select_panel.add_theme_stylebox_override("panel", UITheme.make_card_style(UITheme.CARD_BG, UITheme.CARD_BORDER, 14, 2, 22, 18))
	controls_panel.add_theme_stylebox_override("panel", UITheme.make_card_style(UITheme.CARD_BG, UITheme.CARD_BORDER, 14, 2, 22, 18))

	UITheme.style_light_button(play_button, Color("#D6EFEA"))
	UITheme.style_light_button(stage_select_button, Color("#DCEBF7"))
	UITheme.style_light_button(controls_button, Color("#F5ECD9"))
	UITheme.style_light_button(stage1_btn, Color("#E8EDF2"))
	UITheme.style_light_button(stage2_btn, Color("#F2E5D5"))
	UITheme.style_light_button(stage3_btn, Color("#FCE2E2"))

	var audio := get_node_or_null("/root/AudioManager")
	for btn in [play_button, stage_select_button, controls_button, stage1_btn, stage2_btn, stage3_btn]:
		UITheme.attach_button_bounce(btn, audio)


func _fade_in() -> void:
	fade_rect.visible = true
	fade_rect.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	fade_rect.visible = false


func _start_stage(index: int) -> void:
	if _is_starting:
		return
	_is_starting = true
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.set("selected_stage_index", index)

	fade_rect.visible = true
	fade_rect.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/Main.tscn")
