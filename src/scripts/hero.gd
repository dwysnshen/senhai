extends Node2D
## Hero：可复用的主角场景（方案 B 一体成帧手持武器版：支持 4 种森海法器、右键专属技、擦弹完美冲刺、灵泉水泡与 4 派系遗物）。

signal fired(count: int)
signal dashed
signal skill_used

const POSE_DIR := "res://assets/smoke/hero_poses"
const POSE_HEIGHT := 260.0
const HERO_HEIGHT := 118.0
const SCALE := HERO_HEIGHT / POSE_HEIGHT
const SHADOW_COLOR := Color(0x0B / 255.0, 0x1B / 255.0, 0x2B / 255.0)
const ENTITY_TINT := Color(0.88, 0.92, 0.98, 1.0)
const STEP_RATE := 12.0
const DASH_DISTANCE := 120.0
const DASH_TIME := 0.15
const DASH_IFRAME := 0.2
const PROJECTILE := preload("res://scenes/projectile.tscn")
const HIT_BURST_SCRIPT := preload("res://scripts/death_burst.gd")
const HURT_OFFSET := Vector2(0.0, -28.0)
const HURT_RADIUS := 9.0

var _rig: Node2D
var _shadow: Sprite2D
var _hero_sprite: Sprite2D
var _tex_cache: Dictionary = {}
var _cur_weapon_id := ""
var _cur_pose_state := ""
var _run_time := 0.0
var _last_run_frame := -1
var _last_step_half := 0
var _dash_dust_cd := 0.0

var _atk_anim_left := 0.0
var _atk_anim_dur := 0.22
var _atk_is_skill := false
var _slash_dir := 1
var _combo_step := 0
var _combo_reset_left := 0.0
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

	_hero_sprite = Sprite2D.new()
	_hero_sprite.name = "HeroPose"
	_hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_hero_sprite.centered = true
	# 360x320 画布，脚底统一锚在 y=306，故相对中心(160)偏移 -146 让脚底落在 y=0
	_hero_sprite.offset = Vector2(0.0, -130.0)
	_rig.add_child(_hero_sprite)

	_hurt_core = HurtCore.new()
	_hurt_core.position = HURT_OFFSET
	_hurt_core.z_index = 2
	add_child(_hurt_core)

	_dash_bar = DashBar.new()
	_dash_bar.position = Vector2(0.0, 14.0)
	_dash_bar.z_index = 5
	add_child(_dash_bar)

	_refresh_weapon_visual(true)


