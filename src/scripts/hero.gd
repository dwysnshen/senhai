extends Node2D
## Hero：可复用的主角场景（阶段 A）。
##
## 复用 smoke_test_iso 校准好的 7 部件骨骼、冷调融色、柔和接触影；
## 输入统一从 InputRouter 读，数值从 RunState 读，自己不保存血量。
## 移动 WASD、鼠标瞄准、左键射击、空格/右键冲刺。

signal fired(count: int)
signal dashed

const RIG_DIR := "res://assets/smoke/rig_hero"
const HEAD_BACK_TEX := "res://assets/smoke/rig_hero/head_back.png"
const TORSO_BACK_TEX := "res://assets/smoke/rig_hero/torso_back.png"
const ARM_L_BACK_TEX := "res://assets/smoke/rig_hero/arm_l_back.png"
const ARM_R_BACK_TEX := "res://assets/smoke/rig_hero/arm_r_back.png"
const LEG_L_BACK_TEX := "res://assets/smoke/rig_hero/leg_l_back.png"
const LEG_R_BACK_TEX := "res://assets/smoke/rig_hero/leg_r_back.png"
const RIG_HEIGHT := 855.0
const HERO_HEIGHT := 140.0
const SCALE := HERO_HEIGHT / RIG_HEIGHT
const SHADOW_COLOR := Color(0x0B / 255.0, 0x1B / 255.0, 0x2B / 255.0)
const ENTITY_TINT := Color(0.86, 0.91, 0.98, 1.0)
const STEP_RATE := 8.5
const BACK_ENTER_THRESHOLD := -0.42
const BACK_EXIT_THRESHOLD := -0.28
const TURN_SQUASH_START := 0.76
const DASH_DISTANCE := 120.0
const DASH_TIME := 0.15
const DASH_IFRAME := 0.2
const PROJECTILE := preload("res://scenes/projectile.tscn")
const HIT_BURST_SCRIPT := preload("res://scripts/death_burst.gd")
const HURT_OFFSET := Vector2(0.0, -28.0)
const HURT_RADIUS := 10.0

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

const BACK_LEG_R_POS := Vector2(-56, -210)
const BACK_LEG_L_POS := Vector2(32, -210)
const BACK_LEG_R_OFFSET := Vector2(-54, -10)
const BACK_LEG_L_OFFSET := Vector2(-41, -10)
const BACK_ARM_R_POS := Vector2(-104, -400)
const BACK_ARM_L_POS := Vector2(80, -407)
const BACK_ARM_R_OFFSET := Vector2(-50, -10)
const BACK_ARM_L_OFFSET := Vector2(-16, -10)
const BACK_TORSO_POS := Vector2(-184, -510)
const BACK_HEAD_POS := Vector2(0, -500)
const BACK_HEAD_OFFSET := Vector2(-184, -355)
const BACK_PONYTAIL_POS := Vector2(36, -210)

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
var _hit_flash_left := 0.0
var _shake_left := 0.0
var _hurt_core: Node2D
var _head_sprite: Sprite2D
var _head_front_tex: Texture2D
var _head_back_tex: Texture2D
var _torso_node: Node2D
var _torso_sprite: Sprite2D
var _torso_front_tex: Texture2D
var _torso_back_tex: Texture2D
var _arm_l_sprite: Sprite2D
var _arm_l_front_tex: Texture2D
var _arm_l_back_tex: Texture2D
var _arm_r_sprite: Sprite2D
var _arm_r_front_tex: Texture2D
var _arm_r_back_tex: Texture2D
var _leg_l_sprite: Sprite2D
var _leg_l_front_tex: Texture2D
var _leg_l_back_tex: Texture2D
var _leg_r_sprite: Sprite2D
var _leg_r_front_tex: Texture2D
var _leg_r_back_tex: Texture2D
var _facing_back := false
var _mirror_sign := 1.0
var _turn_squash := 1.0
var _dash_bar: DashBar
var shots_fired := 0
var dashes_used := 0
var input_locked := false


