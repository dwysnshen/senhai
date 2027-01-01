extends CanvasLayer
const UiTheme := preload("res://scripts/core/ui_theme.gd")
## PauseMenu：按 ESC 唤出/关闭的暂停与设置菜单（音乐/音效音量、全屏切换、重开、回灯下、退出）。

const RelicDB := preload("res://scripts/relic_db.gd")
var _root: Control
var _settings: Control
var _guide: Panel
var _progress: RichTextLabel
var _build: RichTextLabel
var _bgm_slider: HSlider
var _sfx_slider: HSlider
var _bgm_val: Label
var _sfx_val: Label
var _fs_btn: Button
var _resume_btn: Button
var _retry_btn: Button
var _hub_btn: Button
var _quit_btn: Button
var _quitting := false


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.visible = false
	get_tree().auto_accept_quit = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		request_quit()


func _build_ui() -> void:
	_root = Control.new()
	_root.size = Vector2(1280, 720)
	add_child(_root)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.02, 0.045, 0.082, 0.76)
	_root.add_child(dim)
	_settings = Control.new()
	_settings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_settings)
	_build_guide()

	var panel := Panel.new()
	panel.position = Vector2(405, 114)
	panel.size = Vector2(470, 492)
	panel.add_theme_stylebox_override(
		"panel",
		UiTheme.make_panel_box(0.95, Color(0.910, 0.635, 0.294, 0.68), 14, 2)
	)
	_settings.add_child(panel)
	var pause_orn := UiTheme.OrnamentFrame.new()
	pause_orn.size = panel.size
	pause_orn.accent_color = Color(0.961, 0.753, 0.396, 0.86)
	pause_orn.corner_len = 14.0
	pause_orn.show_center_wing = true
	panel.add_child(pause_orn)

	var crest := Label.new()
	crest.position = Vector2(405, 126)
	crest.size = Vector2(470, 20)
	crest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crest.text = "◆  SENHAI · SETTINGS  ◆"
	crest.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878, 0.78))
	crest.add_theme_font_size_override("font_size", 11)
	_settings.add_child(crest)

	var title := Label.new()
	title.position = Vector2(405, 146)
	title.size = Vector2(470, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "系 统 设 置"
	title.add_theme_color_override("font_color", Color(0.945, 0.969, 0.988))
	title.add_theme_font_size_override("font_size", 23)
	_settings.add_child(title)

	var sep := Panel.new()
	sep.position = Vector2(445, 189)
	sep.size = Vector2(390, 2)
	var sep_sb := StyleBoxFlat.new()
	sep_sb.bg_color = Color(0.498, 0.890, 0.878, 0.26)
	sep.add_theme_stylebox_override("panel", sep_sb)
	_settings.add_child(sep)

	# 音乐音量
	var bgm_lbl := _make_label(Vector2(445, 208), "背景音乐", 16)
	_bgm_val = _make_label(Vector2(785, 208), "75%", 15)
	_bgm_val.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	_bgm_slider = HSlider.new()
	_bgm_slider.position = Vector2(535, 212)
	_bgm_slider.size = Vector2(235, 24)
	_bgm_slider.min_value = 0.0
	_bgm_slider.max_value = 1.0
	_bgm_slider.step = 0.05
	UiTheme.style_slider(_bgm_slider)
	_bgm_slider.value_changed.connect(_on_bgm_changed)
	_settings.add_child(_bgm_slider)

	# 音效音量
	var sfx_lbl := _make_label(Vector2(445, 252), "游戏音效", 16)
	_sfx_val = _make_label(Vector2(785, 252), "80%", 15)
	_sfx_val.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	_sfx_slider = HSlider.new()
	_sfx_slider.position = Vector2(535, 256)
	_sfx_slider.size = Vector2(235, 24)
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	UiTheme.style_slider(_sfx_slider)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_settings.add_child(_sfx_slider)

	# 全屏切换
	_fs_btn = _make_btn(Vector2(445, 298), Vector2(390, 40), "", _on_toggle_fullscreen, "cyan")

	# 按键说明内嵌框
	var keys_box := Panel.new()
	keys_box.position = Vector2(445, 348)
	keys_box.size = Vector2(390, 52)
	keys_box.add_theme_stylebox_override(
		"panel",
		UiTheme.make_panel_box(0.55, Color(0.24, 0.44, 0.52, 0.42), 8, 1)
	)
	_settings.add_child(keys_box)

	var keys := Label.new()
	keys.position = Vector2(458, 355)
	keys.size = Vector2(364, 40)
	keys.text = "操作：WASD 移动 · 鼠标瞄准 · 左键攻击\n空格冲刺 · 右键/Q 专属技 · E 晨露瓶 · = 测试菜单"
	keys.add_theme_color_override("font_color", Color(0.64, 0.78, 0.84))
	keys.add_theme_font_size_override("font_size", 13)
	_settings.add_child(keys)

	_resume_btn = _make_btn(Vector2(445, 414), Vector2(390, 44), "继续游戏 [ESC]", _toggle, "gold")
	_retry_btn = _make_btn(Vector2(445, 468), Vector2(188, 40), "重开本局", _on_retry, "cyan")
	_hub_btn = _make_btn(Vector2(647, 468), Vector2(188, 40), "回到「灯下」", _on_to_hub, "cyan")
	_quit_btn = _make_btn(Vector2(445, 520), Vector2(390, 40), "退出游戏", _on_quit, "ghost")
	_resume_btn.grab_focus()
	bgm_lbl.visible = true
	sfx_lbl.visible = true


func _build_guide() -> void:
	_guide = Panel.new()
	_guide.position = Vector2(590, 60)
	_guide.size = Vector2(610, 600)
	_guide.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.97, Color("539c99"), 14, 2))
	_root.add_child(_guide)
	_progress = RichTextLabel.new()
	_progress.position = Vector2(26, 20)
	_progress.size = Vector2(558, 370)
	_progress.bbcode_enabled = true
	_progress.add_theme_font_size_override("normal_font_size", 16)
	_guide.add_child(_progress)
	_build = RichTextLabel.new()
	_build.position = Vector2(26, 400)
	_build.size = Vector2(558, 178)
	_build.add_theme_font_size_override("normal_font_size", 15)
	_build.add_theme_color_override("default_color", Color("d3ebe8"))
	_guide.add_child(_build)


