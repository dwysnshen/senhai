extends Node2D
## T-000 冒烟测试用的引擎验证场景。
##
## 验证内容：
##   1. 1280 × 720 真实窗口下，分层背景（地面 / 边缘遮挡 / 氛围光）叠合显示。
##   2. 方向键移动主角，主角约 40 像素高，与 32 像素的敌人能区分。
##   3. 代码生成的光点、呼吸缩放、移动倾斜、受击白闪（T5 的代码动效方案）。
##   4. 图标在 32 和 64 像素下的显示效果，贴图过滤为最近邻（防止缩小发糊）。
##   5. 播放 T6 的 .ogg 音乐并在控制台输出流长度。
##
## 用法：
##   Godot_v4.7.2-stable_win64.exe --path src --resolution 1280x720 \
##       res://scenes/smoke_test.tscn -- \
##       --shot-dir="D:/.../reports/smoke-test/engine" [--asset-set=gemini] [--tag=gemini_]
##
## 素材集：
##   placeholder（默认）—— src/assets/smoke/ 下手工占位图
##   gemini            —— src/assets/smoke/gemini/ 下 Gemini 网页版出的图（已抠图、缩放）

const BGM_PATH := "D:/gemini-data/project/senhai/reports/smoke-test/bgm_hub_test.ogg"
const HERO_HEIGHT := 40.0          # 说明书（STYLE 第 6 节）的现行值
const DEMO_HERO_HEIGHT := 220.0    # 用户按 T1 拼图指定的目标比例
const BEETLE_RATIO := 96.0 / 220.0
const MOTH_RATIO := 110.0 / 220.0
const SPEED := 260.0

var hero_texture := "res://assets/smoke/hero_placeholder.png"
var beetle_texture := "res://assets/smoke/enemy_beetle_placeholder.png"
var moth_texture := "res://assets/smoke/enemy_mushroom_placeholder.png"
var ground_texture := "res://assets/smoke/layer_ground.png"
var edge_texture := "res://assets/smoke/layer_edge.png"
var light_texture := "res://assets/smoke/layer_light.png"
var icon_dir := "res://assets/smoke/icons"
var icon_names: Array[String] = [
	"icon_droplet_raw", "icon_leaf_raw", "icon_mushroom_raw", "icon_beetle_raw"]
var asset_label := "占位素材"
var _hero_height := HERO_HEIGHT
var _demo := false

var _hero: Sprite2D
var _beetle: Sprite2D
var _moth: Sprite2D
var _hero_scale := Vector2.ONE
var _velocity := Vector2.ZERO
var _tilt := 0.0
var _flash := 0.0
var _distance := 0.0
var _shot_dir := ""
var _tag := ""
var _time := 0.0


class SporeField extends Node2D:
	var spores: Array[Dictionary] = []
	var time := 0.0

	func _process(delta: float) -> void:
		time += delta
		queue_redraw()

	func _draw() -> void:
		for spore in spores:
			var phase: float = spore["phase"]
			var speed: float = spore["speed"]
			var radius: float = spore["radius"]
			var base: Vector2 = spore["pos"]
			var drift := Vector2(
				sin(time * speed + phase) * 14.0,
				-cos(time * speed * 0.7 + phase) * 10.0)
			var pulse := 0.55 + 0.45 * sin(time * 1.6 + phase)
			var color := Color(0.498, 0.890, 0.878, 0.20 * pulse)
			draw_circle(base + drift, radius * 3.2, Color(color, 0.06 * pulse))
			draw_circle(base + drift, radius, Color(color, 0.75 * pulse))


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shot-dir="):
			_shot_dir = argument.trim_prefix("--shot-dir=")
		elif argument == "--asset-set=gemini":
			_use_gemini_assets()
		elif argument.begins_with("--tag="):
			_tag = argument.trim_prefix("--tag=")
		elif argument.begins_with("--hero-height="):
			_hero_height = argument.trim_prefix("--hero-height=").to_float()
		elif argument == "--demo":
			_demo = true
	if _demo and _hero_height == HERO_HEIGHT:
		_hero_height = DEMO_HERO_HEIGHT
	_build_layers()
	_build_hero()
	_build_enemies()
	_build_icons()
	_build_spores()
	_build_hud()
	_setup_audio()
	print("SMOKE: 素材集=%s，窗口 %s" % [asset_label, DisplayServer.window_get_size()])
	if _demo:
		print("SMOKE: 演示模式——方向键移动，1/2/3 切换主角 160/220/280 像素，Esc 退出")
		return
	_run_capture_sequence()


