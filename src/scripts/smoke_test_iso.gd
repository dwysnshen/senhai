extends Node2D
## 立体感 / 部件骨骼验证场景（2026-12-11 第二版）。
##
## 主角用 rig_hero 的 7 个原生透明部件拼装成 2D 骨骼：
##   髋部枢轴带动左右腿交替迈步，肩部枢轴带动手臂前后摆动，
##   马尾单独枢轴做滞后摆动，躯干做轻微呼吸；左右移动整体水平翻转。
## 敌人用 gemini_rgba/enemy_moth_34.png（原生透明底）+ 柔和接触影。
##
## 用法：
##   Godot_v4.7.2-stable_win64.exe --path src --resolution 1280x720 \
##       res://scenes/smoke_test_iso.tscn -- \
##       --shot-dir="D:/.../reports/smoke-test/engine" [--demo]

const GROUND := "res://assets/smoke/gemini/layer_ground.png"
const RIG_DIR := "res://assets/smoke/rig_hero"
const HERO_BACK := "res://assets/smoke/gemini_rgba/hero_back_34.png"
const MOTH := "res://assets/smoke/gemini_rgba/enemy_moth_34.png"

const HERO_HEIGHT := 140.0
const ENEMY_HEIGHT := 96.0
const RIG_HEIGHT := 855.0          # 部件拼装后的原始像素总高（校准值）
const SCALE := HERO_HEIGHT / RIG_HEIGHT
const SPEED := 235.0
const STEP_RATE := 8.5             # 每秒步频
const SHADOW_COLOR := Color(0x0B / 255.0, 0x1B / 255.0, 0x2B / 255.0)
const ENTITY_TINT := Color(0.86, 0.91, 0.98, 1.0) # 微弱冷调环境融色，融入暗色石砖地面

# 各部件相对脚底（y 向上为负）的挂点，单位是拼装原始像素；
# 挂点即旋转枢轴（髋 / 肩 / 脖颈 / 马尾根部），图片再按 offset 对齐到枢轴。
const LEG_R_POS := Vector2(-42, -265)
const LEG_L_POS := Vector2(42, -265)
const LEG_R_OFFSET := Vector2(-45, -12)
const LEG_L_OFFSET := Vector2(-43, -12)
const ARM_R_POS := Vector2(-74, -472)
const ARM_L_POS := Vector2(74, -472)
const ARM_R_OFFSET := Vector2(-105, -28)
const ARM_L_OFFSET := Vector2(-30, -28)
const TORSO_POS := Vector2(-158, -515)
const HEAD_POS := Vector2(0, -502)
const HEAD_OFFSET := Vector2(-180, -342)
const PONYTAIL_ROOT := Vector2(85, -245)      # 相对 Head 节点的后脑勺挂点
const PONYTAIL_IMG_OFFSET := Vector2(-46, -48)

var _shot_dir := ""
var _demo := false
var _hero: Node2D
var _rig: Node2D
var _back_sprite: Sprite2D
var _shadow: Sprite2D
var _leg_l: Node2D
var _leg_r: Node2D
var _arm_l: Node2D
var _arm_r: Node2D
var _head: Node2D
var _ponytail: Node2D
var _facing := "front"
var _phase := 0.0
var _time := 0.0
var _turn := 0.0
var _shadow_texture: Texture2D
var _moth: Node2D


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shot-dir="):
			_shot_dir = argument.trim_prefix("--shot-dir=")
		elif argument == "--demo":
			_demo = true
	_shadow_texture = _make_shadow_texture()
	_build_background()
	_build_hero()
	_build_moth()
	_build_hud()
	print("RIG: 主角 %.0f px（部件骨骼），敌人 %.0f px，比例 %.3f" % [
		HERO_HEIGHT, ENEMY_HEIGHT, SCALE])
	print("RIG: Y-Sort=%s，窗口 %s" % [_hero.get_parent().y_sort_enabled,
			DisplayServer.window_get_size()])
	if _demo:
		print("RIG: 演示模式——方向键移动，Q 轮换朝向，Esc 退出")
		return
	_run_capture()


func _make_shadow_texture() -> Texture2D:
	## 扁平柔和的深渊蓝椭圆：高度约为宽度的 1/4，中心 0.45 不透明，边缘羽化。
	var width := 256
	var height := 64
	var image := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			var nx := (x - (width - 1) * 0.5) / (width * 0.5)
			var ny := (y - (height - 1) * 0.5) / (height * 0.5)
			var radius := sqrt(nx * nx + ny * ny)
			var feather := 1.0 - smoothstep(0.55, 1.0, radius)
			image.set_pixel(x, y, Color(SHADOW_COLOR.r, SHADOW_COLOR.g,
					SHADOW_COLOR.b, 0.45 * feather))
	return ImageTexture.create_from_image(image)


func _make_shadow(width: float) -> Sprite2D:
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	shadow.texture = _shadow_texture
	shadow.scale = Vector2(width / 256.0, width / 256.0)
	shadow.position = Vector2(0, 0)
	return shadow


