extends Area2D
## 光弹：支持穿透、墙壁弹射、微追踪、命中分裂、蚀影叠加与暴击效果。

signal enemy_damaged
signal arrow_hit(target: Node2D)

const BURST_SCRIPT := preload("res://scripts/death_burst.gd")

var direction := Vector2.RIGHT
var speed := 480.0
var damage := 10
var effect_id := ""
var damage_source: int = RunState.Source.HERO
var life := 1.4
var pierce_left := 0
var bounce_left := 0
var homing_strength := 0.0
var knockback_mult := 1.0
var can_split := false
var split_homing := false
var applies_void := false
var void_stacks_on_hit := 1
var is_skill := false
var is_crescent := false
var force_crit := false
var is_arrow := false
var is_star_arrow := false
var is_feather := false
var locked_target: Node2D
var hit_multiplier: Callable
var bullet_color := Color(0.498, 0.890, 0.878)
var bullet_radius := 5.6
var bounds := Rect2()
var return_owner: Node2D
var _returning := false
var _turn_delay := -1.0

var _used := false
var _hit_ids: Array[int] = []


func _ready() -> void:
	add_to_group("player_bullet")
	body_entered.connect(_on_hit)
	area_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	if _used:
		return

	if _returning:
		if not is_instance_valid(return_owner):
			queue_free()
			return
		var target_pos := return_owner.global_position + Vector2(0, -34)
		if global_position.distance_to(target_pos) <= speed * delta + 12.0:
			queue_free()
			return
		direction = global_position.direction_to(target_pos)
	elif is_instance_valid(return_owner):
		if _turn_delay >= 0.0:
			_turn_delay = maxf(0.0, _turn_delay - delta)
		if _turn_delay == 0.0 or life <= delta or (bounds.has_area() and not bounds.grow(48).has_point(position)):
			_turn_back()
	elif homing_strength > 0.0:
		var target := locked_target if is_instance_valid(locked_target) and not locked_target.is_queued_for_deletion() else _find_nearest_enemy(360.0)
		if target:
			var center: Vector2 = target._col.global_position if is_feather else target.global_position + Vector2(0, -32)
			var want := global_position.direction_to(center)
			direction = direction.lerp(want, clampf(homing_strength * delta, 0.0, 1.0)).normalized()

	position += direction * speed * delta

	if bounds.size.x > 0.0 and bounce_left > 0:
		var bounced := false
		if position.x <= bounds.position.x and direction.x < 0.0:
			direction.x = -direction.x
			position.x = bounds.position.x + 2.0
			bounced = true
		elif position.x >= bounds.end.x and direction.x > 0.0:
			direction.x = -direction.x
			position.x = bounds.end.x - 2.0
			bounced = true
		if position.y <= bounds.position.y and direction.y < 0.0:
			direction.y = -direction.y
			position.y = bounds.position.y + 2.0
			bounced = true
		elif position.y >= bounds.end.y and direction.y > 0.0:
			direction.y = -direction.y
			position.y = bounds.end.y - 2.0
			bounced = true
		if bounced:
			bounce_left -= 1

	# 检测穿过灵泉水泡触发引爆
	for wb in get_tree().get_nodes_in_group("water_bubble"):
		if is_instance_valid(wb) and wb.has_method("trigger_detonate"):
			if global_position.distance_to((wb as Node2D).global_position) <= 34.0:
				wb.trigger_detonate(true)

	life -= delta
	if life <= 0.0:
		queue_free()


func _turn_back() -> void:
	_returning = true
	damage = maxi(1, roundi(damage * 0.65))
	can_split = false
	split_homing = false
	bounce_left = 0
	pierce_left = 99
	life = 2.0
	speed *= 1.25
	bullet_color = Color(0.98, 0.82, 0.42)
	queue_redraw()
	_hit_ids.clear()
	direction = global_position.direction_to(return_owner.global_position + Vector2(0, -34))
	# 在大体型目标内部折返时不会再次收到 area_entered。
	for area in get_overlapping_areas():
		_on_hit(area)


