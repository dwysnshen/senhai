extends Control
## Title：主界面（开始游戏 / 平行旅伴 / 系统设置 / 离开森林）。
## 左侧森海留白区布置定制雕花徽章、排版标题与磨砂深海蓝按钮；右侧保留「灯下」与希尔瓦视觉焦点。

const BG_TEX_PATH := "res://assets/smoke/ui/title_bg.jpg"
const HUB_SCENE_PATH := "res://scenes/hub.tscn"

var _time := 0.0
var _bgm: AudioStreamPlayer
var _crest: TitleCrest
var _lantern_glow_inner: Polygon2D
var _watch_aura: WatchAuraVisual
var _spore_layer: SporeFieldVisual
var _toast_label: Label
var _toast_timer := 0.0
var _prologue_layer: Control
var _prologue_active := false
var _prologue_ready := false
var _prologue_lines: Array[Label] = []
var _prologue_hint: Label
var _transitioning := false

var _btn_base_x := 88.0
var _menu_buttons: Array[Dictionary] = []


class TitleCrest extends Node2D:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var gold := Color(0.910, 0.635, 0.294, 0.90)
		var gold_soft := Color(0.910, 0.635, 0.294, 0.35)
		var cyan := Color(0.498, 0.890, 0.878, 0.92)
		var cyan_soft := Color(0.498, 0.890, 0.878, 0.28)
		var ivory := Color(0.95, 0.98, 1.0, 0.92)

		# 两侧对称细藤蔓装饰线（宽 380px）
		for dir_sign in [-1.0, 1.0]:
			var x0: float = dir_sign * 34.0
			var x1: float = dir_sign * 192.0
			draw_line(Vector2(x0, 0.0), Vector2(x1, 0.0), gold_soft, 1.4, true)
			draw_line(Vector2(x0 + dir_sign * 8.0, 4.0), Vector2(x1 - dir_sign * 26.0, 4.0), cyan_soft, 1.0, true)
			# 末端小菱形
			var tip := Vector2(x1, 0.0)
			var pts := PackedVector2Array([
				tip + Vector2(0.0, -4.0),
				tip + Vector2(dir_sign * 5.0, 0.0),
				tip + Vector2(0.0, 4.0),
				tip + Vector2(-dir_sign * 5.0, 0.0),
			])
			draw_colored_polygon(pts, gold)

		# 外层旋转怀表刻度环
		var rot := t * 0.22
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 48, gold_soft, 1.4, true)
		draw_arc(Vector2.ZERO, 19.0, rot, rot + PI * 1.45, 36, cyan_soft, 1.2, true)
		for i in 12:
			var ang := rot + float(i) * (TAU / 12.0)
			var r_in := 21.0 if i % 3 == 0 else 22.5
			var r_out := 25.5 if i % 3 == 0 else 24.5
			var col := gold if i % 3 == 0 else cyan_soft
			draw_line(Vector2.from_angle(ang) * r_in, Vector2.from_angle(ang) * r_out, col, 1.4, true)

		# 中心晨露叶脉菱形结晶
		var pulse := 1.0 + sin(t * 2.4) * 0.05
		var s := 12.0 * pulse
		var crystal := PackedVector2Array([
			Vector2(0.0, -s * 1.25),
			Vector2(s * 0.78, 0.0),
			Vector2(0.0, s * 1.25),
			Vector2(-s * 0.78, 0.0),
		])
		draw_colored_polygon(crystal, Color(0.28, 0.78, 0.82, 0.85))
		draw_polyline(PackedVector2Array([crystal[0], crystal[1], crystal[2], crystal[3], crystal[0]]), cyan, 1.5, true)
		# 叶脉高光筋
		draw_line(Vector2(0.0, -s * 1.05), Vector2(0.0, s * 1.05), ivory, 1.2, true)
		draw_line(Vector2(0.0, -s * 0.15), Vector2(-s * 0.45, s * 0.22), ivory, 1.0, true)
		draw_line(Vector2(0.0, -s * 0.15), Vector2(s * 0.45, s * 0.22), ivory, 1.0, true)


