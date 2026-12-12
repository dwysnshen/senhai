extends Node2D
## Hero：可复用的主角场景（阶段 A）。
##
## 复用 smoke_test_iso 校准好的 7 部件骨骼、冷调融色、柔和接触影；
## 输入统一从 InputRouter 读，数值从 RunState 读，自己不保存血量。
## 移动 WASD、鼠标瞄准、左键射击、空格/右键冲刺。

signal fired(count: int)
signal dashed

const RIG_DIR := "res://assets/smoke/rig_hero"
const RIG_HEIGHT := 855.0
const HERO_HEIGHT := 140.0
const SCALE := HERO_HEIGHT / RIG_HEIGHT
const SHADOW_COLOR := Color(0x0B / 255.0, 0x1B / 255.0, 0x2B / 255.0)
const ENTITY_TINT := Color(0.86, 0.91, 0.98, 1.0)
const STEP_RATE := 8.5
const DASH_DISTANCE := 120.0
const DASH_TIME := 0.15
const DASH_IFRAME := 0.2
const PROJECTILE := preload("res://scenes/projectile.tscn")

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
const PONYTAIL_ROOT := Vector2(85, -245)
const PONYTAIL_IMG_OFFSET := Vector2(-46, -48)

var _rig: Node2D
var _shadow: Sprite2D
var _leg_l: Node2D
var _leg_r: Node2D
var _arm_l: Node2D
var _arm_r: Node2D
var _head: Node2D
var _ponytail: Node2D
var _phase := 0.0
var _time := 0.0
var _moving := false
var _shoot_cd := 0.0
var _dash_left := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector2.RIGHT
var shots_fired := 0
var dashes_used := 0


func _ready() -> void:
	add_to_group("player")
	_build()


func _build() -> void:
	_shadow = Sprite2D.new()
	_shadow.name = "Shadow"
	_shadow.texture = _make_shadow_texture()
	var width := HERO_HEIGHT * 0.62
	_shadow.scale = Vector2(width / 256.0, width / 256.0)
	add_child(_shadow)

	_rig = Node2D.new()
	_rig.name = "Rig"
	_rig.scale = Vector2(SCALE, SCALE)
	_rig.modulate = ENTITY_TINT
	add_child(_rig)

	_leg_r = _part("Leg_r", LEG_R_POS, LEG_R_OFFSET)
	_rig.add_child(_leg_r)
	_leg_l = _part("Leg_l", LEG_L_POS, LEG_L_OFFSET)
	_rig.add_child(_leg_l)
	_arm_r = _part("Arm_r", ARM_R_POS, ARM_R_OFFSET)
	_rig.add_child(_arm_r)
	_rig.add_child(_part("Torso", TORSO_POS))
	_arm_l = _part("Arm_l", ARM_L_POS, ARM_L_OFFSET)
	_rig.add_child(_arm_l)
	_head = _part("Head", HEAD_POS, HEAD_OFFSET)
	_rig.add_child(_head)
	_ponytail = _part("Ponytail", PONYTAIL_ROOT, PONYTAIL_IMG_OFFSET, true)
	_ponytail.z_index = -1
	_head.add_child(_ponytail)


