extends Node2D
## 阶段 A 验证场景：移动 + 鼠标瞄准 + 光弹 + 冲刺。
##
## 用法：
##   Godot --path src --resolution 1280x720 res://scenes/stage_a.tscn -- \
##       --shot-dir="D:/.../reports/stage-a"
## 不带 --shot-dir 时进入手动试玩（WASD 移动、鼠标瞄准、左键射击、空格冲刺）。

const GROUND := "res://assets/smoke/gemini/layer_ground.png"
const LIGHT := "res://assets/smoke/gemini/layer_light.png"
const HERO := preload("res://scenes/hero.tscn")
const DUMMY := preload("res://scenes/stage_a_dummy.tscn")

var _shot_dir := ""
var _hero: Node2D
var _dummies: Array[Node2D] = []
var _hp_label: Label
var _spore_label: Label
var _info_label: Label
var _shots := 0
var _dashes := 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shot-dir="):
			_shot_dir = argument.trim_prefix("--shot-dir=")
	RunState.reset_run()
	var seed_value := RunRNG.begin_run(20261213)
	print("STAGE-A: seed=%d" % seed_value)

	_build_background()
	_build_world()
	_build_hud(seed_value)

	if _shot_dir.is_empty():
		InputRouter.testing = false
		print("STAGE-A: 手动模式——WASD 移动，鼠标瞄准，左键射击，空格/右键冲刺")
		return
	InputRouter.testing = true
	_run_capture()


func _build_background() -> void:
	var ground := Sprite2D.new()
	ground.texture = load(GROUND)
	ground.centered = false
	ground.z_index = -10
	add_child(ground)

	var light := Sprite2D.new()
	light.texture = load(LIGHT)
	light.centered = false
	light.z_index = 10
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = additive
	light.modulate = Color(1, 1, 1, 0.45)
	add_child(light)


func _build_world() -> void:
	var world := Node2D.new()
	world.name = "YSortedWorld"
	world.y_sort_enabled = true
	add_child(world)

	_hero = HERO.instantiate()
	_hero.position = Vector2(640, 470)
	world.add_child(_hero)
	_hero.fired.connect(func(count: int) -> void: _shots += count)
	_hero.dashed.connect(func() -> void: _dashes += 1)

	for spot in [Vector2(900, 470), Vector2(430, 360), Vector2(980, 610)]:
		var dummy := DUMMY.instantiate()
		dummy.position = spot
		world.add_child(dummy)
		_dummies.append(dummy)


func _build_hud(seed_value: int) -> void:
	var backdrop := ColorRect.new()
	backdrop.position = Vector2(20, 10)
	backdrop.size = Vector2(700, 40)
	backdrop.color = Color(0.043, 0.106, 0.169, 0.62)
	backdrop.z_index = 20
	add_child(backdrop)

	var title := Label.new()
	title.position = Vector2(32, 18)
	title.text = "阶段 A · 核心骨架与可操控主角 · seed %d" % seed_value
	title.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	title.add_theme_font_size_override("font_size", 19)
	title.z_index = 21
	add_child(title)

	_hp_label = Label.new()
	_hp_label.position = Vector2(32, 660)
	_hp_label.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	_hp_label.add_theme_font_size_override("font_size", 18)
	_hp_label.z_index = 21
	add_child(_hp_label)
	RunState.health_changed.connect(func(current: int, maximum: int) -> void:
		_hp_label.text = "生命 %d / %d" % [current, maximum])
	_hp_label.text = "生命 %d / %d" % [RunState.health, RunState.max_health]

	_spore_label = Label.new()
	_spore_label.position = Vector2(32, 688)
	_spore_label.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	_spore_label.add_theme_font_size_override("font_size", 16)
	_spore_label.z_index = 21
	add_child(_spore_label)
	RunState.spores_changed.connect(func(total: int) -> void:
		_spore_label.text = "孢子 %d" % total)
	_spore_label.text = "孢子 %d" % RunState.spores

	_info_label = Label.new()
	_info_label.position = Vector2(880, 688)
	_info_label.text = "WASD 移动 · 鼠标瞄准 · 左键射击 · 空格/右键冲刺"
	_info_label.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	_info_label.add_theme_font_size_override("font_size", 14)
	_info_label.z_index = 21
	add_child(_info_label)


func _run_capture() -> void:
	InputRouter.test_move = Vector2.ZERO
	InputRouter.test_aim = _hero.global_position + Vector2(200, 0)
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	await _shot("a1_idle")

	# 朝右侧靶子射击
	InputRouter.test_aim = _dummies[0].global_position
	InputRouter.test_fire = true
	await get_tree().create_timer(0.85).timeout
	await _shot("a2_fire")

	# 边走边瞄
	InputRouter.test_move = Vector2(1, -0.3)
	InputRouter.test_aim = _hero.global_position + Vector2(160, -120)
	await get_tree().create_timer(0.5).timeout
	await _shot("a3_move_aim")

	# 冲刺：先停下再冲，只测冲刺本身的位移
	InputRouter.test_fire = false
	InputRouter.test_move = Vector2.ZERO
	await get_tree().create_timer(0.1).timeout
	var before_dash: Vector2 = _hero.position
	InputRouter.request_test_dash()
	await get_tree().create_timer(0.2).timeout
	await _shot("a4_dash")
	var dash_distance: float = _hero.position.distance_to(before_dash)
	print("STAGE-A: 冲刺位移 %.1f px（目标 120）" % dash_distance)

	InputRouter.test_move = Vector2.ZERO
	await _shot("a5_settle")

	var dummy_hp: int = 0
	if is_instance_valid(_dummies[0]):
		dummy_hp = _dummies[0].hp
	print("STAGE-A: 射击 %d 发，冲刺 %d 次，右侧靶剩余 HP %d，主角位置 %v" % [
		_shots, _dashes, dummy_hp, _hero.position])
	print("STAGE-A: 运行正常")

	if not _shot_dir.is_empty():
		get_tree().quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_shot_dir, name]
	var error := image.save_png(path)
	if error == OK:
		print("STAGE-A: 截图 %s (%dx%d)" % [path, image.get_width(), image.get_height()])
	else:
		print("STAGE-A: 截图失败 %s，错误 %d" % [path, error])
