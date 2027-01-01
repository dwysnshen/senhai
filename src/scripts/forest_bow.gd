extends Node2D
## 灵鹰契约。只由 Hero 在可操作时推进，伤害回调按房间代次隔离。
const PROJECTILE := preload("res://scenes/projectile.tscn")
const JADE := Color("38f5b8")
const MOON := Color("e8f3ff")
const GOLD := Color("ffda88")
const RANGE := 550.0
const RAIN_RADIUS := 94.0
enum Flight { FOLLOW, DIVE, COMMAND, RETURN }

@onready var hero := get_parent() as Node2D
var stance := ""
var flight := Flight.FOLLOW
var bird := Vector2.ZERO
var moon := Vector2.ZERO
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _flight_time := 0.0
var _clock := 0.0
var _aim := Vector2.RIGHT
var _facing := 1.0
var _generation := 0
var _round := 0
var _prey: Node2D
var _focus: Node2D
var _focus_until := 0.0
var _streak := 0
var _cool := 0.0
var _moon_cd := 0.0
var _haste := 0.0
var _lock := 0.0
var _pulses := 0
var _command_hit := false
var _marks := {}
var _combo := []
var _follow_cd := 0.0
var _trails := []
var rain_left := 0.0
var _rain_center := Vector2.ZERO
var _rain_cd := 0.0
var _radius := RAIN_RADIUS
var _extended := false
var _ticks := 0
var _rain_timer := 0.0
var energy := 0
var awake := 0.0


func _ready() -> void:
	z_index = 4


func reset() -> void:
	_generation += 1
	stance = ""
	flight = Flight.FOLLOW
	_prey = null
	_focus = null
	_round = 0
	_streak = 0
	_cool = 0.0
	_moon_cd = 0.0
	_haste = 0.0
	_lock = 0.0
	_follow_cd = 0.0
	_marks.clear()
	_combo.clear()
	_trails.clear()
	rain_left = 0.0
	_rain_cd = 0.0
	energy = 0
	awake = 0
	queue_redraw()


func gain(points: int) -> void:
	if awake > 0 or not RunState.has_aspect("bow_awaken"):
		return
	energy += points
	if energy >= 100:
		energy = 0
		awake = 6.0
		Sfx.play("bow_release", -4)


func charge_time() -> float:
	var seconds := 0.38 if RunState.has_aspect("bow_star_pierce") else 0.48
	return seconds * (0.70 if awake > 0 else 1.0) * (0.8 if _lock > 0 else 1.0) / RunState.fire_rate_mult


func attack_damage() -> float:
	return RunState.light_damage() * {"default": 0.82, "falcon": 0.85, "tamer": 0.50}[RunState.bow_stance]


func _in_window(held: float) -> bool:
	return held >= charge_time() and held <= charge_time() + (0.32 if awake > 0 else 0.18)


func begin_volley(rapid: bool, held: float) -> Dictionary:
	_round += 1
	var perfect := RunState.bow_stance == "default" and (_round % 4 == 0 if rapid else _in_window(held))
	if perfect:
		hero._shoot_cd *= 0.75
		Sfx.play("bow_release", -6)
	# 每轮只积一次能量、发一次指令。贯星箭单独判定，不受边箭先命中影响。
	return {"perfect": perfect, "full": held >= charge_time() or perfect, "strong": _round % 4 == 0,
		"rapid": rapid, "spent": false, "star_used": false, "hits": {}, "generation": _generation}


# 偶数支箭保留正中瞄准线，额外的边箭逐轮交替换侧。
func arrow_offset(index: int, count: int, spread: float) -> float:
	var sign_x := -1 if count % 2 == 0 and _round % 2 == 0 else 1
	return (index - floori(count * 0.5)) * spread * sign_x


func prepare_arrow(arrow: Area2D, volley: Dictionary) -> void:
	if volley.perfect:
		arrow.damage = roundi(arrow.damage * 1.5)
		arrow.bullet_color = GOLD
	arrow.bounce_left = 1 if RunState.has_resonance("gold", 4) else 0
	arrow.hit_multiplier = _weakness.bind(volley)
	arrow.arrow_hit.connect(_on_arrow_hit.bind(volley, arrow.is_star_arrow, arrow.direction))


func _alive(enemy) -> bool:
	return is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.hp > 0


func _marked(enemy: Node2D) -> bool:
	return _marks.has(enemy) and _marks[enemy].until > _clock


