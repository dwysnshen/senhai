class_name UiTheme
extends RefCounted
## UiTheme：全项目统一的「深海磨砂蓝 + 暖金/青细框 + 精灵叶脉角花」UI 样式与装饰工厂。


static func make_panel_box(
	bg_alpha := 0.88,
	border_col := Color(0.28, 0.54, 0.62, 0.72),
	radius := 10,
	border_w := 1,
	left_accent_w := 0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.039, 0.098, 0.161, bg_alpha)
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	if left_accent_w > 0:
		sb.border_width_left = left_accent_w
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.01, 0.025, 0.05, 0.48)
	sb.shadow_size = 10
	return sb


static func style_button(btn: Button, variant := "cyan") -> void:
	var is_gold := (variant == "gold")
	var is_ghost := (variant == "ghost")

	var n_bg := Color(0.062, 0.145, 0.224, 0.92) if is_gold else (Color(0.035, 0.086, 0.141, 0.76) if is_ghost else Color(0.047, 0.118, 0.184, 0.88))
	var n_bd := Color(0.84, 0.58, 0.25, 0.88) if is_gold else (Color(0.24, 0.44, 0.50, 0.52) if is_ghost else Color(0.28, 0.54, 0.62, 0.68))

	var h_bg := Color(0.095, 0.212, 0.314, 0.96) if is_gold else Color(0.075, 0.176, 0.267, 0.94)
	var h_bd := Color(0.961, 0.753, 0.396, 1.0) if is_gold else Color(0.498, 0.890, 0.878, 0.96)

	var p_bg := Color(0.031, 0.078, 0.129, 0.98)
	var d_bg := Color(0.035, 0.075, 0.118, 0.52)
	var d_bd := Color(0.18, 0.30, 0.36, 0.35)

	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = n_bg
	normal_sb.border_color = n_bd
	normal_sb.set_border_width_all(1)
	if is_gold:
		normal_sb.border_width_left = 4
	normal_sb.set_corner_radius_all(8)
	normal_sb.shadow_color = Color(0.01, 0.03, 0.06, 0.40)
	normal_sb.shadow_size = 6
	normal_sb.content_margin_left = 10.0
	normal_sb.content_margin_right = 10.0

	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = h_bg
	hover_sb.border_color = h_bd
	hover_sb.set_border_width_all(2)
	if is_gold:
		hover_sb.border_width_left = 5
	hover_sb.set_corner_radius_all(8)
	hover_sb.shadow_color = Color(h_bd.r, h_bd.g, h_bd.b, 0.26)
	hover_sb.shadow_size = 8
	hover_sb.content_margin_left = 10.0
	hover_sb.content_margin_right = 10.0

	var press_sb := StyleBoxFlat.new()
	press_sb.bg_color = p_bg
	press_sb.border_color = h_bd
	press_sb.set_border_width_all(2)
	press_sb.set_corner_radius_all(8)
	press_sb.content_margin_left = 10.0
	press_sb.content_margin_right = 10.0

	var dis_sb := StyleBoxFlat.new()
	dis_sb.bg_color = d_bg
	dis_sb.border_color = d_bd
	dis_sb.set_border_width_all(1)
	dis_sb.set_corner_radius_all(8)
	dis_sb.content_margin_left = 10.0
	dis_sb.content_margin_right = 10.0

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.add_theme_stylebox_override("pressed", press_sb)
	btn.add_theme_stylebox_override("disabled", dis_sb)

	var font_col := Color(0.973, 0.945, 0.882) if is_gold else Color(0.902, 0.949, 0.976)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.94))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.98, 0.94))
	btn.add_theme_color_override("font_pressed_color", h_bd)
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.53, 0.60, 0.72))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.18, 0.27, 0.95)
	track.border_color = Color(0.24, 0.48, 0.56, 0.6)
	track.set_border_width_all(1)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4.0
	track.content_margin_bottom = 4.0

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.498, 0.890, 0.878, 0.85)
	fill.set_corner_radius_all(4)

	var fill_hi := StyleBoxFlat.new()
	fill_hi.bg_color = Color(0.961, 0.753, 0.396, 0.95)
	fill_hi.set_corner_radius_all(4)

	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hi)


## 为任意矩形区域绘制精灵森海风格的工艺角花、内框高光倒角与顶底饰线。
class OrnamentFrame extends Control:
	var accent_color := Color(0.910, 0.635, 0.294, 0.85)
	var secondary_color := Color(0.498, 0.890, 0.878, 0.42)
	var corner_len := 14.0
	var show_top_sheen := true
	var show_center_wing := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 20.0 or h < 20.0:
			return
		# 顶部微弱玻璃高光倒角
		if show_top_sheen:
			draw_line(Vector2(14.0, 2.5), Vector2(w - 14.0, 2.5), Color(1.0, 1.0, 1.0, 0.16), 1.0, true)
			draw_line(Vector2(14.0, h - 2.5), Vector2(w - 14.0, h - 2.5), Color(0.0, 0.0, 0.0, 0.32), 1.2, true)
		# 四角折角雕花 + 小菱形铆钉
		var m := 5.0
		var cl := corner_len
		var corners := [
			[Vector2(m, m + cl), Vector2(m, m), Vector2(m + cl, m), Vector2(m + 2.5, m + 2.5)],
			[Vector2(w - m - cl, m), Vector2(w - m, m), Vector2(w - m, m + cl), Vector2(w - m - 2.5, m + 2.5)],
			[Vector2(m, h - m - cl), Vector2(m, h - m), Vector2(m + cl, h - m), Vector2(m + 2.5, h - m - 2.5)],
			[Vector2(w - m - cl, h - m), Vector2(w - m, h - m), Vector2(w - m, h - m - cl), Vector2(w - m - 2.5, h - m - 2.5)],
		]
		for c in corners:
			draw_polyline(PackedVector2Array([c[0], c[1], c[2]]), accent_color, 1.5, true)
			var d: Vector2 = c[3]
			draw_colored_polygon(PackedVector2Array([
				d + Vector2(0, -2.5), d + Vector2(2.5, 0), d + Vector2(0, 2.5), d + Vector2(-2.5, 0)
			]), accent_color)
		# 可选顶部中央对称翼饰线
		if show_center_wing:
			var cx := w * 0.5
			draw_line(Vector2(24.0, 34.0), Vector2(cx - 14.0, 34.0), secondary_color, 1.0, true)
			draw_line(Vector2(cx + 14.0, 34.0), Vector2(w - 24.0, 34.0), secondary_color, 1.0, true)
			draw_colored_polygon(PackedVector2Array([
				Vector2(cx, 30.0), Vector2(cx + 4.5, 34.0), Vector2(cx, 38.0), Vector2(cx - 4.5, 34.0)
			]), accent_color)