func _make_shadow_texture() -> Texture2D:
	var height := 64
	var image := Image.create_empty(256, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in 256:
			var nx := (x - 127.5) / 128.0
			var ny := (y - (height - 1) * 0.5) / (height * 0.5)
			var radius := sqrt(nx * nx + ny * ny)
			var feather := 1.0 - smoothstep(0.55, 1.0, radius)
			var alpha := 0.45 * feather * feather
			image.set_pixel(x, y, Color(SHADOW_COLOR.r, SHADOW_COLOR.g, SHADOW_COLOR.b, alpha))
	return ImageTexture.create_from_image(image)


func _get_pose_tex(pose_name: String) -> Texture2D:
	if _tex_cache.has(pose_name):
		return _tex_cache[pose_name]
	var tex := _load_tex("%s/%s.png" % [POSE_DIR, pose_name])
	_tex_cache[pose_name] = tex
	return tex


func _has_run_cycle(wid: String) -> bool:
	return _get_pose_tex("hero_%s_run_0" % wid) != null


func _refresh_weapon_visual(force := false) -> void:
	if not _hero_sprite:
		return
	var wid: String = RunState.selected_weapon
	var pose_state := "idle"
	if wid == "forest_blade" and _atk_anim_left > 0.06:
		pose_state = "slash"
	elif _moving or _dash_left > 0.0:
		if _has_run_cycle(wid):
			var frame_idx: int = int(floor(_run_time * 11.0)) % 6
			pose_state = "run_%d" % frame_idx
		elif sin(_phase) >= -0.15:
			pose_state = "walk"
	if not force and wid == _cur_weapon_id and pose_state == _cur_pose_state:
		return
	_cur_weapon_id = wid
	_cur_pose_state = pose_state
	var pose_key := "hero_%s_%s" % [wid, pose_state]
	var tex := _get_pose_tex(pose_key)
	if not tex:
		tex = _get_pose_tex("hero_%s_idle" % wid)
	if not tex:
		tex = _get_pose_tex("hero_dew_wand_idle")
	_hero_sprite.texture = tex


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
	_combo_reset_left = maxf(0.0, _combo_reset_left - delta)
	if _combo_reset_left <= 0.0:
		_combo_step = 0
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
		heal_fx.base_color = Color(0.32, 0.94, 0.72)
		get_tree().current_scene.add_child(heal_fx)

	_update_facing(aim)
	_animate(delta)


func _aim_direction() -> Vector2:
	var delta_v := InputRouter.aim_world - hurt_center()
	if delta_v.length_squared() < 1.0:
		return Vector2.RIGHT
	return delta_v.normalized()


func _try_dash(move: Vector2, aim: Vector2) -> void:
	if not InputRouter.dash_pressed or _dash_cd > 0.0 or _dash_left > 0.0:
		return
	_dash_dir = move.normalized() if move.length() > 0.1 else aim
	_dash_left = DASH_TIME
	_dash_cd = RunState.dash_cooldown()
	dashes_used += 1
	RunState.grant_iframe(DASH_IFRAME)
	Sfx.play("dash", -10.0)
	if RunState.has_relic("aqua_bubble"):
		_spawn_water_bubble(global_position)
	var dash_fx := Node2D.new()
	dash_fx.set_script(HIT_BURST_SCRIPT)
	dash_fx.global_position = hurt_center()
	dash_fx.base_color = Color(0.45, 0.92, 0.94)
	get_tree().current_scene.add_child(dash_fx)
	dashed.emit()


func _check_perfect_dash() -> void:
	if _perfect_dash_cd > 0.0:
		return
	var hc := hurt_center()
	for b in get_tree().get_nodes_in_group("enemy_bullet"):
		var bn := b as Node2D
		if bn and is_instance_valid(bn) and bn.global_position.distance_to(hc) <= 44.0:
			_perfect_dash_cd = 1.1
			_dash_boost_left = 1.6
			_skill_cd = maxf(0.0, _skill_cd - 1.2)
			Sfx.play("relic", -10.0)
			var fx := Node2D.new()
			fx.set_script(HIT_BURST_SCRIPT)
			fx.global_position = hc
			fx.base_color = Color(0.95, 0.88, 0.42)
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
	var hand_offset := Vector2(22.0 if aim.x >= 0.0 else -22.0, -44.0)
	var b_col: Color = wcfg.get("color", Color(0.50, 0.90, 0.88))

	if wid == "forest_blade":
		var step: int = _combo_step
		_combo_step = (_combo_step + 1) % 3
		_combo_reset_left = 0.95
		var is_finisher := (step == 2)
		_atk_anim_dur = 0.40 if is_finisher else 0.30
		_atk_anim_left = _atk_anim_dur
		_slash_dir = 1 if step != 1 else -1
		var lunge := 28.0 if is_finisher else 14.0
		position += aim * lunge
		if walk_clamp_fn.is_valid():
			position = walk_clamp_fn.call(position)
		else:
			position.x = clampf(position.x, move_bounds.position.x, move_bounds.end.x)
			position.y = clampf(position.y, move_bounds.position.y, move_bounds.end.y)
		var dmg_mult := 1.55 if is_finisher else (1.1 if step == 1 else 1.0)
		var dmg_val: int = roundi(float(RunState.light_damage()) * dmg_mult)
		var reach_val := 152.0 if is_finisher else 132.0
		var arc_val := 1.65 if is_finisher else 1.38
		var knock_val := 3.6 if is_finisher else 2.2
		var stun_val := 0.42 if is_finisher else 0.25
		var fx_col := Color(0.98, 0.84, 0.38) if is_finisher else b_col
		_spawn_weapon_sweep(aim, reach_val, arc_val, dmg_val, knock_val, stun_val, fx_col, true, is_finisher)
		shots_fired += 1
		Sfx.play("slash_heavy" if is_finisher else "slash_light", -4.0 if is_finisher else -6.0)
		fired.emit(1)
		return

	_atk_anim_dur = 0.22 if wid == "tree_cannon" else 0.18
	_atk_anim_left = _atk_anim_dur
	_spawn_muzzle_flash(global_position + hand_offset + aim * 20.0, b_col, 1.3 if wid == "tree_cannon" else 1.0)

	var count: int = 1 + RunState.extra_projectiles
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
	var hand_offset := Vector2(22.0 if aim.x >= 0.0 else -22.0, -44.0)
	var wid: String = RunState.selected_weapon

	if wid == "forest_blade":
		_slash_dir = -_slash_dir
		position += aim * 44.0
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


func _spawn_weapon_sweep(aim: Vector2, reach: float, half_arc: float, dmg: int, knock: float, stun_dur: float, col: Color, clear_bullets: bool, is_finisher: bool) -> void:
	var sw := MeleeWeaponSweep.new()
	sw.owner_hero = self
	sw.weapon_tex = _load_tex("res://assets/smoke/weapons/weapon_forest_blade.png")
	sw.aim_angle = aim.angle()
	sw.reach = reach
	sw.half_arc = half_arc
	sw.slash_dir = _slash_dir
	sw.damage = dmg
	sw.knock = knock
	sw.stun_dur = stun_dur
	sw.base_color = col
	sw.clear_bullets = clear_bullets
	sw.is_finisher = is_finisher
	sw.burst_script = HIT_BURST_SCRIPT
	sw.z_index = 7
	get_tree().current_scene.add_child(sw)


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

	var hit_count := 0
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
				hit_count += 1
				if en.has_method("take_damage_ex"):
					en.take_damage_ex(dmg, knock)
				elif en.has_method("take_damage"):
					en.take_damage(dmg)
				if RunState.has_relic("void_spores") and en.has_method("add_void_stack"):
					en.add_void_stack(1)
				var spark := Node2D.new()
				spark.set_script(HIT_BURST_SCRIPT)
				spark.global_position = ec
				spark.base_color = col
				get_tree().current_scene.add_child(spark)
	if hit_count > 0:
		_shake_left = maxf(_shake_left, 0.08)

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
	var active := _moving or _dash_left > 0.0
	var wid: String = RunState.selected_weapon
	var has_cycle := _has_run_cycle(wid)
	if active:
		var speed_mult := 1.45 if _dash_left > 0.0 else 1.0
		_run_time += delta * speed_mult
		_phase += delta * STEP_RATE * speed_mult
		if has_cycle:
			var rf: int = int(floor(_run_time * 11.0)) % 6
			if rf != _last_run_frame:
				_last_run_frame = rf
				if rf == 1 or rf == 4:
					_spawn_walk_dust()
		else:
			var step_half: int = int(floor(_phase / PI))
			if step_half != _last_step_half:
				_last_step_half = step_half
				_spawn_walk_dust()
		if _dash_left > 0.0:
			_dash_dust_cd -= delta
			if _dash_dust_cd <= 0.0:
				_dash_dust_cd = 0.045
				_spawn_walk_dust()
	else:
		_run_time = 0.0
		_last_run_frame = -1
		_phase = lerpf(_phase, roundf(_phase / PI) * PI, delta * 10.0)
	_refresh_weapon_visual(false)

	var breath := 1.0 + sin(_time * 2.4) * 0.014
	var hop := absf(sin(_phase)) if active else 0.0
	var dir_sign := -1.0 if _rig.scale.x < 0.0 else 1.0
	var bob := 0.0
	var walk_tilt := 0.0
	var sx_mult := 1.0
	var sy_mult := breath
	if active:
		if has_cycle:
			# 6帧序列已自带迈腿与摆臂起伏，仅保留极轻微自然奔跑前倾与2px微幅起伏
			var rf_phase := (_run_time * 11.0) * (TAU / 3.0)
			bob = -absf(sin(rf_phase)) * 2.2
			walk_tilt = -0.025 * dir_sign
			sy_mult = 1.0
		else:
			bob = -hop * 9.5
			walk_tilt = sin(_phase) * 0.075 - 0.055 * dir_sign
			sx_mult = 1.0 + (0.045 - 0.095 * hop)
			sy_mult = 1.0 - 0.045 + 0.105 * hop

	var pos_off := Vector2(0.0, bob)
	var rot_off := walk_tilt

	if _shadow:
		var base_w := HERO_HEIGHT * 0.62
		var sh_shrink := 0.06 * hop if has_cycle else 0.16 * hop
		var sh_s := (base_w / 256.0) * (1.0 - sh_shrink)
		_shadow.scale = Vector2(sh_s, sh_s)
		_shadow.modulate.a = 1.0 - (0.10 * hop if has_cycle else 0.25 * hop)

	if _atk_anim_left > 0.0:
		var p := 1.0 - (_atk_anim_left / maxf(0.01, _atk_anim_dur))
		var kick := sin(p * PI)
		if _cur_weapon_id == "forest_blade":
			# 两段节奏：前22%蓄力后仰 -> 中段猛劈前倾 -> 尾段回稳
			if p < 0.22:
				var w := sin((p / 0.22) * PI * 0.5)
				sx_mult = 1.0 + 0.06 * w
				sy_mult = 1.0 - 0.06 * w
				pos_off.x += 5.0 * w * dir_sign
				rot_off += 0.11 * w * dir_sign
			else:
				var s := sin(((p - 0.22) / 0.78) * PI)
				sx_mult = 1.0 + 0.11 * s
				sy_mult = 1.0 - 0.08 * s
				pos_off.x -= 10.0 * s * dir_sign
				rot_off += -0.14 * s * dir_sign
		elif _cur_weapon_id == "tree_cannon":
			sx_mult = 1.0 + 0.06 * kick
			sy_mult = 1.0 - 0.06 * kick
			pos_off.x += 5.0 * kick * dir_sign
			rot_off += 0.07 * kick * dir_sign
		else:
			sx_mult = 1.0 + 0.04 * kick
			sy_mult = 1.0 - 0.04 * kick
			rot_off += -0.05 * kick * dir_sign

	_rig.scale = Vector2((-SCALE if _rig.scale.x < 0.0 else SCALE) * sx_mult, SCALE * sy_mult)
	_rig.position = pos_off
	_rig.rotation = rot_off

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
		_hit_flash_left = 0.16
		_shake_left = 0.12
		Sfx.play("hurt", -7.0)
		var burst := Node2D.new()
		burst.set_script(HIT_BURST_SCRIPT)
		burst.global_position = hurt_center()
		burst.base_color = Color(0.95, 0.38, 0.45)
		get_tree().current_scene.add_child(burst)
	return hit


func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(res_path) and not FileAccess.file_exists(abs_path):
		return null
	var img := Image.load_from_file(abs_path)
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
		draw_circle(Vector2.ZERO, 13.0 * pulse, Color(0.55, 0.94, 0.96, outer_a))
		draw_circle(Vector2.ZERO, 8.2 * pulse, Color(0.68, 0.98, 0.98, mid_a))
		draw_circle(Vector2.ZERO, 3.2, Color(0.95, 1.0, 1.0, dot_a))


class DashBar extends Node2D:
	var _ratio := 1.0
	var _cooling := false

	func update_cd(left: float, total: float) -> void:
		_cooling = left > 0.02
		_ratio = clampf(1.0 - (left / maxf(0.01, total)), 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		if not _cooling:
			return
		draw_rect(Rect2(-18.0, 0.0, 36.0, 4.0), Color(0.03, 0.08, 0.14, 0.72))
		draw_rect(Rect2(-17.0, 1.0, 34.0 * _ratio, 2.0), Color(0.42, 0.90, 0.94, 0.92))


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
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Node2D
			if en and is_instance_valid(en) and en.global_position.distance_to(global_position) <= 36.0:
				var iid := en.get_instance_id()
				if float(_hit_cd.get(iid, 0.0)) <= 0.0:
					_hit_cd[iid] = 0.35
					if en.has_method("take_damage_ex"):
						en.take_damage_ex(damage, 0.8)
					elif en.has_method("take_damage"):
						en.take_damage(damage)
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 14.0, Color(0.45, 0.88, 0.98, 0.25))
		draw_circle(Vector2.ZERO, 8.0, Color(0.55, 0.96, 1.0, 0.85))
		draw_circle(Vector2.ZERO, 4.0, Color(1.0, 1.0, 1.0, 0.95))


class WaterBubble extends Node2D:
	var damage := 12
	var _life := 1.05
	var _done := false

	func _ready() -> void:
		add_to_group("water_bubble")
		z_index = 2

	func _process(delta: float) -> void:
		if _done:
			return
		_life -= delta
		if _life <= 0.0:
			trigger_detonate(false)
		else:
			queue_redraw()

	func trigger_detonate(boosted: bool) -> void:
		if _done:
			return
		_done = true
		var dmg := roundi(float(damage) * (1.6 if boosted else 1.0))
		var rad := 135.0 if RunState.has_relic("duo_aqua_thorn") else 95.0
		var hit_any := false
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Node2D
			if en and is_instance_valid(en) and en.global_position.distance_to(global_position) <= rad:
				hit_any = true
				if en.has_method("take_damage_ex"):
					en.take_damage_ex(dmg, 1.2)
				elif en.has_method("take_damage"):
					en.take_damage(dmg)
				if en.has_method("apply_slow"):
					en.apply_slow(1.6)
		if RunState.has_relic("duo_aqua_thorn") and hit_any:
			for i in 4:
				var p := PROJECTILE.instantiate()
				p.direction = Vector2.RIGHT.rotated(TAU * float(i) / 4.0)
				p.damage = maxi(6, roundi(float(dmg) * 0.55))
				p.speed = 460.0
				p.life = 0.6
				p.bullet_color = Color(0.38, 0.94, 0.68)
				p.bullet_radius = 4.6
				p.global_position = global_position
				get_tree().current_scene.add_child(p)
		var fx := Node2D.new()
		fx.set_script(HIT_BURST_SCRIPT)
		fx.global_position = global_position
		fx.base_color = Color(0.45, 0.94, 0.96)
		get_tree().current_scene.add_child(fx)
		queue_free()

	func _draw() -> void:
		var pulse := 1.0 + sin(_life * 14.0) * 0.08
		draw_circle(Vector2.ZERO, 22.0 * pulse, Color(0.40, 0.90, 0.96, 0.22))
		draw_arc(Vector2.ZERO, 20.0 * pulse, 0.0, TAU, 28, Color(0.68, 0.98, 1.0, 0.72), 2.2)


class MeleeSlashFX extends Node2D:
	var aim_angle := 0.0
	var reach := 134.0
	var half_arc := 1.42
	var slash_dir := 1
	var base_color := Color(0.38, 0.96, 0.72)
	var _life := 0.24
	var _max_life := 0.24

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
		else:
			queue_redraw()

	func _draw() -> void:
		var t := 1.0 - (_life / _max_life)
		var alpha := 1.0 - pow(t, 1.8)
		var sweep := minf(1.0, t * 2.4)
		var tail := maxf(0.0, (t - 0.18) * 1.15)
		var r := lerpf(reach * 0.72, reach, minf(1.0, t * 1.8))
		var start_a := aim_angle - half_arc * float(slash_dir)
		var end_a := aim_angle + half_arc * float(slash_dir)
		var cur_tail := lerpf(start_a, end_a, tail)
		var cur_head := lerpf(start_a, end_a, sweep)
		var a0 := minf(cur_tail, cur_head)
		var a1 := maxf(cur_tail, cur_head)
		if a1 - a0 > 0.04:
			draw_arc(Vector2.ZERO, r, a0, a1, 26, Color(base_color.r, base_color.g, base_color.b, alpha * 0.88), 22.0 * (1.0 - t * 0.45))
			draw_arc(Vector2.ZERO, r - 7.0, a0 + 0.08, a1 - 0.08, 26, Color(1.0, 1.0, 1.0, alpha * 0.95), 7.0 * (1.0 - t * 0.35))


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


func _spawn_walk_dust() -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	var dust := WalkDustFX.new()
	dust.position = global_position + Vector2(randf_range(-8.0, 8.0), randf_range(-3.0, 2.0))
	dust.drift = Vector2(-InputRouter.move.x * 18.0 + randf_range(-8.0, 8.0), -10.0)
	scene.add_child(dust)


class WalkDustFX extends Node2D:
	var drift := Vector2(0.0, -10.0)
	var _age := 0.0
	var _dur := 0.24
	var _r := 4.8

	func _ready() -> void:
		z_index = -1
		_r = randf_range(3.8, 5.6)

	func _process(delta: float) -> void:
		_age += delta
		if _age >= _dur:
			queue_free()
			return
		position += drift * delta
		queue_redraw()

	func _draw() -> void:
		var t := _age / _dur
		var a := (1.0 - t) * 0.48
		draw_circle(Vector2.ZERO, _r * (0.7 + t * 0.7), Color(0.76, 0.84, 0.74, a))


class MeleeWeaponSweep extends Node2D:
	var owner_hero: Node2D
	var weapon_tex: Texture2D
	var aim_angle := 0.0
	var reach := 132.0
	var half_arc := 1.38
	var slash_dir := 1
	var damage := 24
	var knock := 2.2
	var stun_dur := 0.25
	var base_color := Color(0.38, 0.96, 0.72)
	var clear_bullets := true
	var is_finisher := false
	var burst_script: Script

	var _age := 0.0
	var _dur := 0.22
	var _hit_ids := {}
	var _trail_angles: Array[float] = []

	func _ready() -> void:
		_dur = 0.28 if is_finisher else 0.21
		if owner_hero and is_instance_valid(owner_hero):
			global_position = owner_hero.global_position + Vector2(0.0, -34.0)

	func _process(delta: float) -> void:
		_age += delta
		if _age >= _dur:
			queue_free()
			return
		if owner_hero and is_instance_valid(owner_hero):
			global_position = owner_hero.global_position + Vector2(0.0, -34.0)
		var t := _age / _dur
		var sweep_p := minf(1.0, t / 0.65)
		var eased := 1.0 - pow(1.0 - sweep_p, 2.4)
		var start_a := aim_angle - half_arc * float(slash_dir)
		var end_a := aim_angle + half_arc * float(slash_dir)
		var cur_a := lerpf(start_a, end_a, eased)
		_trail_angles.append(cur_a)
		if _trail_angles.size() > 5:
			_trail_angles.remove_at(0)

		if sweep_p <= 1.0:
			_check_sweep_hits(cur_a)
		queue_redraw()

	func _check_sweep_hits(blade_angle: float) -> void:
		var scene := get_tree().current_scene
		if not scene:
			return
		var hit_any := false
		var blade_window := 0.65
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Node2D
			if not en or not is_instance_valid(en):
				continue
			var iid := en.get_instance_id()
			if _hit_ids.has(iid):
				continue
			var ec: Vector2 = en.global_position + Vector2(0.0, -30.0)
			var to_e := ec - global_position
			var dist := to_e.length()
			if dist <= reach + 24.0:
				var ang_diff := absf(wrapf(to_e.angle() - blade_angle, -PI, PI))
				if ang_diff <= blade_window or dist < 38.0:
					_hit_ids[iid] = true
					hit_any = true
					if en.has_method("apply_hit_stun"):
						en.apply_hit_stun(stun_dur)
					if en.has_method("take_damage_ex"):
						en.take_damage_ex(damage, knock)
					elif en.has_method("take_damage"):
						en.take_damage(damage)
					if RunState.has_relic("void_spores") and en.has_method("add_void_stack"):
						en.add_void_stack(1)
					if burst_script:
						var spark := Node2D.new()
						spark.set_script(burst_script)
						spark.global_position = ec
						spark.base_color = base_color
						scene.add_child(spark)
		if hit_any:
			Sfx.play("melee_hit", -3.0 if is_finisher else -5.0)
			if owner_hero and is_instance_valid(owner_hero):
				owner_hero._shake_left = maxf(owner_hero._shake_left, 0.11 if is_finisher else 0.07)

		if clear_bullets:
			for eb in get_tree().get_nodes_in_group("enemy_bullet"):
				var bn := eb as Node2D
				if not bn or not is_instance_valid(bn):
					continue
				var to_b := bn.global_position - global_position
				if to_b.length() <= reach + 16.0:
					var b_diff := absf(wrapf(to_b.angle() - blade_angle, -PI, PI))
					if b_diff <= blade_window:
						bn.queue_free()
						Sfx.play("parry", -9.0)

	func _draw() -> void:
		var t := _age / _dur
		var fade := 1.0 - pow(maxf(0.0, (t - 0.45) / 0.55), 1.6)
		var start_a := aim_angle - half_arc * float(slash_dir)
		var cur_a := _trail_angles[_trail_angles.size() - 1] if _trail_angles.size() > 0 else start_a
		var a0 := minf(start_a, cur_a)
		var a1 := maxf(start_a, cur_a)
		var r := reach * (0.94 if not is_finisher else 1.02)
		if a1 - a0 > 0.05:
			draw_arc(Vector2.ZERO, r * 0.86, a0, a1, 24, Color(base_color.r, base_color.g, base_color.b, 0.52 * fade), 24.0 if is_finisher else 16.0)
			draw_arc(Vector2.ZERO, r * 0.90, a0, a1, 24, Color(1.0, 1.0, 1.0, 0.85 * fade), 5.0 if is_finisher else 3.5)

		if weapon_tex:
			var tex_size := weapon_tex.get_size()
			var sc := (reach * 0.84) / maxf(1.0, tex_size.y)
			if is_finisher:
				sc *= 1.18
			for idx in _trail_angles.size():
				var ang := _trail_angles[idx]
				var is_head := (idx == _trail_angles.size() - 1)
				var a_mult := fade if is_head else (0.14 * float(idx + 1) / float(_trail_angles.size()) * fade)
				var dir_v := Vector2.RIGHT.rotated(ang)
				draw_set_transform(dir_v * 20.0, ang + PI * 0.5, Vector2(sc, sc))
				var tint := Color(1.0, 1.0, 1.0, a_mult) if is_head else Color(base_color.r, base_color.g, base_color.b, a_mult)
				draw_texture(weapon_tex, Vector2(-tex_size.x * 0.5, -tex_size.y * 0.78), tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
