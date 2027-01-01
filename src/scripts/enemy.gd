extends Area2D
## 通用敌人节点：支持 幼苗虫(sprout) / 荧甲虫(beetle) / 孢子菌(mushroom) / 第1层守卫(guard)。
##
## 含 0.5s 出生提示圈、红线冲锋预警、第 1 层守卫 2 阶段招式、蚀影叠层爆裂、减速与易伤状态。

signal died(enemy_type: String, is_boss: bool)
signal boss_hp_changed(current: int, maximum: int)
signal boss_phase_changed(phase: int)
signal summon_requested(kind: String, pos: Vector2)

const SHADOW_COLOR := Color(0x0B / 255.0, 0x1B / 255.0, 0x2B / 255.0)
const ENTITY_TINT := Color(0.86, 0.91, 0.98, 1.0)
const BULLET_SCRIPT := preload("res://scripts/enemy_bullet.gd")
const SPORE_SCRIPT := preload("res://scripts/spore_pickup.gd")
const BURST_SCRIPT := preload("res://scripts/death_burst.gd")
const PROJ_SCENE := preload("res://scenes/projectile.tscn")

const CONFIGS := {
	"sprout": {
		"tex": "res://assets/smoke/layer1_forest/monsters/enemy_forest_sprout.png",
		"hp": 44, "spores": 2, "height": 84.0, "speed": 94.0, "radius": 26.0, "boss": false,
	},
	"beetle": {
		"tex": "res://assets/smoke/layer1_forest/monsters/enemy_forest_beetle.png",
		"hp": 62, "spores": 3, "height": 96.0, "speed": 76.0, "radius": 30.0, "boss": false,
	},
	"mushroom": {
		"tex": "res://assets/smoke/layer1_forest/monsters/enemy_forest_mushroom.png",
		"hp": 96, "spores": 4, "height": 100.0, "speed": 42.0, "radius": 32.0, "boss": false,
	},
	"guard": {
		"tex": "res://assets/smoke/layer1_forest/monsters/boss_forest_guard.png",
		"hp": 920, "spores": 35, "height": 168.0, "speed": 62.0, "radius": 52.0, "boss": true,
	},
	"shield_beetle": {
		"tex": "res://assets/smoke/layer2_swamp/monsters/enemy_swamp_shield_beetle.png",
		"hp": 115, "spores": 5, "height": 114.0, "speed": 62.0, "radius": 34.0, "boss": false,
	},
	"totem": {
		"tex": "res://assets/smoke/layer2_swamp/monsters/enemy_swamp_totem.png",
		"hp": 120, "spores": 5, "height": 116.0, "speed": 0.0, "radius": 34.0, "boss": false,
	},
	"spore_mage": {
		"tex": "res://assets/smoke/layer2_swamp/monsters/enemy_swamp_spore_mage.png",
		"hp": 135, "spores": 6, "height": 108.0, "speed": 48.0, "radius": 32.0, "boss": false,
	},
	"abyss_stalker": {
		"tex": "res://assets/smoke/layer2_swamp/monsters/enemy_swamp_abyss_stalker.png",
		"hp": 115, "spores": 5, "height": 98.0, "speed": 102.0, "radius": 28.0, "boss": false,
	},
	"boss_abyss": {
		"tex": "res://assets/smoke/layer2_swamp/monsters/boss_swamp_abyss.png",
		"hp": 1450, "spores": 55, "height": 180.0, "speed": 70.0, "radius": 56.0, "boss": true,
	},
	"swamp_wisp": {
		"tex": "res://assets/smoke/layer2_swamp/monsters/enemy_swamp_wisp.png",
		"hp": 52, "spores": 4, "height": 90.0, "speed": 88.0, "radius": 26.0, "boss": false,
	},
	"sanctum_sentinel": {
		"tex": "res://assets/smoke/layer3_sanctum/monsters/enemy_sanctum_sentinel.png",
		"hp": 180, "spores": 7, "height": 122.0, "speed": 64.0, "radius": 36.0, "boss": false,
	},
	"sanctum_acolyte": {
		"tex": "res://assets/smoke/layer3_sanctum/monsters/enemy_sanctum_acolyte.png",
		"hp": 155, "spores": 7, "height": 112.0, "speed": 50.0, "radius": 32.0, "boss": false,
	},
	"sanctum_stalker": {
		"tex": "res://assets/smoke/layer3_sanctum/monsters/enemy_sanctum_stalker.png",
		"hp": 145, "spores": 6, "height": 102.0, "speed": 108.0, "radius": 30.0, "boss": false,
	},
	"sanctum_turret": {
		"tex": "res://assets/smoke/layer3_sanctum/monsters/enemy_sanctum_turret.png",
		"hp": 140, "spores": 6, "height": 116.0, "speed": 0.0, "radius": 34.0, "boss": false,
	},
	"sanctum_rootling": {
		"tex": "res://assets/smoke/layer3_sanctum/monsters/enemy_sanctum_rootling.png",
		"hp": 125, "spores": 5, "height": 86.0, "speed": 98.0, "radius": 26.0, "boss": false,
	},
	"boss_sanctum": {
		"tex": "res://assets/smoke/layer3_sanctum/monsters/boss_sanctum_colossus.png",
		"hp": 2650, "spores": 85, "height": 198.0, "speed": 74.0, "radius": 58.0, "boss": true,
	},
	"dark_core": {
		"tex": "res://assets/smoke/layer3_sanctum/monsters/boss_dark_core.png",
		"hp": 3400, "spores": 140, "height": 186.0, "speed": 88.0, "radius": 56.0, "boss": true,
	},
}

var enemy_type := "sprout"
var hp := 18
var max_hp := 18
var spore_drop := 1
var is_boss := false
var move_bounds := Rect2(85.0, 210.0, 1110.0, 435.0)
var walk_clamp_fn: Callable
var _height := 96.0
var _speed := 90.0
var _hit_radius := 28.0

var _spawn_left := 0.5
var _flash_left := 0.0
var _stun_left := 0.0
var _knockback := Vector2.ZERO
var _time := 0.0
var _anim_phase := 0.0
var _last_land_half := 0
var _dust_cd := 0.0
var _ai_timer := 0.8
var _dash_vel := Vector2.ZERO
var _dash_left := 0.0
var _telegraph_left := 0.0
var _telegraph_dir := Vector2.RIGHT
var _boss_pattern := 0
var _boss_phase := 1
var _base_tint := ENTITY_TINT
var _facing_dir := Vector2.LEFT
var _shield_flash := 0.0
var _combo_step := 0
var _stream_left := 0
var _stream_cd := 0.0
var _stream_ang := 0.0
var _stealth_alpha := 1.0