func _weakness(enemy: Node2D, volley: Dictionary) -> float:
	if volley.generation == _generation and _marked(enemy):
		if stance == "falcon":
			return 1.20
		if stance == "default" and volley.full:
			return 1.35
	return 1.0


func _on_arrow_hit(enemy: Node2D, v: Dictionary, star: bool, dir: Vector2) -> void:
	if v.generation != _generation or RunState.selected_weapon != "forest_bow":
		return
	var pos: Vector2 = enemy._col.global_position
	var marked := _marked(enemy)
	if not v.spent:
		v.spent = true
		gain(18 if v.perfect else (12 if v.full else 5))
		_storm(pos)
		_streak = mini(5, _streak + 1) if enemy == _focus and _focus_until > _clock else 1
		_focus = enemy
		_focus_until = _clock + 2.0
		if stance == "falcon" and (marked or v.rapid):
			_cool = maxf(0, _cool - (0.16 if v.rapid else 0.11))
		if stance == "tamer" and v.strong and RunState.has_aspect("bow_star_pierce"):
			_sweep(pos, dir)
		if awake > 0 and stance == "falcon" and _follow_cd <= 0 and _alive(enemy):
			_follow_cd = 0.45
			_feather(bird, enemy, 0.55, JADE)
	if not v.hits.has(enemy):
		v.hits[enemy] = true
		_alternate(enemy, false, v.perfect)
		if stance == "default" and v.hits.size() > 1 and rain_left > 0:
			_radius = 140
	if star and not v.star_used:
		v.star_used = true
		if stance == "falcon":
			_sweep(pos, dir)
	if star and marked:
		_blast(pos, 112 if v.perfect else 74, 0.55)


func _alternate(enemy: Node2D, eagle: bool, perfect := false) -> void:
	if not _alive(enemy):
		return
	if not _marks.has(enemy):
		_marks[enemy] = {"until": 0.0, "last": -1, "count": 0, "expires": 0.0, "void_at": 0.0}
	var m: Dictionary = _marks[enemy]
	if eagle:
		m.until = _clock + 4.0
	if not RunState.has_aspect("bow_hunt"):
		return
	if m.last != -1 and m.last != int(eagle):
		m.count += 1
	if perfect:
		m.count += 1
	m.last = int(eagle)
	m.expires = _clock + 4.0
	if m.count >= 3:
		m.count = 0
		_combo.append({"enemy": enemy, "left": 0.18, "start": hero.hurt_center(), "bird": bird})


func _advance_combos(delta: float) -> void:
	for c in _combo.duplicate():
		c.left -= delta
		if c.left > 0 and _alive(c.enemy):
			continue
		_combo.erase(c)
		if not _alive(c.enemy):
			continue
		_damage(c.enemy, 1.5, true)
		if _alive(c.enemy):
			_damage(c.enemy, 1.5, true)
		if stance == "falcon":
			_cool = 0
		elif stance == "tamer":
			_haste = 1.6
		Sfx.play("bow_release", -7)


func _pick(origin: Vector2, avoid = null, radius := RANGE) -> Node2D:
	var best: Node2D
	var score := -INF
	for e in get_tree().get_nodes_in_group("enemy"):
		if not _alive(e) or e._spawn_left > 0:
			continue
		var d := origin.distance_to(e._col.global_position)
		if d > radius:
			continue
		var value := -d
		if stance == "default":
			value += (5000 if e.is_boss else 0) + minf(3000, e.max_hp * 3)
		elif e == _focus and _focus_until > _clock:
			value += 5000
		if e == avoid:
			value -= 10000
		if value > score:
			best = e
			score = value
	return best


func _power() -> float:
	return {"default": 1.60, "falcon": 1.5, "tamer": 1.8}[stance]


func _interval() -> float:
	return 0.72 if stance == "tamer" else 1.2


func _perch() -> Vector2:
	return global_position + Vector2(-54 * _facing, -115 + sin(_clock * 3.8) * 5)


func _damage(e: Node2D, mult: float, shadow := false, source: int = RunState.Source.EFFECT, special := false) -> bool:
	var crit := RunState.crit_chance > 0 and randf() < RunState.crit_chance
	var amount := maxi(1, roundi(RunState.light_damage() * mult * (1.75 if crit else 1.0)))
	var gen := _generation
	if not e.take_damage_ex(amount, 0.65, source, "", special, int(crit)) or gen != _generation:
		return false
	if shadow and RunState.has_relic("void_spores") and _alive(e):
		e.add_void_stack(1)
	return gen == _generation


