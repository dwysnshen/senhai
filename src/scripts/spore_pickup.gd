extends Node2D
## 记忆孢子掉落物：弹出后漂浮，清图自动全图飞吸，并做音效节流与同帧合并优化。

var value := 1
var magnet_all := false
var _vel := Vector2.ZERO
var _time := 0.0
var _age := 0.0
var _hero_ref: Node2D
var _pull_speed := 420.0

static var _last_sfx_ms := 0


func _ready() -> void:
	add_to_group("spore_pickup")
	var angle := randf() * TAU
	var spd := randf_range(55.0, 110.0)
	_vel = Vector2(cos(angle), sin(angle)) * spd
	z_index = 1


func trigger_magnet_all() -> void:
	magnet_all = true
	_pull_speed = 760.0


func _process(delta: float) -> void:
	_time += delta
	_age += delta
	position += _vel * delta
	_vel = _vel.lerp(Vector2.ZERO, minf(1.0, delta * 7.0))
	queue_redraw()

	if _age < 0.18 and not magnet_all:
		return
	if not _hero_ref or not is_instance_valid(_hero_ref):
		_hero_ref = get_tree().get_first_node_in_group("hero") as Node2D
	if not _hero_ref:
		return
	var target := _hero_ref.global_position + Vector2(0.0, -24.0)
	var dist := global_position.distance_to(target)
	var magnet_radius := 115.0 * RunState.pickup_radius_mult
	if dist <= 24.0:
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_sfx_ms >= 45:
			_last_sfx_ms = now_ms
			Sfx.play("spore", -14.0)
		RunState.add_spores(value)
		queue_free()
	elif magnet_all or dist <= magnet_radius:
		if magnet_all:
			_pull_speed = minf(1200.0, _pull_speed + 950.0 * delta)
		var pull := (target - global_position).normalized() * (_pull_speed if magnet_all else 420.0)
		position += pull * delta


func _draw() -> void:
	var bob := sin(_time * 4.5) * 3.0
	var center := Vector2(0.0, -10.0 + bob)
	var big := value >= 5
	var col := Color(0.96, 0.84, 0.42) if big else Color(0.498, 0.890, 0.878)
	var sc := 1.38 if big else 1.0
	draw_circle(Vector2.ZERO, 8.0 * sc, Color(0.043, 0.106, 0.169, 0.35))
	draw_circle(center, 11.0 * sc, Color(col.r, col.g, col.b, 0.22))
	draw_circle(center, 5.5 * sc, Color(col.r, col.g, col.b, 0.90))
	draw_circle(center, 2.5 * sc, Color(0.96, 1.0, 1.0, 1.0))
