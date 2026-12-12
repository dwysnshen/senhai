extends Node2D
## 敌人死亡时的代码粒子爆散效果。

var base_color := Color(0.498, 0.890, 0.878)
var _particles: Array[Dictionary] = []
var _life := 0.45


func _ready() -> void:
	z_index = 4
	for i in 14:
		var ang := randf() * TAU
		var spd := randf_range(70.0, 210.0)
		_particles.append({
			"pos": Vector2.ZERO,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"rad": randf_range(2.5, 5.5),
		})


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	for p in _particles:
		p["pos"] += p["vel"] * delta
		p["vel"] *= 0.92
	queue_redraw()


func _draw() -> void:
	var a := clampf(_life / 0.45, 0.0, 1.0)
	for p in _particles:
		draw_circle(p["pos"], p["rad"] * 2.0, Color(base_color.r, base_color.g, base_color.b, 0.22 * a))
		draw_circle(p["pos"], p["rad"], Color(base_color.r, base_color.g, base_color.b, 0.9 * a))