class WatchAuraVisual extends Node2D:
	var t := 0.0
	var active_easter_egg := false

	func _process(delta: float) -> void:
		if not active_easter_egg:
			return
		t += delta
		queue_redraw()

	func _draw() -> void:
		if not active_easter_egg:
			return
		# 二周目通关彩蛋：木桌上才真正出现并走动起来的怀表
		var alpha := 0.75 + sin(t * 2.1) * 0.15
		var ring_col := Color(0.498, 0.890, 0.878, 0.38)
		var gold_col := Color(0.95, 0.76, 0.38, alpha)
		draw_arc(Vector2.ZERO, 20.0, t * 0.5, t * 0.5 + PI * 1.6, 32, ring_col, 1.4, true)
		draw_circle(Vector2.ZERO, 12.0, Color(0.96, 0.94, 0.88, 0.92))
		draw_arc(Vector2.ZERO, 12.5, 0.0, TAU, 28, gold_col, 2.2, true)
		draw_arc(Vector2(0, -14.5), 3.0, 0.0, TAU, 16, gold_col, 1.5, true)
		var tick_ang := floorf(t * 1.5) * (TAU / 12.0) - PI * 0.5
		draw_line(Vector2.ZERO, Vector2.from_angle(tick_ang) * 8.5, Color(0.18, 0.22, 0.28, 0.95), 1.4, true)
		draw_line(Vector2.ZERO, Vector2.from_angle(t * 0.25) * 5.5, Color(0.18, 0.22, 0.28, 0.95), 1.8, true)


class SporeFieldVisual extends Node2D:
	var _spores: Array[Dictionary] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261215
		for i in 30:
			var is_gold := (i % 5 == 0)
			_spores.append({
				"x": rng.randf_range(24.0, 640.0),
				"y": rng.randf_range(40.0, 700.0),
				"r": rng.randf_range(1.6, 3.8),
				"vy": rng.randf_range(8.0, 22.0),
				"amp": rng.randf_range(6.0, 18.0),
				"freq": rng.randf_range(0.6, 1.5),
				"phase": rng.randf_range(0.0, TAU),
				"gold": is_gold,
			})

	func _process(delta: float) -> void:
		for s in _spores:
			s["y"] = float(s["y"]) - float(s["vy"]) * delta
			s["phase"] = float(s["phase"]) + float(s["freq"]) * delta
			if float(s["y"]) < -16.0:
				s["y"] = 730.0
		queue_redraw()

	func _draw() -> void:
		for s in _spores:
			var sx := float(s["x"]) + sin(float(s["phase"])) * float(s["amp"])
			var sy := float(s["y"])
			var r := float(s["r"])
			var pulse := 0.45 + 0.40 * sin(float(s["phase"]) * 1.4)
			var base_col := Color(0.94, 0.72, 0.34, pulse) if bool(s["gold"]) else Color(0.498, 0.890, 0.878, pulse)
			var halo_col := Color(base_col.r, base_col.g, base_col.b, pulse * 0.24)
			draw_circle(Vector2(sx, sy), r * 2.8, halo_col)
			draw_circle(Vector2(sx, sy), r, base_col)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280.0, 720.0)
	_build_background()
	_build_ambient_fx()
	_build_title_header()
	_build_menu_buttons()
	_build_footer_and_toast()
	_build_prologue_overlay()
	_setup_bgm()

	# 进场渐显动效
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	if _lantern_glow_inner:
		var flicker := 0.85 + 0.15 * sin(_time * 2.4) + 0.05 * sin(_time * 5.8)
		_lantern_glow_inner.modulate.a = 0.12 * flicker
		_lantern_glow_inner.scale = Vector2.ONE * (0.96 + 0.04 * flicker)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_label:
			var tw := create_tween()
			tw.tween_property(_toast_label, "modulate:a", 0.0, 0.35)

	# 按钮左侧菱形微动
	for entry in _menu_buttons:
		var btn: Button = entry["btn"]
		var marker: Label = entry["marker"]
		if btn.is_hovered() or btn.has_focus():
			marker.modulate = Color(0.961, 0.753, 0.396, 1.0) if bool(entry["primary"]) else Color(0.498, 0.890, 0.878, 1.0)
		else:
			marker.modulate = Color(0.910, 0.635, 0.294, 0.72) if bool(entry["primary"]) else Color(0.498, 0.890, 0.878, 0.55)


