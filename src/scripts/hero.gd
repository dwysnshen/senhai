extends Node2D
## Hero：可复用的主角场景（支持 3 种森海法器、右键专属技、擦弹完美冲刺、灵泉水泡与 4 派系遗物）。

signal fired(count: int)
signal dashed
signal skill_used

const RIG_DIR := "res://assets/smoke/rig_hero"
const RIG_HEIGHT := 855.0
const HERO_HEIGHT := 118.0
const SCALE := HERO_HEIGHT / RIG_HEIGHT
const SHADOW_COLOR := Color(0x0B / 255.0, 0x1B / 255.0, 0x2B / 255.0)
const ENTITY_TINT := Color(0.86, 0.91, 0.98, 1.0)
const STEP_RATE := 8.5
const DASH_DISTANCE := 120.0
const DASH_TIME := 0.15
const DASH_IFRAME := 0.2
const PROJECTILE := preload("res://scenes/projectile.tscn")
const HIT_BURST_SCRIPT := preload("res://scripts/death_burst.gd")
const HURT_OFFSET := Vector2(0.0, -28.0)
const HURT_RADIUS := 9.0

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
var _weapon_pivot: Node2D
var _weapon_sprite: Sprite2D
var _cur_weapon_id := ""
var _atk_anim_left := 0.0
var _atk_anim_dur := 0.22
var _atk_is_skill := false
var _slash_dir := 1
var _last_aim := Vector2.LEFT
var _phase := 0.0
var _time := 0.0
var _moving := false
var _shoot_cd := 0.0
var _skill_cd := 0.0
var _dash_left := 0.0
var _dash_cd := 0.0
var _dash_boost_left := 0.0
var _perfect_dash_cd := 0.0
var _dash_dir := Vector2.RIGHT
var _hit_flash_left := 0.0
var _shake_left := 0.0
var _hurt_core: Node2D
var _dash_bar: DashBar
var shots_fired := 0
var dashes_used := 0
var input_locked := false
var move_bounds := Rect2(95.0, 215.0, 1090.0, 433.0)
var walk_clamp_fn: Callable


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
	_leg_l = _part("Leg_l", LEG_L_POS, LEG_L_OFFSET)
	_rig.add_child(_leg_l)
	_arm_r = _part("Arm_r", ARM_R_POS, ARM_R_OFFSET)
	_rig.add_child(_arm_r)
	_rig.add_child(_part("Torso", TORSO_POS))
	_arm_l = _part("Arm_l", ARM_L_POS, ARM_L_OFFSET)
	_arm_l.z_index = 2
	_rig.add_child(_arm_l)
	_weapon_pivot = Node2D.new()
	_weapon_pivot.name = "WeaponGrip"
	_weapon_pivot.position = Vector2(16.0, 136.0)
	_weapon_pivot.z_index = -1
	_arm_l.add_child(_weapon_pivot)
	_weapon_sprite = Sprite2D.new()
	_weapon_sprite.name = "HeldWeapon"
	_weapon_pivot.add_child(_weapon_sprite)
	_refresh_weapon_visual()
	_head = _part("Head", HEAD_POS, HEAD_OFFSET)
	_head.z_index = 3
	_rig.add_child(_head)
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
	sprite.texture = _load_tex("%s/%s.png" % [RIG_DIR, part_name.to_lower()])
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.centered = false
	sprite.flip_h = flip
	sprite.position = image_offset
	node.add_child(sprite)
	return node