var _void_stacks := 0
var _slow_left := 0.0
var _vuln_left := 0.0

var _sprite: Sprite2D
var _shadow: Sprite2D
var _base_scale := Vector2.ONE
var _col: CollisionShape2D


func setup(kind: String) -> void:
	enemy_type = kind if CONFIGS.has(kind) else "sprout"
	var cfg: Dictionary = CONFIGS[enemy_type]
	is_boss = cfg["boss"]
	var hp_mult := RunState.oath_enemy_hp_mult * (RunState.oath_boss_extra_mult if is_boss else 1.0)
	max_hp = maxi(1, int(round(float(cfg["hp"]) * hp_mult)))
	hp = max_hp
	spore_drop = cfg["spores"]
	_height = float(cfg["height"]) * 0.85
	_speed = float(cfg["speed"]) * RunState.oath_enemy_speed_mult
	_hit_radius = float(cfg["radius"]) * 0.88


func _ready() -> void:
	add_to_group("enemy")
	var cfg: Dictionary = CONFIGS[enemy_type]
	_col = CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = _hit_radius
	_col.shape = shape
	_col.position = Vector2(0.0, -_height * 0.4)
	_col.disabled = true
	add_child(_col)

	_shadow = Sprite2D.new()
	_shadow.texture = _make_shadow_texture()
	var sw := _height * 0.68
	_shadow.scale = Vector2(sw / 256.0, sw / 256.0)
	_shadow.visible = false
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = _load_tex(cfg["tex"])
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var factor := _height / _sprite.texture.get_height()
	_base_scale = Vector2(factor, factor)
	_sprite.scale = _base_scale
	_sprite.offset = Vector2(0.0, -_sprite.texture.get_height() * 0.5)
	if enemy_type == "spore_mage":
		_base_tint = Color(0.62, 0.92, 1.0, 1.0)
	elif enemy_type == "abyss_stalker":
		_base_tint = Color(0.58, 0.72, 1.0, 1.0)
	elif enemy_type == "dark_core":
		_base_tint = Color(0.96, 0.86, 1.0, 1.0)
	elif enemy_type == "boss_abyss" or enemy_type == "boss_sanctum":
		_base_tint = Color(0.55, 0.88, 1.0, 1.0)
	else:
		_base_tint = ENTITY_TINT
	_sprite.modulate = _base_tint
	_sprite.visible = false
	add_child(_sprite)

	_ai_timer = randf_range(0.6, 1.3)
	_anim_phase = randf_range(0.0, TAU)


func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not abs_path.begins_with("res://") and FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img:
			return ImageTexture.create_from_image(img)
	var fb := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	fb.fill(Color(0.35, 0.85, 0.78, 0.9))
	return ImageTexture.create_from_image(fb)


func _make_shadow_texture() -> Texture2D:
	var w := 256
	var h := 64
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var nx := (x - (w - 1) * 0.5) / (w * 0.5)
			var ny := (y - (h - 1) * 0.5) / (h * 0.5)
			var r := sqrt(nx * nx + ny * ny)
			var f := 1.0 - smoothstep(0.55, 1.0, r)
			img.set_pixel(x, y, Color(SHADOW_COLOR.r, SHADOW_COLOR.g, SHADOW_COLOR.b, 0.45 * f))
	return ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	_time += delta
	_slow_left = maxf(0.0, _slow_left - delta)
	_stun_left = maxf(0.0, _stun_left - delta)
	_shield_flash = maxf(0.0, _shield_flash - delta)
	_vuln_left = maxf(0.0, _vuln_left - delta)

	if _spawn_left > 0.0:
		_spawn_left = maxf(0.0, _spawn_left - delta)
		queue_redraw()
		if _spawn_left <= 0.0:
			_col.disabled = false
			_shadow.visible = true
			_sprite.visible = true
			queue_redraw()
		return

	if _flash_left > 0.0:
		_flash_left = maxf(0.0, _flash_left - delta)
		_sprite.modulate = Color(2.4, 2.4, 2.4, 1.0)
	elif _telegraph_left > 0.0:
		_sprite.modulate = Color(1.5, 0.68, 0.52, 1.0)
	elif _boss_phase >= 2:
		_sprite.modulate = Color(1.12, 0.78, 0.82, 1.0)
	elif _slow_left > 0.0:
		_sprite.modulate = Color(0.62, 0.90, 1.05, 1.0)
	else:
		_sprite.modulate = _base_tint

	position += _knockback * delta
	_knockback = _knockback.lerp(Vector2.ZERO, minf(1.0, delta * 12.0))

	var hero := get_tree().get_first_node_in_group("hero") as Node2D
	var prev_pos := position
	if hero and RunState.health > 0:
		if _stun_left > 0.0 and not is_boss:
			_sprite.rotation = sin(_time * 44.0) * 0.16
		else:
			_run_ai(delta, hero)
			_check_contact_damage(hero)

	if walk_clamp_fn.is_valid():
		position = walk_clamp_fn.call(position)
	else:
		position.x = clampf(position.x, move_bounds.position.x, move_bounds.end.x)
		position.y = clampf(position.y, move_bounds.position.y, move_bounds.end.y)

	var moved_dist := position.distance_to(prev_pos)
	_update_procedural_anim(delta, moved_dist)
	if _telegraph_left > 0.0 or _void_stacks > 0 or _vuln_left > 0.0 or (not is_boss and hp < max_hp) or (enemy_type in ["mushroom", "spore_mage"] and _ai_timer < 0.35) or (enemy_type in ["shield_beetle", "sanctum_sentinel", "totem", "sanctum_turret", "sanctum_acolyte", "swamp_wisp"]) or is_boss:
		queue_redraw()


