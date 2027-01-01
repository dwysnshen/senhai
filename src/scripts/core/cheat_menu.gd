extends CanvasLayer
## 营地或关卡按 =。仅在明确新开调试局后开放本局操作。
const DB := preload("res://scripts/relic_db.gd")
const ThemeUI := preload("res://scripts/core/ui_theme.gd")
const STANCES := {"forest_blade": DB.BLADE_STANCES, "dew_wand": DB.WAND_STANCES, "forest_bow": DB.BOW_STANCES}
const ROOMS := {"spores": "普通房", "relic": "遗物房", "elite": "精英房", "forge": "灵锻屋", "boss": "首领房"}
const PRESETS := [
	["影鞘 · 二连见切", "forest_blade", "iai_sheath", ["blade_double_iai", "blade_parry_iai", "blade_iai_mark"], []],
	["逐星 · 疾风贯星", "forest_bow", "default", ["bow_rapid_volley", "bow_star_pierce"], ["twin_leaf", "amber_lens", "tide_hourglass"]],
	["驭灵 · 双鹰分裂", "forest_bow", "tamer", ["bow_twin", "bow_awaken"], ["twin_leaf", "gold_prism", "void_spores"]],
	["灵环 · 十二球", "dew_wand", "orbit", ["wand_tracks", "wand_orbit_feathers", "wand_overdrive", "wand_return"], ["twin_leaf", "amber_lens", "tide_hourglass"]],
]
var _panel: Panel
var _weapon: OptionButton
var _stance: OptionButton
var _preset: OptionButton
var _floor_pick: OptionButton
var _room: OptionButton
var _seed: LineEdit
var _relic: OptionButton
var _aspect: OptionButton
var _launch: Button
var _controls: Array[Button] = []
var _stats: Label
var _notice: Label
var _god: Button
var _instant: Button
var _clear: Button
var _summary: RichTextLabel


func _ready() -> void:
	layer = 105
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.04, 0.07, 0.78)
	dim.size = Vector2(1280, 720)
	add_child(dim)
	_panel = Panel.new()
	_panel.position = Vector2(110, 48)
	_panel.size = Vector2(1060, 624)
	_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_box(0.98, Color("579998"), 16, 2))
	add_child(_panel)
	_label(32, 20, "森海  /  开发者调试", 24)
	_label(316, 27, "调试局不消耗预购，不写入成长、图鉴和结局进度。", 15)
	_button(901, 18, 128, "关闭  [=]", _close, false)
	_label(32, 84, "01    新开调试局", 19)
	_label(32, 130, "武器 / 架势")
	_weapon = _pick(142, 120, 158, DB.WEAPONS)
	_stance = _pick(312, 120, 172, {})
	_weapon.item_selected.connect(_stances)
	_stances(0)
	_label(32, 184, "起始构筑")
	_preset = _pick(142, 174, 342, {"": "空白构筑"})
	_preset.add_item("当前武器 · 全部六项灵锻")
	for spec in PRESETS:
		_preset.add_item(spec[0])
	_preset.item_selected.connect(_choose_preset)
	_label(32, 238, "楼层 / 房间")
	_floor_pick = _pick(142, 228, 158, {"1": "遗忘林道", "2": "荧光幽沼", "3": "枯荣圣殿"})
	_room = _pick(312, 228, 172, ROOMS)
	_label(32, 292, "地图种子")
	_seed = LineEdit.new()
	_seed.position = Vector2(142, 282)
	_seed.size = Vector2(342, 40)
	_seed.placeholder_text = "留空随机，或输入正整数"
	_seed.max_length = 18
	_panel.add_child(_seed)
	_launch = _button(32, 340, 452, "新开调试局", _start, false)
	_label(32, 400, "固定种子用于对照房间和选卡，战斗随机判定仍会变化。", 15)
	_label(32, 433, "沿用营地成长和誓约。重开恢复起始构筑，回营结束调试。", 15)
	_label(32, 482, "本局构筑", 17)
	_summary = RichTextLabel.new()
	_summary.position = Vector2(32, 514)
	_summary.size = Vector2(452, 88)
	_summary.add_theme_font_size_override("normal_font_size", 14)
	_panel.add_child(_summary)
	_label(548, 84, "02    当前调试局", 19)
	_relic = _pick(548, 120, 314, DB.RELICS.merged(DB.DUOS))
	_button(875, 120, 154, "添加遗物", _add_relic)
	_aspect = _pick(548, 174, 314, {})
	_button(875, 174, 154, "添加灵锻", _add_aspect)
	_button(548, 228, 314, "保留构筑，跳至左侧所选房间", _jump)
	_clear = _button(875, 228, 154, "清场", _clear_room)
	_god = _button(548, 282, 230, "", _toggle_god)
	_instant = _button(790, 282, 239, "", _toggle_cd)
	_stats = _label(548, 344, "", 16)
	for i in 3:
		var key: String = ["移速", "攻击", "孢子"][i]
		_button(548 + i * 161, 382, 152, key + (" +100" if i == 2 else " +10%"), _adjust.bind(i, false))
		_button(548 + i * 161, 432, 152, "重置" + key, _adjust.bind(i, true))
	_label(548, 493, "直接添加双修可绕过前置，缺少触发来源时效果可能无效。", 14)
	_notice = _label(548, 536, "", 16)
	_notice.size = Vector2(480, 68)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	visible = false