func _process(delta: float) -> void:
	_time += delta
	_shoot_cd = maxf(0.0, _shoot_cd - delta)
	_skill_cd = maxf(0.0, _skill_cd - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_dash_boost_left = maxf(0.0, _dash_boost_left - delta)
	_perfect_dash_cd = maxf(0.0, _perfect_dash_cd - delta)
	if _dash_bar:
		_dash_bar.update_cd(_dash_cd, RunState.dash_cooldown())
	_hit_flash_left = maxf(0.0, _hit_flash_left - delta)
	_atk_anim_left = maxf(0.0, _atk_anim_left - delta)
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
		_check_perfect_dash()
	else:
		var spd := RunState.move_speed() * (1.15 if _dash_boost_left > 0.0 else 1.0)
		position += move * spd * delta
	if walk_clamp_fn.is_valid():
		position = walk_clamp_fn.call(position)
	else:
		position.x = clampf(position.x, move_bounds.position.x, move_bounds.end.x)
		position.y = clampf(position.y, move_bounds.position.y, move_bounds.end.y)

	if InputRouter.fire:
		_try_shoot(aim)
	if InputRouter.skill_pressed:
		_try_skill(aim)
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
	if RunState.has_relic("dandelion"):
		_dash_boost_left = 0.9
	RunState.iframe_left = maxf(RunState.iframe_left, DASH_IFRAME + RunState.dash_iframe_bonus)
	dashes_used += 1
	Sfx.play("dash", -11.0)

	if RunState.has_relic("aqua_bubble"):
		_spawn_water_bubble(global_position)
		if RunState.has_resonance("aqua", 4):
			_spawn_water_bubble(global_position + _dash_dir.rotated(0.5) * 44.0)
			_spawn_water_bubble(global_position + _dash_dir.rotated(-0.5) * 44.0)

	var dash_fx := Node2D.new()
	dash_fx.set_script(HIT_BURST_SCRIPT)
	dash_fx.global_position = hurt_center()
	dash_fx.base_color = Color(0.498, 0.890, 0.878)
	get_tree().current_scene.add_child(dash_fx)
	dashed.emit()


func _check_perfect_dash() -> void:
	if _perfect_dash_cd > 0.0:
		return
	var hc := hurt_center()
	for b in get_tree().get_nodes_in_group("enemy_bullet"):
		var bn := b as Node2D
		if bn and is_instance_valid(bn) and bn.global_position.distance_to(hc) <= 44.0:
			_perfect_dash_cd = 0.35
			bn.queue_free()
			_skill_cd = maxf(0.0, _skill_cd - 1.2)
			Sfx.play("relic", -10.0)
			var fx := Node2D.new()
			fx.set_script(HIT_BURST_SCRIPT)
			fx.global_position = hc
			fx.base_color = Color(0.98, 0.84, 0.36)
			get_tree().current_scene.add_child(fx)
			if RunState.has_relic("thorn_briar"):
				_fire_thorn_ring()
			return


func _try_shoot(aim: Vector2) -> void:
	var wcfg: Dictionary = RunState.get_weapon_cfg()
	var rate: float = float(wcfg.get("fire_rate", 4.0)) * (1.15 if _dash_boost_left > 0.0 else 1.0)
	if _shoot_cd > 0.0:
		return
	_shoot_cd = 1.0 / maxf(0.5, rate)
	_last_aim = aim
	_atk_is_skill = false

	var wid: String = RunState.selected_weapon
	var hand_offset := Vector2(14.0 if aim.x >= 0.0 else -14.0, -46.0)
	var b_col: Color = wcfg.get("color", Color(0.50, 0.90, 0.88))

	if wid == "forest_blade":
		_atk_anim_dur = 0.26
		_atk_anim_left = _atk_anim_dur
		_slash_dir = -_slash_dir
		_perform_melee_slash(aim, 124.0, 1.35, RunState.light_damage(), 1.65, b_col, true)
		shots_fired += 1
		Sfx.play("dash", -8.0)
		fired.emit(1)
		return

	_atk_anim_dur = 0.22 if wid == "tree_cannon" else 0.18
	_atk_anim_left = _atk_anim_dur
	_spawn_muzzle_flash(global_position + hand_offset + aim * 20.0, b_col, 1.3 if wid == "tree_cannon" else 1.0)

	var count: int = 1 + int(RunState.extra_shots())
	var spread := 0.16 if count > 1 else 0.0
	var b_rad: float = float(wcfg.get("radius", 5.6))

	for i in count:
		var angle_offset := 0.0
		if count > 1:
			angle_offset = (float(i) - float(count - 1) * 0.5) * spread
		var direction := aim.rotated(angle_offset)
		var bullet := PROJECTILE.instantiate()
		bullet.direction = direction
		bullet.speed = float(wcfg.get("speed", 520.0))
		bullet.damage = RunState.light_damage()
		bullet.pierce_left = int(wcfg.get("pierce", 0))
		bullet.homing_strength = float(wcfg.get("homing", 0.0))
		bullet.knockback_mult = float(wcfg.get("knockback", 1.0))
		bullet.can_split = RunState.has_relic("gold_prism")
		bullet.applies_void = RunState.has_relic("void_spores")
		bullet.bullet_color = b_col
		bullet.bullet_radius = b_rad
		bullet.bounds = move_bounds
		bullet.global_position = global_position + hand_offset + direction * 18.0
		get_tree().current_scene.add_child(bullet)
	shots_fired += count
	Sfx.play("shoot", -14.0)
	fired.emit(count)


func _try_skill(aim: Vector2) -> void:
	if _skill_cd > 0.0:
		return
	var wcfg: Dictionary = RunState.get_weapon_cfg()
	_skill_cd = float(wcfg.get("skill_cd", 3.0))
	_last_aim = aim
	_atk_is_skill = true
	_atk_anim_dur = 0.34
	_atk_anim_left = _atk_anim_dur
	var hand_offset := Vector2(14.0 if aim.x >= 0.0 else -14.0, -46.0)
	var wid: String = RunState.selected_weapon

	if wid == "forest_blade":
		_slash_dir = -_slash_dir
		var lunge := aim * 44.0
		position += lunge
		if walk_clamp_fn.is_valid():
			position = walk_clamp_fn.call(position)
		_perform_melee_slash(aim, 152.0, 2.75, roundi(float(RunState.light_damage()) * 2.1), 2.3, Color(0.45, 0.98, 0.78), true)
		var wave := PROJECTILE.instantiate()
		wave.direction = aim
		wave.speed = 600.0
		wave.damage = roundi(float(RunState.light_damage()) * 1.8)
		wave.pierce_left = 6
		wave.knockback_mult = 2.0
		wave.applies_void = RunState.has_relic("void_spores")
		wave.is_skill = true
		wave.bullet_color = Color(0.42, 0.98, 0.78)
		wave.bullet_radius = 15.0
		wave.bounds = move_bounds
		wave.global_position = global_position + hand_offset + aim * 22.0
		get_tree().current_scene.add_child(wave)
		_shake_left = 0.14
	elif wid == "tree_cannon":
		_spawn_muzzle_flash(global_position + hand_offset + aim * 22.0, Color(1.0, 0.85, 0.42), 1.8)
		var beam := PROJECTILE.instantiate()
		beam.direction = aim
		beam.speed = 680.0
		beam.damage = roundi(float(RunState.light_damage()) * 2.5)
		beam.pierce_left = 8
		beam.knockback_mult = 2.6
		beam.applies_void = RunState.has_relic("void_spores")
		beam.is_skill = true
		beam.bullet_color = Color(1.0, 0.82, 0.36)
		beam.bullet_radius = 12.0
		beam.bounds = move_bounds
		beam.global_position = global_position + hand_offset + aim * 18.0
		get_tree().current_scene.add_child(beam)
		_shake_left = 0.14
	elif wid == "azure_bell":
		for i in 3:
			var orb := OrbitOrb.new()
			orb.angle = TAU * float(i) / 3.0
			orb.owner_hero = self
			orb.damage = maxi(10, roundi(float(RunState.light_damage()) * 1.15))
			orb.z_index = 4
			get_tree().current_scene.add_child(orb)
	else:
		_spawn_muzzle_flash(global_position + hand_offset + aim * 18.0, Color(0.55, 0.96, 0.88), 1.35)
		for i in 5:
			var off := (float(i) - 2.0) * 0.17
			var dir := aim.rotated(off)
			var feather := PROJECTILE.instantiate()
			feather.direction = dir
			feather.speed = 560.0
			feather.damage = maxi(8, roundi(float(RunState.light_damage()) * 0.9))
			feather.pierce_left = 1
			feather.applies_void = RunState.has_relic("void_spores")
			feather.is_skill = true
			feather.bullet_color = Color(0.55, 0.96, 0.88)
			feather.bullet_radius = 6.2
			feather.bounds = move_bounds
			feather.global_position = global_position + hand_offset + dir * 16.0
			get_tree().current_scene.add_child(feather)

	skill_used.emit()
	Sfx.play("relic", -8.0)


func _perform_melee_slash(aim: Vector2, reach: float, half_arc: float, dmg: int, knock: float, col: Color, clear_bullets: bool) -> void:
	var origin := hurt_center()
	var fx := MeleeSlashFX.new()
	fx.position = origin
	fx.aim_angle = aim.angle()
	fx.reach = reach
	fx.half_arc = half_arc
	fx.slash_dir = _slash_dir
	fx.base_color = col
	fx.z_index = 6
	get_tree().current_scene.add_child(fx)

	for e in get_tree().get_nodes_in_group("enemy"):
		var en := e as Node2D
		if not en or not is_instance_valid(en):
			continue
		var ec: Vector2 = en.global_position + Vector2(0.0, -32.0)
		var to_e := ec - origin
		var dist := to_e.length()
		if dist <= reach + 24.0:
			var ang_diff := absf(wrapf(to_e.angle() - aim.angle(), -PI, PI))
			if ang_diff <= half_arc or dist < 38.0:
				if en.has_method("take_damage_ex"):
					en.take_damage_ex(dmg, knock)
				elif en.has_method("take_damage"):
					en.take_damage(dmg)
				if RunState.has_relic("void_spores") and en.has_method("add_void_stack"):
					en.add_void_stack(1)

	if clear_bullets:
		for eb in get_tree().get_nodes_in_group("enemy_bullet"):
			var bn := eb as Node2D
			if not bn or not is_instance_valid(bn):
				continue
			var to_b := bn.global_position - origin
			if to_b.length() <= reach + 18.0:
				var ang_diff := absf(wrapf(to_b.angle() - aim.angle(), -PI, PI))
				if ang_diff <= half_arc:
					bn.queue_free()


func _spawn_muzzle_flash(pos: Vector2, col: Color, sc: float) -> void:
	var mf := MuzzleFlashFX.new()
	mf.position = pos
	mf.base_color = col
	mf.scale_mult = sc
	mf.z_index = 6
	get_tree().current_scene.add_child(mf)


func _refresh_weapon_visual() -> void:
	if not _weapon_sprite or not _weapon_pivot:
		return
	_cur_weapon_id = RunState.selected_weapon
	var path := "res://assets/smoke/weapons/weapon_%s.png" % _cur_weapon_id
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if not tex:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img:
			tex = ImageTexture.create_from_image(img)
	_weapon_sprite.texture = tex
	_weapon_sprite.flip_h = true
	_weapon_sprite.position = Vector2.ZERO
	_weapon_pivot.rotation = 0.0
	if _cur_weapon_id == "tree_cannon":
		_weapon_sprite.scale = Vector2(1.02, 1.02)
		_weapon_sprite.offset = Vector2(-65.0, -75.0)
		_weapon_pivot.rotation = -0.10
	elif _cur_weapon_id == "azure_bell":
		_weapon_sprite.scale = Vector2(0.88, 0.88)
		_weapon_sprite.offset = Vector2(0.0, -90.0)
		_weapon_pivot.rotation = -0.25
	elif _cur_weapon_id == "forest_blade":
		_weapon_sprite.scale = Vector2(1.18, 1.18)
		_weapon_sprite.offset = Vector2(-75.0, -80.0)
		_weapon_pivot.rotation = -0.35
	else:
		_weapon_sprite.scale = Vector2(0.98, 0.98)
		_weapon_sprite.offset = Vector2(-55.0, -95.0)
		_weapon_pivot.rotation = -0.35


func _fire_thorn_ring() -> void:
	var has_duo := RunState.has_relic("duo_thorn_void")
	for i in 8:
		var dir := Vector2.RIGHT.rotated(TAU * float(i) / 8.0)
		var thorn := PROJECTILE.instantiate()
		thorn.direction = dir
		thorn.speed = 460.0
		thorn.damage = maxi(7, roundi(float(RunState.light_damage()) * 0.85))
		thorn.life = 0.65
		thorn.applies_void = RunState.has_relic("void_spores") or has_duo
		thorn.void_stacks_on_hit = 2 if has_duo else 1
		thorn.bullet_color = Color(0.45, 0.92, 0.52)
		thorn.bullet_radius = 5.0
		thorn.global_position = hurt_center() + dir * 16.0
		get_tree().current_scene.add_child(thorn)


func _spawn_water_bubble(pos: Vector2) -> void:
	var wb := WaterBubble.new()
	wb.position = pos
	wb.damage = maxi(10, roundi(float(RunState.light_damage()) * 1.25))
	get_tree().current_scene.add_child(wb)


func _update_facing(aim: Vector2) -> void:
	_rig.scale.x = -SCALE if aim.x > 0.0 else SCALE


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
	if RunState.selected_weapon != _cur_weapon_id:
		_refresh_weapon_visual()
	if _atk_anim_left > 0.0:
		var p := 1.0 - (_atk_anim_left / maxf(0.01, _atk_anim_dur))
		var base_aim_rot := 1.45 - clampf(_last_aim.y, -0.85, 0.85) * 0.65
		if _cur_weapon_id == "forest_blade":
			var sweep_a := base_aim_rot + 1.05 * float(_slash_dir)
			var sweep_b := base_aim_rot - 1.15 * float(_slash_dir)
			_arm_l.rotation = lerpf(sweep_a, sweep_b, minf(1.0, p * 1.45))
		elif _cur_weapon_id == "tree_cannon":
			_arm_l.rotation = base_aim_rot + (0.48 if _atk_is_skill else 0.32) * sin(p * PI)
		elif _cur_weapon_id == "azure_bell":
			_arm_l.rotation = base_aim_rot + sin(p * TAU * 2.5) * 0.36
		else:
			_arm_l.rotation = base_aim_rot - 0.38 * sin(p * PI)
		_arm_r.rotation = -0.38 if active else -0.32
	elif active:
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
		if RunState.has_relic("thorn_briar"):
			_fire_thorn_ring()
	return hit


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


func skill_cooldown_left() -> float:
	return _skill_cd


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


class OrbitOrb extends Node2D:
	var owner_hero: Node2D
	var angle := 0.0
	var damage := 10
	var _life := 3.5
	var _hit_cd := {}

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0 or not owner_hero or not is_instance_valid(owner_hero):
			queue_free()
			return
		angle += delta * 4.6
		global_position = owner_hero.global_position + Vector2(0.0, -34.0) + Vector2.RIGHT.rotated(angle) * 68.0
		for b in get_tree().get_nodes_in_group("enemy_bullet"):
			var bn := b as Node2D
			if bn and is_instance_valid(bn) and bn.global_position.distance_to(global_position) <= 22.0:
				bn.queue_free()
		for k in _hit_cd.keys():
			_hit_cd[k] = float(_hit_cd[k]) - delta
			if float(_hit_cd[k]) <= 0.0:
				_hit_cd.erase(k)
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Node2D
			if en and is_instance_valid(en) and en.global_position.distance_to(global_position) <= 44.0:
				var iid := en.get_instance_id()
				if not _hit_cd.has(iid):
					_hit_cd[iid] = 0.45
					if en.has_method("take_damage_ex"):
						en.take_damage_ex(damage, 0.8)
					if RunState.has_relic("void_siphon") and not RunState.room_siphon_used:
						RunState.room_siphon_used = true
						RunState.grant_shield(1)
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 15.0, Color(0.48, 0.80, 0.98, 0.25))
		draw_circle(Vector2.ZERO, 8.0, Color(0.62, 0.88, 1.0, 0.9))
		draw_circle(Vector2.ZERO, 3.5, Color(0.96, 1.0, 1.0, 1.0))