func _input(event: InputEvent) -> void:
	if _prologue_active and _prologue_ready:
		var accept := false
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
				accept = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept = true
		elif event is InputEventScreenTouch and event.pressed:
			accept = true
		if accept:
			get_viewport().set_input_as_handled()
			_go_to_hub()


func _build_background() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists(BG_TEX_PATH):
		bg.texture = load(BG_TEX_PATH) as Texture2D
	add_child(bg)

	# 左侧深海渐变遮罩：只轻轻压暗左侧留白以衬托白金文字，右侧完全通透
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.38, 0.62, 1.0])
	grad.colors = PackedColorArray([
		Color(0.031, 0.075, 0.125, 0.74),
		Color(0.031, 0.075, 0.125, 0.44),
		Color(0.031, 0.075, 0.125, 0.10),
		Color(0.031, 0.075, 0.125, 0.00),
	])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.width = 512
	grad_tex.height = 16
	grad_tex.fill_from = Vector2(0.0, 0.5)
	grad_tex.fill_to = Vector2(1.0, 0.5)

	var scrim := TextureRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.texture = grad_tex
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)


func _build_ambient_fx() -> void:
	# 1. 左侧森林荧光孢子
	_spore_layer = SporeFieldVisual.new()
	_spore_layer.z_index = 2
	add_child(_spore_layer)

	# 2. 右侧屋檐琥珀灯笼加法光晕（对应 1280x720 坐标 806, 158）
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_lantern_glow_inner = _make_radial_poly(34.0, Color(1.0, 0.84, 0.48, 1.0), 24)
	_lantern_glow_inner.position = Vector2(806.0, 158.0)
	_lantern_glow_inner.material = add_mat
	_lantern_glow_inner.z_index = 3
	add_child(_lantern_glow_inner)

	# 3. 怀表彩蛋微光（通关 >= 1 次后亮起青金表盘环）
	_watch_aura = WatchAuraVisual.new()
	_watch_aura.position = Vector2(812.0, 435.0)
	_watch_aura.z_index = 3
	_watch_aura.active_easter_egg = SaveState.clears >= 1
	add_child(_watch_aura)


func _make_radial_poly(radius: float, col: Color, steps: int) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.append(Vector2.ZERO)
	cols.append(col)
	for i in steps + 1:
		var ang := float(i) * TAU / float(steps)
		pts.append(Vector2.from_angle(ang) * radius)
		cols.append(Color(col.r, col.g, col.b, 0.0))
	poly.polygon = pts
	poly.vertex_colors = cols
	return poly


