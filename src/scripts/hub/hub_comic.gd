extends Node
## 营地「追忆漫画」五幕动态分镜与日语配音播放器模块。

const UiTheme := preload("res://scripts/core/ui_theme.gd")

var close_cb: Callable
var open_cb: Callable
var load_tex_cb: Callable

var _comic_act1_btn: Button
var _comic_act2_btn: Button
var _comic_act3_btn: Button
var _comic_act4_btn: Button
var _comic_act5_btn: Button
var _comic_cur_act := "act1"
var _comic_modal: Control
var _comic_title: Label
var _comic_speaker: Label
var _comic_line: Label
var _comic_page_lbl: Label
var _comic_page_root: Control
var _comic_frames: Array[Control] = []
var _comic_arts: Array[TextureRect] = []
var _comic_layer_nodes: Array = []
var _comic_borders: Array[UiTheme.OrnamentFrame] = []
var _comic_voice: AudioStreamPlayer
var _comic_sheets: Array = []
var _comic_sheet_idx := 0
var _comic_pages: Array = []
var _comic_idx := 0
var _comic_tween: Tween


func _ready() -> void:
	_build_modal()


func is_open() -> bool:
	return _comic_modal != null and _comic_modal.visible


func close() -> void:
	if _comic_voice:
		_comic_voice.stop()
	if _comic_modal:
		_comic_modal.visible = false


func _request_close() -> void:
	if close_cb.is_valid():
		close_cb.call()
	else:
		close()


func _load_tex(res_path: String) -> Texture2D:
	if load_tex_cb.is_valid():
		return load_tex_cb.call(res_path)
	if ResourceLoader.exists(res_path):
		return load(res_path) as Texture2D
	return null


func _build_modal() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 30
	add_child(cl)

	_comic_voice = AudioStreamPlayer.new()
	cl.add_child(_comic_voice)

	_comic_modal = Control.new()
	_comic_modal.size = Vector2(1280, 720)
	_comic_modal.visible = false
	cl.add_child(_comic_modal)

	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = Color(0.02, 0.03, 0.06, 0.96)
	_comic_modal.add_child(bg)

	_comic_title = Label.new()
	_comic_title.position = Vector2(80, 14)
	_comic_title.size = Vector2(540, 32)
	_comic_title.add_theme_font_size_override("font_size", 19)
	_comic_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.52))
	_comic_modal.add_child(_comic_title)

	_comic_act1_btn = Button.new()
	_comic_act1_btn.position = Vector2(630, 12)
	_comic_act1_btn.size = Vector2(84, 34)
	_comic_act1_btn.text = "第一幕"
	_comic_act1_btn.add_theme_font_size_override("font_size", 12)
	UiTheme.style_button(_comic_act1_btn, "amber")
	_comic_act1_btn.focus_mode = Control.FOCUS_NONE
	_comic_act1_btn.pressed.connect(func() -> void: play("act1"))
	_comic_modal.add_child(_comic_act1_btn)

	_comic_act2_btn = Button.new()
	_comic_act2_btn.position = Vector2(720, 12)
	_comic_act2_btn.size = Vector2(84, 34)
	_comic_act2_btn.text = "第二幕"
	_comic_act2_btn.add_theme_font_size_override("font_size", 12)
	UiTheme.style_button(_comic_act2_btn, "ghost")
	_comic_act2_btn.focus_mode = Control.FOCUS_NONE
	_comic_act2_btn.pressed.connect(func() -> void: play("act2"))
	_comic_modal.add_child(_comic_act2_btn)

	_comic_act3_btn = Button.new()
	_comic_act3_btn.position = Vector2(810, 12)
	_comic_act3_btn.size = Vector2(84, 34)
	_comic_act3_btn.text = "第三幕"
	_comic_act3_btn.add_theme_font_size_override("font_size", 12)
	UiTheme.style_button(_comic_act3_btn, "ghost")
	_comic_act3_btn.focus_mode = Control.FOCUS_NONE
	_comic_act3_btn.pressed.connect(func() -> void: play("act3"))
	_comic_modal.add_child(_comic_act3_btn)

	_comic_act4_btn = Button.new()
	_comic_act4_btn.position = Vector2(900, 12)
	_comic_act4_btn.size = Vector2(84, 34)
	_comic_act4_btn.text = "第四幕"
	_comic_act4_btn.add_theme_font_size_override("font_size", 12)
	UiTheme.style_button(_comic_act4_btn, "ghost")
	_comic_act4_btn.focus_mode = Control.FOCUS_NONE
	_comic_act4_btn.pressed.connect(func() -> void: play("act4"))
	_comic_modal.add_child(_comic_act4_btn)

	_comic_act5_btn = Button.new()
	_comic_act5_btn.position = Vector2(990, 12)
	_comic_act5_btn.size = Vector2(88, 34)
	_comic_act5_btn.text = "第五幕"
	_comic_act5_btn.add_theme_font_size_override("font_size", 12)
	UiTheme.style_button(_comic_act5_btn, "ghost")
	_comic_act5_btn.focus_mode = Control.FOCUS_NONE
	_comic_act5_btn.pressed.connect(func() -> void: play("act5"))
	_comic_modal.add_child(_comic_act5_btn)

	var skip_btn := Button.new()
	skip_btn.position = Vector2(1086, 12)
	skip_btn.size = Vector2(114, 34)
	skip_btn.text = "跳过 [ESC]"
	skip_btn.add_theme_font_size_override("font_size", 13)
	UiTheme.style_button(skip_btn, "ghost")
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.pressed.connect(_request_close)
	_comic_modal.add_child(skip_btn)

	# DNF 式多页分镜画布（1120x512），支持每篇 2-4 页、每页 3-4 格动态排版
	_comic_page_root = Control.new()
	_comic_page_root.position = Vector2(80, 52)
	_comic_page_root.size = Vector2(1120, 512)
	_comic_modal.add_child(_comic_page_root)

	var sub_panel := Panel.new()
	sub_panel.position = Vector2(80, 578)
	sub_panel.size = Vector2(1120, 122)
	sub_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.92, Color(0.88, 0.72, 0.38, 0.72), 10, 1, 6))
	_comic_modal.add_child(sub_panel)

	_comic_speaker = Label.new()
	_comic_speaker.position = Vector2(24, 14)
	_comic_speaker.size = Vector2(520, 26)
	_comic_speaker.add_theme_font_size_override("font_size", 15)
	_comic_speaker.add_theme_color_override("font_color", Color(0.98, 0.82, 0.44))
	sub_panel.add_child(_comic_speaker)

	_comic_line = Label.new()
	_comic_line.position = Vector2(24, 44)
	_comic_line.size = Vector2(900, 64)
	_comic_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comic_line.add_theme_font_size_override("font_size", 18)
	_comic_line.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98))
	sub_panel.add_child(_comic_line)

	_comic_page_lbl = Label.new()
	_comic_page_lbl.position = Vector2(940, 16)
	_comic_page_lbl.size = Vector2(156, 24)
	_comic_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_comic_page_lbl.add_theme_font_size_override("font_size", 13)
	_comic_page_lbl.add_theme_color_override("font_color", Color(0.65, 0.80, 0.88))
	sub_panel.add_child(_comic_page_lbl)

	var next_btn := Button.new()
	next_btn.position = Vector2(956, 62)
	next_btn.size = Vector2(140, 42)
	next_btn.text = "下一格 [空格]"
	next_btn.add_theme_font_size_override("font_size", 14)
	UiTheme.style_button(next_btn, "cyan")
	next_btn.focus_mode = Control.FOCUS_NONE
	next_btn.pressed.connect(advance)
	sub_panel.add_child(next_btn)