class WaterBubble extends Node2D:
	var damage := 12
	var _life := 1.05
	var _done := false

	func _ready() -> void:
		add_to_group("water_bubble")
		z_index = -3

	func _process(delta: float) -> void:
		if _done:
			return
		_life -= delta
		queue_redraw()
		if _life <= 0.0:
			trigger_detonate(false)

	func trigger_detonate(by_bullet: bool) -> void:
		if _done:
			return
		_done = true
		var rad := 135.0 if RunState.has_relic("duo_aqua_thorn") else 95.0
		var hit_any := false
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Node2D
			if en and is_instance_valid(en) and en.global_position.distance_to(global_position) <= rad:
				hit_any = true
				if en.has_method("take_damage_ex"):
					en.take_damage_ex(damage, 0.6)
				if RunState.has_resonance("aqua", 2) and en.has_method("apply_slow"):
					en.apply_slow(2.2)
		if hit_any and RunState.has_relic("duo_aqua_thorn") and randf() < 0.35:
			RunState.grant_shield(1)
		if by_bullet and RunState.has_relic("duo_prism_bubble"):
			for k in 4:
				var p := PROJECTILE.instantiate()
				p.direction = Vector2.RIGHT.rotated(TAU * float(k) / 4.0)
				p.speed = 440.0
				p.damage = maxi(5, roundi(float(damage) * 0.65))
				p.life = 0.85
				p.homing_strength = 5.0
				p.bullet_color = Color(0.42, 0.92, 0.98)
				p.bullet_radius = 4.4
				p.global_position = global_position + Vector2(0.0, -24.0)
				get_tree().current_scene.add_child(p)
		var fx := Node2D.new()
		fx.set_script(HIT_BURST_SCRIPT)
		fx.global_position = global_position + Vector2(0.0, -14.0)
		fx.base_color = Color(0.36, 0.88, 0.95)
		get_tree().current_scene.add_child(fx)
		Sfx.play("hit", -11.0)
		queue_free()

	func _draw() -> void:
		var pulse := 1.0 + sin(_life * 14.0) * 0.08
		draw_circle(Vector2(0.0, -14.0), 22.0 * pulse, Color(0.36, 0.88, 0.95, 0.28))
		draw_arc(Vector2(0.0, -14.0), 22.0 * pulse, 0.0, TAU, 24, Color(0.65, 0.96, 1.0, 0.78), 2.0)