func _update_procedural_anim(delta: float, moved_dist: float) -> void:
	var air := 0.0
	var sx := 1.0
	var sy := 1.0
	var rot := 0.0
	var ox := 0.0

	if _stun_left > 0.0 and not is_boss:
		_sprite.scale = Vector2(_base_scale.x * 0.92, _base_scale.y * 1.08)
		_sprite.position = Vector2.ZERO
		return

	if _dash_left > 0.0:
		sx = 1.22
		sy = 0.80
		rot = (-0.12 if _sprite.flip_h else 0.12)
		_dust_cd -= delta
		if _dust_cd <= 0.0:
			_dust_cd = 0.055
			_spawn_step_dust()
	elif _telegraph_left > 0.0:
		# 蓄力回拉震颤
		sx = 0.86
		sy = 1.15
		ox = sin(_time * 55.0) * 3.0
		rot = (0.14 if _sprite.flip_h else -0.14)
	elif enemy_type == "sprout":
		_anim_phase += delta * 5.2
		var c := fmod(_anim_phase, PI) / PI
		var half_idx: int = int(floor(_anim_phase / PI))
		if c < 0.24:
			var sq := sin((c / 0.24) * PI * 0.5)
			sx = 1.0 + 0.18 * sq
			sy = 1.0 - 0.20 * sq
		elif c < 0.80:
			var air_t := (c - 0.24) / 0.56
			air = sin(air_t * PI)
			sx = 1.0 - 0.11 * air
			sy = 1.0 + 0.15 * air
			rot = (-0.14 if _sprite.flip_h else 0.14) * cos(air_t * PI)
		else:
			var ld := 1.0 - (c - 0.80) / 0.20
			sx = 1.0 + 0.16 * ld
			sy = 1.0 - 0.16 * ld
			if half_idx != _last_land_half:
				_last_land_half = half_idx
				_spawn_step_dust()
	elif enemy_type == "beetle" or enemy_type == "shield_beetle":
		_anim_phase += delta * 14.0
		air = absf(sin(_anim_phase)) * 0.38
		rot = sin(_anim_phase) * 0.13
		sx = 1.0 + sin(_anim_phase * 2.0) * 0.06
		sy = 1.0 - sin(_anim_phase * 2.0) * 0.06
		var bh: int = int(floor(_anim_phase / PI))
		if bh != _last_land_half and moved_dist > 0.3:
			_last_land_half = bh
			if bh % 2 == 0:
				_spawn_step_dust()
	elif enemy_type == "mushroom" or enemy_type == "spore_mage":
		_anim_phase += delta * 6.5
		if _ai_timer < 0.35:
			var cp := 1.0 - maxf(0.0, _ai_timer) / 0.35
			sx = 1.0 + 0.18 * cp
			sy = 1.0 - 0.14 * cp
		elif moved_dist > 0.25:
			air = absf(sin(_anim_phase)) * 0.55
			rot = sin(_anim_phase) * 0.11
			sx = 1.0 - 0.08 * air
			sy = 1.0 + 0.10 * air
		else:
			var br := sin(_time * 4.5) * 0.04
			sx = 1.0 - br
			sy = 1.0 + br
	elif enemy_type == "totem":
		var tp := 1.0 - clampf(_ai_timer / 4.2, 0.0, 1.0)
		sx = 1.0 + sin(_time * 6.0) * 0.04 + tp * 0.08
		sy = 1.0 - sin(_time * 6.0) * 0.04 - tp * 0.05
	else:
		# Boss 沉重踏步
		_anim_phase += delta * 5.0
		air = absf(sin(_anim_phase)) * 0.35
		rot = sin(_anim_phase) * 0.055
		sx = 1.0 + (1.0 - air) * 0.04
		sy = 1.0 - (1.0 - air) * 0.04
		var gh: int = int(floor(_anim_phase / PI))
		if gh != _last_land_half and moved_dist > 0.2:
			_last_land_half = gh
			_spawn_step_dust()

	if enemy_type in ["swamp_wisp", "boss_abyss", "sanctum_acolyte", "sanctum_sentinel", "boss_sanctum", "dark_core"]:
		var hover := sin(_time * 3.4) * 0.45 + 0.45
		air = maxf(air, hover)
	_sprite.modulate.a = _stealth_alpha
	_sprite.scale = Vector2(_base_scale.x * sx, _base_scale.y * sy)
	_sprite.position = Vector2(ox, -air * 16.0)
	_sprite.rotation = lerpf(_sprite.rotation, rot, minf(1.0, delta * 18.0))
	if _shadow:
		var sw := _height * 0.68
		var sh_s := (sw / 256.0) * (1.0 - 0.28 * air)
		_shadow.scale = Vector2(sh_s, sh_s)
		_shadow.modulate.a = 1.0 - 0.35 * air


func _spawn_step_dust() -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	var d := EnemyDustFX.new()
	d.position = global_position + Vector2(randf_range(-8.0, 8.0), randf_range(-2.0, 2.0))
	scene.add_child(d)