class CastShadow extends Control:
	var tex: Texture2D
	var sprite_size: Vector2 = Vector2(100, 100)
	var dir: Vector2 = Vector2.ZERO
	var shadow_alpha: float = 0.44
	var contact_tex: Texture2D

	func _draw() -> void:
		var w := sprite_size.x
		var h := sprite_size.y
		if contact_tex:
			var cw := maxf(w * 0.78, 36.0)
			var ch := maxf(cw * 0.24, 12.0)
			draw_texture_rect(contact_tex, Rect2((w - cw) * 0.5, h - ch * 0.65, cw, ch), false, Color(1.0, 1.0, 1.0, 1.0))
		if not tex or dir.length() < 0.05:
			return
		var tsize := tex.get_size()
		if tsize.x <= 1.0 or tsize.y <= 1.0:
			return
		var sc := minf(w / tsize.x, h / tsize.y)
		var dw := tsize.x * sc
		var dh := tsize.y * sc
		var dx := (w - dw) * 0.5
		var dy := (h - dh) * 0.5
		var foot_y := dy + dh
		var sy := clampf(0.26 + absf(dir.y) * 0.16, 0.22, 0.44)
		var skew := dir.x * 0.72
		var x_axis := Vector2(1.0, 0.0)
		var y_axis: Vector2
		var origin: Vector2
		if dir.y <= 0.0:
			y_axis = Vector2(-skew, sy)
			origin = Vector2(skew * foot_y, foot_y * (1.0 - sy))
		else:
			y_axis = Vector2(-skew, -sy)
			origin = Vector2(skew * foot_y, foot_y * (1.0 + sy))
		draw_set_transform_matrix(Transform2D(x_axis, y_axis, origin))
		draw_texture_rect(tex, Rect2(dx, dy, dw, dh), false, Color(0.01, 0.02, 0.05, shadow_alpha))
		draw_set_transform_matrix(Transform2D.IDENTITY)


func _make_comic_radial_tex(col: Color, w: int = 64, h: int = 32) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := (w - 1) * 0.5
	var cy := (h - 1) * 0.5
	for y in h:
		for x in w:
			var dx := (x - cx) / maxf(cx, 1.0)
			var dy := (y - cy) / maxf(cy, 1.0)
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = pow(a, 1.35) * col.a
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)


func _comic_layout_rects(layout_id: String, count: int) -> Array[Rect2]:
	if count >= 4:
		if layout_id == "4_top1_mid2_bot1":
			return [
				Rect2(0, 0, 1120, 162),
				Rect2(0, 174, 552, 162),
				Rect2(568, 174, 552, 162),
				Rect2(0, 348, 1120, 164),
			]
		return [
			Rect2(0, 0, 620, 250),
			Rect2(634, 0, 486, 250),
			Rect2(0, 262, 486, 250),
			Rect2(500, 262, 620, 250),
		]
	if layout_id == "3_top1_bot2":
		return [
			Rect2(0, 0, 1120, 250),
			Rect2(0, 262, 552, 250),
			Rect2(568, 262, 552, 250),
		]
	return [
		Rect2(0, 0, 620, 250),
		Rect2(634, 0, 486, 250),
		Rect2(0, 262, 1120, 250),
	]


