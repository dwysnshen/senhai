extends Node2D
## 敌方弹幕：暖橙/紫红发光球，与主角冷青光弹明确区分。

var direction := Vector2.RIGHT
var speed := 210.0
var damage := 1
var life := 4.0
var hit_radius := 14.0
var bounds := Rect2(40.0, 110.0, 1200.0, 570.0)


func _ready() -> void:
	add_to_group("enemy_bullet")


func _process(delta: float) -> void:
	position += direction * speed * delta
	life -= delta
	if life <= 0.0 or not bounds.has_point(position):
		queue_free()
		return
	var hero := get_tree().get_first_node_in_group("hero") as Node2D
	if hero and hero.has_method("take_hit"):
		var hero_center: Vector2 = hero.hurt_center() if hero.has_method("hurt_center") else (hero.global_position + Vector2(0.0, -28.0))
		if global_position.distance_to(hero_center) <= hit_radius:
			if hero.take_hit(damage):
				queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 12.0, Color(0.910, 0.635, 0.294, 0.22))
	draw_circle(Vector2.ZERO, 6.5, Color(0.769, 0.345, 0.431, 0.92))
	draw_circle(Vector2.ZERO, 3.2, Color(0.98, 0.88, 0.62, 1.0))