func _draw() -> void:
	if _spawn_left > 0.0:
		var p := 1.0 - (_spawn_left / 0.5)
		var rad := lerpf(42.0, 22.0, p)
		draw_arc(Vector2(0.0, -6.0), rad, 0.0, TAU, 32, Color(0.769, 0.345, 0.431, 0.85), 2.5)
		draw_circle(Vector2(0.0, -6.0), rad * 0.6, Color(0.910, 0.635, 0.294, 0.18 * p))
		return

	# 冲锋红线预警
	if _telegraph_left > 0.0:
		var is_sniper := (enemy_type == "sanctum_turret")
		var line_len := 680.0 if is_sniper else (380.0 if is_boss else 230.0)
		var end_pt := _telegraph_dir * line_len
		var lcol := Color(1.0, 0.84, 0.30, 0.88) if is_sniper else Color(0.96, 0.26, 0.34, 0.78)
		draw_line(Vector2(0.0, -24.0), end_pt + Vector2(0.0, -24.0), lcol, 3.5 if is_sniper else (10.0 if is_boss else 6.0))
		draw_circle(end_pt + Vector2(0.0, -24.0), 8.0 if is_sniper else 10.0, lcol)
		if is_boss:
			draw_arc(Vector2.ZERO, 66.0 + sin(_anim_phase * 3.0) * 6.0, 0.0, TAU, 36, Color(0.98, 0.30, 0.36, 0.72), 4.0)
	if is_boss and _boss_phase >= 2:
		draw_arc(Vector2.ZERO, 56.0 + sin(_anim_phase * 2.0) * 4.0, 0.0, TAU, 32, Color(0.98, 0.45, 0.18, 0.45), 3.0)

	# 蚀影标记（头顶紫色菱形）
	if _void_stacks > 0:
		for i in _void_stacks:
			var px := (float(i) - float(_void_stacks - 1) * 0.5) * 14.0
			var py := -_height - 14.0
			draw_circle(Vector2(px, py), 4.8, Color(0.78, 0.42, 0.98, 0.95))

	if enemy_type == "shield_beetle" or enemy_type == "sanctum_sentinel":
		var fa := _facing_dir.angle()
		var scol := Color(0.98, 0.92, 0.55, 0.95) if _shield_flash > 0.0 else Color(0.55, 0.88, 0.96, 0.86)
		draw_arc(Vector2(0.0, -_height * 0.42), _hit_radius + 10.0, fa - 0.85, fa + 0.85, 16, scol, 6.5 if _shield_flash > 0.0 else 4.5)
	if enemy_type == "totem":
		var p := 1.0 - clampf(_ai_timer / 4.2, 0.0, 1.0)
		draw_arc(Vector2(0.0, -8.0), _hit_radius * 1.15, 0.0, TAU, 24, Color(0.45, 0.94, 0.62, 0.35 + 0.50 * p), 2.5)
		draw_arc(Vector2(0.0, -8.0), _hit_radius * (1.15 - 0.55 * p), 0.0, TAU, 24, Color(0.75, 1.0, 0.82, 0.45 * p), 2.0)
	if enemy_type == "spore_mage":
		draw_arc(Vector2(0.0, -_height * 0.48), _hit_radius * 1.18, 0.0, TAU, 24, Color(0.52, 0.92, 1.0, 0.55), 2.5)
		for r_i in 3:
			var ang := _anim_phase * 0.7 + float(r_i) * TAU / 3.0
			var rpos := Vector2(cos(ang) * 34.0, -_height * 0.52 + sin(ang) * 14.0)
			draw_circle(rpos, 4.2, Color(0.72, 0.50, 1.0, 0.90))
	if enemy_type == "sanctum_acolyte":
		draw_arc(Vector2(0.0, -_height * 0.50), _hit_radius * 1.25, 0.0, TAU, 24, Color(1.0, 0.84, 0.34, 0.55), 2.4)
	if enemy_type == "abyss_stalker" or enemy_type == "sanctum_stalker":
		draw_arc(Vector2(0.0, -6.0), _hit_radius * 0.95, 0.0, TAU, 20, Color(0.46, 0.88, 1.0, 0.55), 2.0)
	if enemy_type == "dark_core":
		draw_arc(Vector2.ZERO, 68.0 + sin(_anim_phase * 3.1) * 7.0, 0.0, TAU, 36, Color(0.76, 0.24, 0.96, 0.62), 3.8)
		draw_arc(Vector2.ZERO, 84.0 + cos(_anim_phase * 2.3) * 6.0, 0.0, TAU, 36, Color(0.96, 0.72, 0.28, 0.36), 2.0)
	elif enemy_type == "boss_abyss" or enemy_type == "boss_sanctum":
		draw_arc(Vector2.ZERO, 62.0 + sin(_anim_phase * 2.2) * 5.0, 0.0, TAU, 36, Color(0.36, 0.90, 1.0, 0.50), 3.2)

	if _vuln_left > 0.0:
		draw_arc(Vector2(0.0, -6.0), _hit_radius * 0.95, 0.0, TAU, 24, Color(0.80, 0.40, 0.98, 0.65), 2.0)

	if (enemy_type == "mushroom" or enemy_type == "spore_mage") and _ai_timer < 0.35 and _stun_left <= 0.0:
		var cp := 1.0 - maxf(0.0, _ai_timer) / 0.35
		draw_arc(Vector2(0.0, -_height * 0.45), _hit_radius * (1.1 - 0.35 * cp), 0.0, TAU, 20, Color(0.95, 0.55, 0.98, 0.45 + 0.45 * cp), 2.6)

	if not is_boss and hp > 0 and hp < max_hp:
		var bw := 38.0
		var by := -_height - 10.0
		var ratio := clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5 - 1.0, by - 1.0, bw + 2.0, 6.0), Color(0.04, 0.07, 0.12, 0.85))
		draw_rect(Rect2(-bw * 0.5, by, bw * ratio, 4.0), Color(0.94, 0.34, 0.42, 0.95))