func _build_comic_sheet(sheet_idx: int) -> void:
	if sheet_idx < 0 or sheet_idx >= _comic_sheets.size() or not _comic_page_root:
		_request_close()
		return
	_comic_sheet_idx = sheet_idx
	for ch in _comic_page_root.get_children():
		ch.queue_free()
	_comic_frames.clear()
	_comic_arts.clear()
	_comic_layer_nodes.clear()
	_comic_borders.clear()

	var sheet: Dictionary = _comic_sheets[sheet_idx]
	_comic_pages = sheet.get("panels", [])
	var rects := _comic_layout_rects(str(sheet.get("layout", "3_top2_bot1")), _comic_pages.size())
	for i in mini(_comic_pages.size(), rects.size()):
		var r: Rect2 = rects[i]
		var holder := Control.new()
		holder.position = r.position
		holder.size = r.size
		holder.pivot_offset = r.size * 0.5
		holder.clip_contents = true
		holder.visible = true
		_comic_page_root.add_child(holder)

		var bg_tex := TextureRect.new()
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.custom_minimum_size = Vector2.ZERO
		bg_tex.texture = _load_tex(str(_comic_pages[i]["tex"]))
		bg_tex.position = Vector2.ZERO
		bg_tex.size = r.size
		bg_tex.pivot_offset = r.size * 0.5
		bg_tex.modulate = Color(0.24, 0.26, 0.34, 1.0)
		holder.add_child(bg_tex)

		var layer_root := Control.new()
		layer_root.position = Vector2.ZERO
		layer_root.size = r.size
		holder.add_child(layer_root)
		for linfo in _comic_pages[i].get("layers", []):
			var lpos: Vector2 = linfo["pos"]
			var lsize: Vector2 = linfo["size"]
			var ltint: Color = linfo.get("tint", Color(1.0, 1.0, 1.0, 1.0))
			var dl: float = float(linfo["delay"])
			var du: float = float(linfo["dur"])
			var ltex := _load_tex(str(linfo["tex"]))
			if bool(linfo.get("shadow", false)):
				var sh := CastShadow.new()
				sh.tex = ltex
				sh.sprite_size = lsize
				sh.dir = linfo.get("shadow_dir", Vector2.ZERO)
				sh.shadow_alpha = float(linfo.get("shadow_alpha", 0.46))
				sh.contact_tex = _make_comic_radial_tex(Color(0.01, 0.02, 0.04, 0.74), 64, 24)
				sh.position = lpos
				sh.size = lsize
				sh.pivot_offset = lsize * 0.5
				sh.modulate = Color(1.0, 1.0, 1.0, 0.0)
				sh.set_meta("target_pos", lpos)
				sh.set_meta("offset", linfo["offset"])
				sh.set_meta("scale_from", linfo["scale"])
				sh.set_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
				sh.set_meta("delay", dl)
				sh.set_meta("dur", du)
				layer_root.add_child(sh)
			if linfo.has("glow"):
				var gcol: Color = linfo["glow"]
				var gl_s := maxf(lsize.x, lsize.y) * 1.45
				var gl_pos := lpos + lsize * 0.5 - Vector2(gl_s, gl_s) * 0.5
				var gl := TextureRect.new()
				gl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				gl.stretch_mode = TextureRect.STRETCH_SCALE
				gl.texture = _make_comic_radial_tex(gcol, 64, 64)
				gl.position = gl_pos
				gl.size = Vector2(gl_s, gl_s)
				gl.pivot_offset = gl.size * 0.5
				gl.modulate = Color(1.0, 1.0, 1.0, 0.0)
				gl.set_meta("target_pos", gl_pos)
				gl.set_meta("offset", linfo["offset"])
				gl.set_meta("scale_from", linfo["scale"])
				gl.set_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
				gl.set_meta("delay", dl)
				gl.set_meta("dur", du)
				layer_root.add_child(gl)
			var sp := TextureRect.new()
			sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			sp.custom_minimum_size = Vector2.ZERO
			sp.texture = ltex
			sp.position = lpos
			sp.size = lsize
			sp.pivot_offset = lsize * 0.5
			sp.modulate = Color(ltint.r, ltint.g, ltint.b, 0.0)
			sp.set_meta("target_pos", lpos)
			sp.set_meta("offset", linfo["offset"])
			sp.set_meta("scale_from", linfo["scale"])
			sp.set_meta("target_tint", ltint)
			sp.set_meta("delay", dl)
			sp.set_meta("dur", du)
			layer_root.add_child(sp)
			sp.set_size(lsize)

		var brd := UiTheme.OrnamentFrame.new()
		brd.position = Vector2.ZERO
		brd.size = r.size
		brd.accent_color = Color(0.96, 0.78, 0.40, 0.88)
		brd.corner_len = 12.0
		holder.add_child(brd)

		_comic_frames.append(holder)
		_comic_arts.append(bg_tex)
		_comic_layer_nodes.append(layer_root)
		_comic_borders.append(brd)
	_show_comic_page(0)


