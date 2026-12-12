extends Area2D
## 通用敌人节点：支持 幼苗虫(sprout) / 荧甲虫(beetle) / 孢子菌(mushroom) / 第1层守卫(guard)。
##
## 含 0.5s 出生提示圈（期间不受伤也不伤人）、柔和接触影、受击白闪与击退、死亡爆散与孢子掉落。

signal died(enemy_type: String, is_boss: bool)
signal boss_hp_changed(current: int, maximum: int)

const SHADOW_COLOR := Color(0x0B / 255.0, 0x1B / 255.0, 0x2B / 255.0)
const ENTITY_TINT := Color(0.86, 0.91, 0.98, 1.0)
const BULLET_SCRIPT := preload("res://scripts/enemy_bullet.gd")
const SPORE_SCRIPT := preload("res://scripts/spore_pickup.gd")
const BURST_SCRIPT := preload("res://scripts/death_burst.gd")

const CONFIGS := {
	"sprout": {
		"tex": "res://assets/smoke/gemini_rgba/enemy_sprout_34.png",
		"hp": 15, "spores": 1, "height": 84.0, "speed": 92.0, "radius": 26.0, "boss": false,
	},
	"beetle": {
		"tex": "res://assets/smoke/gemini_rgba/enemy_beetle_34.png",
		"hp": 20, "spores": 2, "height": 96.0, "speed": 75.0, "radius": 30.0, "boss": false,
	},
	"mushroom": {
		"tex": "res://assets/smoke/gemini_rgba/enemy_mushroom_34.png",
		"hp": 45, "spores": 4, "height": 100.0, "speed": 42.0, "radius": 32.0, "boss": false,
	},
	"guard": {
		"tex": "res://assets/smoke/gemini_rgba/boss_guard_34.png",
		"hp": 300, "spores": 25, "height": 168.0, "speed": 58.0, "radius": 52.0, "boss": true,
	},
}

var enemy_type := "sprout"
var hp := 15
var max_hp := 15
var spore_drop := 1
var is_boss := false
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
var _boss_pattern := 0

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
	_height = cfg["height"]
	_speed = cfg["speed"]
	_hit_radius = cfg["radius"]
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
		_sprite.modulate = Color(1.4, 0.85, 0.65, 1.0)
	else:
		_sprite.modulate = ENTITY_TINT

	position += _knockback * delta
	_knockback = _knockback.lerp(Vector2.ZERO, minf(1.0, delta * 12.0))

	var hero := get_tree().get_first_node_in_group("hero") as Node2D
	if hero and RunState.health > 0:
		_run_ai(delta, hero)
		_check_contact_damage(hero)

	position.x = clampf(position.x, 85.0, 1195.0)
	position.y = clampf(position.y, 210.0, 645.0)

	var breath := 1.0 + sin(_time * 4.5) * 0.035
	_sprite.scale.y = _base_scale.y * breath


func _draw() -> void:
	if _spawn_left > 0.0:
		var p := 1.0 - (_spawn_left / 0.5)
		var rad := lerpf(42.0, 22.0, p)
		draw_arc(Vector2(0.0, -6.0), rad, 0.0, TAU, 32, Color(0.769, 0.345, 0.431, 0.85), 2.5)
		draw_circle(Vector2(0.0, -6.0), rad * 0.6, Color(0.910, 0.635, 0.294, 0.18 * p))


func _run_ai(delta: float, hero: Node2D) -> void:
	var to_hero := hero.global_position - global_position
	var dist := to_hero.length()
	var dir := to_hero.normalized() if dist > 1.0 else Vector2.RIGHT
	_sprite.flip_h = dir.x > 0.0 if enemy_type == "sprout" else dir.x < 0.0

	match enemy_type:
		"sprout":
			position += dir * _speed * delta
		"beetle":
			if _dash_left > 0.0:
				_dash_left = maxf(0.0, _dash_left - delta)
				position += _dash_vel * delta
			elif _telegraph_left > 0.0:
				_telegraph_left = maxf(0.0, _telegraph_left - delta)
				if _telegraph_left <= 0.0:
					_dash_vel = dir * 320.0
					_dash_left = 0.42
			else:
				position += dir * _speed * delta
				_ai_timer -= delta
				if _ai_timer <= 0.0 and dist < 420.0:
					_telegraph_left = 0.35
					_ai_timer = 1.9
		"mushroom":
			if dist > 260.0:
				position += dir * _speed * delta
			elif dist < 150.0:
				position -= dir * _speed * 0.7 * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				_fire_fan(dir, 3, 0.28, 200.0)
				_ai_timer = 2.1
		"guard":
			position += dir * _speed * delta
			_ai_timer -= delta
			if _ai_timer <= 0.0:
				if _boss_pattern % 2 == 0:
					_fire_fan(dir, 5, 0.22, 230.0)
				else:
					_fire_fan(dir, 8, TAU / 8.0, 190.0)
				_boss_pattern += 1
				_ai_timer = 1.65


func _fire_fan(dir: Vector2, count: int, spread: float, spd: float) -> void:
	var base_ang := dir.angle()
	for i in count:
		var off := (float(i) - (count - 1) * 0.5) * spread
		var b := Node2D.new()
		b.set_script(BULLET_SCRIPT)
		b.direction = Vector2.RIGHT.rotated(base_ang + off)
		b.speed = spd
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


func take_damage(amount: int) -> void:
	if _spawn_left > 0.0 or hp <= 0:
		return
	hp = maxi(0, hp - amount)
	_flash_left = 0.1
	var hero := get_tree().get_first_node_in_group("hero") as Node2D
	if hero:
		var push := (global_position - hero.global_position).normalized()
		_knockback = push * (85.0 if is_boss else 190.0)
	if is_boss:
		boss_hp_changed.emit(hp, max_hp)
	if hp <= 0:
		_die()


func _die() -> void:
	var burst := Node2D.new()
	burst.set_script(BURST_SCRIPT)
	burst.global_position = global_position + Vector2(0.0, -_height * 0.35)
	burst.base_color = Color(0.910, 0.635, 0.294) if is_boss else Color(0.498, 0.890, 0.878)
	get_tree().current_scene.add_child(burst)

	for i in spore_drop:
		var s := Node2D.new()
		s.set_script(SPORE_SCRIPT)
		s.value = 1
		s.global_position = global_position
		get_parent().add_child(s)

	died.emit(enemy_type, is_boss)
	queue_free()