func _find_nearest_enemy(max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_d := max_dist
	for e in get_tree().get_nodes_in_group("enemy"):
		var en := e as Node2D
		if not en or not is_instance_valid(en):
			continue
		var iid := en.get_instance_id()
		if _hit_ids.has(iid):
			continue
		var d := global_position.distance_to(en.global_position)
		if d < best_d:
			best_d = d
			best = en
	return best


func _draw() -> void:
	if is_feather:
		draw_set_transform(Vector2.ZERO, direction.angle(), Vector2.ONE)
		draw_line(Vector2(-42, 0), Vector2(7, 0), Color(bullet_color, 0.32), 5, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-18,-6), Vector2(4,-4), Vector2(14,0), Vector2(-8,4)]), bullet_color)
		draw_line(Vector2(-18, -3), Vector2(14, 0), Color.WHITE, 1.5, true)
		return
	if is_crescent:
		var tex := _get_crescent_tex()
		if tex:
			var ang := direction.angle()
			var sz := bullet_radius * 6.4
			draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
			var tint := Color(lerpf(1.0, bullet_color.r, 0.35), lerpf(1.0, bullet_color.g, 0.35), lerpf(1.0, bullet_color.b, 0.35), 0.98)
			draw_texture_rect(tex, Rect2(-sz * 0.52, -sz * 0.50, sz, sz), false, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		var ang := direction.angle()
		var r := bullet_radius * 2.2
		draw_arc(Vector2.ZERO, r, ang - 0.95, ang + 0.95, 16, Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.34), bullet_radius * 1.35, true)
		draw_arc(Vector2.ZERO, r * 1.02, ang - 0.82, ang + 0.82, 16, Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.90), bullet_radius * 0.68, true)
		draw_arc(Vector2.ZERO, r * 1.04, ang - 0.66, ang + 0.66, 14, Color(0.96, 1.0, 1.0, 0.98), bullet_radius * 0.30, true)
		return
	if is_arrow:
		var ang := direction.angle()
		var fwd := Vector2.RIGHT.rotated(ang)
		var side := Vector2(-fwd.y, fwd.x)
		var len_front := (bullet_radius * 2.8) if is_star_arrow else (bullet_radius * 2.2)
		var len_back := (bullet_radius * 3.4) if is_star_arrow else (bullet_radius * 2.5)
		var head_w := (bullet_radius * 1.15) if is_star_arrow else (bullet_radius * 0.85)
		var tail_pos := -fwd * len_back
		var tip_pos := fwd * len_front
		# 尾迹光晕
		draw_line(tail_pos - fwd * 12.0, tip_pos, Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.24), head_w * 1.7, true)
		# 箭杆
		draw_line(tail_pos, fwd * (len_front * 0.55), Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.92), 3.4 if is_star_arrow else 2.4, true)
		draw_line(tail_pos, fwd * (len_front * 0.55), Color(0.95, 1.0, 1.0, 0.95), 1.4, true)
		# 箭尾羽翼
		draw_line(tail_pos + fwd * 4.0, tail_pos - fwd * 5.0 + side * (head_w * 0.95), Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.90), 2.2, true)
		draw_line(tail_pos + fwd * 4.0, tail_pos - fwd * 5.0 - side * (head_w * 0.95), Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.90), 2.2, true)
		# 锐利箭头
		var base_c := fwd * (len_front * 0.35)
		var pts := PackedVector2Array([tip_pos, base_c + side * head_w, fwd * (len_front * 0.55), base_c - side * head_w])
		draw_colored_polygon(pts, Color(0.95, 1.0, 1.0, 0.98) if is_star_arrow else Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.96))
		if is_star_arrow:
			draw_arc(Vector2.ZERO, bullet_radius * 1.35, ang - 1.1, ang + 1.1, 12, Color(0.75, 1.0, 0.96, 0.55), 2.0, true)
		return
	draw_circle(Vector2.ZERO, bullet_radius * 1.95, Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.20))
	draw_circle(Vector2.ZERO, bullet_radius, Color(bullet_color.r, bullet_color.g, bullet_color.b, 0.85))
	draw_circle(Vector2.ZERO, bullet_radius * 0.48, Color(0.95, 1.0, 1.0, 1.0))