func _refresh_guide(in_stage: bool) -> void:
	_settings.position.x = -325 if in_stage else 0
	_guide.visible = in_stage
	if not in_stage:
		return
	var lines := PackedStringArray(["[font_size=21][color=#f6cf88]双修进度[/color][/font_size]    达标后有机会在遗物三选一中出现", ""])
	for id in RelicDB.DUOS:
		var state := RelicDB.duo_progress(id, RunState.relics, RunState.faction_counts)
		var status := "已习得" if state.owned else ("已入候选池" if state.ready else "未达标")
		var tint := "f6cf88" if state.owned else ("87e7bd" if state.ready else "b5c7d9")
		lines.append("[color=#%s]%s    ·    %s[/color]" % [tint, RelicDB.DUOS[id].name, status])
		var parts := PackedStringArray()
		for condition in state.conditions:
			var fmt := "[color=#87e7bd]◆ %s[/color]" if condition.met else "[color=#ebba9c]◇ %s[/color]"
			parts.append(fmt % condition.text)
		lines.append("    " + "     ".join(parts))
	_progress.text = "\n".join(lines)
	_progress.scroll_to_line(0)
	_build.text = "本局构筑   ·   %s\n\n%s" % [RunState.weapon_and_stance(), RunState.build_summary()]
	_build.scroll_to_line(0)


func _make_label(pos: Vector2, txt: String, sz: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = txt
	l.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	l.add_theme_font_size_override("font_size", sz)
	_settings.add_child(l)
	return l


func _make_btn(pos: Vector2, sz: Vector2, txt: String, cb: Callable, variant := "cyan") -> Button:
	var b := Button.new()
	b.position = pos
	b.size = sz
	b.text = txt
	b.add_theme_font_size_override("font_size", 15 if variant == "gold" else 14)
	UiTheme.style_button(b, variant)
	b.pressed.connect(cb)
	_settings.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	_toggle()


func _toggle() -> void:
	var open := not _root.visible
	_root.visible = open
	get_tree().paused = open
	if open:
		_bgm_slider.set_value_no_signal(SaveState.bgm_vol)
		_sfx_slider.set_value_no_signal(SaveState.sfx_vol)
		_bgm_val.text = "%d%%" % roundi(SaveState.bgm_vol * 100.0)
		_sfx_val.text = "%d%%" % roundi(SaveState.sfx_vol * 100.0)
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		_fs_btn.text = "画面模式：全屏（点击切回窗口）" if is_fs else "画面模式：窗口 1280×720（点击切全屏）"
		var cur_scene := get_tree().current_scene
		var scene_path := cur_scene.scene_file_path if cur_scene != null else ""
		_refresh_guide(scene_path.ends_with("stage_c.tscn"))
		var in_hub := scene_path.ends_with("hub.tscn")
		var in_title := scene_path.ends_with("title.tscn")
		_retry_btn.disabled = in_hub or in_title
		_hub_btn.disabled = in_hub or in_title
		_resume_btn.text = "关闭设置 [ESC]" if in_title else "继续游戏 [ESC]"
		_resume_btn.grab_focus()


func _on_bgm_changed(v: float) -> void:
	Sfx.set_bgm_vol(v)
	_bgm_val.text = "%d%%" % roundi(v * 100.0)


func _on_sfx_changed(v: float) -> void:
	Sfx.set_sfx_vol(v)
	_sfx_val.text = "%d%%" % roundi(v * 100.0)
	Sfx.play("spore", -12.0)


func _on_toggle_fullscreen() -> void:
	var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_fs_btn.text = "画面模式：窗口 1280×720（点击切全屏）" if is_fs else "画面模式：全屏（点击切回窗口）"


func _on_retry() -> void:
	_root.visible = false
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_to_hub() -> void:
	_root.visible = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/hub.tscn")


func _on_quit() -> void:
	request_quit()


func request_quit(play_exit_sound := false) -> void:
	if _quitting:
		return
	_quitting = true
	var tree := get_tree()
	tree.paused = true
	# 先让音频线程释放播放实例；暂停菜单、窗口关闭和标题退出走同一路径。
	for player in tree.root.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	if play_exit_sound:
		Sfx.play("dash", -12.0)
	# 切场景的长帧可能一次耗尽游戏计时器，音频线程需要实际流逝的时间。
	var deadline := Time.get_ticks_msec() + (300 if play_exit_sound else 200)
	while Time.get_ticks_msec() < deadline:
		await tree.process_frame
	tree.quit()