func _blast(pos: Vector2, radius: float, mult: float, skip = null, shadow := false, source: int = RunState.Source.EFFECT, special := false) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e != skip and _alive(e) and pos.distance_to(e._col.global_position) <= radius + e._hit_radius:
			_damage(e, mult, shadow, source, special)


func _sweep(pos: Vector2, dir: Vector2) -> void:
	var start := pos - dir * 220
	var end := pos + dir * 340
	_trails.append({"a": start, "b": end, "left": 0.24})
	for e in get_tree().get_nodes_in_group("enemy"):
		if _alive(e):
			var p: Vector2 = e._col.global_position
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, start, end)) <= 30 + e._hit_radius:
				_damage(e, 0.75)


func _feather(origin: Vector2, target: Node2D, mult: float, tint: Color, direct := false, offset := 0.0, skill := false, source: int = RunState.Source.EAGLE) -> void:
	var p := PROJECTILE.instantiate()
	p.global_position = origin
	p.direction = origin.direction_to(target._col.global_position).rotated(offset)
	p.speed = 740.0 * (1.12 if RunState.has_relic("dewdrop") else 1.0)
	p.bounds = hero.move_bounds
	p.bounce_left = 1 if RunState.has_resonance("gold", 4) else 0
	p.locked_target = target
	p.homing_strength = 10.0
	p.is_feather = true
	p.damage_source = RunState.Source.MOON if direct else source
	p.is_skill = skill
	p.damage = maxi(1, roundi(RunState.light_damage() * mult))
	p.bullet_color = tint
	p.knockback_mult = 0.38
	p.can_split = RunState.has_relic("gold_prism")
	p.applies_void = RunState.has_relic("void_spores")
	if direct:
		p.arrow_hit.connect(_moon_hit.bind(_generation, mult, skill))
	# 觉醒追击可能从 Area2D 的命中回调发起，等待物理查询结束。
	if Engine.is_in_physics_frame():
		_add_feather.call_deferred(p, _generation)
	else:
		_add_feather(p, _generation)


func _add_feather(p: Area2D, gen: int) -> void:
	if gen == _generation:
		get_tree().current_scene.add_child(p)
	else:
		p.queue_free()


func _moon_hit(e: Node2D, gen: int, mult: float, special := false) -> void:
	if gen != _generation:
		return
	_eagle_hit(e)
	_blast(e._col.global_position, 74, mult * 0.35, e, false, RunState.Source.MOON, special)


func _eagle_hit(e: Node2D) -> void:
	gain(5)
	_storm(e._col.global_position)
	_alternate(e, true)
	if awake > 0 and stance == "falcon" and _follow_cd <= 0 and _alive(e):
		_follow_cd = 0.45
		_feather(hero.hurt_center(), e, 0.55, GOLD, false, 0.0, false, RunState.Source.HERO)


func _extras(origin: Vector2, target: Node2D, power: float, tint: Color, source: int = RunState.Source.EAGLE) -> void:
	for i in RunState.extra_projectiles:
		_feather(origin, target, power * 0.4, tint, false, 0.35, false, source)
	if awake > 0:
		for side in [-1, 1]:
			_feather(origin, target, power * 0.3, GOLD, false, side * 0.65, false, source)


func _dive(e: Node2D) -> void:
	var power := _power()
	var pos: Vector2 = e._col.global_position
	if not _damage(e, power, true, RunState.Source.EAGLE):
		return
	_eagle_hit(e)
	_extras(pos - _from.direction_to(pos) * 42, e, power, JADE)
	if RunState.has_relic("gold_prism"):
		RunState.record_trigger("gold_prism")
		for side in [-1, 1]:
			var spike := PROJECTILE.instantiate()
			spike.damage_source = RunState.Source.EAGLE
			spike.effect_id = "gold_prism"
			spike.direction = _from.direction_to(pos).rotated(side * 0.52)
			spike.global_position = pos + spike.direction * 10
			spike._hit_ids.append(e.get_instance_id())
			spike.damage = maxi(3, roundi(RunState.light_damage() * power * 0.45))
			spike.life = 0.55
			spike.bullet_color = GOLD
			spike.applies_void = RunState.has_relic("duo_gold_void")
			get_tree().current_scene.add_child(spike)
	if stance == "tamer" and awake > 0:
		_blast(pos, 100, power, e, false, RunState.Source.EAGLE)
	Sfx.play("hit", -12)

