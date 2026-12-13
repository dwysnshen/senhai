extends CanvasLayer
## PauseMenu：按 ESC 唤出/关闭的暂停与设置菜单（音乐/音效音量、全屏切换、重开、回灯下、退出）。

var _root: Control
var _bgm_slider: HSlider
var _sfx_slider: HSlider
var _bgm_val: Label
var _sfx_val: Label
var _fs_btn: Button
var _retry_btn: Button
var _hub_btn: Button


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.visible = false


func _build_ui() -> void:
	_root = Control.new()
	_root.size = Vector2(1280, 720)
	add_child(_root)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.02, 0.05, 0.09, 0.72)
	_root.add_child(dim)

	var panel := ColorRect.new()
	panel.position = Vector2(415, 130)
	panel.size = Vector2(450, 460)
	panel.color = Color(0.043, 0.106, 0.169, 0.96)
	_root.add_child(panel)

	var title := Label.new()
	title.position = Vector2(415, 148)
	title.size = Vector2(450, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "暂停与设置（按 ESC 返回）"
	title.add_theme_color_override("font_color", Color(0.910, 0.635, 0.294))
	title.add_theme_font_size_override("font_size", 22)
	_root.add_child(title)

	# 音乐音量
	var bgm_lbl := _make_label(Vector2(445, 206), "背景音乐", 16)
	_bgm_val = _make_label(Vector2(785, 206), "75%", 15)
	_bgm_slider = HSlider.new()
	_bgm_slider.position = Vector2(535, 210)
	_bgm_slider.size = Vector2(235, 24)
	_bgm_slider.min_value = 0.0
	_bgm_slider.max_value = 1.0
	_bgm_slider.step = 0.05
	_bgm_slider.value_changed.connect(_on_bgm_changed)
	_root.add_child(_bgm_slider)

	# 音效音量
	var sfx_lbl := _make_label(Vector2(445, 250), "游戏音效", 16)
	_sfx_val = _make_label(Vector2(785, 250), "80%", 15)
	_sfx_slider = HSlider.new()
	_sfx_slider.position = Vector2(535, 254)
	_sfx_slider.size = Vector2(235, 24)
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_root.add_child(_sfx_slider)

	# 全屏切换
	_fs_btn = Button.new()
	_fs_btn.position = Vector2(445, 296)
	_fs_btn.size = Vector2(390, 38)
	_fs_btn.pressed.connect(_on_toggle_fullscreen)
	_root.add_child(_fs_btn)

	# 按键说明
	var keys := Label.new()
	keys.position = Vector2(445, 344)
	keys.size = Vector2(390, 48)
	keys.text = "操作：WASD 移动 · 鼠标瞄准 · 左键射击\n空格/右键 冲刺 · E 晨露瓶 · = 测试菜单"
	keys.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	keys.add_theme_font_size_override("font_size", 14)
	_root.add_child(keys)

	var resume_btn := _make_btn(Vector2(445, 404), Vector2(390, 40), "继续游戏 [ESC]", _toggle)
	_retry_btn = _make_btn(Vector2(445, 452), Vector2(188, 38), "重开本局", _on_retry)
	_hub_btn = _make_btn(Vector2(647, 452), Vector2(188, 38), "回到「灯下」", _on_to_hub)
	_make_btn(Vector2(445, 502), Vector2(390, 38), "退出游戏", _on_quit)
	resume_btn.grab_focus()
	bgm_lbl.visible = true
	sfx_lbl.visible = true


func _make_label(pos: Vector2, txt: String, sz: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.text = txt
	l.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	l.add_theme_font_size_override("font_size", sz)
	_root.add_child(l)
	return l


func _make_btn(pos: Vector2, sz: Vector2, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = sz
	b.text = txt
	b.pressed.connect(cb)
	_root.add_child(b)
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
		var in_hub := cur_scene != null and cur_scene.scene_file_path.ends_with("hub.tscn")
		_retry_btn.disabled = in_hub
		_hub_btn.disabled = in_hub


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
	get_tree().quit()