func _label(x: int, y: int, caption: String, size := 16) -> Label:
	var label := Label.new()
	label.position = Vector2(x, y)
	label.text = caption
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("ffd58a") if size >= 17 else Color("c6e6e6"))
	_panel.add_child(label)
	return label


func _button(x: int, y: int, width: int, caption: String, action: Callable, live := true) -> Button:
	var button := Button.new()
	button.position = Vector2(x, y)
	button.size = Vector2(width, 40)
	button.text = caption
	button.add_theme_font_size_override("font_size", 15)
	ThemeUI.style_button(button, "cyan" if live else "gold")
	button.pressed.connect(action)
	_panel.add_child(button)
	if live:
		_controls.append(button)
	return button


func _pick(x: int, y: int, width: int, items: Dictionary) -> OptionButton:
	var pick := OptionButton.new()
	pick.position = Vector2(x, y)
	pick.size = Vector2(width, 40)
	_panel.add_child(pick)
	_fill(pick, items)
	return pick


func _fill(pick: OptionButton, items: Dictionary) -> void:
	pick.clear()
	for key in items:
		var item = items[key]
		pick.add_item(item.name if item is Dictionary else item)
		pick.set_item_metadata(pick.item_count - 1, key)


func _stances(_index: int) -> void:
	_fill(_stance, STANCES[_weapon.get_selected_metadata()])


func _choose_preset(index: int) -> void:
	var fixed := index >= 2
	_weapon.disabled = fixed
	_stance.disabled = fixed
	if fixed:
		var spec: Array = PRESETS[index - 2]
		_weapon.select(DB.WEAPONS.keys().find(spec[1]))
		_stances(0)
		_stance.select(STANCES[spec[1]].keys().find(spec[2]))


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode in [KEY_EQUAL, KEY_KP_ADD] or (visible and event.keycode == KEY_ESCAPE):
		if visible:
			_close()
		elif not get_tree().paused and get_tree().current_scene != null:
			var scene := get_tree().current_scene
			if scene.scene_file_path.ends_with("hub.tscn") or scene.has_method("debug_room"):
				_open()
		else:
			return
		get_viewport().set_input_as_handled()