func _ready() -> void:
	add_to_group("player")
	add_to_group("hero")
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
	_leg_r_sprite = _leg_r.get_node("Sprite") as Sprite2D
	_leg_r_front_tex = _leg_r_sprite.texture
	_leg_r_back_tex = _load_tex(LEG_R_BACK_TEX)

	_leg_l = _part("Leg_l", LEG_L_POS, LEG_L_OFFSET)
	_rig.add_child(_leg_l)
	_leg_l_sprite = _leg_l.get_node("Sprite") as Sprite2D
	_leg_l_front_tex = _leg_l_sprite.texture
	_leg_l_back_tex = _load_tex(LEG_L_BACK_TEX)

	_arm_r = _part("Arm_r", ARM_R_POS, ARM_R_OFFSET)
	_rig.add_child(_arm_r)
	_arm_r_sprite = _arm_r.get_node("Sprite") as Sprite2D
	_arm_r_front_tex = _arm_r_sprite.texture
	_arm_r_back_tex = _load_tex(ARM_R_BACK_TEX)

	_torso_node = _part("Torso", TORSO_POS)
	_rig.add_child(_torso_node)
	_torso_sprite = _torso_node.get_node("Sprite") as Sprite2D
	_torso_front_tex = _torso_sprite.texture
	_torso_back_tex = _load_tex(TORSO_BACK_TEX)

	_arm_l = _part("Arm_l", ARM_L_POS, ARM_L_OFFSET)
	_rig.add_child(_arm_l)
	_arm_l_sprite = _arm_l.get_node("Sprite") as Sprite2D
	_arm_l_front_tex = _arm_l_sprite.texture
	_arm_l_back_tex = _load_tex(ARM_L_BACK_TEX)
	_head = _part("Head", HEAD_POS, HEAD_OFFSET)
	_rig.add_child(_head)
	_head_sprite = _head.get_node("Sprite") as Sprite2D
	_head_front_tex = _head_sprite.texture
	_head_back_tex = _load_tex(HEAD_BACK_TEX)
	_ponytail = _part("Ponytail", PONYTAIL_ROOT, PONYTAIL_IMG_OFFSET, true)
	_ponytail.z_index = -1
	_head.add_child(_ponytail)

	_hurt_core = HurtCore.new()
	_hurt_core.position = HURT_OFFSET
	_hurt_core.z_index = 2
	add_child(_hurt_core)

	_dash_bar = DashBar.new()
	_dash_bar.position = Vector2(0.0, 14.0)
	_dash_bar.z_index = 5
	add_child(_dash_bar)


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
	if _dash_bar:
		_dash_bar.update_cd(_dash_cd, RunState.dash_cooldown())
	_hit_flash_left = maxf(0.0, _hit_flash_left - delta)
	if _shake_left > 0.0:
		_shake_left = maxf(0.0, _shake_left - delta)
		var scene := get_tree().current_scene
		if scene:
			var mag := 5.0 * (_shake_left / 0.12)
			scene.position = Vector2(randf_range(-mag, mag), randf_range(-mag, mag)) if _shake_left > 0.0 else Vector2.ZERO
	if input_locked:
		return
	if RunState.health <= 0:
		_rig.modulate.a = 0.35
		if _hurt_core:
			_hurt_core.visible = false
		var scene := get_tree().current_scene
		if scene and scene.position != Vector2.ZERO:
			scene.position = Vector2.ZERO
		return
	if RunState.iframe_left > 0.0:
		_rig.modulate.a = 0.35 if fmod(_time * 16.0, 1.0) < 0.5 else 1.0
	else:
		_rig.modulate.a = 1.0

	var move: Vector2 = InputRouter.move
	var aim := _aim_direction()
	_moving = move.length() > 0.01

	_try_dash(move, aim)
	if _dash_left > 0.0:
		_dash_left = maxf(0.0, _dash_left - delta)
		position += _dash_dir * (DASH_DISTANCE / DASH_TIME) * delta
	else:
		position += move * RunState.move_speed() * delta
	position.x = clampf(position.x, 95.0, 1185.0)
	position.y = clampf(position.y, 215.0, 648.0)

	if InputRouter.fire:
		_try_shoot(aim)
	if InputRouter.use_pressed and RunState.use_potion():
		Sfx.play("heal", -9.0)
		var heal_fx := Node2D.new()
		heal_fx.set_script(HIT_BURST_SCRIPT)
		heal_fx.global_position = hurt_center()
		heal_fx.base_color = Color(0.32, 0.88, 0.72)
		get_tree().current_scene.add_child(heal_fx)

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
	Sfx.play("dash", -11.0)
	var dash_fx := Node2D.new()
	dash_fx.set_script(HIT_BURST_SCRIPT)
	dash_fx.global_position = hurt_center()
	dash_fx.base_color = Color(0.498, 0.890, 0.878)
	get_tree().current_scene.add_child(dash_fx)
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
	Sfx.play("shoot", -14.0)
	_shoot_cd = RunState.light_interval()
	fired.emit(count)