func _run_ai(delta: float, hero: Node2D) -> void:
	var to_hero := hero.global_position - global_position
	var dist := to_hero.length()
	var dir := to_hero.normalized() if dist > 1.0 else Vector2.RIGHT
	var cur_speed := _speed * (0.55 if _slow_left > 0.0 else 1.0)
	_facing_dir = dir
	_sprite.flip_h = dir.x > 0.0 if enemy_type == "sprout" else dir.x < 0.0

	_stealth_alpha = 1.0
	match enemy_type:
		"sprout":
			var hop_c := fmod(_anim_phase, PI) / PI
			var surge := 0.35 if hop_c < 0.24 else (1.48 if hop_c < 0.80 else 0.45)
			position += dir * cur_speed * surge * delta
		"sanctum_rootling":
			var hop_c := fmod(_anim_phase * 1.35, PI) / PI
			var surge := 0.45 if hop_c < 0.20 else (1.72 if hop_c < 0.82 else 0.50)
			position += dir * cur_speed * surge * delta
		"beetle":
			if _dash_left > 0.0:
				_dash_left = maxf(0.0, _dash_left - delta)
				position += _dash_vel * delta
			elif _telegraph_left > 0.0:
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_dash_vel = _telegraph_dir * 340.0
					_dash_left = 0.42
					queue_redraw()
			else:
				position += dir * cur_speed * delta
				_ai_timer -= delta
				if _ai_timer <= 0.0 and dist < 440.0:
					_telegraph_dir = dir
					_telegraph_left = 0.45
					_ai_timer = 2.0
					Sfx.play("enemy_warn", -12.0)
		"shield_beetle":
			position += dir * cur_speed * delta
		"sanctum_sentinel":
			if _telegraph_left > 0.0:
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_fire_fan(Vector2.RIGHT, 8, TAU / 8.0, 175.0)
					queue_redraw()
				return
			position += dir * cur_speed * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0 and dist < 165.0:
				_spawn_hazard(global_position, 128.0, 0.90, Color(0.98, 0.78, 0.28), 0)
				_telegraph_dir = dir
				_telegraph_left = 0.90
				_ai_timer = 3.2
		"totem":
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				_ai_timer = 4.2
				_fire_fan(Vector2.RIGHT, 6, TAU / 6.0, 150.0)
				if get_tree().get_nodes_in_group("enemy").size() < 9:
					var off := Vector2(randf_range(-70.0, 70.0), randf_range(-40.0, 40.0))
					summon_requested.emit("swamp_wisp", global_position + off)
		"sanctum_turret":
			if _stream_left > 0:
				_stream_cd -= delta
				if _stream_cd <= 0.0:
					_stream_left -= 1
					_stream_cd = 0.12
					_fire_fan(Vector2.RIGHT.rotated(_stream_ang), 1, 0.0, 440.0)
				return
			if _telegraph_left > 0.0:
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_stream_left = 3
					_stream_cd = 0.0
					_stream_ang = _telegraph_dir.angle()
					Sfx.play("enemy_warn", -9.0)
					queue_redraw()
				return
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				_telegraph_dir = dir
				_telegraph_left = 0.75
				_ai_timer = 2.85
		"mushroom":
			if dist > 260.0:
				position += dir * cur_speed * delta
			elif dist < 150.0:
				position -= dir * cur_speed * 0.7 * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				_fire_fan(dir, 3, 0.28, 200.0)
				_ai_timer = 2.1
		"spore_mage":
			if dist > 300.0:
				position += dir * cur_speed * delta
			elif dist < 190.0:
				position -= dir * cur_speed * 0.7 * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				_spawn_hazard(hero.global_position, 74.0, 0.85, Color(0.28, 0.94, 0.78), 4)
				_fire_fan(dir, 3, 0.30, 210.0)
				_ai_timer = 2.35
		"swamp_wisp":
			var orbit := dir.rotated(PI * 0.45)
			var move_d := (dir * 0.55 + orbit * 0.85).normalized() if dist > 210.0 else (-dir * 0.4 + orbit * 0.9).normalized()
			position += move_d * cur_speed * 1.18 * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				_fire_fan(dir.rotated(0.20), 4, TAU / 4.0, 215.0)
				var blink_off := orbit * (110.0 if randf() < 0.5 else -110.0)
				position += blink_off
				_spawn_step_dust()
				_ai_timer = 1.95
		"sanctum_acolyte":
			if dist > 320.0:
				position += dir * cur_speed * delta
			elif dist < 210.0:
				position -= dir * cur_speed * 0.8 * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				_heal_lowest_ally()
				_fire_fan(dir.rotated(0.35), 4, TAU / 4.0, 210.0)
				_ai_timer = 3.2
		"abyss_stalker":
			if _dash_left > 0.0:
				_dash_left = maxf(0.0, _dash_left - delta)
				position += _dash_vel * delta
				if _dash_left <= 0.0 and _combo_step == 1:
					_combo_step = 2
					_dash_vel = dir * 355.0
					_dash_left = 0.24
				return
			if _telegraph_left > 0.0:
				_stealth_alpha = 0.38
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_combo_step = 1
					_dash_vel = _telegraph_dir * 340.0
					_dash_left = 0.30
					queue_redraw()
				return
			position += dir * cur_speed * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0 and dist < 350.0:
				_telegraph_dir = dir
				_telegraph_left = 0.42
				Sfx.play("enemy_warn", -12.0)
				_ai_timer = 1.85
		"sanctum_stalker":
			if _dash_left > 0.0:
				_dash_left = maxf(0.0, _dash_left - delta)
				position += _dash_vel * delta
				if _dash_left <= 0.0:
					_spawn_hazard(global_position, 62.0, 0.75, Color(0.96, 0.74, 0.24), 4)
				return
			if _telegraph_left > 0.0:
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_spawn_hazard(global_position, 56.0, 0.75, Color(0.96, 0.74, 0.24), 0)
					_dash_vel = dir * 370.0
					_dash_left = 0.34
					queue_redraw()
				return
			var flank := (dir + dir.rotated(PI * 0.5) * 0.65).normalized()
			position += flank * cur_speed * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0 and dist < 360.0:
				_telegraph_dir = dir
				_telegraph_left = 0.36
				Sfx.play("enemy_warn", -12.0)
				_ai_timer = 1.80
		"guard":
			if _dash_left > 0.0:
				_dash_left = maxf(0.0, _dash_left - delta)
				position += _dash_vel * delta
				return
			if _telegraph_left > 0.0:
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_dash_vel = _telegraph_dir * (440.0 if _boss_phase >= 2 else 360.0)
					_dash_left = 0.45
					queue_redraw()
				return
			var move_mult := 1.28 if _boss_phase >= 2 else 1.0
			position += dir * cur_speed * move_mult * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				var pat := _boss_pattern % 3
				if pat == 0:
					_fire_fan(dir, 7 if _boss_phase >= 2 else 5, 0.20, 240.0)
					_ai_timer = 1.45 if _boss_phase >= 2 else 1.7
				elif pat == 1:
					_telegraph_dir = dir
					_telegraph_left = 0.55
					_ai_timer = 1.6 if _boss_phase >= 2 else 1.85
				else:
					_fire_fan(dir.rotated(0.25), 10 if _boss_phase >= 2 else 8, TAU / (10.0 if _boss_phase >= 2 else 8.0), 195.0)
					_ai_timer = 1.5 if _boss_phase >= 2 else 1.75
				_boss_pattern += 1
		"boss_abyss":
			if _stream_left > 0:
				_stream_cd -= delta
				if _stream_cd <= 0.0:
					_stream_left -= 1
					_stream_cd = 0.18
					_stream_ang += 0.34
					var arms := 4 if _boss_phase >= 2 else 2
					_fire_fan(Vector2.RIGHT.rotated(_stream_ang), arms, TAU / float(arms), 225.0)
				return
			if _dash_left > 0.0:
				_dash_left = maxf(0.0, _dash_left - delta)
				position += _dash_vel * delta
				return
			if _telegraph_left > 0.0:
				_stealth_alpha = 0.42
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_dash_vel = _telegraph_dir * (480.0 if _boss_phase >= 2 else 400.0)
					_dash_left = 0.40
					queue_redraw()
				return
			var move_mult := 1.25 if _boss_phase >= 2 else 1.0
			position += dir * cur_speed * move_mult * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				var pat := _boss_pattern % 4
				if pat == 0:
					_stream_left = 6 if _boss_phase >= 2 else 5
					_stream_cd = 0.0
					_stream_ang = dir.angle()
					_ai_timer = 1.55 if _boss_phase >= 2 else 1.85
				elif pat == 1:
					for hi in 3:
						var hoff := Vector2(randf_range(-110.0, 110.0), randf_range(-80.0, 80.0)) if hi > 0 else Vector2.ZERO
						_spawn_hazard(hero.global_position + hoff, 76.0, 0.85 + float(hi) * 0.18, Color(0.28, 0.94, 0.82), 4)
					_ai_timer = 1.75 if _boss_phase >= 2 else 2.05
				elif pat == 2:
					_telegraph_dir = dir
					_telegraph_left = 0.46
					_ai_timer = 1.45 if _boss_phase >= 2 else 1.75
				else:
					if _boss_phase >= 2 and get_tree().get_nodes_in_group("enemy").size() < 6:
						summon_requested.emit("totem", global_position + Vector2(-110.0, 40.0))
					else:
						_fire_fan(dir, 10, 0.20, 235.0)
					_ai_timer = 1.65
				_boss_pattern += 1
		"boss_sanctum":
			if _stream_left > 0:
				_stream_cd -= delta
				if _stream_cd <= 0.0:
					_stream_left -= 1
					_stream_cd = 0.16
					_stream_ang += 0.22
					var beams := 8 if _boss_phase >= 2 else 4
					_fire_fan(Vector2.RIGHT.rotated(_stream_ang), beams, TAU / float(beams), 285.0)
				return
			if _dash_left > 0.0:
				_dash_left = maxf(0.0, _dash_left - delta)
				position += _dash_vel * delta
				if _dash_left <= 0.0:
					_fire_fan(Vector2.RIGHT, 12 if _boss_phase >= 2 else 8, TAU / (12.0 if _boss_phase >= 2 else 8.0), 185.0)
					if _combo_step == 1:
						_combo_step = 2
						_dash_vel = dir * 450.0
						_dash_left = 0.34
				return
			if _telegraph_left > 0.0:
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_combo_step = 1
					_dash_vel = _telegraph_dir * 450.0
					_dash_left = 0.36
					queue_redraw()
				return
			var move_mult := 1.25 if _boss_phase >= 2 else 1.0
			position += dir * cur_speed * move_mult * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				var pat := _boss_pattern % 4
				if pat == 0:
					var p_cnt := 8 if _boss_phase >= 2 else 5
					for pi in p_cnt:
						var poff := Vector2(randf_range(-190.0, 190.0), randf_range(-130.0, 130.0)) if pi > 0 else Vector2.ZERO
						_spawn_hazard(hero.global_position + poff, 82.0, 0.90 + float(pi) * 0.10, Color(1.0, 0.82, 0.30), 4)
					_ai_timer = 1.75 if _boss_phase >= 2 else 2.05
				elif pat == 1:
					_telegraph_dir = dir
					_telegraph_left = 0.50
					_ai_timer = 1.65 if _boss_phase >= 2 else 1.95
				elif pat == 2:
					_stream_left = 6 if _boss_phase >= 2 else 5
					_stream_cd = 0.0
					_stream_ang = dir.angle()
					_ai_timer = 1.60 if _boss_phase >= 2 else 1.90
				else:
					if _boss_phase >= 2 and get_tree().get_nodes_in_group("enemy").size() < 6:
						summon_requested.emit("sanctum_turret", global_position + Vector2(-140.0, -70.0))
						summon_requested.emit("sanctum_acolyte", global_position + Vector2(-140.0, 70.0))
					else:
						_fire_fan(dir, 10, 0.22, 240.0)
					_ai_timer = 1.75
				_boss_pattern += 1
		"dark_core":
			# 二阶段旋转双螺旋弹幕（暗渊螺旋）
			if _stream_left > 0:
				_stream_cd -= delta
				if _stream_cd <= 0.0:
					_stream_left -= 1
					_stream_cd = 0.14 if _boss_phase >= 2 else 0.16
					_stream_ang += 0.24
					var beams := 8 if _boss_phase >= 2 else 6
					_fire_fan(Vector2.RIGHT.rotated(_stream_ang), beams, TAU / float(beams), 295.0 if _boss_phase >= 2 else 260.0)
				return
			# 逆时瞬闪后爆裂环形新星
			if _dash_left > 0.0:
				_dash_left = maxf(0.0, _dash_left - delta)
				position += _dash_vel * delta
				if _dash_left <= 0.0:
					var nova := 16 if _boss_phase >= 2 else 12
					_fire_fan(Vector2.RIGHT, nova, TAU / float(nova), 235.0 if _boss_phase >= 2 else 205.0)
				return
			if _telegraph_left > 0.0:
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_dash_vel = _telegraph_dir * (560.0 if _boss_phase >= 2 else 490.0)
					_dash_left = 0.28
					queue_redraw()
				return
			var dm := 1.28 if _boss_phase >= 2 else 1.0
			position += dir * cur_speed * dm * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				var pat := _boss_pattern % 4
				if pat == 0:
					# 蚀心裂隙：级联紫黑轰炸区
					var hcnt := 9 if _boss_phase >= 2 else 6
					for hi in hcnt:
						var hoff := Vector2(randf_range(-220.0, 220.0), randf_range(-150.0, 150.0)) if hi > 0 else Vector2.ZERO
						_spawn_hazard(hero.global_position + hoff, 86.0, 0.82 + float(hi) * 0.09, Color(0.76, 0.24, 0.96), 4)
					_ai_timer = 1.65 if _boss_phase >= 2 else 1.95
				elif pat == 1:
					# 逆时瞬闪
					_telegraph_dir = dir
					_telegraph_left = 0.44
					_ai_timer = 1.55 if _boss_phase >= 2 else 1.85
				elif pat == 2:
					# 暗渊螺旋
					_stream_left = 10 if _boss_phase >= 2 else 8
					_stream_cd = 0.0
					_stream_ang = dir.angle()
					_ai_timer = 1.55 if _boss_phase >= 2 else 1.85
				else:
					# 噬光唤影 / 高速暗影扇幕
					if _boss_phase >= 2 and get_tree().get_nodes_in_group("enemy").size() < 6:
						summon_requested.emit("sanctum_stalker", global_position + Vector2(-150.0, -76.0))
						summon_requested.emit("sanctum_acolyte", global_position + Vector2(-150.0, 76.0))
					else:
						_fire_fan(dir, 11 if _boss_phase >= 2 else 9, 0.19, 265.0)
					_ai_timer = 1.65
				_boss_pattern += 1