func _use_gemini_assets() -> void:
	asset_label = "Gemini 网页版"
	hero_texture = "res://assets/smoke/gemini/hero.png"
	beetle_texture = "res://assets/smoke/gemini/enemy_beetle.png"
	moth_texture = "res://assets/smoke/gemini/enemy_moth.png"
	ground_texture = "res://assets/smoke/gemini/layer_ground.png"
	edge_texture = "res://assets/smoke/gemini/layer_edge.png"
	light_texture = "res://assets/smoke/gemini/layer_light.png"
	icon_dir = "res://assets/smoke/gemini/icons"
	icon_names = ["icon_droplet", "icon_leaf", "icon_mushroom", "icon_spore"]


func _build_layers() -> void:
	var ground := Sprite2D.new()
	ground.name = "LayerGround"
	ground.texture = load(ground_texture)
	ground.centered = false
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.z_index = 0
	add_child(ground)

	var edge := Sprite2D.new()
	edge.name = "LayerEdge"
	edge.texture = load(edge_texture)
	edge.centered = false
	edge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	edge.z_index = 2
	add_child(edge)

	var light := Sprite2D.new()
	light.name = "LayerLight"
	light.texture = load(light_texture)
	light.centered = false
	light.modulate = Color(1, 1, 1, 1)
	light.z_index = 3
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = additive
	add_child(light)


func _build_hero() -> void:
	_hero = Sprite2D.new()
	_hero.name = "Hero"
	_hero.texture = load(hero_texture)
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var scale_factor := _hero_height / _hero.texture.get_height()
	_hero_scale = Vector2(scale_factor, scale_factor)
	_hero.scale = _hero_scale
	_hero.position = Vector2(640, 400)
	_hero.z_index = 1
	add_child(_hero)


func _build_enemies() -> void:
	_beetle = Sprite2D.new()
	_beetle.name = "EnemyBeetle"
	_beetle.texture = load(beetle_texture)
	_beetle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_beetle.position = Vector2(420, 330)
	_beetle.z_index = 1
	add_child(_beetle)

	_moth = Sprite2D.new()
	_moth.name = "EnemyMoth"
	_moth.texture = load(moth_texture)
	_moth.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_moth.position = Vector2(860, 470)
	_moth.z_index = 1
	add_child(_moth)
	_apply_enemy_scale()


func _build_icons() -> void:
	var panel := ColorRect.new()
	panel.name = "IconPanel"
	panel.position = Vector2(24, 492)
	panel.size = Vector2(608, 204)
	panel.color = Color(0.043, 0.106, 0.169, 0.72)
	panel.z_index = 8
	add_child(panel)

	var x := 104.0
	for icon_name in icon_names:
		var path := "%s/%s.png" % [icon_dir, icon_name]
		var texture: Texture2D = load(path)
		for display_size in [32.0, 64.0]:
			var icon := Sprite2D.new()
			icon.name = "%s_%d" % [icon_name, int(display_size)]
			icon.texture = texture
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.scale = Vector2(display_size / texture.get_width(),
					display_size / texture.get_height())
			icon.position = Vector2(x, 652.0 if display_size < 48.0 else 572.0)
			icon.z_index = 9
			add_child(icon)
		x += 140.0
	var row64 := Label.new()
	row64.name = "IconRow64"
	row64.position = Vector2(36, 532)
	row64.text = "上排 64px"
	row64.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	row64.add_theme_font_size_override("font_size", 16)
	row64.z_index = 9
	add_child(row64)
	var row32 := Label.new()
	row32.name = "IconRow32"
	row32.position = Vector2(36, 612)
	row32.text = "下排 32px"
	row32.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	row32.add_theme_font_size_override("font_size", 16)
	row32.z_index = 9
	add_child(row32)


func _build_spores() -> void:
	var field := SporeField.new()
	field.name = "SporeField"
	field.z_index = 4
	for index in 32:
		field.spores.append({
			"pos": Vector2(80 + (index * 383) % 1120, 100 + (index * 239) % 520),
			"phase": float(index) * 0.7,
			"speed": 0.5 + float(index % 5) * 0.12,
			"radius": 1.5 + float(index % 3),
		})
	add_child(field)


