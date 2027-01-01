extends Node2D
## 晨露长杖。由角色在移动后推进，世界坐标用于固定法阵与扫掠碰撞。

const PROJECTILE := preload("res://scenes/projectile.tscn")
const MIN_RADIUS := 65.0
const MAX_RADIUS := 230.0
const FIELD_RADIUS := 122.0
const MAIN_ORB_RADIUS := 18.0
const JADE := Color("38f5b8")
const GOLD := Color("ffda88")
const ICE := Color("79eaff")

var stance := ""
var radius := MIN_RADIUS
var phase := 0.0
var field_center := Vector2.ZERO
var field_left := 0.0
var shield_left := 0.0
var feathers_left := 0.0
var _feather_count := 0
var _clock := 0.0
var _casts := 0
var _echo_angle := 0.0
var _echo_hit := false
var _charged := false
var _pulling := false
var _burst_left := 0.0
var _previous := {}
var _hit_until := {}
var _split_until := {}
var _orbs: Array[Dictionary] = []
@onready var hero := get_parent() as Node2D


func _ready() -> void:
	position = Vector2(0, -34)
	z_index = 3


func reset() -> void:
	stance = ""
	radius = MIN_RADIUS
	phase = 0.0
	field_left = 0.0
	shield_left = 0.0
	feathers_left = 0.0
	_casts = 0
	_echo_angle = 0.0
	_echo_hit = false
	_charged = false
	_pulling = false
	_burst_left = 0.0
	_previous.clear()
	_hit_until.clear()
	_split_until.clear()
	_orbs.clear()
	queue_redraw()


func on_volley(aim: Vector2) -> void:
	stance = RunState.wand_stance
	if RunState.has_aspect("wand_echo"):
		_casts += 1
		if _casts >= 8:
			_casts = 0
			_fan(aim, 5, 0.6, false)


func cast(aim: Vector2) -> void:
	stance = RunState.wand_stance
	if RunState.has_aspect("wand_orbit_feathers"):
		if shield_left <= 0:
			for i in 3:
				_previous.erase(30 + i)
		shield_left = 3.5
	if stance == "orbit":
		field_center = global_position
		field_left = 3.0
		# 移动法阵不能在旧位置与新位置之间划出一条伤害线。
		for i in 3:
			_previous.erase(20 + i)
			_hit_until.erase(20 + i)
	else:
		_feather_count = 7 if stance == "rain" else 5
		if RunState.has_aspect("wand_tracks"):
			if feathers_left > 0.0:
				_release_feathers(aim)
			feathers_left = 1.5
		else:
			_fan(aim, _feather_count, 0.75 if stance == "rain" else 1.0, true)


func _launch(origin: Vector2, dir: Vector2, amount: float, skill: bool, homing := false, ignore := 0, effect := "") -> void:
	var p := PROJECTILE.instantiate()
	p.effect_id = effect
	p.direction = dir
	p.speed = (440.0 if homing else 560.0) * (1.12 if RunState.has_relic("dewdrop") else 1.0)
	p.can_split = ignore == 0 and RunState.has_relic("gold_prism")
	p.bounce_left = 1 if ignore == 0 and RunState.has_resonance("gold", 4) else 0
	p.homing_strength = 7.2 if homing else 0.0
	p.damage = maxi(1, roundi(amount))
	p.is_skill = skill
	p.pierce_left = 1 if skill else 0
	p.applies_void = RunState.has_relic("void_spores")
	p.bullet_color = ICE if skill else JADE
	p.bullet_radius = 6.2 if skill else 4.2
	p.bounds = hero.move_bounds
	if ignore:
		p._hit_ids.append(ignore)
	get_tree().current_scene.add_child(p)
	p.global_position = origin


func _fan(aim: Vector2, count: int, factor: float, skill: bool) -> void:
	var origin := global_position + Vector2(22 if aim.x >= 0 else -22, -10)
	for i in count:
		var dir := aim.rotated((i - (count - 1) * 0.5) * 0.17)
		_launch(origin + dir * 18, dir, maxf(6, RunState.light_damage() * 0.75) * factor, skill)


func _release_feathers(aim: Vector2) -> void:
	var enemies := get_tree().get_nodes_in_group("enemy")
	var amount := maxf(6, RunState.light_damage() * 0.75) * (0.75 if stance == "rain" else 1.0)
	for i in _feather_count:
		var start := global_position + Vector2.from_angle(_clock * 5.5 + TAU * i / _feather_count) * 94
		var dir := aim
		var best := 480.0
		for enemy in enemies:
			var target: Vector2 = enemy._col.global_position
			var distance := start.distance_to(target)
			if distance < best and enemy.hp > 0:
				best = distance
				dir = start.direction_to(target)
		_launch(start, dir, amount, true, true)
		_previous.erase(40 + i)
		_hit_until.erase(40 + i)


