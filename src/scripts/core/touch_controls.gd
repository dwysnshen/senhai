extends CanvasLayer
## TouchControls：移动端虚拟双摇杆与触屏按钮（仅在手机端或触发触屏时显示，不影响 PC 键鼠）。

const VIEW_W := 1280.0
const VIEW_H := 720.0
const MOVE_BASE_DEFAULT := Vector2(175.0, 545.0)
const AIM_BASE_DEFAULT := Vector2(1105.0, 545.0)
const DASH_CENTER := Vector2(925.0, 595.0)
const SKILL_CENTER := Vector2(845.0, 505.0)
const USE_CENTER := Vector2(960.0, 445.0)
const MENU_RECT := Rect2(20.0, 96.0, 96.0, 38.0)

const STICK_RADIUS := 68.0
const DASH_RADIUS := 42.0
const SKILL_RADIUS := 36.0
const USE_RADIUS := 32.0

var active := false

var _canvas: TouchDraw
var _move_finger := -1
var _move_base := MOVE_BASE_DEFAULT
var _move_knob := MOVE_BASE_DEFAULT

var _aim_finger := -1
var _aim_base := AIM_BASE_DEFAULT
var _aim_knob := AIM_BASE_DEFAULT

var _dash_finger := -1
var _skill_finger := -1
var _use_finger := -1


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	active = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	_canvas = TouchDraw.new()
	_canvas.owner_layer = self
	_canvas.size = Vector2(VIEW_W, VIEW_H)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.visible = active


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not active:
			active = true
			_canvas.visible = true
		var st := event as InputEventScreenTouch
		var pos := st.position
		if st.pressed:
			if MENU_RECT.has_point(pos):
				if PauseMenu.has_method("toggle"):
					PauseMenu.toggle()
				get_viewport().set_input_as_handled()
				return
			if get_tree().paused:
				return
			if _dash_finger == -1 and pos.distance_to(DASH_CENTER) <= DASH_RADIUS + 14.0:
				_dash_finger = st.index
				InputRouter.request_touch_dash()
				_canvas.queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if _skill_finger == -1 and pos.distance_to(SKILL_CENTER) <= SKILL_RADIUS + 14.0:
				_skill_finger = st.index
				InputRouter.request_touch_skill()
				_canvas.queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if _use_finger == -1 and pos.distance_to(USE_CENTER) <= USE_RADIUS + 14.0:
				_use_finger = st.index
				InputRouter.request_touch_use()
				_canvas.queue_redraw()
				get_viewport().set_input_as_handled()
				return
			if _move_finger == -1 and pos.x < VIEW_W * 0.48 and pos.y > 150.0:
				_move_finger = st.index
				_move_base = Vector2(
					clampf(pos.x, 95.0, 420.0),
					clampf(pos.y, 260.0, VIEW_H - 90.0)
				)
				_move_knob = _move_base
				_sync_move()
				_canvas.queue_redraw()
				return
			if _aim_finger == -1 and pos.x >= VIEW_W * 0.52 and pos.y > 180.0:
				_aim_finger = st.index
				_aim_base = AIM_BASE_DEFAULT
				_update_aim(pos)
				_canvas.queue_redraw()
				return
		else:
			if st.index == _move_finger:
				_move_finger = -1
				_move_base = MOVE_BASE_DEFAULT
				_move_knob = MOVE_BASE_DEFAULT
				InputRouter.touch_move = Vector2.ZERO
				_canvas.queue_redraw()
			elif st.index == _aim_finger:
				_aim_finger = -1
				_aim_base = AIM_BASE_DEFAULT
				_aim_knob = AIM_BASE_DEFAULT
				InputRouter.touch_fire = false
				_canvas.queue_redraw()
			elif st.index == _dash_finger:
				_dash_finger = -1
				_canvas.queue_redraw()
			elif st.index == _skill_finger:
				_skill_finger = -1
				_canvas.queue_redraw()
			elif st.index == _use_finger:
				_use_finger = -1
				_canvas.queue_redraw()
	elif event is InputEventScreenDrag:
		if not active or get_tree().paused:
			return
		var sd := event as InputEventScreenDrag
		if sd.index == _move_finger:
			var delta := sd.position - _move_base
			if delta.length() > STICK_RADIUS:
				delta = delta.normalized() * STICK_RADIUS
			_move_knob = _move_base + delta
			_sync_move()
			_canvas.queue_redraw()
		elif sd.index == _aim_finger:
			_update_aim(sd.position)
			_canvas.queue_redraw()