func _swap_part(sprite: Sprite2D, front_tex: Texture2D, back_tex: Texture2D,
		front_offset: Vector2, back_offset: Vector2, back: bool) -> void:
	if not sprite:
		return
	if back and back_tex != null:
		sprite.texture = back_tex
		sprite.position = back_offset
		sprite.scale = Vector2.ONE
	else:
		sprite.texture = front_tex
		sprite.position = front_offset
		sprite.scale = Vector2.ONE


func _update_facing(aim: Vector2) -> void:
	_mirror_sign = -1.0 if aim.x > 0.0 else 1.0
	var should_face_back := aim.y < (BACK_EXIT_THRESHOLD if _facing_back else BACK_ENTER_THRESHOLD)
	if _head_back_tex == null:
		should_face_back = false
	if should_face_back != _facing_back:
		_facing_back = should_face_back
		_turn_squash = TURN_SQUASH_START
	_swap_part(_head_sprite, _head_front_tex, _head_back_tex, HEAD_OFFSET, BACK_HEAD_OFFSET, _facing_back)
	_swap_part(_torso_sprite, _torso_front_tex, _torso_back_tex, Vector2.ZERO, Vector2.ZERO, _facing_back)
	_swap_part(_arm_l_sprite, _arm_l_front_tex, _arm_l_back_tex, ARM_L_OFFSET, BACK_ARM_L_OFFSET, _facing_back)
	_swap_part(_arm_r_sprite, _arm_r_front_tex, _arm_r_back_tex, ARM_R_OFFSET, BACK_ARM_R_OFFSET, _facing_back)
	_swap_part(_leg_l_sprite, _leg_l_front_tex, _leg_l_back_tex, LEG_L_OFFSET, BACK_LEG_L_OFFSET, _facing_back)
	_swap_part(_leg_r_sprite, _leg_r_front_tex, _leg_r_back_tex, LEG_R_OFFSET, BACK_LEG_R_OFFSET, _facing_back)
	if _head:
		_head.position = BACK_HEAD_POS if _facing_back else HEAD_POS
		_head.z_index = 3 if _facing_back else 0
	if _torso_node:
		_torso_node.position = BACK_TORSO_POS if _facing_back else TORSO_POS
		_torso_node.z_index = 1 if _facing_back else 0
	if _arm_r:
		_arm_r.z_index = 2 if _facing_back else 0
	if _ponytail:
		_ponytail.z_index = 2 if _facing_back else -1
		_ponytail.position = BACK_PONYTAIL_POS if _facing_back else PONYTAIL_ROOT