func _build_hud() -> void:
	var backdrop := ColorRect.new()
	backdrop.name = "TitleBackdrop"
	backdrop.position = Vector2(20, 10)
	backdrop.size = Vector2(900, 40)
	backdrop.color = Color(0.043, 0.106, 0.169, 0.62)
	backdrop.z_index = 9
	add_child(backdrop)

	var title := Label.new()
	title.name = "Title"
	title.position = Vector2(32, 18)
	title.text = "T-000 引擎验证（%s）：1280 × 720，方向键移动，代码光点与白闪" % asset_label
	title.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	title.add_theme_font_size_override("font_size", 20)
	title.z_index = 9
	add_child(title)


func _setup_audio() -> void:
	var stream := AudioStreamOggVorbis.load_from_file(BGM_PATH)
	if stream == null:
		print("SMOKE: 音频加载失败 %s" % BGM_PATH)
		return
	print("SMOKE: 音乐加载成功，长度 %.2f 秒，循环点 %.2f 秒" % [
		stream.get_length(), stream.loop_offset])
	var player := AudioStreamPlayer.new()
	player.name = "Bgm"
	player.stream = stream
	player.volume_db = -6.0
	add_child(player)
	player.play()
	print("SMOKE: BGM 播放中 = %s" % player.playing)


func _process(delta: float) -> void:
	_time += delta
	var direction := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down"))
	_velocity = direction.normalized() * SPEED
	_hero.position += _velocity * delta
	_hero.position.x = clamp(_hero.position.x, 60, 1220)
	_hero.position.y = clamp(_hero.position.y, 120, 600)
	_distance += _velocity.length() * delta

	# 代码动效：呼吸微缩放 + 移动时左右微倾 + 朝向翻转
	var breath := 1.0 + sin(_time * 2.4) * 0.02
	_tilt = lerp(_tilt, -direction.x * 0.10, min(1.0, delta * 8.0))
	_hero.scale = Vector2(_hero_scale.x * breath, _hero_scale.y * breath)
	_hero.rotation = _tilt
	if direction.x != 0.0:
		_hero.flip_h = direction.x < 0.0

	# 受击白闪
	_flash = max(0.0, _flash - delta * 4.0)
	_hero.modulate = Color(1, 1, 1).lerp(Color(3, 3, 3), _flash)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_1:
			_set_hero_height(160.0)
		KEY_2:
			_set_hero_height(220.0)
		KEY_3:
			_set_hero_height(280.0)


func _apply_enemy_scale() -> void:
	if _beetle:
		var beetle_height := _hero_height * BEETLE_RATIO
		_beetle.scale = Vector2(beetle_height / _beetle.texture.get_height(),
				beetle_height / _beetle.texture.get_height())
	if _moth:
		var moth_height := _hero_height * MOTH_RATIO
		_moth.scale = Vector2(moth_height / _moth.texture.get_height(),
				moth_height / _moth.texture.get_height())


func _set_hero_height(height: float) -> void:
	_hero_height = height
	_hero_scale = Vector2(height / _hero.texture.get_height(),
			height / _hero.texture.get_height())
	_apply_enemy_scale()
	print("SMOKE: 主角高度切到 %.0f 像素，敌人按同比例缩放" % height)


func _run_capture_sequence() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("01_idle")

	Input.action_press("ui_right")
	Input.action_press("ui_down")
	await get_tree().create_timer(0.8).timeout
	await _shot("02_moving")
	Input.action_release("ui_right")
	Input.action_release("ui_down")

	_flash = 1.0
	await _shot("03_hit_flash")

	print("SMOKE: 主角高度 %.1f px，移动距离 %.0f px，图标 32/64 px 已显示" % [
		_hero_height, _distance])
	print("SMOKE: 贴图过滤 hero=%s（1 = Nearest）" % _filter_name(_hero.texture_filter))
	await get_tree().create_timer(0.3).timeout
	print("SMOKE: 验证结束")
	get_tree().quit()


func _filter_name(filter: int) -> String:
	match filter:
		CanvasItem.TEXTURE_FILTER_PARENT_NODE:
			return "ParentNode(0)"
		CanvasItem.TEXTURE_FILTER_NEAREST:
			return "Nearest(1)"
		CanvasItem.TEXTURE_FILTER_LINEAR:
			return "Linear(2)"
		_:
			return "Other(%d)" % filter


func _shot(name: String) -> void:
	if _shot_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s%s.png" % [_shot_dir, _tag, name]
	var error := image.save_png(path)
	if error == OK:
		print("SMOKE: 截图已保存 %s (%dx%d)" % [path, image.get_width(), image.get_height()])
	else:
		print("SMOKE: 截图失败 %s，错误 %d" % [path, error])