func _build_title_header() -> void:
	# 程序化叶脉怀表徽章
	_crest = TitleCrest.new()
	_crest.position = Vector2(278.0, 108.0)
	_crest.z_index = 10
	add_child(_crest)

	# 英文副标题（徽章上方轻点缀）
	var en_sub := Label.new()
	en_sub.position = Vector2(68.0, 58.0)
	en_sub.size = Vector2(420.0, 24.0)
	en_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	en_sub.text = "SENHAI  ·  ECHOES UNDER THE LANTERN"
	en_sub.add_theme_font_size_override("font_size", 11)
	en_sub.add_theme_color_override("font_color", Color(0.910, 0.635, 0.294, 0.88))
	en_sub.add_theme_color_override("font_shadow_color", Color(0.02, 0.05, 0.09, 0.85))
	en_sub.add_theme_constant_override("shadow_offset_x", 0)
	en_sub.add_theme_constant_override("shadow_offset_y", 2)
	add_child(en_sub)

	# 中文主标题
	var title_lbl := Label.new()
	title_lbl.position = Vector2(68.0, 146.0)
	title_lbl.size = Vector2(420.0, 68.0)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.text = "精  灵  森  海"
	title_lbl.add_theme_font_size_override("font_size", 46)
	title_lbl.add_theme_color_override("font_color", Color(0.945, 0.969, 0.988, 1.0))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.039, 0.102, 0.165, 0.95))
	title_lbl.add_theme_constant_override("outline_size", 5)
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.06, 0.11, 0.80))
	title_lbl.add_theme_constant_override("shadow_offset_x", 0)
	title_lbl.add_theme_constant_override("shadow_offset_y", 4)
	add_child(title_lbl)

	# 诗意副标题
	var tagline := Label.new()
	tagline.position = Vector2(68.0, 224.0)
	tagline.size = Vector2(420.0, 28.0)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.text = "「 穿过褪色的树海，在时光尽头重逢 」"
	tagline.add_theme_font_size_override("font_size", 15)
	tagline.add_theme_color_override("font_color", Color(0.659, 0.847, 0.847, 0.94))
	tagline.add_theme_color_override("font_shadow_color", Color(0.02, 0.05, 0.09, 0.85))
	tagline.add_theme_constant_override("shadow_offset_x", 0)
	tagline.add_theme_constant_override("shadow_offset_y", 2)
	add_child(tagline)

	# 标题区下方装饰分隔线
	var sep_panel := Panel.new()
	sep_panel.position = Vector2(128.0, 266.0)
	sep_panel.size = Vector2(300.0, 2.0)
	var sep_sb := StyleBoxFlat.new()
	sep_sb.bg_color = Color(0.498, 0.890, 0.878, 0.28)
	sep_panel.add_theme_stylebox_override("panel", sep_sb)
	add_child(sep_panel)


func _build_menu_buttons() -> void:
	var has_played := SaveState.runs_played > 0
	var start_title := "继续旅途" if has_played else "进入森海"
	var start_sub := "已出征 %d 次 · 通关 %d 次" % [SaveState.runs_played, SaveState.clears] if has_played else "初次启程"

	var defs: Array[Dictionary] = [
		{
			"title": start_title,
			"badge": start_sub,
			"primary": true,
			"dim": false,
			"cb": Callable(self, "_on_start_pressed"),
		},
		{
			"title": "平行旅伴",
			"badge": "1～3P 联机 · 开发中",
			"primary": false,
			"dim": true,
			"cb": Callable(self, "_on_coop_pressed"),
		},
		{
			"title": "系统设置",
			"badge": "音量 / 全屏",
			"primary": false,
			"dim": false,
			"cb": Callable(self, "_on_settings_pressed"),
		},
	]

	if not OS.has_feature("android"):
		defs.append({
			"title": "离开森林",
			"badge": "",
			"primary": false,
			"dim": false,
			"cb": Callable(self, "_on_quit_pressed"),
		})

	var start_y := 304.0
	var gap := 64.0
	for i in defs.size():
		var d: Dictionary = defs[i]
		var y := start_y + float(i) * gap
		_create_styled_button(Vector2(_btn_base_x, y), d)

	if not _menu_buttons.is_empty():
		var first_btn: Button = _menu_buttons[0]["btn"]
		first_btn.grab_focus()