func _animate(delta: float) -> void:
	if _moving or _dash_left > 0.0:
		_phase += delta * STEP_RATE
	else:
		_phase = lerpf(_phase, roundf(_phase / PI) * PI, delta * 6.0)

	var swing := sin(_phase)
	var idle := sin(_time * 2.0)
	var active := _moving or _dash_left > 0.0

	if _facing_back:
		_arm_l.position = BACK_ARM_L_POS
		_arm_r.position = BACK_ARM_R_POS
		_leg_l.rotation = swing * 0.22 if active else 0.0
		_leg_r.rotation = -swing * 0.22 if active else 0.0
		_leg_l.position = BACK_LEG_L_POS + Vector2(0.0, -maxf(0.0, swing) * 14.0 if active else 0.0)
		_leg_r.position = BACK_LEG_R_POS + Vector2(0.0, -maxf(0.0, -swing) * 14.0 if active else 0.0)
		if active:
			_arm_l.rotation = -swing * 0.22
			_arm_r.rotation = swing * 0.22
		else:
			_arm_l.rotation = idle * 0.02
			_arm_r.rotation = -idle * 0.02
		var ponytail_back := sin(_phase - 0.9) * 0.14 if active else idle * 0.03
		_head.rotation = sin(_phase) * 0.03 if active else idle * 0.015
		_ponytail.rotation = lerpf(_ponytail.rotation, ponytail_back, minf(1.0, delta * 10.0))
	else:
		_arm_l.position = ARM_L_POS
		_arm_r.position = ARM_R_POS
		_leg_l.position = LEG_L_POS
		_leg_r.position = LEG_R_POS
		_leg_l.rotation = swing * 0.42 if active else 0.0
		_leg_r.rotation = -swing * 0.42 if active else 0.0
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
	_turn_squash = lerpf(_turn_squash, 1.0, 1.0 - exp(-delta * 18.0))
	_rig.scale.x = SCALE * _mirror_sign * _turn_squash
	_rig.scale.y = SCALE * breath
	_rig.position.y = bob

	# 受击红白闪 + 无敌帧闪烁（受击或冲刺）
	var mod := ENTITY_TINT
	if _hit_flash_left > 0.0:
		mod = Color(1.85, 0.55, 0.55, 1.0)
	elif RunState.iframe_left > 0.0:
		var blink := 0.55 + 0.45 * sin(_time * 26.0)
		mod = Color(ENTITY_TINT.r, ENTITY_TINT.g, ENTITY_TINT.b, blink)
	_rig.modulate = mod


func hurt_center() -> Vector2:
	return global_position + HURT_OFFSET


func take_hit(amount: int) -> bool:
	if RunState.health <= 0:
		return false
	var hit := RunState.take_damage(amount)
	if hit:
		Sfx.play("hurt", -8.0)
		_hit_flash_left = 0.16
		_shake_left = 0.12
		var burst := Node2D.new()
		burst.set_script(HIT_BURST_SCRIPT)
		burst.global_position = hurt_center()
		burst.base_color = Color(0.95, 0.38, 0.42)
		get_tree().current_scene.add_child(burst)
	return hit


class HurtCore extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var invuln := RunState.iframe_left > 0.0
		var pulse := 1.0 + sin(_t * 3.5) * 0.08
		var outer_a := 0.04 if invuln else 0.11
		var mid_a := 0.06 if invuln else 0.18
		var dot_a := 0.10 if invuln else 0.38
		draw_circle(Vector2.ZERO, 11.0 * pulse, Color(0.498, 0.890, 0.878, outer_a))
		draw_circle(Vector2.ZERO, 6.5 * pulse, Color(0.68, 0.95, 0.96, mid_a))
		draw_circle(Vector2.ZERO, 2.2, Color(0.95, 1.0, 1.0, dot_a))


func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img:
		return ImageTexture.create_from_image(img)
	return null


func dash_cooldown_ratio() -> float:
	var total := maxf(0.01, RunState.dash_cooldown())
	return clampf(1.0 - (_dash_cd / total), 0.0, 1.0)


class DashBar extends Node2D:
	var _ratio := 1.0
	var _cooling := false

	func update_cd(left: float, total: float) -> void:
		_cooling = left > 0.0
		_ratio = clampf(1.0 - (left / maxf(0.01, total)), 0.0, 1.0)
		visible = _cooling
		if _cooling:
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-18.0, 0.0, 36.0, 5.0), Color(0.043, 0.106, 0.169, 0.85))
		draw_rect(Rect2(-17.0, 1.0, 34.0 * _ratio, 3.0), Color(0.498, 0.890, 0.878, 0.95))