func advance(delta: float, expanding: bool, aim: Vector2) -> void:
	stance = RunState.wand_stance
	_clock += delta
	if stance != "orbit" and _orbs.is_empty() and feathers_left <= 0 and shield_left <= 0:
		return
	_orbs.clear()
	_burst_left = maxf(0, _burst_left - delta)
	var enemies := get_tree().get_nodes_in_group("enemy")
	var bubbles := get_tree().get_nodes_in_group("water_bubble")
	if stance == "orbit":
		_advance_orbit(delta, expanding, enemies, bubbles)
	if shield_left > 0:
		shield_left = maxf(0, shield_left - delta)
		_ring(30, global_position, 68, -_clock * 4.6, 3, 0.95, ICE, enemies, bubbles)
		for bullet in get_tree().get_nodes_in_group("enemy_bullet"):
			for i in 3:
				if bullet.global_position.distance_to(_previous[30 + i]) <= 22.0:
					bullet.queue_free()
					break
	if feathers_left > 0:
		feathers_left = maxf(0, feathers_left - delta)
		_ring(40, global_position, 94, _clock * 5.5, _feather_count, 0.45, GOLD, enemies, bubbles)
		if feathers_left <= 0:
			_release_feathers(aim)
	queue_redraw()


func _advance_orbit(delta: float, expanding: bool, enemies: Array, bubbles: Array) -> void:
	var outer := MAX_RADIUS * (1.12 if RunState.has_relic("dewdrop") else 1.0)
	var step := (outer - MIN_RADIUS) * delta
	if expanding:
		_pulling = false
		radius = move_toward(radius, outer, step / 0.55)
		_charged = radius >= outer * 0.75 and RunState.has_aspect("wand_return")
	else:
		if _charged:
			_charged = false
			_pulling = true
		radius = move_toward(radius, MIN_RADIUS, step / (0.22 if _pulling else 0.35))
	var angle := delta * TAU / 1.2 * RunState.fire_rate_mult * (1.0 + 0.07 * float(hero._wand_stacks))
	phase = fmod(phase + angle, TAU)
	var power := 1.65 if _pulling else 1.0
	_ring(0, global_position, radius, phase, 3 + RunState.extra_projectiles, power, GOLD if _charged or _pulling else JADE, enemies, bubbles)
	if RunState.has_aspect("wand_tracks"):
		_ring(10, global_position, radius * 0.6, -phase, 2, power * 0.7, ICE, enemies, bubbles)
	if field_left > 0:
		field_left = maxf(0, field_left - delta)
		_ring(20, field_center, FIELD_RADIUS, -_clock * 4.0, 3, 0.75, GOLD, enemies, bubbles)
	if _pulling and radius <= MIN_RADIUS:
		_pulling = false
		_burst_left = 0.25
		Sfx.play("hit", -9.0)
		for e in enemies:
			if e.hp > 0 and global_position.distance_to(e._col.global_position) <= 110 + e._hit_radius:
				var burst := RunState.light_damage()
				var crit := RunState.crit_chance > 0 and randf() < RunState.crit_chance
				if crit:
					burst = roundi(burst * 1.75)
				if e.take_damage_ex(burst, 1.0, RunState.Source.HERO, "", false, int(crit)):
					if RunState.has_relic("void_spores"):
						e.add_void_stack(1)
					_split_prism(e.get_instance_id(), e._col.global_position, global_position.direction_to(e._col.global_position), burst)
	if RunState.has_aspect("wand_echo"):
		_echo_angle += angle
		if _echo_angle >= TAU * 2:
			_echo_angle = fmod(_echo_angle, TAU * 2)
			if _echo_hit:
				for i in 8:
					_launch(global_position, Vector2.from_angle(phase + TAU * i / 8), RunState.light_damage() * 0.6, false)
			_echo_hit = false