func _create_styled_button(pos: Vector2, d: Dictionary) -> void:
	var is_primary := bool(d["primary"])
	var is_dim := bool(d["dim"])
	var btn_w := 372.0
	var btn_h := 52.0 if is_primary else 48.0

	var btn := Button.new()
	btn.position = pos
	btn.size = Vector2(btn_w, btn_h)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.text = ""

	# 构造定制 StyleBoxFlat
	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = Color(0.055, 0.133, 0.208, 0.84) if is_primary else Color(0.043, 0.106, 0.169, 0.74)
	normal_sb.border_color = Color(0.84, 0.58, 0.25, 0.78) if is_primary else Color(0.27, 0.52, 0.58, 0.56)
	normal_sb.set_border_width_all(1)
	normal_sb.border_width_left = 4
	normal_sb.set_corner_radius_all(8)

	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(0.090, 0.204, 0.302, 0.94) if is_primary else Color(0.075, 0.173, 0.263, 0.90)
	hover_sb.border_color = Color(0.961, 0.753, 0.396, 1.0) if is_primary else Color(0.498, 0.890, 0.878, 0.95)
	hover_sb.set_border_width_all(2)
	hover_sb.border_width_left = 5
	hover_sb.set_corner_radius_all(8)
	hover_sb.shadow_color = Color(0.910, 0.635, 0.294, 0.22) if is_primary else Color(0.498, 0.890, 0.878, 0.18)
	hover_sb.shadow_size = 8

	var press_sb := StyleBoxFlat.new()
	press_sb.bg_color = Color(0.035, 0.086, 0.141, 0.96)
	press_sb.border_color = Color(0.961, 0.753, 0.396, 1.0) if is_primary else Color(0.498, 0.890, 0.878, 1.0)
	press_sb.set_border_width_all(2)
	press_sb.border_width_left = 5
	press_sb.set_corner_radius_all(8)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.add_theme_stylebox_override("pressed", press_sb)

	# 按钮内部排版：左侧 ◆ 菱形 + 主文案 + 右侧徽标/箭头
	var marker := Label.new()
	marker.position = Vector2(16.0, 0.0)
	marker.size = Vector2(20.0, btn_h)
	marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	marker.text = "◆"
	marker.add_theme_font_size_override("font_size", 12)
	marker.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396) if is_primary else Color(0.498, 0.890, 0.878))
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(marker)

	var lbl := Label.new()
	lbl.position = Vector2(40.0, 0.0)
	lbl.size = Vector2(180.0, btn_h)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = str(d["title"])
	lbl.add_theme_font_size_override("font_size", 19 if is_primary else 17)
	var text_col := Color(0.965, 0.949, 0.910) if is_primary else (Color(0.62, 0.72, 0.78) if is_dim else Color(0.89, 0.94, 0.97))
	lbl.add_theme_color_override("font_color", text_col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(lbl)

	var badge_txt := str(d["badge"])
	if not badge_txt.is_empty():
		var badge := Label.new()
		badge.position = Vector2(190.0, 0.0)
		badge.size = Vector2(btn_w - 208.0, btn_h)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.text = badge_txt
		badge.add_theme_font_size_override("font_size", 12)
		var badge_col := Color(0.94, 0.74, 0.42, 0.92) if is_primary else Color(0.56, 0.74, 0.78, 0.82)
		badge.add_theme_color_override("font_color", badge_col)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(badge)

	btn.mouse_entered.connect(func() -> void:
		_animate_btn_slide(btn, _btn_base_x + 10.0)
	)
	btn.mouse_exited.connect(func() -> void:
		if not btn.has_focus():
			_animate_btn_slide(btn, _btn_base_x)
	)
	btn.focus_entered.connect(func() -> void:
		_animate_btn_slide(btn, _btn_base_x + 10.0)
	)
	btn.focus_exited.connect(func() -> void:
		if not btn.is_hovered():
			_animate_btn_slide(btn, _btn_base_x)
	)
	btn.pressed.connect(d["cb"])
	add_child(btn)

	_menu_buttons.append({
		"btn": btn,
		"marker": marker,
		"primary": is_primary,
	})


func _animate_btn_slide(btn: Button, target_x: float) -> void:
	var tw := create_tween()
	tw.tween_property(btn, "position:x", target_x, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _build_footer_and_toast() -> void:
	var ver := Label.new()
	ver.position = Vector2(88.0, 668.0)
	ver.size = Vector2(460.0, 24.0)
	ver.text = "v0.2.0-dev · 键盘 / 鼠标 / 手柄 · ESC 打开设置"
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", Color(0.54, 0.70, 0.76, 0.78))
	add_child(ver)

	_toast_label = Label.new()
	_toast_label.position = Vector2(88.0, 578.0)
	_toast_label.size = Vector2(420.0, 34.0)
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 13)
	_toast_label.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878, 1.0))
	var toast_sb := StyleBoxFlat.new()
	toast_sb.bg_color = Color(0.043, 0.106, 0.169, 0.88)
	toast_sb.border_color = Color(0.498, 0.890, 0.878, 0.55)
	toast_sb.set_border_width_all(1)
	toast_sb.set_corner_radius_all(6)
	toast_sb.content_margin_left = 12.0
	toast_sb.content_margin_right = 12.0
	_toast_label.add_theme_stylebox_override("normal", toast_sb)
	_toast_label.modulate.a = 0.0
	add_child(_toast_label)


