extends CanvasLayer
## CheatMenu：按 = 键唤出/隐藏的测试作弊面板（移速+10%、攻击+10%、孢子+100，均带重置）。

var _panel: Control
var _spd_lbl: Label
var _atk_lbl: Label
var _spore_lbl: Label


func _ready() -> void:
	layer = 100
	_build_ui()
	_panel.visible = false


func _build_ui() -> void:
	_panel = Control.new()
	_panel.position = Vector2(440, 180)
	_panel.size = Vector2(400, 326)
	add_child(_panel)

	var bg := ColorRect.new()
	bg.size = Vector2(400, 326)
	bg.color = Color(0.043, 0.106, 0.169, 0.94)
	_panel.add_child(bg)

	var title := Label.new()
	title.position = Vector2(18, 14)
	title.text = "测试作弊菜单（按 = 关闭）"
	title.add_theme_color_override("font_color", Color(0.910, 0.635, 0.294))
	title.add_theme_font_size_override("font_size", 18)
	_panel.add_child(title)

	_spd_lbl = _make_row(58, "移速", _on_speed_plus, _on_speed_reset)
	_atk_lbl = _make_row(116, "攻击", _on_atk_plus, _on_atk_reset)
	_spore_lbl = _make_row(174, "孢子", _on_spore_plus, _on_spore_reset)

	var tip := Label.new()
	tip.position = Vector2(18, 294)
	tip.text = "提示：移速/攻击加成跨房保留，点重置立即还原"
	tip.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	tip.add_theme_font_size_override("font_size", 13)
	_panel.add_child(tip)

	var jump_specs := [
		{"label": "跳第2层", "target": "floor2"},
		{"label": "跳第3层", "target": "floor3"},
		{"label": "灵锻屋", "target": "forge"},
		{"label": "本层Boss", "target": "boss"},
	]
	for ji in jump_specs.size():
		var js: Dictionary = jump_specs[ji]
		var jbtn := Button.new()
		jbtn.position = Vector2(18.0 + float(ji) * 92.0, 236.0)
		jbtn.size = Vector2(86.0, 38.0)
		jbtn.text = str(js["label"])
		var tgt := str(js["target"])
		jbtn.pressed.connect(func() -> void:
			var sc := get_tree().current_scene
			if sc and sc.has_method("debug_jump_to"):
				sc.call("debug_jump_to", tgt)
				_panel.visible = false
		)
		_panel.add_child(jbtn)


func _make_row(y: float, kind: String, on_add: Callable, on_reset: Callable) -> Label:
	var lbl := Label.new()
	lbl.position = Vector2(18, y + 6)
	lbl.size = Vector2(165, 30)
	lbl.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	lbl.add_theme_font_size_override("font_size", 15)
	_panel.add_child(lbl)

	var add_btn := Button.new()
	add_btn.position = Vector2(190, y)
	add_btn.size = Vector2(110, 36)
	add_btn.text = "%s +100" % kind if kind == "孢子" else "%s +10%%" % kind
	add_btn.pressed.connect(on_add)
	_panel.add_child(add_btn)

	var rst_btn := Button.new()
	rst_btn.position = Vector2(310, y)
	rst_btn.size = Vector2(72, 36)
	rst_btn.text = "重置"
	rst_btn.pressed.connect(on_reset)
	_panel.add_child(rst_btn)

	return lbl


func _refresh() -> void:
	_spd_lbl.text = "移速：%d%%" % roundi(RunState.cheat_speed_mult * 100.0)
	_atk_lbl.text = "攻击：%d%%" % roundi(RunState.cheat_damage_mult * 100.0)
	_spore_lbl.text = "孢子：%d / 库%d" % [RunState.spores, SaveState.spores_bank]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_panel.visible = not _panel.visible
			if _panel.visible:
				_refresh()


func _on_speed_plus() -> void:
	RunState.cheat_speed_mult += 0.10
	_refresh()


func _on_speed_reset() -> void:
	RunState.cheat_speed_mult = 1.0
	_refresh()


func _on_atk_plus() -> void:
	RunState.cheat_damage_mult += 0.10
	_refresh()


func _on_atk_reset() -> void:
	RunState.cheat_damage_mult = 1.0
	_refresh()


func _on_spore_plus() -> void:
	RunState.add_spores(100)
	SaveState.add_bank_spores(100)
	_refresh()


func _on_spore_reset() -> void:
	RunState.spores = 0
	RunState.spores_changed.emit(0)
	SaveState.reset_bank_spores()
	_refresh()
