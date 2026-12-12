extends Node
## InputRouter：全部操作输入的统一入口（ADR-008 第 3 条）。
##
## 每帧把键盘/鼠标整理成结构化指令：移动向量、世界坐标瞄准点、是否射击、
## 本帧是否按下冲刺。角色与 UI 只读这些字段，不直接碰 Input。
## 测试模式（testing）可以注入输入，方便自动截图验证。

signal dash_requested
signal use_requested

const DASH_KEYS := [KEY_SPACE]

var move := Vector2.ZERO
var aim_world := Vector2.ZERO
var fire := false
var dash_pressed := false
var use_pressed := false

# 测试注入
var testing := false
var test_move := Vector2.ZERO
var test_aim := Vector2.ZERO
var test_fire := false
var _test_dash_pending := false
var _dash_held := false
var _use_held := false


func _process(_delta: float) -> void:
	if testing:
		move = test_move
		aim_world = test_aim
		fire = test_fire
		dash_pressed = _test_dash_pending
		_test_dash_pending = false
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
	move = axis.normalized() if axis.length() > 1.0 else axis
	aim_world = get_viewport().get_mouse_position()
	fire = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

	var dash_now := false
	for key in DASH_KEYS:
		if Input.is_key_pressed(key):
			dash_now = true
	dash_now = dash_now or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	dash_pressed = dash_now and not _dash_held
	_dash_held = dash_now
	if dash_pressed:
		dash_requested.emit()

	var use_now := Input.is_key_pressed(KEY_E)
	use_pressed = use_now and not _use_held
	_use_held = use_now
	if use_pressed:
		use_requested.emit()


func request_test_dash() -> void:
	_test_dash_pending = true
