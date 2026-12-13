extends Area2D
## 通用敌人节点：支持 幼苗虫(sprout) / 荧甲虫(beetle) / 孢子菌(mushroom) / 第1层守卫(guard)。
##
## 含 0.5s 出生提示圈、红线冲锋预警、第 1 层守卫 2 阶段招式、蚀影叠层爆裂、减速与易伤状态。

signal died(enemy_type: String, is_boss: bool)
signal boss_hp_changed(current: int, maximum: int)
signal summon_requested(kind: String, pos: Vector2)

const SHADOW_COLOR := Color(0x0B / 255.0, 0x1B / 255.0, 0x2B / 255.0)
const ENTITY_TINT := Color(0.86, 0.91, 0.98, 1.0)
const BULLET_SCRIPT := preload("res://scripts/enemy_bullet.gd")
const SPORE_SCRIPT := preload("res://scripts/spore_pickup.gd")
const BURST_SCRIPT := preload("res://scripts/death_burst.gd")
const PROJ_SCENE := preload("res://scenes/projectile.tscn")

const CONFIGS := {
	"sprout": {
		"tex": "res://assets/smoke/gemini_rgba/enemy_sprout_34.png",
		"hp": 18, "spores": 1, "height": 84.0, "speed": 94.0, "radius": 26.0, "boss": false,
	},
	"beetle": {
		"tex": "res://assets/smoke/gemini_rgba/enemy_beetle_34.png",
		"hp": 24, "spores": 2, "height": 96.0, "speed": 76.0, "radius": 30.0, "boss": false,
	},
	"mushroom": {
		"tex": "res://assets/smoke/gemini_rgba/enemy_mushroom_34.png",
		"hp": 48, "spores": 4, "height": 100.0, "speed": 42.0, "radius": 32.0, "boss": false,
	},
	"guard": {
		"tex": "res://assets/smoke/gemini_rgba/boss_guard_34.png",
		"hp": 360, "spores": 25, "height": 168.0, "speed": 62.0, "radius": 52.0, "boss": true,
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
var _knockback := Vector2.ZERO
var _time := 0.0
var _ai_timer := 0.8
var _dash_vel := Vector2.ZERO
var _dash_left := 0.0
var _telegraph_left := 0.0
var _telegraph_dir := Vector2.RIGHT
var _boss_pattern := 0
var _boss_phase := 1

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
	max_hp = cfg["hp"]
	hp = max_hp
	spore_drop = cfg["spores"]
	_height = float(cfg["height"]) * 0.85
	_speed = cfg["speed"]
	_hit_radius = float(cfg["radius"]) * 0.88
	is_boss = cfg["boss"]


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
	_sprite.modulate = ENTITY_TINT
	_sprite.visible = false
	add_child(_sprite)

	_ai_timer = randf_range(0.6, 1.3)


func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	var abs_path := ProjectSettings.globalize_path(res_path)
	var img := Image.load_from_file(abs_path)
	if img:
		return ImageTexture.create_from_image(img)
	return null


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
		_sprite.modulate = ENTITY_TINT

	position += _knockback * delta
	_knockback = _knockback.lerp(Vector2.ZERO, minf(1.0, delta * 12.0))

	var hero := get_tree().get_first_node_in_group("hero") as Node2D
	if hero and RunState.health > 0:
		_run_ai(delta, hero)
		_check_contact_damage(hero)

	if walk_clamp_fn.is_valid():
		position = walk_clamp_fn.call(position)
	else:
		position.x = clampf(position.x, move_bounds.position.x, move_bounds.end.x)
		position.y = clampf(position.y, move_bounds.position.y, move_bounds.end.y)

	var breath := 1.0 + sin(_time * 4.5) * 0.035
	_sprite.scale.y = _base_scale.y * breath
	if _telegraph_left > 0.0 or _void_stacks > 0 or _vuln_left > 0.0:
		queue_redraw()


func _draw() -> void:
	if _spawn_left > 0.0:
		var p := 1.0 - (_spawn_left / 0.5)
		var rad := lerpf(42.0, 22.0, p)
		draw_arc(Vector2(0.0, -6.0), rad, 0.0, TAU, 32, Color(0.769, 0.345, 0.431, 0.85), 2.5)
		draw_circle(Vector2(0.0, -6.0), rad * 0.6, Color(0.910, 0.635, 0.294, 0.18 * p))
		return

	# 冲锋红线预警
	if _telegraph_left > 0.0:
		var line_len := 360.0 if is_boss else 230.0
		var end_pt := _telegraph_dir * line_len
		draw_line(Vector2(0.0, -24.0), end_pt + Vector2(0.0, -24.0), Color(0.96, 0.26, 0.34, 0.78), 10.0 if is_boss else 6.0)
		draw_circle(end_pt + Vector2(0.0, -24.0), 10.0, Color(0.98, 0.35, 0.40, 0.85))

	# 蚀影标记（头顶紫色菱形）
	if _void_stacks > 0:
		for i in _void_stacks:
			var px := (float(i) - float(_void_stacks - 1) * 0.5) * 14.0
			var py := -_height - 14.0
			draw_circle(Vector2(px, py), 4.8, Color(0.78, 0.42, 0.98, 0.95))

	if _vuln_left > 0.0:
		draw_arc(Vector2(0.0, -6.0), _hit_radius * 0.95, 0.0, TAU, 24, Color(0.80, 0.40, 0.98, 0.65), 2.0)


func _run_ai(delta: float, hero: Node2D) -> void:
	var to_hero := hero.global_position - global_position
	var dist := to_hero.length()
	var dir := to_hero.normalized() if dist > 1.0 else Vector2.RIGHT
	var cur_speed := _speed * (0.55 if _slow_left > 0.0 else 1.0)
	_sprite.flip_h = dir.x > 0.0 if enemy_type == "sprout" else dir.x < 0.0

	match enemy_type:
		"sprout":
			position += dir * cur_speed * delta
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
		"mushroom":
			if dist > 260.0:
				position += dir * cur_speed * delta
			elif dist < 150.0:
				position -= dir * cur_speed * 0.7 * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				_fire_fan(dir, 3, 0.28, 200.0)
				_ai_timer = 2.1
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
	if _void_stacks >= 3:
		_void_stacks = 0
		var burst_dmg := 21 if RunState.has_resonance("void", 2) else 14
		var aoe_rad := 145.0 if RunState.has_relic("duo_thorn_void") else 95.0
		var fx := Node2D.new()
		fx.set_script(BURST_SCRIPT)
		fx.global_position = global_position + Vector2(0.0, -_height * 0.35)
		fx.base_color = Color(0.76, 0.42, 0.98)
		get_tree().current_scene.add_child(fx)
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
					en.take_damage_ex(burst_dmg, 0.5)
				elif en.has_method("take_damage"):
					en.take_damage(burst_dmg)

		# 辉光×秘影双修：触发蚀影爆裂时额外射出 3 枚追踪光弹
		if RunState.has_relic("duo_gold_void"):
			for k in 3:
				var p := PROJ_SCENE.instantiate()
				p.direction = Vector2.RIGHT.rotated(TAU * float(k) / 3.0)
				p.damage = maxi(6, roundi(float(RunState.light_damage()) * 0.6))
				p.speed = 420.0
				p.life = 1.0
				p.homing_strength = 5.5
				p.bullet_color = Color(0.92, 0.65, 0.98)
				p.bullet_radius = 4.5
				p.global_position = global_position + Vector2(0.0, -28.0)
				get_tree().current_scene.add_child(p)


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


func take_damage_ex(amount: int, knock_mult := 1.0) -> void:
	if _spawn_left > 0.0 or hp <= 0:
		return
	var dmg := amount
	var is_heavy := (amount >= 16 or knock_mult >= 1.4)
	if _vuln_left > 0.0:
		dmg = roundi(float(amount) * 1.2)
		is_heavy = true
	var ftxt := FloatingDmg.new()
	ftxt.global_position = global_position + Vector2(randf_range(-12.0, 12.0), -_height * 0.78)
	ftxt.setup(dmg, is_heavy)
	ftxt.z_index = 20
	get_tree().current_scene.add_child(ftxt)
	if is_heavy:
		_trigger_hitstop(0.024)
	hp = maxi(0, hp - dmg)
	_flash_left = 0.1
	var hero := get_tree().get_first_node_in_group("hero") as Node2D
	if hero:
		var push := (global_position - hero.global_position).normalized()
		_knockback = push * (85.0 if is_boss else 190.0) * knock_mult
	if is_boss:
		boss_hp_changed.emit(hp, max_hp)
		if _boss_phase == 1 and hp > 0 and hp <= max_hp / 2:
			_boss_phase = 2
			_fire_fan(Vector2.RIGHT, 12, TAU / 12.0, 185.0)
			summon_requested.emit("sprout", global_position + Vector2(-120.0, -80.0))
			summon_requested.emit("sprout", global_position + Vector2(-120.0, 80.0))
	if hp <= 0:
		_die()


func _die() -> void:
	var burst := Node2D.new()
	burst.set_script(BURST_SCRIPT)
	burst.global_position = global_position + Vector2(0.0, -_height * 0.35)
	burst.base_color = Color(0.910, 0.635, 0.294) if is_boss else Color(0.498, 0.890, 0.878)
	get_tree().current_scene.add_child(burst)

	if RunState.has_relic("void_echo") and not is_boss:
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Node2D
			if en and en != self and is_instance_valid(en) and en.global_position.distance_to(global_position) <= 110.0:
				if en.has_method("take_damage_ex"):
					en.take_damage_ex(12, 0.4)

	for i in spore_drop:
		var s := Node2D.new()
		s.set_script(SPORE_SCRIPT)
		s.value = 1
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