func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_timer = 2.8
	var tw := create_tween()
	tw.tween_property(_toast_label, "modulate:a", 1.0, 0.18)


func _build_prologue_overlay() -> void:
	_prologue_layer = Control.new()
	_prologue_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_prologue_layer.size = Vector2(1280.0, 720.0)
	_prologue_layer.visible = false
	_prologue_layer.modulate.a = 0.0
	_prologue_layer.z_index = 50
	add_child(_prologue_layer)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.024, 0.055, 0.094, 0.94)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_prologue_layer.add_child(dim)

	var lines := [
		"「 森林正在褪色，所有声音都在向深处沉没。」",
		"「 你收好木桌上奥林留下的旧信，走出屋檐来到前庭「初火之萼」前。」",
		"「 去寻找散落的记忆吧——只要初火之萼还亮着，你就能回到这里。」",
	]
	for i in lines.size():
		var l := Label.new()
		l.position = Vector2(200.0, 240.0 + float(i) * 58.0)
		l.size = Vector2(880.0, 40.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.text = lines[i]
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969, 1.0))
		l.modulate.a = 0.0
		_prologue_layer.add_child(l)
		_prologue_lines.append(l)

	_prologue_hint = Label.new()
	_prologue_hint.position = Vector2(340.0, 490.0)
	_prologue_hint.size = Vector2(600.0, 30.0)
	_prologue_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prologue_hint.text = "点击任意处或按空格进入「灯下」"
	_prologue_hint.add_theme_font_size_override("font_size", 14)
	_prologue_hint.add_theme_color_override("font_color", Color(0.910, 0.635, 0.294, 0.92))
	_prologue_hint.modulate.a = 0.0
	_prologue_layer.add_child(_prologue_hint)


func _setup_bgm() -> void:
	_bgm = AudioStreamPlayer.new()
	_bgm.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bgm)
	var stream := Sfx.load_bgm("bgm_hub_test.ogg")
	if stream:
		_bgm.stream = stream
		_bgm.volume_db = Sfx.bgm_db()
		_bgm.play()
	Sfx.bgm_volume_changed.connect(func(db: float) -> void:
		if _bgm:
			_bgm.volume_db = db
	)


func _on_start_pressed() -> void:
	if _transitioning:
		return
	Sfx.play("relic", -10.0)
	if SaveState.runs_played == 0:
		_play_prologue()
	else:
		_go_to_hub()


func _play_prologue() -> void:
	_prologue_active = true
	_prologue_ready = false
	_prologue_layer.visible = true
	var tw := create_tween()
	tw.tween_property(_prologue_layer, "modulate:a", 1.0, 0.45)
	for i in _prologue_lines.size():
		tw.tween_property(_prologue_lines[i], "modulate:a", 1.0, 0.65).set_delay(0.15 if i > 0 else 0.2)
	tw.tween_property(_prologue_hint, "modulate:a", 1.0, 0.45).set_delay(0.25)
	tw.finished.connect(func() -> void:
		_prologue_ready = true
	)


func _go_to_hub() -> void:
	if _transitioning:
		return
	_transitioning = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.finished.connect(func() -> void:
		get_tree().change_scene_to_file(HUB_SCENE_PATH)
	)


func _on_coop_pressed() -> void:
	Sfx.play("spore", -10.0)
	_show_toast("「平行旅伴」1～3P 联机将在后续版本开放，敬请期待。")


func _on_settings_pressed() -> void:
	Sfx.play("spore", -10.0)
	PauseMenu.toggle()


func _on_quit_pressed() -> void:
	Sfx.play("dash", -12.0)
	get_tree().quit()
