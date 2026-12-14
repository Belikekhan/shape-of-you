extends RefCounted

const CARD_BG := Color("#FCFBF8")
const CARD_BORDER := Color("#2D3748")
const TEXT_PRIMARY := Color("#1F2937")
const TEXT_MUTED := Color("#5A6577")
const SHADOW_COL := Color(0.15, 0.19, 0.26, 0.14)


static func make_card_style(bg_col: Color = CARD_BG, border_col: Color = CARD_BORDER, radius: int = 12, border_w: int = 2, pad_h: int = 16, pad_v: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	sb.shadow_color = SHADOW_COL
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0.0, 3.0)
	return sb


static func make_button_style(bg_col: Color, border_col: Color = CARD_BORDER, radius: int = 10) -> StyleBoxFlat:
	var sb := make_card_style(bg_col, border_col, radius, 2, 16, 10)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0.0, 2.0)
	return sb


static func style_light_button(btn: Button, accent_bg: Color = Color("#F5F2EB")) -> void:
	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_pressed_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
	btn.add_theme_stylebox_override("normal", make_button_style(accent_bg))
	btn.add_theme_stylebox_override("hover", make_button_style(accent_bg.lightened(0.04)))
	btn.add_theme_stylebox_override("pressed", make_button_style(accent_bg.darkened(0.06)))
	btn.add_theme_stylebox_override("focus", make_button_style(accent_bg))


static func attach_button_bounce(btn: Button, audio_node: Node = null) -> void:
	btn.resized.connect(func(): btn.pivot_offset = btn.size * 0.5)
	btn.pivot_offset = btn.size * 0.5

	btn.mouse_entered.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.14)
	)
	btn.mouse_exited.connect(func():
		var tw := btn.create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12)
	)
	btn.button_down.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.07)
	)
	btn.button_up.connect(func():
		var target := Vector2(1.05, 1.05) if btn.is_hovered() else Vector2.ONE
		var tw := btn.create_tween()
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", target, 0.14)
	)
	if audio_node != null:
		btn.pressed.connect(func():
			if audio_node.has_method("play_sfx"):
				audio_node.play_sfx("ui_click")
		)