func _make_shadow_texture() -> Texture2D:
	var height := 64
	var image := Image.create_empty(256, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in 256:
			var nx := (x - 127.5) / 128.0
			var ny := (y - (height - 1) * 0.5) / (height * 0.5)
			var radius := sqrt(nx * nx + ny * ny)
			var feather := 1.0 - smoothstep(0.55, 1.0, radius)
			image.set_pixel(x, y, Color(SHADOW_COLOR.r, SHADOW_COLOR.g,
					SHADOW_COLOR.b, 0.45 * feather))
	return ImageTexture.create_from_image(image)


func _part(part_name: String, pivot: Vector2, image_offset := Vector2.ZERO,
		flip := false) -> Node2D:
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


func _process(delta: float) -> void:
	_time += delta
	_shoot_cd = maxf(0.0, _shoot_cd - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)

	var move: Vector2 = InputRouter.move
	var aim := _aim_direction()
	_moving = move.length() > 0.01

	_try_dash(move, aim)
	if _dash_left > 0.0:
		_dash_left = maxf(0.0, _dash_left - delta)
		position += _dash_dir * (DASH_DISTANCE / DASH_TIME) * delta
	else:
		position += move * RunState.move_speed() * delta
	position.x = clampf(position.x, 70.0, 1210.0)
	position.y = clampf(position.y, 210.0, 650.0)

	if InputRouter.fire:
		_try_shoot(aim)

	_update_facing(aim)
	_animate(delta)


func _aim_direction() -> Vector2:
	var offset: Vector2 = InputRouter.aim_world - global_position
	if offset.length() < 1.0:
		return Vector2.RIGHT
	return offset.normalized()


func _try_dash(move: Vector2, aim: Vector2) -> void:
	if not InputRouter.dash_pressed:
		return
	if _dash_cd > 0.0 or _dash_left > 0.0:
		return
	_dash_dir = move.normalized() if move.length() > 0.01 else aim
	_dash_left = DASH_TIME
	_dash_cd = RunState.dash_cooldown()
	RunState.iframe_left = maxf(RunState.iframe_left, DASH_IFRAME + RunState.dash_iframe_bonus)
	dashes_used += 1
	dashed.emit()


func _try_shoot(aim: Vector2) -> void:
	if _shoot_cd > 0.0:
		return
	var count := 1 + RunState.extra_projectiles
	var base_angle := aim.angle()
	var spread := 0.12
	for index in count:
		var offset := (float(index) - (count - 1) * 0.5) * spread
		var direction := Vector2.RIGHT.rotated(base_angle + offset)
		var bullet := PROJECTILE.instantiate()
		bullet.direction = direction
		bullet.damage = RunState.light_damage()
		bullet.global_position = global_position + direction * 26.0
		get_tree().current_scene.add_child(bullet)
	shots_fired += count
	_shoot_cd = RunState.light_interval()
	fired.emit(count)


func _update_facing(aim: Vector2) -> void:
	_rig.scale.x = -SCALE if aim.x < 0.0 else SCALE


func _animate(delta: float) -> void:
	if _moving or _dash_left > 0.0:
		_phase += delta * STEP_RATE
	else:
		_phase = lerpf(_phase, roundf(_phase / PI) * PI, delta * 6.0)

	var swing := sin(_phase)
	var idle := sin(_time * 2.0)
	var active := _moving or _dash_left > 0.0

	_leg_l.rotation = swing * 0.42 if active else 0.0
	_leg_r.rotation = -swing * 0.42 if active else 0.0
	_arm_l.position = ARM_L_POS
	_arm_r.position = ARM_R_POS
	if active:
		_arm_l.rotation = 0.38 - swing * 0.35
		_arm_r.rotation = -0.35 + swing * 0.35
	else:
		_arm_l.rotation = 0.34 + idle * 0.02
		_arm_r.rotation = -0.32 - idle * 0.02

	var ponytail_target := sin(_phase - 0.9) * 0.12 if active else idle * 0.03
	_head.rotation = sin(_phase) * 0.03 if active else idle * 0.015
	_ponytail.rotation = lerpf(_ponytail.rotation, ponytail_target, minf(1.0, delta * 10.0))

	var breath := 1.0 + sin(_time * 2.2) * 0.012
	var bob := -absf(sin(_phase)) * 2.2 if active else 0.0
	_rig.scale.y = SCALE * breath
	_rig.position.y = bob

	# 无敌帧闪烁（受击或冲刺）
	if RunState.iframe_left > 0.0:
		var blink := 0.55 + 0.45 * sin(_time * 26.0)
		_rig.modulate = Color(ENTITY_TINT.r, ENTITY_TINT.g, ENTITY_TINT.b, blink)
	else:
		_rig.modulate = ENTITY_TINT
