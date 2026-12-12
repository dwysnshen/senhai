extends Area2D
## 光弹：荧光青（#7FE3E0）的代码光点，命中敌人造成伤害后消失。

var direction := Vector2.RIGHT
var speed := 480.0
var damage := 10
var life := 1.4
var _used := false


func _ready() -> void:
	body_entered.connect(_on_hit)
	area_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	if _used:
		return
	position += direction * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 11.0, Color(0.498, 0.890, 0.878, 0.18))
	draw_circle(Vector2.ZERO, 5.6, Color(0.498, 0.890, 0.878, 0.8))
	draw_circle(Vector2.ZERO, 2.8, Color(0.92, 1.0, 1.0, 1.0))


func _on_hit(other: Node) -> void:
	if _used:
		return
	if other.has_method("take_damage"):
		_used = true
		set_deferred("monitoring", false)
		var spark := HitSpark.new()
		spark.global_position = global_position
		get_tree().current_scene.add_child(spark)
		Sfx.play("hit", -13.0)
		other.take_damage(damage)
		queue_free()


class HitSpark extends Node2D:
	var _t := 0.14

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
		draw_circle(Vector2.ZERO, 12.0 * (1.2 - a * 0.5), Color(0.498, 0.890, 0.878, 0.45 * a))
		draw_circle(Vector2.ZERO, 4.5 * a, Color(0.95, 1.0, 1.0, 0.9 * a))