func _fire_fan(dir: Vector2, count: int, spread: float, spd: float) -> void:
	var base_ang := dir.angle()
	for i in count:
		var off := (float(i) - (count - 1) * 0.5) * spread
		var b := Node2D.new()
		b.set_script(BULLET_SCRIPT)
		b.direction = Vector2.RIGHT.rotated(base_ang + off)
		b.speed = spd
		b.bounds = Rect2(move_bounds.position - Vector2(40.0, 40.0), move_bounds.size + Vector2(80.0, 80.0))
		b.global_position = global_position + Vector2(0.0, -_height * 0.4)
		b.z_index = 2
		get_tree().current_scene.add_child(b)


func _check_contact_damage(hero: Node2D) -> void:
	var hero_pos: Vector2 = hero.hurt_center() if hero.has_method("hurt_center") else (hero.global_position + Vector2(0.0, -28.0))
	var enemy_center := global_position + Vector2(0.0, -_height * 0.35)
	var contact_dist := (_hit_radius * 0.8) + 10.0
	if enemy_center.distance_to(hero_pos) <= contact_dist:
		if hero.has_method("take_hit"):
			hero.take_hit(1)


func apply_slow(duration: float) -> void:
	_slow_left = maxf(_slow_left, duration)


func add_void_stack(count := 1) -> void:
	if _spawn_left > 0.0 or hp <= 0:
		return
	_void_stacks += count
	queue_redraw()
	while _void_stacks >= 3 and hp > 0:
		_void_stacks -= 3
		RunState.record_trigger("void_spores")
		var base_burst := 14 + roundi(float(RunState.light_damage()) * 0.60)
		var burst_dmg := roundi(float(base_burst) * 1.5) if RunState.has_resonance("void", 2) else base_burst
		var aoe_rad := 145.0 if RunState.has_relic("duo_thorn_void") else 95.0
		var fx := Node2D.new()
		fx.set_script(BURST_SCRIPT)
		fx.global_position = global_position + Vector2(0.0, -_height * 0.35)
		fx.base_color = Color(0.76, 0.42, 0.98)
		get_tree().current_scene.add_child(fx)
		var vfx := VoidBurstFX.new()
		vfx.global_position = global_position + Vector2(0.0, -_height * 0.35)
		vfx.target_rad = aoe_rad
		get_tree().current_scene.add_child(vfx)
		Sfx.play("hit", -9.0)

		if RunState.has_resonance("void", 4):
			_vuln_left = 4.0

		# 波及周围敌人
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Node2D
			if not en or not is_instance_valid(en):
				continue
			if en == self or (RunState.has_resonance("void", 2) and en.global_position.distance_to(global_position) <= aoe_rad):
				if en.has_method("take_damage_ex"):
					en.take_damage_ex(burst_dmg, 0.5, RunState.Source.EFFECT, "void_spores")
				elif en.has_method("take_damage"):
					en.take_damage(burst_dmg)

		# 辉光×秘影双修：触发蚀影爆裂时额外射出 3 枚追踪光弹
		if RunState.has_relic("duo_gold_void"):
			RunState.record_trigger("duo_gold_void")
			for k in 3:
				var p := PROJ_SCENE.instantiate()
				p.damage_source = RunState.Source.EFFECT
				p.effect_id = "duo_gold_void"
				p.direction = Vector2.RIGHT.rotated(TAU * float(k) / 3.0)
				p.damage = maxi(7, roundi(float(RunState.light_damage()) * 0.65))
				p.speed = 420.0
				p.life = 1.0
				p.homing_strength = 5.5
				p.bullet_color = Color(0.92, 0.65, 0.98)
				p.bullet_radius = 4.5
				p.global_position = global_position + Vector2(0.0, -28.0)
				get_tree().current_scene.add_child.call_deferred(p)