func _sync_move() -> void:
	var vec := (_move_knob - _move_base) / STICK_RADIUS
	InputRouter.touch_move = vec if vec.length() > 0.14 else Vector2.ZERO


func _update_aim(pos: Vector2) -> void:
	var delta := pos - _aim_base
	if delta.length() > STICK_RADIUS:
		delta = delta.normalized() * STICK_RADIUS
	_aim_knob = _aim_base + delta
	if delta.length() > 8.0:
		InputRouter.touch_aim_dir = delta.normalized()
	InputRouter.touch_fire = true


class TouchDraw extends Control:
	var owner_layer: Node

	func _draw() -> void:
		if not owner_layer:
			return
		var move_base: Vector2 = owner_layer._move_base
		var move_knob: Vector2 = owner_layer._move_knob
		var aim_base: Vector2 = owner_layer._aim_base
		var aim_knob: Vector2 = owner_layer._aim_knob

		draw_circle(move_base, STICK_RADIUS, Color(0.05, 0.13, 0.21, 0.34))
		draw_arc(move_base, STICK_RADIUS, 0.0, TAU, 40, Color(0.50, 0.89, 0.88, 0.42), 2.0)
		draw_circle(move_knob, 26.0, Color(0.70, 0.94, 0.96, 0.55 if owner_layer._move_finger != -1 else 0.32))

		draw_circle(aim_base, STICK_RADIUS, Color(0.05, 0.13, 0.21, 0.34))
		draw_arc(aim_base, STICK_RADIUS, 0.0, TAU, 40, Color(0.95, 0.72, 0.38, 0.45), 2.0)
		draw_circle(aim_knob, 26.0, Color(0.98, 0.80, 0.48, 0.62 if owner_layer._aim_finger != -1 else 0.32))

		var dash_col := Color(0.38, 0.88, 0.88, 0.58) if owner_layer._dash_finger != -1 else Color(0.06, 0.15, 0.24, 0.52)
		draw_circle(DASH_CENTER, DASH_RADIUS, dash_col)
		draw_arc(DASH_CENTER, DASH_RADIUS, 0.0, TAU, 32, Color(0.50, 0.89, 0.88, 0.65), 2.0)
		draw_string(ThemeDB.fallback_font, DASH_CENTER + Vector2(-18.0, 6.0), "冲刺", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 16, Color(0.94, 0.98, 1.0, 0.9))

		var skill_col := Color(0.95, 0.75, 0.32, 0.58) if owner_layer._skill_finger != -1 else Color(0.06, 0.15, 0.24, 0.52)
		draw_circle(SKILL_CENTER, SKILL_RADIUS, skill_col)
		draw_arc(SKILL_CENTER, SKILL_RADIUS, 0.0, TAU, 30, Color(0.96, 0.78, 0.34, 0.70), 2.0)
		draw_string(ThemeDB.fallback_font, SKILL_CENTER + Vector2(-18.0, 5.0), "专属技", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 13, Color(0.98, 0.96, 0.88, 0.92))

		var use_col := Color(0.32, 0.86, 0.72, 0.58) if owner_layer._use_finger != -1 else Color(0.06, 0.15, 0.24, 0.52)
		draw_circle(USE_CENTER, USE_RADIUS, use_col)
		draw_arc(USE_CENTER, USE_RADIUS, 0.0, TAU, 28, Color(0.38, 0.90, 0.75, 0.65), 2.0)
		draw_string(ThemeDB.fallback_font, USE_CENTER + Vector2(-16.0, 5.0), "喝药", HORIZONTAL_ALIGNMENT_CENTER, 32.0, 14, Color(0.94, 0.98, 1.0, 0.9))

		draw_rect(MENU_RECT, Color(0.05, 0.12, 0.20, 0.65))
		draw_rect(MENU_RECT, Color(0.50, 0.89, 0.88, 0.45), false, 1.5)
		draw_string(ThemeDB.fallback_font, MENU_RECT.position + Vector2(18.0, 25.0), "菜单", HORIZONTAL_ALIGNMENT_LEFT, 80.0, 16, Color(0.94, 0.98, 1.0, 0.92))