func _build_background() -> void:
	var ground := Sprite2D.new()
	ground.name = "Ground"
	ground.texture = load(GROUND)
	ground.centered = false
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ground.z_index = -10
	add_child(ground)


func _part(part_name: String, pivot: Vector2, image_offset := Vector2.ZERO,
		flip := false) -> Node2D:
	## 建立一个枢轴节点，并在其下挂一张以左上角定位的部件图。
	var node := Node2D.new()
	node.name = part_name
	node.position = pivot
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load("%s/%s.png" % [RIG_DIR, part_name.to_lower()])
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.centered = false
	sprite.flip_h = flip
	sprite.position = image_offset
	node.add_child(sprite)
	return node


func _build_hero() -> void:
	var world := Node2D.new()
	world.name = "YSortedWorld"
	world.y_sort_enabled = true
	add_child(world)

	_hero = Node2D.new()
	_hero.name = "Hero"
	_hero.position = Vector2(640, 470)

	_shadow = _make_shadow(HERO_HEIGHT * 0.62)
	_hero.add_child(_shadow)

	_rig = Node2D.new()
	_rig.name = "Rig"
	_rig.scale = Vector2(SCALE, SCALE)
	_rig.modulate = ENTITY_TINT
	_hero.add_child(_rig)

	# 叠放：双腿 -> 远侧臂 -> 躯干 -> 近侧臂 -> 头（马尾挂在 Head 下且 z_index=-1，紧跟头部并落在脑后）
	_leg_r = _part("Leg_r", LEG_R_POS, LEG_R_OFFSET)
	_rig.add_child(_leg_r)
	_leg_l = _part("Leg_l", LEG_L_POS, LEG_L_OFFSET)
	_rig.add_child(_leg_l)

	_arm_r = _part("Arm_r", ARM_R_POS, ARM_R_OFFSET)
	_rig.add_child(_arm_r)

	var torso := _part("Torso", TORSO_POS)
	_rig.add_child(torso)

	# 近侧手臂放到躯干前层，向前摆臂时自然掠过裙摆前方；远侧手臂在躯干后方
	_arm_l = _part("Arm_l", ARM_L_POS, ARM_L_OFFSET)
	_rig.add_child(_arm_l)

	_head = _part("Head", HEAD_POS, HEAD_OFFSET)
	_rig.add_child(_head)

	_ponytail = _part("Ponytail", PONYTAIL_ROOT, PONYTAIL_IMG_OFFSET, true)
	_ponytail.z_index = -1
	_head.add_child(_ponytail)

	_back_sprite = Sprite2D.new()
	_back_sprite.name = "BackView"
	_back_sprite.texture = load(HERO_BACK)
	_back_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var factor := HERO_HEIGHT / _back_sprite.texture.get_height()
	_back_sprite.scale = Vector2(factor, factor)
	_back_sprite.offset = Vector2(0, -_back_sprite.texture.get_height() * 0.5)
	_back_sprite.modulate = ENTITY_TINT
	_back_sprite.visible = false
	_hero.add_child(_back_sprite)

	world.add_child(_hero)


func _build_moth() -> void:
	var world := get_node("YSortedWorld")
	_moth = Node2D.new()
	_moth.name = "Moth"
	_moth.position = Vector2(860, 520)

	var shadow := _make_shadow(ENEMY_HEIGHT * 0.55)
	_moth.add_child(shadow)

	var body := Sprite2D.new()
	body.name = "Body"
	body.texture = load(MOTH)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var factor := ENEMY_HEIGHT / body.texture.get_height()
	body.scale = Vector2(factor, factor)
	body.offset = Vector2(0, -body.texture.get_height() * 0.5)
	body.modulate = ENTITY_TINT
	_moth.add_child(body)
	_moth.set_meta("body", body)

	world.add_child(_moth)


func _build_hud() -> void:
	var backdrop := ColorRect.new()
	backdrop.position = Vector2(20, 10)
	backdrop.size = Vector2(960, 40)
	backdrop.color = Color(0.043, 0.106, 0.169, 0.62)
	backdrop.z_index = 20
	add_child(backdrop)

	var title := Label.new()
	title.position = Vector2(32, 18)
	title.text = "T-000 骨骼验证：主角 140px · 小怪 96px · 7 部件迈步 · 柔和接触影 · Y-Sort"
	title.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	title.add_theme_font_size_override("font_size", 19)
	title.z_index = 21
	add_child(title)

	var hint := Label.new()
	hint.position = Vector2(32, 690)
	hint.text = "方向键移动：上下=正/背面，左右=侧面（水平翻转）"
	hint.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	hint.add_theme_font_size_override("font_size", 16)
	hint.z_index = 21
	add_child(hint)

	# 右下角标记本次运行时间，方便确认截图是新渲染的
	var stamp := Label.new()
	var clock := Time.get_time_dict_from_system()
	stamp.position = Vector2(1080, 688)
	stamp.text = "build %02d:%02d:%02d" % [clock.hour, clock.minute, clock.second]
	stamp.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	stamp.add_theme_font_size_override("font_size", 14)
	stamp.z_index = 21
	add_child(stamp)