func command(point: Vector2) -> void:
	flight = Flight.COMMAND
	_flight_time = 0
	_pulses = 0
	_command_hit = false
	_prey = null
	_from = bird
	_to = hero.hurt_center() + (point - hero.hurt_center()).limit_length(720)
	Sfx.play("dash", -6)


func _return_home() -> void:
	_from = bird
	flight = Flight.RETURN
	_flight_time = 0
	_prey = null


func _pulse() -> void:
	var radius := 145.0
	var mult := 0.4
	if stance == "default":
		_lock = 2.5
		radius = 180
		mult = 1.0
	elif stance == "tamer":
		radius = 165 if _pulses == 3 else 110
		mult = 2.0 if _pulses == 3 else 1.1
	elif rain_left > 0 and not _extended and _rain_center.distance_to(_to) <= _radius + radius:
		_extended = true
		rain_left += 0.6
	for e in get_tree().get_nodes_in_group("enemy"):
		if not _alive(e) or _to.distance_to(e._col.global_position) > radius + e._hit_radius:
			continue
		var allow: bool = not _marks.has(e) or _clock >= _marks[e].void_at
		if not _damage(e, mult, allow, RunState.Source.EAGLE, true):
			continue
		if not _command_hit:
			_command_hit = true
			gain(5)
		if _alive(e):
			_alternate(e, true)
			if allow:
				_marks[e].void_at = _clock + 0.48
			_storm(e._col.global_position)
	if RunState.has_aspect("bow_twin") and (stance != "falcon" or _pulses % 2 == 1):
		var target := _pick(_to, null, radius + 50)
		if target:
			_feather(moon, target, mult * (1.2 if stance == "falcon" else 0.6), MOON, true, 0.0, true)


func _detonate_along(old: Vector2) -> void:
	for bubble in get_tree().get_nodes_in_group("water_bubble"):
		var p: Vector2 = bubble.global_position
		if Geometry2D.get_closest_point_to_segment(p, old, bird).distance_to(p) <= 34:
			bubble.trigger_detonate(true)


func _command_flight() -> void:
	var old := bird
	var t := _flight_time
	if t < 0.2:
		bird = _from.lerp(_to, t / 0.2)
	elif stance == "falcon":
		bird = _to + Vector2.from_angle((t - 0.2) * TAU * 2) * 95
	elif stance == "tamer":
		var phase := fmod(t - 0.2, 0.36) / 0.36
		bird = _to + Vector2(sin(phase * TAU) * 115, -sin(phase * PI) * 130)
	else:
		bird = _to
	_detonate_along(old)
	var total := 8 if stance == "falcon" else (3 if stance == "tamer" else 1)
	var interval := 0.25 if stance == "falcon" else 0.36
	while _pulses < total and t >= 0.2 + _pulses * interval:
		_pulses += 1
		_pulse()
	if t >= (2.2 if stance == "falcon" else (0.98 if stance == "tamer" else 0.32)):
		_return_home()


func _fly(delta: float) -> void:
	var rate := RunState.fire_rate_mult * (1.6 if awake > 0 else 1.0)
	if stance == "tamer":
		if _focus_until > _clock and _alive(_focus):
			rate *= 1.0 + _streak * (0.09 if RunState.has_aspect("bow_rapid_volley") else 0.05)
		if _haste > 0:
			rate *= 1.5
	_cool -= delta * rate
	_moon_cd -= delta * rate
	_flight_time += delta
	if flight in [Flight.FOLLOW, Flight.RETURN] and _cool <= 0:
		_prey = _pick(hero.hurt_center())
		if _prey:
			_from = bird
			flight = Flight.DIVE
			_flight_time = 0
			_cool = _interval()
		else:
			_cool = 0.10
	if RunState.has_aspect("bow_twin"):
		moon = moon.lerp(global_position + Vector2(65 * _facing, -107 + sin(_clock * 4) * 6), 1.0 - exp(-10 * delta))
		if _moon_cd <= 0:
			var avoid := _prey if _alive(_prey) else _pick(hero.hurt_center())
			var target := _pick(hero.hurt_center(), avoid)
			if target:
				_moon_cd = _interval()
				_feather(moon, target, _power() * 0.6, MOON, true)
				_extras(moon, target, _power() * 0.6, MOON, RunState.Source.MOON)
			else:
				_moon_cd = 0.1
	match flight:
		Flight.FOLLOW:
			bird = bird.lerp(_perch(), 1.0 - exp(-10 * delta))
		Flight.DIVE:
			if not _alive(_prey):
				_return_home()
				_cool = 0.1
				return
			var t := minf(1, _flight_time / 0.22)
			var old := bird
			bird = _from.lerp(_prey._col.global_position, t) + Vector2.UP * sin(t * PI) * 56
			_detonate_along(old)
			if t >= 1:
				_dive(_prey)
				_return_home()
		Flight.COMMAND:
			_command_flight()
		Flight.RETURN:
			var t := minf(1, _flight_time / 0.32)
			bird = _from.lerp(_perch(), t) + Vector2.UP * sin(t * PI) * 74
			if t >= 1:
				flight = Flight.FOLLOW