func apply_hit_stun(dur: float) -> void:
	if is_boss:
		return
	_stun_left = maxf(_stun_left, dur)
	_telegraph_left = 0.0
	_dash_left = 0.0


func take_damage(amount: int) -> void:
	take_damage_ex(amount, 1.0)


func _exit_tree() -> void:
	if Engine.time_scale < 0.99:
		Engine.time_scale = 1.0


func _trigger_hitstop(dur: float) -> void:
	if Engine.time_scale < 0.5 or not is_inside_tree():
		return
	Engine.time_scale = 0.14
	var t := get_tree().create_timer(dur, true, false, true)
	t.timeout.connect(func() -> void: Engine.time_scale = 1.0)


func take_damage_ex(amount: int, knock_mult := 1.0, source: int = RunState.Source.HERO, effect := "", special := false, crit := -1) -> bool:
	if _spawn_left > 0.0 or hp <= 0:
		return false
	var dmg := amount
	var is_heavy := (amount >= 16 or knock_mult >= 1.4)
	var hero_node := get_tree().get_first_node_in_group("hero") as Node2D
	if (enemy_type == "shield_beetle" or enemy_type == "sanctum_sentinel") and hero_node and knock_mult < 2.8:
		var to_hero := (hero_node.global_position - global_position).normalized()
		if to_hero.dot(_facing_dir) > 0.25:
			var mult := 0.35 if enemy_type == "sanctum_sentinel" else 0.50
			dmg = maxi(1, roundi(float(dmg) * mult))
			_shield_flash = 0.22
			Sfx.play("parry", -7.0)
	if _vuln_left > 0.0:
		dmg = roundi(float(dmg) * 1.25)
		is_heavy = true
	var ftxt := FloatingDmg.new()
	ftxt.global_position = global_position + Vector2(randf_range(-12.0, 12.0), -_height * 0.78)
	ftxt.setup(dmg, is_heavy)
	ftxt.z_index = 20
	get_tree().current_scene.add_child(ftxt)
	if is_heavy:
		_trigger_hitstop(0.024)
	var before := hp
	hp = maxi(0, hp - dmg)
	RunState.record_damage(source, before - hp, is_boss, hp == 0, effect, special, crit)
	if before > hp:
		RunState.on_enemy_hit()
	_flash_left = 0.1
	var hero := get_tree().get_first_node_in_group("hero") as Node2D
	if hero:
		var push := (global_position - hero.global_position).normalized()
		_knockback = push * (85.0 if is_boss else 190.0) * knock_mult
	if is_boss:
		boss_hp_changed.emit(hp, max_hp)
		if _boss_phase == 1 and hp > 0 and hp <= max_hp / 2:
			_boss_phase = 2
			_trigger_hitstop(0.08)
			_flash_left = 0.28
			Sfx.play("enemy_warn", -3.0)
			boss_phase_changed.emit(2)
			var p2_cnt := 16 if enemy_type == "dark_core" else 12
			_fire_fan(Vector2.RIGHT, p2_cnt, TAU / float(p2_cnt), 205.0 if enemy_type == "dark_core" else 185.0)
			var s_a := "sanctum_rootling" if enemy_type in ["boss_sanctum", "dark_core"] else ("swamp_wisp" if enemy_type == "boss_abyss" else "sprout")
			var s_b := "sanctum_stalker" if enemy_type == "dark_core" else ("sanctum_acolyte" if enemy_type == "boss_sanctum" else ("swamp_wisp" if enemy_type == "boss_abyss" else "sprout"))
			summon_requested.emit(s_a, global_position + Vector2(-120.0, -80.0))
			summon_requested.emit(s_b, global_position + Vector2(-120.0, 80.0))
	if hp <= 0:
		_die()
	return dmg > 0


func _die() -> void:
	Sfx.play("enemy_die", -8.0)
	if enemy_type == "sanctum_rootling":
		_fire_fan(Vector2(1.0, 1.0).normalized(), 4, TAU / 4.0, 175.0)
	var burst := Node2D.new()
	burst.set_script(BURST_SCRIPT)
	burst.global_position = global_position + Vector2(0.0, -_height * 0.35)
	burst.base_color = Color(0.910, 0.635, 0.294) if is_boss else Color(0.498, 0.890, 0.878)
	get_tree().current_scene.add_child(burst)

	if RunState.has_relic("void_echo") and not is_boss:
		RunState.record_trigger("void_echo")
		var echo_dmg := 12 + roundi(float(RunState.light_damage()) * 0.50)
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Node2D
			if en and en != self and is_instance_valid(en) and en.global_position.distance_to(global_position) <= 125.0:
				if en.has_method("take_damage_ex"):
					en.take_damage_ex(echo_dmg, 0.4, RunState.Source.EFFECT, "void_echo")

	var rem := spore_drop
	while rem > 0:
		var chunk := 10 if rem >= 25 else (5 if rem >= 8 else 1)
		rem -= chunk
		var s := Node2D.new()
		s.set_script(SPORE_SCRIPT)
		s.value = chunk
		s.global_position = global_position
		get_parent().add_child(s)

	died.emit(enemy_type, is_boss)
	queue_free()


