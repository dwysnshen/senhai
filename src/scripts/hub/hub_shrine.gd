extends Node
## 营地「森海回响石龛 · 挑战誓约」弹窗模块。

const UiTheme := preload("res://scripts/core/ui_theme.gd")

var close_cb: Callable
var refresh_cb: Callable
var load_tex_cb: Callable

var _modal: Control
var _heat_lbl: Label
var _mult_lbl: Label
var _best_lbl: Label
var _oath_box: VBoxContainer


func _ready() -> void:
	_build_modal()


func is_open() -> bool:
	return _modal != null and _modal.visible


func close() -> void:
	if _modal:
		_modal.visible = false


func _request_close() -> void:
	if close_cb.is_valid():
		close_cb.call()
	else:
		close()


func _notify_refresh() -> void:
	if refresh_cb.is_valid():
		refresh_cb.call()


func _load_tex(res_path: String) -> Texture2D:
	if load_tex_cb.is_valid():
		return load_tex_cb.call(res_path)
	if ResourceLoader.exists(res_path):
		return load(res_path) as Texture2D
	return null


func _build_modal() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 28
	add_child(layer)

	_modal = Control.new()
	_modal.size = Vector2(1280, 720)
	_modal.visible = false
	layer.add_child(_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.015, 0.04, 0.075, 0.74)
	_modal.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(160, 86)
	panel.size = Vector2(960, 548)
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.96, Color(0.498, 0.890, 0.878, 0.80), 14, 2))
	_modal.add_child(panel)
	var orn := UiTheme.OrnamentFrame.new()
	orn.size = panel.size
	orn.accent_color = Color(0.961, 0.753, 0.396, 0.85)
	orn.corner_len = 14.0
	panel.add_child(orn)

	var title := Label.new()
	title.position = Vector2(30, 18)
	title.size = Vector2(480, 32)
	title.text = "◆ 森海回响石龛 · 挑战誓约"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396))
	panel.add_child(title)

	var close_b := Button.new()
	close_b.position = Vector2(822, 16)
	close_b.size = Vector2(110, 34)
	close_b.text = "返回 [E]"
	UiTheme.style_button(close_b, "ghost")
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(_request_close)
	panel.add_child(close_b)

	# 左侧石龛立绘与誓约总览
	var left_card := Panel.new()
	left_card.position = Vector2(26, 68)
	left_card.size = Vector2(268, 452)
	left_card.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.84, Color(0.498, 0.890, 0.878, 0.44), 10, 1))
	panel.add_child(left_card)

	var port := TextureRect.new()
	port.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port.position = Vector2(22, 18)
	port.size = Vector2(224, 240)
	port.texture = _load_tex("res://assets/smoke/portraits/npc_echo_shrine.png")
	left_card.add_child(port)

	_heat_lbl = Label.new()
	_heat_lbl.position = Vector2(18, 272)
	_heat_lbl.size = Vector2(232, 30)
	_heat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heat_lbl.add_theme_font_size_override("font_size", 18)
	_heat_lbl.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396))
	left_card.add_child(_heat_lbl)

	_mult_lbl = Label.new()
	_mult_lbl.position = Vector2(18, 306)
	_mult_lbl.size = Vector2(232, 28)
	_mult_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mult_lbl.add_theme_font_size_override("font_size", 15)
	_mult_lbl.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	left_card.add_child(_mult_lbl)

	_best_lbl = Label.new()
	_best_lbl.position = Vector2(18, 340)
	_best_lbl.size = Vector2(232, 26)
	_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best_lbl.add_theme_font_size_override("font_size", 13)
	_best_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.90))
	left_card.add_child(_best_lbl)

	var clear_b := Button.new()
	clear_b.position = Vector2(44, 392)
	clear_b.size = Vector2(180, 38)
	clear_b.text = "清空全部誓约"
	UiTheme.style_button(clear_b, "ghost")
	clear_b.focus_mode = Control.FOCUS_NONE
	clear_b.pressed.connect(func() -> void:
		SaveState.clear_oaths()
		Sfx.play("spore", -8.0)
		refresh()
		_notify_refresh()
	)
	left_card.add_child(clear_b)

	# 右侧誓约切换列表
	_oath_box = VBoxContainer.new()
	_oath_box.position = Vector2(314, 72)
	_oath_box.size = Vector2(616, 444)
	_oath_box.add_theme_constant_override("separation", 12)
	panel.add_child(_oath_box)


func open() -> void:
	_modal.visible = true
	Sfx.play("spore", -10.0)
	refresh()


func refresh() -> void:
	if not _modal:
		return
	var lv := SaveState.total_oath_level()
	var mult := SaveState.oath_spore_mult()
	_heat_lbl.text = "当前回响等级：%d / 7" % lv
	_mult_lbl.text = "孢子收益倍率：%.2fx" % mult
	_best_lbl.text = "历史最高通关：回响 %d" % SaveState.max_oath_clear

	for ch in _oath_box.get_children():
		ch.queue_free()
	for od in SaveState.OATH_DEFS:
		var oid: String = str(od["id"])
		var cur_lv: int = SaveState.get_oath_lv(oid)
		var max_lv: int = int(od["max_lv"])
		var desc_str: String = str(od["desc"][mini(cur_lv, max_lv)])
		var bonus_pct: int = int(round(float(od["spore_bonus"][mini(cur_lv, max_lv)]) * 100.0))
		var bonus_txt := ("孢子 +%d%%" % bonus_pct) if bonus_pct > 0 else "点击开启"
		var b := Button.new()
		b.custom_minimum_size = Vector2(616, 78)
		b.focus_mode = Control.FOCUS_NONE
		b.text = "◆ %s  [%d / %d]    —    %s    （%s）" % [str(od["name"]), cur_lv, max_lv, desc_str, bonus_txt]
		b.add_theme_font_size_override("font_size", 15)
		UiTheme.style_button(b, "gold" if cur_lv > 0 else "ghost")
		b.pressed.connect(func() -> void:
			SaveState.cycle_oath(oid)
			Sfx.play("relic", -8.0)
			refresh()
			_notify_refresh()
		)
		_oath_box.add_child(b)