func _open() -> void:
	get_tree().paused = true
	visible = true
	var stage := get_tree().current_scene
	var active := stage.has_method("debug_room") and not RunState.debug_setup.is_empty()
	var live: bool = active and not stage._ended and not stage._hero.input_locked
	_launch.text = "放弃本局并新开调试局" if stage.has_method("debug_room") and not stage._ended else "新开调试局"
	for button in _controls:
		button.disabled = not live
	_relic.disabled = not live
	_aspect.disabled = not live
	if live:
		_clear.disabled = stage._room_cleared
		_floor_pick.select(stage._floor_num - 1)
		var aspects := {}
		for id in DB.WEAPON_ASPECTS:
			if DB.WEAPON_ASPECTS[id].weapon == RunState.selected_weapon:
				aspects[id] = DB.WEAPON_ASPECTS[id]
		_fill(_aspect, aspects)
	_refresh()
	_notice.text = "仅影响本局。清场跳过掉落和增援。" if live else ("已结束或正在交互，请完成交互或重新开局。" if active else "当前为正式模式。请先从左侧新开调试局。")


func _close() -> void:
	visible = false
	get_tree().paused = false


func _start() -> void:
	var raw := _seed.text.strip_edges()
	if raw != "" and (not raw.is_valid_int() or raw.to_int() <= 0):
		_notice.text = "地图种子需为正整数，也可以留空随机。"
		return
	var weapon: String = _weapon.get_selected_metadata()
	var setup := {
		"original_weapon": RunState.debug_setup.get("original_weapon", RunState.selected_weapon),
		"weapon": weapon, "stance": _stance.get_selected_metadata(),
		"floor_num": _floor_pick.selected + 1, "room": _room.get_selected_metadata(),
		"seed": raw.to_int() if raw != "" else randi_range(1, 2147483647),
		"aspects": [], "relics": []
	}
	if _preset.selected == 1:
		setup.aspects = DB.available_weapon_aspects(weapon, [])
	elif _preset.selected >= 2:
		var spec: Array = PRESETS[_preset.selected - 2]
		setup.aspects = spec[3]
		setup.relics = spec[4]
	if get_tree().change_scene_to_file("res://scenes/stage_c.tscn") == OK:
		RunState.debug_setup = setup
		_close()
	else:
		_notice.text = "关卡载入失败，未开始调试。"


func _refresh() -> void:
	_stats.text = "移速 %d%%       攻击 %d%%       局内孢子 %d" % [roundi(RunState.cheat_speed_mult * 100), roundi(RunState.cheat_damage_mult * 100), RunState.spores]
	_god.text = "战斗无敌  ·  " + ("开" if RunState.debug_invincible else "关")
	_instant.text = "专属技零冷却  ·  " + ("开" if RunState.debug_no_cd else "关")
	_summary.text = RunState.weapon_and_stance() + "\n" + RunState.build_summary().replace("\n\n", "\n")
	_summary.scroll_to_line(0)


func _add_relic() -> void:
	var id: String = _relic.get_selected_metadata()
	if RunState.has_relic(id):
		_notice.text = "已持有该遗物。"
		return
	RunState.add_relic(id)
	_notice.text = "已添加 " + DB.get_item(id).name
	_refresh()


func _add_aspect() -> void:
	var id: String = _aspect.get_selected_metadata()
	_notice.text = "已添加 " + DB.get_item(id).name if RunState.add_aspect(id) else "已持有该灵锻。"
	_refresh()


func _adjust(index: int, reset: bool) -> void:
	match index:
		0: RunState.cheat_speed_mult = 1.0 if reset else RunState.cheat_speed_mult + 0.1
		1: RunState.cheat_damage_mult = 1.0 if reset else RunState.cheat_damage_mult + 0.1
		2:
			if reset:
				RunState.spores = 0
				RunState.spores_changed.emit(0)
			else:
				RunState.add_spores(100, false)
	_refresh()


func _toggle_god() -> void:
	RunState.debug_invincible = not RunState.debug_invincible
	_refresh()


func _toggle_cd() -> void:
	RunState.debug_no_cd = not RunState.debug_no_cd
	_refresh()


func _jump() -> void:
	get_tree().current_scene.debug_room(_floor_pick.selected + 1, _room.get_selected_metadata())
	_close()


func _clear_room() -> void:
	get_tree().current_scene.debug_clear()
	_close()