# 每条轨道预留十个球位。只计算球体在两帧间扫过的线段，环内区域不造成伤害。
func _ring(base: int, center: Vector2, r: float, angle: float, count: int, power: float, tint: Color, enemies: Array, bubbles: Array) -> void:
	for i in count:
		var slot := base + i
		var radial := Vector2.from_angle(angle + TAU * i / count)
		var point := center + radial * r
		var prev: Vector2 = _previous.get(slot, point)
		_previous[slot] = point
		_orbs.append({"point": point, "color": tint, "radial": radial, "reverse": base in [10, 20, 30], "radius": r, "main": base == 0})
		if not _hit_until.has(slot):
			_hit_until[slot] = {}
		var hits: Dictionary = _hit_until[slot]
		for e in enemies:
			var id := int(e.get_instance_id())
			if e.hp <= 0 or hits.get(id, 0.0) > _clock:
				continue
			var target: Vector2 = e._col.global_position
			var near := Geometry2D.get_closest_point_to_segment(target, prev, point)
			if near.distance_to(target) > e._hit_radius + (MAIN_ORB_RADIUS if base == 0 else 12.0):
				continue
			var damage := maxi(1, roundi(RunState.light_damage() * power))
			# 固定补偿仅用于主环直击，避免随回流倍率、分裂与额外轨道重复放大。
			var contact := damage + (RunState.RelicDB.ORBIT_CONTACT_BONUS if base == 0 else 0)
			var crit := RunState.crit_chance > 0 and randf() < RunState.crit_chance
			if not e.take_damage_ex(roundi(contact * 1.75) if crit else contact, 0.8, RunState.Source.HERO, "", base >= 20, int(crit)):
				continue
			hits[id] = _clock + 0.35
			if RunState.has_relic("void_spores"):
				e.add_void_stack(1)
			if base < 20:
				_proc_attack(slot, id, point, radial, damage)
			else:
				_split_prism(id, point, radial, contact)
		for bubble in bubbles:
			var pos: Vector2 = bubble.global_position
			if Geometry2D.get_closest_point_to_segment(pos, prev, point).distance_to(pos) <= 34:
				bubble.trigger_detonate(true)


func _split_prism(id: int, point: Vector2, radial: Vector2, damage: int) -> void:
	if RunState.has_relic("gold_prism"):
		RunState.record_trigger("gold_prism")
		for a in [-0.52, 0.52]:
			_launch(point, radial.rotated(a), damage * 0.45, false, false, id, "gold_prism")


func _proc_attack(slot: int, id: int, point: Vector2, radial: Vector2, damage: int) -> void:
	_echo_hit = true
	if RunState.has_aspect("wand_overdrive"):
		hero._on_wand_hit()
	_split_prism(id, point, radial, damage)
	if RunState.has_resonance("gold", 4):
		_launch(point, radial, damage * 0.5, false, true, id)
	if RunState.has_aspect("wand_split_homing") and _split_until.get(slot, 0.0) <= _clock:
		_split_until[slot] = _clock + 0.5
		for a in [-0.68, 0.68]:
			_launch(point, radial.rotated(a), damage * 0.55, false, true, id)


func _draw() -> void:
	if stance == "orbit":
		var c := GOLD if _charged or _pulling else JADE
		draw_arc(Vector2.ZERO, radius, 0, TAU, 112, Color(c, 0.19), 1.2, true)
		if _burst_left > 0:
			draw_arc(Vector2.ZERO, 110 * (1 - _burst_left / 0.25), 0, TAU, 80, Color(GOLD, _burst_left * 3), 5, true)
		if field_left > 0:
			var origin := to_local(field_center)
			var alpha := minf(1.0, field_left * 3)
			draw_circle(origin, FIELD_RADIUS, Color(JADE, 0.055 * alpha))
			for r in [FIELD_RADIUS - 9, FIELD_RADIUS]:
				draw_arc(origin, r, 0, TAU, 96, Color(GOLD, 0.46 * alpha), 1.4, true)
			# 六瓣叶纹留在地面，金色灵球沿外缘扫过。
			for i in 6:
				var axis := i * TAU / 6 + _clock * 0.15
				var stem := Vector2.from_angle(axis)
				for side in [-1.0, 1.0]:
					var pivot: Vector2 = origin + stem * 52 + stem.orthogonal() * side * 43
					var start: float = axis + PI * 0.5 * side
					draw_arc(pivot, 64, start - 0.84, start + 0.84, 24, Color(GOLD, alpha * 0.32), 1.2, true)
			for i in 12:
				var v := Vector2.from_angle(i * TAU / 12 + _clock * 0.15)
				var t := v.orthogonal() * 4
				var p := origin + v * (FIELD_RADIUS - 4)
				draw_colored_polygon(PackedVector2Array([p - v * 10, p + t, p + v * 10, p - t]), Color(GOLD, alpha * 0.8))
	for orb in _orbs:
		var p := to_local(orb.point)
		var c: Color = orb.color
		var v: Vector2 = orb.radial
		var r: float = orb.radius
		var center := p - v * r
		var turn := 1.0 if orb.reverse else -1.0
		var trail := minf(0.78, 76 / r)
		for i in 10:
			var fade := 1.0 - i / 10.0
			var a := v.angle() + turn * trail * i / 10.0
			var b := a + turn * trail / 10.0
			draw_line(center + Vector2.from_angle(a) * r, center + Vector2.from_angle(b) * r, Color(c, 0.62 * fade), 1 + 6 * fade, true)
		draw_circle(p, MAIN_ORB_RADIUS if orb.main else 16.0, Color(c, 0.14))
		draw_circle(p, 10, Color(c, 0.45))
		draw_circle(p, 6, c)
		draw_circle(p, 3.5, Color(1, 1, 0.9))