func _storm(pos: Vector2) -> void:
	if not RunState.has_aspect("bow_rain") or _rain_cd > 0:
		return
	_rain_center = pos
	_rain_cd = 2.5
	rain_left = 1.5
	_ticks = 0
	_extended = false
	_radius = RAIN_RADIUS
	_rain_timer = 0


func advance(delta: float, aim: Vector2) -> void:
	_clock += delta
	_aim = aim
	if absf(aim.x) > 0.05:
		_facing = signf(aim.x)
	if stance == "":
		stance = RunState.bow_stance
		bird = _perch()
		moon = global_position + Vector2(65 * _facing, -107)
	awake = maxf(0, awake - delta)
	_lock = maxf(0, _lock - delta)
	_haste = maxf(0, _haste - delta)
	_follow_cd = maxf(0, _follow_cd - delta)
	_rain_cd = maxf(0, _rain_cd - delta)
	for e in _marks.keys():
		if not _alive(e) or maxf(_marks[e].until, _marks[e].expires) <= _clock:
			_marks.erase(e)
	for line in _trails.duplicate():
		line.left -= delta
		if line.left <= 0:
			_trails.erase(line)
	_advance_combos(delta)
	_fly(delta)
	if rain_left > 0:
		if stance == "tamer":
			var target := _pick(_rain_center, null, 275)
			if target:
				_rain_center = _rain_center.move_toward(target._col.global_position, 95 * delta)
		_rain_timer += minf(delta, rain_left)
		rain_left = maxf(0, rain_left - delta)
		while _rain_timer >= 0.29999:
			_rain_timer -= 0.3
			_ticks += 1
			_blast(_rain_center, _radius, 0.4, null, _ticks % 2 == 1)
	queue_redraw()


func _ring(center: Vector2, radius: float, tint: Color) -> void:
	var c := to_local(center)
	draw_circle(c, radius, Color(tint, 0.07))
	draw_arc(c, radius, 0, TAU, 64, Color(tint, 0.5), 1.5, true)
	for i in 8:
		var angle := _clock * 6 + i * PI / 4
		var r := radius * (0.68 if i % 2 else 0.95)
		draw_arc(c, r, angle - 0.6, angle, 12, Color(tint, 0.72), 3, true)
		draw_circle(c + Vector2.from_angle(angle) * r, 3, GOLD)