class FloatingDmg extends Node2D:
	var _text := ""
	var _col := Color(0.95, 0.98, 1.0)
	var _sz := 17
	var _life := 0.55
	var _max_life := 0.55
	var _vel := Vector2(0.0, -56.0)

	func setup(dmg: int, heavy: bool) -> void:
		_text = ("-%d!" % dmg) if heavy else ("-%d" % dmg)
		_col = Color(1.0, 0.84, 0.34) if heavy else Color(0.88, 0.96, 1.0)
		_sz = 21 if heavy else 16
		_vel = Vector2(randf_range(-24.0, 24.0), -68.0 if heavy else -52.0)

	func _process(delta: float) -> void:
		_life -= delta
		if _life <= 0.0:
			queue_free()
			return
		position += _vel * delta
		_vel.y += 85.0 * delta
		queue_redraw()

	func _draw() -> void:
		var a := clampf(_life / (_max_life * 0.45), 0.0, 1.0)
		var font := ThemeDB.fallback_font
		if font:
			var col := Color(_col.r, _col.g, _col.b, a)
			var out := Color(0.03, 0.06, 0.10, a * 0.92)
			draw_string_outline(font, Vector2(-18.0, 0.0), _text, HORIZONTAL_ALIGNMENT_CENTER, 48, _sz, 4, out)
			draw_string(font, Vector2(-18.0, 0.0), _text, HORIZONTAL_ALIGNMENT_CENTER, 48, _sz, col)


class EnemyDustFX extends Node2D:
	var _age := 0.0
	var _dur := 0.22
	var _r := 4.2

	func _ready() -> void:
		z_index = -1
		_r = randf_range(3.2, 5.0)

	func _process(delta: float) -> void:
		_age += delta
		if _age >= _dur:
			queue_free()
			return
		position.y -= 10.0 * delta
		queue_redraw()

	func _draw() -> void:
		var t := _age / _dur
		draw_circle(Vector2.ZERO, _r * (0.65 + t * 0.65), Color(0.74, 0.82, 0.72, (1.0 - t) * 0.42))

func _spawn_hazard(pos: Vector2, rad: float, delay: float, col: Color, burst_count: int) -> void:
	var hz := HazardZone.new()
	hz.global_position = pos
	hz.setup(rad, delay, col, burst_count, move_bounds)
	hz.z_index = 1
	get_tree().current_scene.add_child.call_deferred(hz)


func _heal_lowest_ally() -> void:
	var best: Node2D = null
	var best_ratio := 1.0
	for e in get_tree().get_nodes_in_group("enemy"):
		var en := e as Node2D
		if en and en != self and is_instance_valid(en) and en.get("hp") != null and en.get("max_hp") != null:
			var cur_hp := int(en.get("hp"))
			var mx_hp := maxi(1, int(en.get("max_hp")))
			var r := float(cur_hp) / float(mx_hp)
			if cur_hp > 0 and r < best_ratio:
				best_ratio = r
				best = en
	if best:
		var heal_amt := maxi(10, roundi(float(int(best.get("max_hp"))) * 0.18))
		var new_hp := mini(int(best.get("max_hp")), int(best.get("hp")) + heal_amt)
		best.set("hp", new_hp)
		var fx := Node2D.new()
		fx.set_script(BURST_SCRIPT)
		fx.global_position = best.global_position + Vector2(0.0, -32.0)
		fx.base_color = Color(1.0, 0.86, 0.34)
		get_tree().current_scene.add_child.call_deferred(fx)


class HazardZone extends Node2D:
	var _rad := 74.0
	var _delay := 0.85
	var _elapsed := 0.0
	var _col := Color(0.28, 0.94, 0.78)
	var _burst_count := 0
	var _bounds := Rect2(80.0, 200.0, 2600.0, 600.0)

	func setup(rad: float, delay: float, col: Color, burst_count: int, bounds: Rect2) -> void:
		_rad = rad
		_delay = maxf(0.2, delay)
		_col = col
		_burst_count = burst_count
		_bounds = bounds

	func _process(delta: float) -> void:
		_elapsed += delta
		queue_redraw()
		if _elapsed >= _delay:
			var hero := get_tree().get_first_node_in_group("hero") as Node2D
			if hero and is_instance_valid(hero) and hero.global_position.distance_to(global_position) <= _rad:
				if hero.has_method("take_hit"):
					hero.take_hit(1)
			var fx := Node2D.new()
			fx.set_script(BURST_SCRIPT)
			fx.global_position = global_position
			fx.base_color = _col
			get_tree().current_scene.add_child.call_deferred(fx)
			if _burst_count > 0:
				for i in _burst_count:
					var ang := float(i) * TAU / float(_burst_count) + 0.35
					var b := Node2D.new()
					b.set_script(BULLET_SCRIPT)
					b.direction = Vector2.RIGHT.rotated(ang)
					b.speed = 195.0
					b.bounds = _bounds
					b.global_position = global_position
					b.z_index = 2
					get_tree().current_scene.add_child.call_deferred(b)
			Sfx.play("hit", -8.0)
			queue_free()

	func _draw() -> void:
		var p := clampf(_elapsed / _delay, 0.0, 1.0)
		draw_circle(Vector2.ZERO, _rad * p, Color(_col.r, _col.g, _col.b, 0.22 + 0.25 * p))
		draw_arc(Vector2.ZERO, _rad, 0.0, TAU, 28, Color(_col.r, _col.g, _col.b, 0.85), 2.5)


class VoidBurstFX extends Node2D:
	var target_rad := 95.0
	var _age := 0.0
	var _dur := 0.38
	static var _tex: Texture2D = null

	func _ready() -> void:
		z_index = 8

	func _process(delta: float) -> void:
		_age += delta
		if _age >= _dur:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if _tex == null and ResourceLoader.exists("res://assets/smoke/vfx/vfx_void_burst.png"):
			_tex = load("res://assets/smoke/vfx/vfx_void_burst.png") as Texture2D
		var t := clampf(_age / _dur, 0.0, 1.0)
		var ease_out := 1.0 - pow(1.0 - t, 2.2)
		var sz := target_rad * (0.85 + 1.45 * ease_out)
		var a := pow(1.0 - t, 1.2)
		if _tex:
			draw_set_transform(Vector2.ZERO, t * 0.8, Vector2.ONE)
			draw_texture_rect(_tex, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false, Color(1.0, 1.0, 1.0, a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