func play(act_id: String) -> void:
	if not _comic_modal:
		return
	if open_cb.is_valid():
		open_cb.call()
	_comic_modal.visible = true
	if get_viewport().gui_get_focus_owner():
		get_viewport().gui_release_focus()
	var unlocked_act2 := SaveState.clears >= 1 or SaveState.unlocked_enemies.has("guard")
	var unlocked_act3 := SaveState.clears >= 1 or SaveState.unlocked_enemies.has("boss_abyss")
	var unlocked_act4 := SaveState.clears >= 1 or SaveState.unlocked_enemies.has("boss_sanctum")
	var unlocked_act5 := SaveState.clears >= 2 or SaveState.unlocked_enemies.has("dark_core")
	if act_id == "act5" and not unlocked_act5:
		act_id = "act4" if unlocked_act4 else ("act3" if unlocked_act3 else ("act2" if unlocked_act2 else "act1"))
	if act_id == "act4" and not unlocked_act4:
		act_id = "act3" if unlocked_act3 else ("act2" if unlocked_act2 else "act1")
	if act_id == "act3" and not unlocked_act3:
		act_id = "act2" if unlocked_act2 else "act1"
	if act_id == "act2" and not unlocked_act2:
		act_id = "act1"
	_comic_cur_act = act_id
	if _comic_act1_btn:
		UiTheme.style_button(_comic_act1_btn, "amber" if act_id == "act1" else "ghost")
	if _comic_act2_btn:
		_comic_act2_btn.disabled = not unlocked_act2
		_comic_act2_btn.text = "第二幕" if unlocked_act2 else "二幕[锁]"
		UiTheme.style_button(_comic_act2_btn, "cyan" if act_id == "act2" else "ghost")
	if _comic_act3_btn:
		_comic_act3_btn.disabled = not unlocked_act3
		_comic_act3_btn.text = "第三幕" if unlocked_act3 else "三幕[锁]"
		UiTheme.style_button(_comic_act3_btn, "amber" if act_id == "act3" else "ghost")
	if _comic_act4_btn:
		_comic_act4_btn.disabled = not unlocked_act4
		_comic_act4_btn.text = "第四幕" if unlocked_act4 else "四幕[锁]"
		UiTheme.style_button(_comic_act4_btn, "cyan" if act_id == "act4" else "ghost")
	if _comic_act5_btn:
		_comic_act5_btn.disabled = not unlocked_act5
		_comic_act5_btn.text = "第五幕" if unlocked_act5 else "五幕[锁]"
		UiTheme.style_button(_comic_act5_btn, "amber" if act_id == "act5" else "ghost")
	_comic_idx = 0
	_comic_sheet_idx = 0
	_comic_sheets.clear()
	if act_id == "act1":
		SaveState.mark_comic_seen("act1_prologue")
		_comic_title.text = "序章 · 第一幕《熄灭前夜的约定》"
		_comic_sheets = [
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act1_p1_bg.png",
						"voice": "res://assets/audio/voice/act1_p1.wav",
						"speaker": "奥林（先生） · 记忆中的声音",
						"line": "「记住，火苗要朝里护着……千万别让森林里的东西看见它。」",
						"zoom_from": Vector2(1.00, 1.00), "zoom_to": Vector2(1.05, 1.05),
						"pos_from": Vector2(-4, 0), "pos_to": Vector2(4, -3),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_p1_orin.png", "pos": Vector2(124, 34), "size": Vector2(138, 210), "offset": Vector2(-34, 10), "scale": Vector2(0.95, 0.95), "delay": 0.14, "dur": 0.45, "shadow": true, "tint": Color(1.0, 0.94, 0.84, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_p1_sylva.png", "pos": Vector2(388, 70), "size": Vector2(82, 174), "offset": Vector2(34, 10), "scale": Vector2(0.95, 0.95), "delay": 0.24, "dur": 0.45, "shadow": true, "tint": Color(1.0, 0.94, 0.84, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act1_s1_p2_bg.png",
						"voice": "res://assets/audio/voice/act1_p2.wav",
						"speaker": "旁白 · 五十年后的暴雨清晨",
						"line": "五十年后的某个清晨，檐下那盏从未摇晃过的风灯，第一次发出了将熄的嗡鸣。",
						"zoom_from": Vector2(1.04, 1.04), "zoom_to": Vector2(1.00, 1.00),
						"pos_from": Vector2(6, -2), "pos_to": Vector2(-4, 2),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_p1_lantern.png", "pos": Vector2(106, 100), "size": Vector2(40, 56), "offset": Vector2(0, 14), "scale": Vector2(0.80, 0.80), "delay": 0.14, "dur": 0.42, "shadow": true, "glow": Color(1.0, 0.72, 0.30, 0.48), "tint": Color(0.96, 0.92, 0.86, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_s1_p2_sylva.png", "pos": Vector2(246, 26), "size": Vector2(132, 218), "offset": Vector2(34, 10), "scale": Vector2(0.94, 0.94), "delay": 0.24, "dur": 0.46, "shadow": true, "tint": Color(0.90, 0.93, 0.98, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act1_s1_p3_bg.png",
						"voice": "res://assets/audio/voice/act1_p3.wav",
						"speaker": "旁白 · 空荡的木桩",
						"line": "先生不见了。木桩上只留半封被水渍洇开的旧信，最后一行勉强辨认出三个字——『别找我』。",
						"zoom_from": Vector2(1.00, 1.00), "zoom_to": Vector2(1.05, 1.05),
						"pos_from": Vector2(0, 4), "pos_to": Vector2(-6, -2),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_s1_p3_letter.png", "pos": Vector2(204, 178), "size": Vector2(68, 52), "offset": Vector2(-12, 12), "scale": Vector2(0.78, 0.78), "delay": 0.16, "dur": 0.42, "shadow": true, "tint": Color(0.92, 0.92, 0.96, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_p2_orin.png", "pos": Vector2(548, 18), "size": Vector2(114, 228), "offset": Vector2(36, 8), "scale": Vector2(0.92, 0.92), "delay": 0.28, "dur": 0.48, "shadow": true, "tint": Color(0.95, 0.95, 0.98, 1.0)},
						],
					},
				],
			},
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act1_s2_p1_bg.png",
						"voice": "res://assets/audio/voice/act1_p4.wav",
						"speaker": "希露 · 语音",
						"line": "「不对……昨天这里明明还开着白花，怎么一夜之间全枯了？」",
						"zoom_from": Vector2(1.00, 1.00), "zoom_to": Vector2(1.05, 1.05),
						"pos_from": Vector2(-4, 0), "pos_to": Vector2(4, -3),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_s2_p1_sylva.png", "pos": Vector2(388, 18), "size": Vector2(124, 222), "offset": Vector2(34, 10), "scale": Vector2(0.94, 0.94), "delay": 0.20, "dur": 0.46, "shadow": true, "tint": Color(0.90, 0.91, 0.97, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act1_s2_p2_bg.png",
						"voice": "res://assets/audio/voice/act1_p5.wav",
						"speaker": "旁白 · 共振的初火",
						"line": "怀里那枚先生从小禁止她摘下的「初火之萼」吊坠，正朝着圣殿方向剧烈发烫共振。",
						"zoom_from": Vector2(1.04, 1.04), "zoom_to": Vector2(1.00, 1.00),
						"pos_from": Vector2(6, -2), "pos_to": Vector2(-4, 2),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_s2_p2_sylva.png", "pos": Vector2(56, 14), "size": Vector2(166, 242), "offset": Vector2(-32, 10), "scale": Vector2(0.95, 0.95), "delay": 0.16, "dur": 0.44, "tint": Color(0.92, 0.94, 0.98, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_s2_p2_calyx.png", "pos": Vector2(284, 62), "size": Vector2(118, 152), "offset": Vector2(0, 18), "scale": Vector2(0.74, 0.74), "delay": 0.30, "dur": 0.45, "glow": Color(0.32, 0.90, 0.94, 0.40)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act1_p3_bg.png",
						"voice": "res://assets/audio/voice/act1_p6.wav",
						"speaker": "希露 · 语音",
						"line": "「先生，您到底瞒着我去了哪里……这一次，我一定要亲眼看到真相。」",
						"zoom_from": Vector2(1.00, 1.00), "zoom_to": Vector2(1.05, 1.05),
						"pos_from": Vector2(0, 4), "pos_to": Vector2(-6, -2),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_p3_lantern.png", "pos": Vector2(342, 4), "size": Vector2(44, 76), "offset": Vector2(0, -24), "scale": Vector2(0.88, 0.88), "delay": 0.14, "dur": 0.44, "glow": Color(1.0, 0.75, 0.34, 0.50), "tint": Color(0.96, 0.93, 0.88, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_p3_sylva.png", "pos": Vector2(246, 22), "size": Vector2(150, 208), "offset": Vector2(-52, 8), "scale": Vector2(0.93, 0.93), "delay": 0.26, "dur": 0.48, "shadow": true, "tint": Color(0.94, 0.96, 0.95, 1.0)},
						],
					},
				],
			},
		]
	elif act_id == "act2":
		SaveState.mark_comic_seen("act2_footprint")
		_comic_title.text = "第二幕《窃火者的足迹》"
		_comic_sheets = [
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act2_s1_p1_bg.png",
						"voice": "res://assets/audio/voice/act2_p1.wav",
						"speaker": "希露 · 古碑前",
						"line": "「这不是探路留下的记号……先生是一路杀过去的？」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act2_s1_p1_sylva.png", "pos": Vector2(360, 56), "size": Vector2(144, 190), "offset": Vector2(30, 10), "scale": Vector2(0.95, 0.95), "delay": 0.16, "dur": 0.45, "shadow": true, "tint": Color(0.92, 0.94, 0.96, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act2_s1_p2_bg.png",
						"voice": "res://assets/audio/voice/act2_p2.wav",
						"speaker": "旁白 · 守卫临终的低语",
						"line": "林灵并不想伤她，却死死盯着她胸口的吊坠——『……窃火之血……不准再靠近……』",
						"layers": [
							{"tex": "res://assets/smoke/comics/act2_s1_p2_spirit.png", "pos": Vector2(170, 24), "size": Vector2(151, 212), "offset": Vector2(0, 16), "scale": Vector2(0.90, 0.90), "delay": 0.18, "dur": 0.48, "glow": Color(0.54, 0.78, 0.96, 0.36), "tint": Color(0.92, 0.95, 0.98, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act2_s1_p3_bg.png",
						"voice": "res://assets/audio/voice/act2_p3.wav",
						"speaker": "希露 · 错愕的真相一角",
						"line": "「『窃火』……？先生当年救我的那缕火，根本不是什么森海的恩赐？」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act2_s1_p3_sylva.png", "pos": Vector2(210, 22), "size": Vector2(109, 224), "offset": Vector2(-34, 8), "scale": Vector2(0.94, 0.94), "delay": 0.18, "dur": 0.46, "shadow": true, "glow": Color(0.32, 0.90, 0.94, 0.34), "tint": Color(0.93, 0.94, 0.97, 1.0)},
						],
					},
				],
			},
			{
				"layout": "3_top1_bot2",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act2_s2_p1_bg.png",
						"voice": "res://assets/audio/voice/act2_p4.wav",
						"speaker": "旁白 · 沼泽边缘",
						"line": "石阶尽头没有等她的人，只有被沼泽毒雾腐蚀得千疮百孔的旧衣角。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act2_s2_p1_relic.png", "pos": Vector2(300, 92), "size": Vector2(145, 146), "offset": Vector2(-16, 12), "scale": Vector2(0.86, 0.86), "delay": 0.16, "dur": 0.44, "shadow": true, "tint": Color(0.90, 0.93, 0.92, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act2_s2_p2_bg.png",
						"voice": "res://assets/audio/voice/act2_p5.wav",
						"speaker": "旁白 · 深渊水母的窥视",
						"line": "沼泽深处的意志苏醒了，它认出了那缕失窃已久的初火。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act2_s2_p2_tentacles.png", "pos": Vector2(164, 12), "size": Vector2(225, 228), "offset": Vector2(0, 18), "scale": Vector2(0.90, 0.90), "delay": 0.18, "dur": 0.48, "glow": Color(0.34, 0.72, 0.98, 0.38), "tint": Color(0.92, 0.94, 0.99, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act2_s2_p3_bg.png",
						"voice": "res://assets/audio/voice/act2_p6.wav",
						"speaker": "希露 · 决意前行",
						"line": "「哪怕是偷来的火……那也是先生用命护下来的光！」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act2_s2_p3_sylva.png", "pos": Vector2(180, 28), "size": Vector2(150, 218), "offset": Vector2(-36, 8), "scale": Vector2(0.94, 0.94), "delay": 0.20, "dur": 0.46, "shadow": true, "glow": Color(0.36, 0.92, 0.84, 0.32), "tint": Color(0.94, 0.96, 0.95, 1.0)},
						],
					},
				],
			},
		]
	elif act_id == "act3":
		SaveState.mark_comic_seen("act3_theft")
		_comic_title.text = "第三幕《求而不得，唯有强夺》"
		_comic_sheets = [
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act3_s1_p1_bg.png",
						"voice": "res://assets/audio/voice/act3_p1.wav",
						"speaker": "奥林（青年） · 母树圣坛前",
						"line": "「求求你……她还是个刚出生的小精灵，只要一缕微火就能活下来！」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act3_s1_p1_orin_baby.png", "pos": Vector2(236, 48), "size": Vector2(154, 194), "offset": Vector2(-24, 12), "scale": Vector2(0.95, 0.95), "delay": 0.16, "dur": 0.46, "shadow": true, "tint": Color(0.92, 0.94, 0.98, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act3_s1_p2_bg.png",
						"voice": "res://assets/audio/voice/act3_p2.wav",
						"speaker": "旁白 · 母树的拒绝",
						"line": "可维系森海秩序的母树没有垂怜。在漫长的枯荣法则里，一条脆弱的生命不值得动摇树心。",
						"layers": [],
					},
					{
						"tex": "res://assets/smoke/comics/act3_s1_p3_bg.png",
						"voice": "res://assets/audio/voice/act3_p3.wav",
						"speaker": "奥林（青年） · 决裂",
						"line": "「既然你救森海不救她……那就别怪我，亲手从你手里抢！」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act3_s1_p3_orin_blood.png", "pos": Vector2(360, 26), "size": Vector2(145, 216), "offset": Vector2(-38, 8), "scale": Vector2(0.94, 0.94), "delay": 0.18, "dur": 0.45, "shadow": true, "glow": Color(0.98, 0.56, 0.24, 0.34), "tint": Color(0.96, 0.92, 0.88, 1.0)},
						],
					},
				],
			},
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act3_s2_p1_bg.png",
						"voice": "res://assets/audio/voice/act3_p4.wav",
						"speaker": "旁白 · 硬抢初火",
						"line": "那一夜他强夺了一缕初火，也在森海和自己身上种下了无法逆转的诅咒。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act3_s2_p1_orin_steal.png", "pos": Vector2(236, 18), "size": Vector2(152, 218), "offset": Vector2(-28, 12), "scale": Vector2(0.92, 0.92), "delay": 0.18, "dur": 0.46, "shadow": true, "glow": Color(0.36, 0.88, 0.98, 0.40), "tint": Color(0.94, 0.94, 0.99, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act3_s2_p2_bg.png",
						"voice": "res://assets/audio/voice/act3_p5.wav",
						"speaker": "旁白 · 「灯下」的五十年谎言",
						"line": "精灵的一岁抵得上凡人五载。他在「灯下」陪她长大，自己却替她硬扛了整整五十年的枯荣反噬。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_p1_sylva.png", "pos": Vector2(226, 74), "size": Vector2(82, 166), "offset": Vector2(24, 8), "scale": Vector2(0.94, 0.94), "delay": 0.22, "dur": 0.44, "shadow": true, "tint": Color(1.0, 0.94, 0.84, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_p1_orin.png", "pos": Vector2(104, 38), "size": Vector2(132, 202), "offset": Vector2(-24, 8), "scale": Vector2(0.94, 0.94), "delay": 0.14, "dur": 0.44, "shadow": true, "tint": Color(1.0, 0.94, 0.84, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act3_s2_p3_bg.png",
						"voice": "res://assets/audio/voice/act3_p6.wav",
						"speaker": "奥林（中年） · 独赴死局",
						"line": "「债是我欠的，火是我抢的——五十年了，该回去还给它了。」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_s1_p3_letter.png", "pos": Vector2(290, 168), "size": Vector2(68, 52), "offset": Vector2(-10, 10), "scale": Vector2(0.80, 0.80), "delay": 0.14, "dur": 0.40, "shadow": true, "tint": Color(0.94, 0.94, 0.96, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_p2_orin.png", "pos": Vector2(640, 22), "size": Vector2(114, 222), "offset": Vector2(36, 8), "scale": Vector2(0.92, 0.92), "delay": 0.24, "dur": 0.48, "shadow": true, "tint": Color(0.94, 0.95, 0.97, 1.0)},
						],
					},
				],
			},
			{
				"layout": "3_top1_bot2",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act3_s3_p1_bg.png",
						"voice": "res://assets/audio/voice/act3_p7.wav",
						"speaker": "希露 · 记忆幻象消散",
						"line": "「原来您从来不是什么守灯人……您是为了我，与整片森海为敌的罪人啊……」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act3_s3_p1_sylva_cry.png", "pos": Vector2(516, 18), "size": Vector2(88, 224), "offset": Vector2(0, 12), "scale": Vector2(0.95, 0.95), "delay": 0.18, "dur": 0.46, "shadow": true, "glow": Color(0.88, 0.80, 0.44, 0.30), "tint": Color(0.92, 0.95, 0.97, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act3_s3_p2_bg.png",
						"voice": "res://assets/audio/voice/act3_p8.wav",
						"speaker": "希露 · 擦干眼泪",
						"line": "「如果您想用自己的命去还这笔债——我偏不答应！」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act3_s3_p2_sylva_resolve.png", "pos": Vector2(120, 22), "size": Vector2(129, 224), "offset": Vector2(-28, 10), "scale": Vector2(0.94, 0.94), "delay": 0.18, "dur": 0.45, "shadow": true, "glow": Color(0.98, 0.84, 0.46, 0.30), "tint": Color(0.96, 0.95, 0.92, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act3_s3_p3_bg.png",
						"voice": "res://assets/audio/voice/act3_p9.wav",
						"speaker": "旁白 · 踏入枯荣圣殿",
						"line": "第三层『枯荣圣殿』的大门轰然洞开，宿命的尽头就在前方。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act3_s3_p3_sylva_back.png", "pos": Vector2(204, 34), "size": Vector2(138, 214), "offset": Vector2(0, 14), "scale": Vector2(0.92, 0.92), "delay": 0.20, "dur": 0.48, "shadow": true, "glow": Color(1.0, 0.86, 0.48, 0.36), "tint": Color(0.97, 0.94, 0.88, 1.0)},
						],
					},
				],
			},
		]
	elif act_id == "act4":
		SaveState.mark_comic_seen("act4_return")
		_comic_title.text = "第四幕 · 一周目结局《停滞的归途》"
		_comic_sheets = [
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act4_s1_p1_bg.png",
						"voice": "res://assets/audio/voice/act4_p1.wav",
						"speaker": "奥林 · 树心前的残影",
						"line": "「……傻孩子，不是让你别来吗。」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act4_s1_p1_orin_roots.png", "pos": Vector2(256, 20), "size": Vector2(107, 224), "offset": Vector2(0, 14), "scale": Vector2(0.95, 0.95), "delay": 0.16, "dur": 0.46, "shadow": true, "glow": Color(1.0, 0.84, 0.42, 0.34), "tint": Color(0.96, 0.93, 0.86, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act4_s1_p2_bg.png",
						"voice": "res://assets/audio/voice/act4_p2.wav",
						"speaker": "旁白 · 来不及的归还",
						"line": "火萼已经归位，森海的暴走暂时平息，可吞噬了窃火者的树心封印却已经合拢。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act4_s1_p2_sylva_reach.png", "pos": Vector2(72, 24), "size": Vector2(180, 218), "offset": Vector2(-36, 8), "scale": Vector2(0.94, 0.94), "delay": 0.18, "dur": 0.45, "shadow": true, "tint": Color(0.96, 0.93, 0.88, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act4_s1_p3_bg.png",
						"voice": "res://assets/audio/voice/act4_p3.wav",
						"speaker": "奥林 · 穿越光幕抛出的遗物",
						"line": "「收好它……只要表针还能重新走动，我们就还有……再见的一天。」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act4_watch.png", "pos": Vector2(490, 56), "size": Vector2(138, 158), "offset": Vector2(0, -18), "scale": Vector2(0.84, 0.84), "delay": 0.20, "dur": 0.48, "glow": Color(1.0, 0.86, 0.48, 0.48), "tint": Color(1.0, 0.96, 0.88, 1.0)},
						],
					},
				],
			},
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act4_s2_p1_bg.png",
						"voice": "res://assets/audio/voice/act4_p4.wav",
						"speaker": "旁白 · 寂静的树心",
						"line": "树心陷入了沉睡，森海暂时保住了春天，但先生留在了时间停滞的另一侧。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act4_s2_p1_sylva_kneel_watch.png", "pos": Vector2(236, 46), "size": Vector2(146, 200), "offset": Vector2(0, 12), "scale": Vector2(0.95, 0.95), "delay": 0.16, "dur": 0.46, "shadow": true, "tint": Color(0.94, 0.95, 0.98, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act4_s2_p2_bg.png",
						"voice": "res://assets/audio/voice/act4_p5.wav",
						"speaker": "希露 · 怀表指针的微颤",
						"line": "「表盘里……还锁着当年圣殿异变的真相？」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act4_watch.png", "pos": Vector2(174, 86), "size": Vector2(128, 146), "offset": Vector2(0, 12), "scale": Vector2(0.86, 0.86), "delay": 0.18, "dur": 0.45, "shadow": true, "glow": Color(1.0, 0.84, 0.46, 0.42), "tint": Color(1.0, 0.95, 0.86, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act4_s2_p3_bg.png",
						"voice": "res://assets/audio/voice/act4_p6.wav",
						"speaker": "旁白 · 开启轮回的誓言",
						"line": "获得关键道具【停走的黄铜怀表】——带着它重返森海深处，或许能揪出真正令树心狂乱的元凶。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act4_s2_p3_sylva_stand.png", "pos": Vector2(246, 16), "size": Vector2(108, 228), "offset": Vector2(-34, 8), "scale": Vector2(0.95, 0.95), "delay": 0.18, "dur": 0.46, "shadow": true, "tint": Color(0.96, 0.97, 0.94, 1.0)},
						],
					},
				],
			},
		]
	elif act_id == "act5":
		SaveState.mark_comic_seen("act5_true_end")
		_comic_title.text = "第五幕 · 真结局《弑暗归灯》"
		_comic_sheets = [
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act5_s1_p1_bg.png",
						"voice": "res://assets/audio/voice/act5_p1.wav",
						"speaker": "旁白 · 逼出寄生黑暗物",
						"line": "当【停走的黄铜怀表】再次响起滴答声，一直潜伏在树心深处、令母树发狂衰败的黑暗物终于无所遁形。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act5_s1_p1_dark_core.png", "pos": Vector2(214, 28), "size": Vector2(194, 184), "offset": Vector2(0, 14), "scale": Vector2(0.84, 0.84), "delay": 0.16, "dur": 0.46, "glow": Color(0.68, 0.24, 0.92, 0.46), "tint": Color(0.96, 0.90, 1.0, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act5_s1_p2_bg.png",
						"voice": "res://assets/audio/voice/act5_p2.wav",
						"speaker": "希露 · 斩碎黑暗源头",
						"line": "「原来让森海枯萎的从来不是先生的火——而是藏在树心里的你！」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act5_s1_p2_sylva_slash.png", "pos": Vector2(166, 14), "size": Vector2(162, 224), "offset": Vector2(-34, 10), "scale": Vector2(0.92, 0.92), "delay": 0.18, "dur": 0.44, "glow": Color(0.46, 0.98, 0.72, 0.36), "tint": Color(0.98, 0.98, 0.94, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act5_s1_p3_bg.png",
						"voice": "res://assets/audio/voice/act5_p3.wav",
						"speaker": "奥林 · 藤蔓松开，重获新生",
						"line": "「……你这丫头，比当年我抢火的时候还倔啊。」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act5_s1_p3_catch.png", "pos": Vector2(464, 34), "size": Vector2(196, 212), "offset": Vector2(0, 12), "scale": Vector2(0.95, 0.95), "delay": 0.20, "dur": 0.48, "shadow": true, "glow": Color(1.0, 0.88, 0.56, 0.28), "tint": Color(0.98, 0.96, 0.92, 1.0)},
						],
					},
				],
			},
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act5_s2_p1_bg.png",
						"voice": "res://assets/audio/voice/act5_p4.wav",
						"speaker": "旁白 · 并肩走出的清晨",
						"line": "枯荣终于不再是诅咒，而重新变回了森海的四季。",
						"layers": [
							{"tex": "res://assets/smoke/comics/act5_s2_p1_walk_home.png", "pos": Vector2(246, 20), "size": Vector2(138, 226), "offset": Vector2(-28, 10), "scale": Vector2(0.94, 0.94), "delay": 0.16, "dur": 0.46, "shadow": true, "tint": Color(1.0, 0.97, 0.90, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act5_s2_p2_bg.png",
						"voice": "res://assets/audio/voice/act5_p5.wav",
						"speaker": "奥林 · 重新走动的怀表",
						"line": "「回去煮壶茶吧，这次哪儿也不去了。」",
						"layers": [
							{"tex": "res://assets/smoke/comics/act4_watch.png", "pos": Vector2(276, 128), "size": Vector2(102, 116), "offset": Vector2(0, 10), "scale": Vector2(0.88, 0.88), "delay": 0.18, "dur": 0.44, "shadow": true, "glow": Color(1.0, 0.88, 0.54, 0.34), "tint": Color(1.0, 0.96, 0.88, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act5_s2_p3_bg.png",
						"voice": "res://assets/audio/voice/act5_p6.wav",
						"speaker": "旁白 · 真结局收束",
						"line": "真结局达成——只要灯下有人，再漫长的冬夜也终会迎来春天。",
						"layers": [],
					},
				],
			},
		]
	_build_comic_sheet(0)


func _show_comic_page(idx: int) -> void:
	if idx < 0 or idx >= _comic_pages.size() or idx >= _comic_frames.size():
		_request_close()
		return
	_comic_idx = idx
	var pg: Dictionary = _comic_pages[idx]
	_comic_speaker.text = str(pg["speaker"])
	_comic_line.text = str(pg["line"])
	_comic_page_lbl.text = "第 %d/%d 页 · %d/%d 格" % [_comic_sheet_idx + 1, _comic_sheets.size(), idx + 1, _comic_pages.size()]
	var voice_len := 0.0
	if _comic_voice:
		_comic_voice.stop()
		var vpath := str(pg.get("voice", ""))
		if vpath != "" and FileAccess.file_exists(vpath):
			var vstream := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(vpath))
			if vstream:
				voice_len = vstream.get_length()
				_comic_voice.stream = vstream
				_comic_voice.volume_db = Sfx.sfx_db()
				_comic_voice.play()
	Sfx.play("spore", -10.0)
	for i in _comic_frames.size():
		if i < idx:
			_comic_frames[i].modulate = Color(0.54, 0.58, 0.66, 1.0)
			_comic_arts[i].modulate = Color(1.0, 1.0, 1.0, 1.0)
			for sp in _comic_layer_nodes[i].get_children():
				sp.modulate = sp.get_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
				sp.position = sp.get_meta("target_pos")
				sp.scale = Vector2.ONE
		elif i > idx:
			_comic_frames[i].modulate = Color(1.0, 1.0, 1.0, 1.0)
			_comic_arts[i].modulate = Color(0.24, 0.26, 0.34, 1.0)
			for sp in _comic_layer_nodes[i].get_children():
				sp.modulate.a = 0.0
	var cur_frame := _comic_frames[idx]
	var cur_art := _comic_arts[idx]
	cur_frame.modulate = Color(1.0, 1.0, 1.0, 1.0)
	cur_frame.scale = Vector2(0.985, 0.985)
	cur_art.scale = Vector2.ONE
	cur_art.position = Vector2.ZERO
	_comic_line.visible_ratio = 0.0
	if _comic_tween and _comic_tween.is_valid():
		_comic_tween.kill()
	_comic_tween = create_tween()
	_comic_tween.set_parallel(true)
	_comic_tween.tween_property(cur_frame, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_comic_tween.tween_property(cur_art, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for sp in _comic_layer_nodes[idx].get_children():
		var tpos: Vector2 = sp.get_meta("target_pos")
		var off: Vector2 = sp.get_meta("offset")
		var sc: Vector2 = sp.get_meta("scale_from")
		var dl: float = float(sp.get_meta("delay"))
		var du: float = float(sp.get_meta("dur"))
		sp.position = tpos + off
		sp.scale = sc
		var tt: Color = sp.get_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
		sp.modulate = Color(tt.r, tt.g, tt.b, 0.0)
		_comic_tween.tween_property(sp, "modulate:a", tt.a, du * 0.72).set_delay(dl)
		_comic_tween.tween_property(sp, "position", tpos, du).set_delay(dl).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_comic_tween.tween_property(sp, "scale", Vector2.ONE, du).set_delay(dl).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var sub_dur := clampf(voice_len * 0.88, 1.15, 22.0) if voice_len > 0.0 else 1.15
	_comic_tween.tween_property(_comic_line, "visible_ratio", 1.0, sub_dur)


func advance() -> void:
	if _comic_line and _comic_line.visible_ratio < 0.98:
		if _comic_tween and _comic_tween.is_valid():
			_comic_tween.kill()
		if _comic_idx < _comic_frames.size():
			_comic_frames[_comic_idx].modulate = Color(1.0, 1.0, 1.0, 1.0)
			_comic_frames[_comic_idx].scale = Vector2.ONE
			_comic_arts[_comic_idx].modulate = Color(1.0, 1.0, 1.0, 1.0)
			for sp in _comic_layer_nodes[_comic_idx].get_children():
				sp.modulate = sp.get_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
				sp.position = sp.get_meta("target_pos")
				sp.scale = Vector2.ONE
		_comic_line.visible_ratio = 1.0
		return
	if _comic_idx + 1 < _comic_pages.size():
		_show_comic_page(_comic_idx + 1)
	elif _comic_sheet_idx + 1 < _comic_sheets.size():
		_build_comic_sheet(_comic_sheet_idx + 1)
	else:
		if _comic_voice:
			_comic_voice.stop()
		_request_close()

