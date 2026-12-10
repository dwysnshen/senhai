extends Node2D
## T-000 立体感验证场景（2026-12-11 实机调整后）。
##
## 验证：新小石砖地面 + 主角 100px / 小怪 70px + 脚底接触影 + Y-Sort 前后遮挡
##       + t2_front/back/side 三向切换（左移水平翻转）+ 迈步弹跳 / 转身压扁。
##
## 用法：
##   Godot_v4.7.2-stable_win64.exe --path src --resolution 1280x720 \
##       res://scenes/smoke_test_iso.tscn -- \
##       --shot-dir="D:/.../reports/smoke-test/engine" [--demo]

const GROUND := "res://assets/smoke/gemini/layer_ground.png"
const HERO_FRONT := "res://assets/smoke/tmp3/t2_front.png"
const HERO_BACK := "res://assets/smoke/tmp3/t2_back.png"
const HERO_SIDE := "res://assets/smoke/tmp3/t2_side.png"
const BEETLE := "res://assets/smoke/gemini/enemy_beetle.png"
const MOTH := "res://assets/smoke/gemini/enemy_moth.png"

const HERO_HEIGHT := 100.0
const ENEMY_HEIGHT := 70.0
const SPEED := 230.0
const STEP_FREQ := 11.0
const STEP_HEIGHT := 5.0
const TURN_TIME := 0.16

var _shot_dir := ""
var _demo := false
var _hero: Node2D
var _hero_body: Sprite2D
var _hero_shadow: Sprite2D
var _hero_views := {}
var _facing := "front"
var _turn := 0.0
var _step := 0.0
var _shadow_texture: Texture2D
var _beetle: Node2D
var _moth: Node2D


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shot-dir="):
			_shot_dir = argument.trim_prefix("--shot-dir=")
		elif argument == "--demo":
			_demo = true
	_shadow_texture = _make_shadow_texture()
	_build_background()
	_build_actors()
	_build_hud()
	print("ISO: 地面 %s，主角 %.0f px，敌人 %.0f px" % [GROUND, HERO_HEIGHT, ENEMY_HEIGHT])
	print("ISO: Y-Sort=%s，窗口 %s" % [_hero.get_parent().y_sort_enabled,
			DisplayServer.window_get_size()])
	if _demo:
		print("ISO: 演示模式——方向键移动，Q 轮换朝向，Esc 退出")
		return
	_run_capture()


func _make_shadow_texture() -> Texture2D:
	## 生成一张椭圆软影：边缘羽化、中心约 55% 不透明。
	var width := 128
	var height := 64
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			var nx := (x - (width - 1) * 0.5) / (width * 0.46)
			var ny := (y - (height - 1) * 0.5) / (height * 0.42)
			var distance := sqrt(nx * nx + ny * ny)
			var alpha := clampf(1.0 - distance, 0.0, 1.0)
			alpha = pow(alpha, 1.4) * 0.78
			image.set_pixel(x, y, Color(0.02, 0.04, 0.07, alpha))
	return ImageTexture.create_from_image(image)


func _build_background() -> void:
	var ground := Sprite2D.new()
	ground.name = "Ground"
	ground.texture = load(GROUND)
	ground.centered = false
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ground.z_index = -10
	add_child(ground)


func _make_actor(texture_path: String, height: float, shadow_ratio: float) -> Node2D:
	## 每个落地实体 = 根节点（脚底位置）+ 接触影 + 身体。
	var actor := Node2D.new()
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	shadow.texture = _shadow_texture
	var shadow_width := height * shadow_ratio
	shadow.scale = Vector2(shadow_width / 128.0, shadow_width / 128.0 * 0.42)
	shadow.position = Vector2(0, 2)
	actor.add_child(shadow)

	var body := Sprite2D.new()
	body.name = "Body"
	body.texture = load(texture_path)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var factor := height / body.texture.get_height()
	body.scale = Vector2(factor, factor)
	body.offset = Vector2(0, -body.texture.get_height() * 0.5)
	actor.add_child(body)
	actor.set_meta("body", body)
	actor.set_meta("shadow", shadow)
	return actor


func _build_actors() -> void:
	## Y-Sort 容器：子节点按 y 排序，实现前后遮挡。
	var world := Node2D.new()
	world.name = "YSortedWorld"
	world.y_sort_enabled = true
	add_child(world)

	_hero = Node2D.new()
	_hero.name = "Hero"
	_hero.position = Vector2(640, 430)

	_hero_shadow = Sprite2D.new()
	_hero_shadow.name = "Shadow"
	_hero_shadow.texture = _shadow_texture
	_hero_shadow.scale = Vector2(HERO_HEIGHT * 0.78 / 128.0, HERO_HEIGHT * 0.78 / 128.0 * 0.42)
	_hero_shadow.position = Vector2(0, 2)
	_hero.add_child(_hero_shadow)

	for key in ["front", "back", "side"]:
		var path: String = {"front": HERO_FRONT, "back": HERO_BACK, "side": HERO_SIDE}[key]
		var view := Sprite2D.new()
		view.name = "Body_" + key
		view.texture = load(path)
		view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var factor := HERO_HEIGHT / view.texture.get_height()
		view.scale = Vector2(factor, factor)
		view.offset = Vector2(0, -view.texture.get_height() * 0.5)
		view.visible = key == "front"
		_hero.add_child(view)
		_hero_views[key] = view
	_hero_body = _hero_views["front"]
	world.add_child(_hero)

	_beetle = _make_actor(BEETLE, ENEMY_HEIGHT, 0.85)
	_beetle.name = "Beetle"
	_beetle.position = Vector2(430, 360)
	world.add_child(_beetle)

	_moth = _make_actor(MOTH, ENEMY_HEIGHT, 0.95)
	_moth.name = "Moth"
	_moth.position = Vector2(830, 500)
	world.add_child(_moth)