func _process(delta: float) -> void:
	_time += delta
	var direction := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down"))
	var moving := direction.length() > 0.01
	if moving:
		_hero.position += direction.normalized() * SPEED * delta
		_hero.position.x = clampf(_hero.position.x, 90, 1190)
		_hero.position.y = clampf(_hero.position.y, 220, 650)
		_set_facing(direction)
	_animate(delta, moving)


func _set_facing(direction: Vector2) -> void:
	var target := _facing
	if absf(direction.x) >= absf(direction.y):
		target = "side"
	else:
		target = "front" if direction.y > 0.0 else "back"
	if target != _facing:
		_facing = target
		_turn = 0.16
	_apply_facing(direction.x)


func _apply_facing(dx: float) -> void:
	var is_back := _facing == "back"
	_rig.visible = not is_back
	_back_sprite.visible = is_back
	# 横向移动：左移用原图（马尾在画面右侧），右移水平镜像（马尾到左侧）
	if absf(dx) >= 0.01:
		_rig.scale.x = -SCALE if dx > 0.0 else SCALE
	else:
		_rig.scale.x = SCALE


func _animate(delta: float, moving: bool) -> void:
	if moving:
		_phase += delta * STEP_RATE
	else:
		_phase = lerpf(_phase, roundf(_phase / PI) * PI, delta * 6.0)

	var swing := sin(_phase)
	var idle := sin(_time * 2.0)

	# 双腿交替；肩部固定不耸肩，先把A字手臂往体侧收拢再做真正的前后摆臂（近侧臂在身前、远侧臂在身后）
	_leg_l.rotation = swing * 0.42 if moving else 0.0
	_leg_r.rotation = -swing * 0.42 if moving else 0.0
	_arm_l.position = ARM_L_POS
	_arm_r.position = ARM_R_POS
	_arm_l.scale = Vector2.ONE
	_arm_r.scale = Vector2.ONE
	if moving:
		_arm_l.rotation = 0.38 - swing * 0.35
		_arm_r.rotation = -0.35 + swing * 0.35
	else:
		_arm_l.rotation = 0.34 + idle * 0.02
		_arm_r.rotation = -0.32 - idle * 0.02

	# 马尾滞后摆动 + 静止时的轻微飘动
	var ponytail_target := 0.0
	if moving:
		ponytail_target = sin(_phase - 0.9) * 0.12
	else:
		ponytail_target = idle * 0.03
	_head.rotation = sin(_phase) * 0.03 if moving else idle * 0.015
	_ponytail.rotation = lerpf(_ponytail.rotation, ponytail_target, minf(1.0, delta * 10.0))

	# 躯干呼吸 + 步态上下起伏（作用在整条骨架上）
	var breath := 1.0 + sin(_time * 2.2) * 0.012
	var bob := -absf(sin(_phase)) * 2.2 if moving else 0.0
	_rig.scale.y = SCALE * breath
	_rig.position.y = bob
	_back_sprite.position.y = bob
	_back_sprite.rotation = sin(_phase) * 0.035 if moving else 0.0

	_turn = maxf(0.0, _turn - delta)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_Q:
			var order := ["front", "back", "side"]
			_facing = order[(order.find(_facing) + 1) % order.size()]
			_apply_facing(0.0)


func _run_capture() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("rig_01_idle")

	# 向下走（正面）
	Input.action_press("ui_down")
	await get_tree().create_timer(0.55).timeout
	await _shot("rig_02_walk_front")
	Input.action_release("ui_down")

	# 向左走（侧面翻转），连拍 4 帧看步态
	Input.action_press("ui_left")
	await get_tree().create_timer(0.35).timeout
	for index in 4:
		await _shot("rig_03_walk_left_%d" % index)
		await get_tree().create_timer(0.12).timeout
	Input.action_release("ui_left")

	# 向右走（同一张侧面图，水平翻转后朝右）
	Input.action_press("ui_right")
	await get_tree().create_timer(0.45).timeout
	await _shot("rig_03_walk_right")
	Input.action_release("ui_right")

	# 向上走（背面）
	Input.action_press("ui_up")
	await get_tree().create_timer(0.6).timeout
	await _shot("rig_04_walk_back")
	Input.action_release("ui_up")

	# Y-Sort：主角在蛾子后 / 前
	_hero.position = Vector2(860, 470)
	await _shot("rig_05_ysort_behind")
	_hero.position = Vector2(860, 575)
	await _shot("rig_06_ysort_front")

	# 比例对照（先回到正面）
	_facing = "front"
	_apply_facing(1.0)
	_hero.position = Vector2(660, 560)
	_moth.position = Vector2(360, 560)
	await _shot("rig_07_scale_compare")

	print("RIG: 截图序列完成（主角 %.0f px 部件骨骼，敌人 %.0f px）" % [HERO_HEIGHT, ENEMY_HEIGHT])
	get_tree().quit()


func _shot(name: String) -> void:
	if _shot_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_shot_dir, name]
	var error := image.save_png(path)
	if error == OK:
		print("RIG: 截图 %s (%dx%d)" % [path, image.get_width(), image.get_height()])
	else:
		print("RIG: 截图失败 %s，错误 %d" % [path, error])