func _draw() -> void:
	if stance == "":
		return
	if hero._bow_charging:
		var progress := clampf(hero._bow_charge / charge_time(), 0, 1)
		var perfect := _in_window(hero._bow_charge)
		var tip := Vector2(0, -38) + _aim * 46
		draw_arc(tip, 11, -PI/2, -PI/2 + TAU * progress, 40, GOLD if perfect else JADE, 3, true)
		if perfect:
			draw_circle(tip, 15, Color(GOLD, 0.32))
			draw_circle(tip, 5, GOLD)
	if RunState.has_aspect("bow_awaken"):
		draw_rect(Rect2(-33, -104, 66, 7), Color("122735"))
		draw_rect(Rect2(-31, -102, 62 * (awake / 6 if awake > 0 else energy / 100.0), 3), GOLD if awake > 0 else JADE)
	for e in _marks:
		if not _alive(e):
			continue
		var p: Vector2 = to_local(e.global_position) + Vector2.UP * (e._height + 9)
		if _marked(e):
			draw_polyline(PackedVector2Array([p+Vector2(-13,-6), p, p+Vector2(13,-6)]), JADE, 3, true)
			draw_circle(p, 3, GOLD)
		if _marks[e].count > 0:
			for i in 3:
				var f := p + Vector2((i - 1) * 9, -14)
				draw_line(f, f + Vector2(4,-7), GOLD if i < _marks[e].count else Color("234450"), 4, true)
	for c in _combo:
		if _alive(c.enemy):
			for start in [c.start, c.bird]:
				var dir: Vector2 = start.direction_to(c.enemy._col.global_position)
				var p := to_local(start.lerp(c.enemy._col.global_position, 1 - c.left / 0.18))
				draw_line(p - dir * 64, p, GOLD if start == c.start else JADE, 5, true)
				if start == c.bird:
					_draw_falcon(p, dir, true, JADE)
	for line in _trails:
		_draw_falcon(to_local(line.a.lerp(line.b, 1 - line.left / 0.24)), line.a.direction_to(line.b), true, JADE)
	if rain_left > 0:
		_ring(_rain_center, _radius, JADE)
	if flight == Flight.COMMAND:
		_ring(_to, 145 if stance == "falcon" else (180 if stance == "default" else (165 if _pulses == 3 else 110)), GOLD)
	var facing := Vector2(_facing, 0)
	var dir := facing
	if flight == Flight.DIVE and _alive(_prey):
		dir = bird.direction_to(_prey._col.global_position)
	elif flight == Flight.COMMAND:
		dir = bird.direction_to(_to)
	elif flight == Flight.RETURN:
		dir = bird.direction_to(_perch())
	_draw_falcon(to_local(bird), dir, flight in [Flight.DIVE, Flight.COMMAND], JADE)
	if RunState.has_aspect("bow_twin"):
		_draw_falcon(to_local(moon), facing, false, MOON)


func _draw_falcon(p: Vector2, dir: Vector2, attacking: bool, tint: Color) -> void:
	var scale_factor := (1.2 if attacking else 1.0) * (1.35 if awake > 0 else 1.0)
	if stance == "tamer":
		scale_factor *= 1.15
	var shade := Color("688bc4") if tint == MOON else Color("096861")
	if awake > 0:
		draw_circle(p, 38, Color(GOLD, 0.16))
		draw_line(p - dir * 88, p, Color(GOLD, 0.6), 4, true)
	draw_set_transform(p, dir.angle(), Vector2(scale_factor, scale_factor))
	draw_circle(Vector2.ZERO, 24, Color(tint, 0.08))
	if attacking:
		for y in [-8, 0, 8]:
			draw_line(Vector2(-110, y), Vector2(-6, y), Color(tint, 0.4), 3, true)
	# 展翼时分层铺开初级飞羽，俯冲时收翼。
	var spread := 0.65 if attacking else 0.94 + sin(_clock * 10) * 0.19
	for side in [-1, 1]:
		draw_set_transform(p, dir.angle(), Vector2(scale_factor, side * spread * scale_factor))
		var wrist := Vector2(7, 19)
		draw_colored_polygon(PackedVector2Array([Vector2(-9, 1), Vector2(6, 1), wrist, Vector2(-7, 23)]), shade)
		for i in range(5, -1, -1):
			var root := wrist + Vector2(-i * 2.4, -i * 1.9)
			var tip := Vector2(-5 - i * 4.3, 44 - i * 5.3)
			var mid := root.lerp(tip, 0.42)
			var normal := root.direction_to(tip).orthogonal()
			draw_colored_polygon(PackedVector2Array([root, mid + normal * 5, tip, mid - normal * 4]), tint.lerp(shade, i * 0.16))
			draw_line(root, tip, Color(0.84, 1, 0.85, 0.62), 1, true)
		draw_polyline(PackedVector2Array([Vector2(4, 3), wrist, Vector2(-5, 44)]), GOLD, 1.4, true)
	draw_set_transform(p, dir.angle(), Vector2(scale_factor, scale_factor))
	draw_colored_polygon(PackedVector2Array([Vector2(10, 0), Vector2(-29, -8), Vector2(-24, 0), Vector2(-29, 8)]), shade)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(4, -7), Vector2(16, 0), Vector2(4, 7)]), tint)
	draw_circle(Vector2(10, 0), 6, Color("edffdc"))
	draw_colored_polygon(PackedVector2Array([Vector2(14, -3), Vector2(22, 0), Vector2(14, 3)]), GOLD)
	for y in [-2, 2]:
		draw_circle(Vector2(12, y), 1.25, Color("103b44"))
	draw_set_transform(Vector2.ZERO)
