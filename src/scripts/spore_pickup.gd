extends Node2D
## 记忆孢子掉落物：弹出后漂浮，主角靠近时自动吸附拾取。

var value := 1
var _vel := Vector2.ZERO
var _time := 0.0
var _age := 0.0


func _ready() -> void:
	var angle := randf() * TAU
	var spd := randf_range(55.0, 110.0)
	_vel = Vector2(cos(angle), sin(angle)) * spd
	z_index = 1


func _process(delta: float) -> void:
	_time += delta
	_age += delta
	position += _vel * delta
	_vel = _vel.lerp(Vector2.ZERO, minf(1.0, delta * 7.0))
	queue_redraw()

	if _age < 0.22:
		return
	var hero := get_tree().get_first_node_in_group("hero") as Node2D
	if not hero:
		return
	var target := hero.global_position + Vector2(0.0, -24.0)
	var dist := global_position.distance_to(target)
	var magnet_radius := 96.0 * RunState.pickup_radius_mult
	if dist <= 22.0:
		Sfx.play("spore", -14.0)
		RunState.add_spores(value)
		queue_free()
	elif dist <= magnet_radius:
		var pull := (target - global_position).normalized() * 380.0
		position += pull * delta


func _draw() -> void:
	var bob := sin(_time * 4.5) * 3.0
	var center := Vector2(0.0, -10.0 + bob)
	draw_circle(Vector2(0.0, 0.0), 8.0, Color(0.043, 0.106, 0.169, 0.35))
	draw_circle(center, 11.0, Color(0.498, 0.890, 0.878, 0.22))
	draw_circle(center, 5.5, Color(0.498, 0.890, 0.878, 0.90))
	draw_circle(center, 2.5, Color(0.92, 1.0, 1.0, 1.0))
