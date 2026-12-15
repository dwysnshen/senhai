extends Node
## InputRouter：全部操作输入的统一入口（ADR-008 第 3 条）。
##
## 每帧把键盘/鼠标（或移动端触屏虚拟摇杆）整理成结构化指令：
## 移动向量、世界坐标瞄准点、是否射击、是否释放专属技（右键/Q）、是否冲刺（空格/Shift）、是否喝药（E）。

signal dash_requested
signal skill_requested
signal use_requested

const DASH_KEYS := [KEY_SPACE, KEY_SHIFT]

var move := Vector2.ZERO
var aim_world := Vector2.ZERO
var fire := false
var fire_pressed := false
var skill_pressed := false
var skill_held := false
var dash_pressed := false
var use_pressed := false

# 移动端触屏输入（由 TouchControls 写入）
var touch_move := Vector2.ZERO
var touch_aim_dir := Vector2.RIGHT
var touch_fire := false
var _touch_dash_pending := false
var _touch_skill_pending := false
var _touch_use_pending := false
var _fire_tap_pending := false

# 测试注入
var testing := false
var test_move := Vector2.ZERO
var test_aim := Vector2.ZERO
var test_fire := false
var _test_dash_pending := false
var _dash_held := false
var _fire_held := false
var _skill_held := false
var _use_held := false


func _process(_delta: float) -> void:
	if testing:
		move = test_move
		aim_world = test_aim
		fire = test_fire
		dash_pressed = _test_dash_pending
		_test_dash_pending = false
		skill_pressed = false
		if dash_pressed:
			dash_requested.emit()
		return

	var axis := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		axis.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		axis.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		axis.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		axis.y += 1.0
	if touch_move.length() > 0.01:
		axis = touch_move
	move = axis.normalized() if axis.length() > 1.0 else axis

	if TouchControls.active:
		var hero := get_tree().get_first_node_in_group("hero") as Node2D
		var dir := touch_aim_dir if (touch_fire or touch_move.length() <= 0.05) else touch_move.normalized()
		if touch_aim_dir.length() > 0.05 and touch_fire:
			dir = touch_aim_dir
		elif touch_move.length() > 0.05 and not touch_fire:
			dir = touch_move.normalized()
			touch_aim_dir = dir
		aim_world = (hero.global_position if hero else Vector2.ZERO) + dir * 200.0
	else:
		aim_world = get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_mouse_position()

	var fire_now := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or touch_fire or _fire_tap_pending
	fire_pressed = fire_now and not _fire_held
	_fire_held = fire_now
	fire = fire_now
	_fire_tap_pending = false

	var skill_now := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_Q)
	skill_pressed = (skill_now and not _skill_held) or _touch_skill_pending
	skill_held = skill_now
	_skill_held = skill_now
	_touch_skill_pending = false
	if skill_pressed:
		skill_requested.emit()

	var dash_now := false
	for key in DASH_KEYS:
		if Input.is_key_pressed(key):
			dash_now = true
	dash_pressed = (dash_now and not _dash_held) or _touch_dash_pending
	_dash_held = dash_now
	_touch_dash_pending = false
	if dash_pressed:
		dash_requested.emit()

	var use_now := Input.is_key_pressed(KEY_E)
	use_pressed = (use_now and not _use_held) or _touch_use_pending
	_use_held = use_now
	_touch_use_pending = false
	if use_pressed:
		use_requested.emit()


func request_test_dash() -> void:
	_test_dash_pending = true


func request_touch_dash() -> void:
	_touch_dash_pending = true


func request_touch_skill() -> void:
	_touch_skill_pending = true


func request_touch_use() -> void:
	_touch_use_pending = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_fire_tap_pending = true