func _build_hud() -> void:
	var backdrop := ColorRect.new()
	backdrop.position = Vector2(20, 10)
	backdrop.size = Vector2(940, 40)
	backdrop.color = Color(0.043, 0.106, 0.169, 0.62)
	backdrop.z_index = 20
	add_child(backdrop)

	var title := Label.new()
	title.position = Vector2(32, 18)
	title.text = "T-000 立体感验证：3/4 视角 · 主角 100px · 小怪 70px · 接触影 + Y-Sort"
	title.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	title.add_theme_font_size_override("font_size", 20)
	title.z_index = 21
	add_child(title)

	var hint := Label.new()
	hint.position = Vector2(32, 690)
	hint.text = "方向键移动：上下=正/背面，左右=侧面（左移自动翻转）"
	hint.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	hint.add_theme_font_size_override("font_size", 16)
	hint.z_index = 21
	add_child(hint)


func _process(delta: float) -> void:
	var direction := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down"))
	var moving := direction.length() > 0.01
	if moving:
		var step_vector := direction.normalized()
		_hero.position += step_vector * SPEED * delta
		_hero.position.x = clampf(_hero.position.x, 90, 1190)
		_hero.position.y = clampf(_hero.position.y, 190, 640)
		_set_facing_for(step_vector)

	_animate_hero(delta, moving)


func _set_facing_for(direction: Vector2) -> void:
	var target := _facing
	if absf(direction.x) >= absf(direction.y):
		target = "side"
	else:
		target = "front" if direction.y > 0.0 else "back"
	if target != _facing:
		_facing = target
		_turn = TURN_TIME
	for key in _hero_views:
		_hero_views[key].visible = key == _facing
	var side: Sprite2D = _hero_views["side"]
	side.flip_h = direction.x < 0.0
	_hero_body = _hero_views[_facing]


func _animate_hero(delta: float, moving: bool) -> void:
	if moving:
		_step += delta
	else:
		_step = 0.0

	# 迈步弹跳：身体上下起伏 + 轻微左右摇摆，影子随之轻微缩放
	var bounce := absf(sin(_step * STEP_FREQ)) * STEP_HEIGHT if moving else 0.0
	var sway := sin(_step * STEP_FREQ) * 0.035 if moving else lerpf(_hero_body.rotation, 0.0, delta * 8.0)

	# 转身压扁：短暂横向拉伸、纵向压缩
	_turn = maxf(0.0, _turn - delta)
	var squash := _turn / TURN_TIME if TURN_TIME > 0.0 else 0.0
	var squash_x := 1.0 + 0.14 * squash
	var squash_y := 1.0 - 0.16 * squash

	for key in _hero_views:
		var view: Sprite2D = _hero_views[key]
		view.position.y = -bounce
		view.rotation = sway
		var base := HERO_HEIGHT / view.texture.get_height()
		view.scale = Vector2(base * squash_x, base * squash_y)

	var shadow_scale := 1.0 - 0.12 * (bounce / STEP_HEIGHT if STEP_HEIGHT > 0.0 else 0.0)
	_hero_shadow.scale = Vector2(HERO_HEIGHT * 0.78 / 128.0 * shadow_scale,
			HERO_HEIGHT * 0.78 / 128.0 * 0.42 * shadow_scale)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_Q:
			var order := ["front", "back", "side"]
			_facing = order[(order.find(_facing) + 1) % order.size()]
			for key in _hero_views:
				_hero_views[key].visible = key == _facing
			_turn = TURN_TIME
			_hero_body = _hero_views[_facing]


func _run_capture() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("iso_01_idle")

	# 向上走：背面
	Input.action_press("ui_up")
	await get_tree().create_timer(0.7).timeout
	await _shot("iso_02_walk_back")
	Input.action_release("ui_up")

	# 向左走：侧面（水平翻转）
	Input.action_press("ui_left")
	await get_tree().create_timer(0.7).timeout
	await _shot("iso_03_walk_side_left")
	Input.action_release("ui_left")

	# 转身瞬间的压扁
	_facing = "front"
	_set_facing_for(Vector2(0, 1))
	_turn = TURN_TIME
	await _shot("iso_04_turn_squash")

	# Y-Sort：先站到蛾子后面，再站到它前面
	_hero.position = Vector2(830, 468)
	await _shot("iso_05_ysort_behind")
	_hero.position = Vector2(830, 538)
	await _shot("iso_06_ysort_front")

	# 主角与小怪同框的比例
	_hero.position = Vector2(640, 480)
	_beetle.position = Vector2(360, 480)
	await _shot("iso_07_scale_compare")

	print("ISO: 截图序列完成（主角 %.0f px、敌人 %.0f px、Y-Sort=%s）" % [
		HERO_HEIGHT, ENEMY_HEIGHT, _hero.get_parent().y_sort_enabled])
	get_tree().quit()


func _shot(name: String) -> void:
	if _shot_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_shot_dir, name]
	var error := image.save_png(path)
	if error == OK:
		print("ISO: 截图 %s (%dx%d)" % [path, image.get_width(), image.get_height()])
	else:
		print("ISO: 截图失败 %s，错误 %d" % [path, error])