class MeleeSlashFX extends Node2D:
	var aim_angle := 0.0
	var reach := 124.0
	var half_arc := 1.35
	var slash_dir := 1
	var base_color := Color(0.38, 0.96, 0.72)
	var _life := 0.18
	var _max_life := 0.18

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
		else:
			queue_redraw()

	func _draw() -> void:
		var t := 1.0 - (_life / _max_life)
		var alpha := 1.0 - t * t
		var r := lerpf(reach * 0.65, reach, minf(1.0, t * 1.6))
		var a0 := aim_angle - half_arc
		var a1 := aim_angle + half_arc
		draw_arc(Vector2.ZERO, r, a0, a1, 22, Color(base_color.r, base_color.g, base_color.b, alpha * 0.85), 14.0 * (1.0 - t * 0.5))
		draw_arc(Vector2.ZERO, r - 6.0, a0 + 0.12, a1 - 0.12, 22, Color(1.0, 1.0, 1.0, alpha * 0.9), 5.0)


class MuzzleFlashFX extends Node2D:
	var base_color := Color(0.55, 0.96, 0.88)
	var scale_mult := 1.0
	var _life := 0.09
	var _max_life := 0.09

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
		else:
			queue_redraw()

	func _draw() -> void:
		var alpha := clampf(_life / _max_life, 0.0, 1.0)
		var r := 16.0 * scale_mult * (0.6 + 0.6 * (1.0 - alpha))
		draw_circle(Vector2.ZERO, r, Color(base_color.r, base_color.g, base_color.b, alpha * 0.55))
		draw_circle(Vector2.ZERO, r * 0.45, Color(1.0, 1.0, 1.0, alpha * 0.9))