func _on_hit(other: Node) -> void:
	if _used or (_turn_delay >= 0.0 and not _returning):
		return
	if not other.has_method("take_damage"):
		return
	var iid := other.get_instance_id()
	if _hit_ids.has(iid):
		return
	_hit_ids.append(iid)

	var multiplier := float(hit_multiplier.call(other)) if hit_multiplier.is_valid() else 1.0
	var is_crit := false
	if force_crit or (RunState.crit_chance > 0.0 and randf() < RunState.crit_chance):
		multiplier *= 1.75
		is_crit = true
	var final_dmg := roundi(damage * multiplier)

	var spark := HitSpark.new()
	spark.global_position = global_position
	spark.col = Color(1.0, 0.85, 0.32) if is_crit else bullet_color
	get_tree().current_scene.add_child(spark)
	Sfx.play("hit", -13.0)

	if other.has_method("take_damage_ex"):
		if not other.take_damage_ex(final_dmg, knockback_mult, damage_source, effect_id, is_skill, int(is_crit)):
			return
		enemy_damaged.emit()
		if is_arrow or is_feather:
			arrow_hit.emit(other)
	else:
		other.take_damage(final_dmg)

	if applies_void and other.has_method("add_void_stack"):
		other.add_void_stack(void_stacks_on_hit)

	if can_split:
		_spawn_split_needles(iid)
	if split_homing:
		_spawn_homing_dewdrops(iid)

	if is_instance_valid(return_owner) and not _returning:
		_turn_delay = 0.12
	elif pierce_left > 0:
		pierce_left -= 1
	else:
		_used = true
		set_deferred("monitoring", false)
		queue_free()


func _spawn_split_needles(ignore_id: int) -> void:
	RunState.record_trigger("gold_prism")
	var split_dmg := maxi(3, roundi(float(damage) * 0.45))
	var split_void := RunState.has_relic("duo_gold_void")
	for ang_off in [-0.52, 0.52]:
		var needle := duplicate() as Area2D
		if not needle:
			continue
		needle.force_crit = false
		needle.is_arrow = false
		needle.is_feather = false
		needle.is_skill = false
		needle.hit_multiplier = Callable()
		needle.locked_target = null
		needle.homing_strength = 0.0
		needle.direction = direction.rotated(ang_off)
		needle.speed = speed * 1.1
		needle.damage_source = damage_source
		needle.effect_id = "gold_prism"
		needle.damage = split_dmg
		needle.life = 0.55
		needle.pierce_left = 0
		needle.bounce_left = 0
		needle.can_split = false
		needle.split_homing = false
		needle.applies_void = split_void
		needle.bullet_color = Color(0.98, 0.82, 0.34)
		needle.bullet_radius = 3.8
		needle._hit_ids.assign([ignore_id])
		needle.global_position = global_position + needle.direction * 10.0
		get_tree().current_scene.add_child.call_deferred(needle)


func reflect_on_obstacle(obs_pos: Vector2) -> bool:
	if bounce_left <= 0:
		return false
	bounce_left -= 1
	var n := (global_position - obs_pos).normalized()
	if n.length() < 0.01:
		n = -direction
	direction = direction.bounce(n).normalized()
	global_position += n * 6.0
	return true


class HitSpark extends Node2D:
	var _t := 0.14
	var col := Color(0.498, 0.890, 0.878)

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		_t -= delta
		if _t <= 0.0:
			queue_free()
		else:
			queue_redraw()

	func _draw() -> void:
		var a := clampf(_t / 0.14, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 12.0 * (1.2 - a * 0.5), Color(col.r, col.g, col.b, 0.48 * a))
		draw_circle(Vector2.ZERO, 4.5 * a, Color(0.95, 1.0, 1.0, 0.9 * a))


func _spawn_homing_dewdrops(ignore_id: int) -> void:
	var split_dmg := maxi(3, roundi(float(damage) * 0.55))
	for side in [-1.0, 1.0]:
		var drop := duplicate() as Area2D
		if not drop:
			continue
		drop.direction = direction.rotated(side * 0.68)
		drop.speed = maxf(360.0, speed * 0.82)
		drop.damage_source = damage_source
		drop.is_skill = is_skill
		drop.effect_id = effect_id
		drop.damage = split_dmg
		drop.life = 0.72
		drop.pierce_left = 0
		drop.bounce_left = 0
		drop.homing_strength = 7.2
		drop.can_split = false
		drop.split_homing = false
		drop.applies_void = applies_void
		drop.bullet_color = Color(0.42, 0.96, 0.98)
		drop.bullet_radius = 4.2
		drop._hit_ids.assign([ignore_id])
		drop.global_position = global_position + drop.direction * 10.0
		get_tree().current_scene.add_child.call_deferred(drop)


static var _crescent_tex: Texture2D = null

static func _get_crescent_tex() -> Texture2D:
	if _crescent_tex == null and ResourceLoader.exists("res://assets/smoke/vfx/vfx_crescent_wave.png"):
		_crescent_tex = load("res://assets/smoke/vfx/vfx_crescent_wave.png") as Texture2D
	return _crescent_tex
