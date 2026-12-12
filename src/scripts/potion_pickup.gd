extends Node2D
## 晨露瓶掉落物：靠近且未满（上限 1 瓶）时自动拾取，按 E 恢复 2 点生命。

var _time := 0.0


func _ready() -> void:
	z_index = 1


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if RunState.potions >= 1:
		return
	var hero := get_tree().get_first_node_in_group("hero") as Node2D
	if not hero:
		return
	if global_position.distance_to(hero.global_position) <= 34.0:
		if RunState.add_potion(1):
			queue_free()


func _draw() -> void:
	var bob := sin(_time * 3.5) * 3.0
	var c := Vector2(0.0, -14.0 + bob)
	draw_circle(Vector2.ZERO, 12.0, Color(0.043, 0.106, 0.169, 0.35))
	draw_circle(c, 16.0, Color(0.498, 0.890, 0.878, 0.18))
	# 玻璃瓶身与木塞
	draw_rect(Rect2(c.x - 6.0, c.y - 6.0, 12.0, 14.0), Color(0.32, 0.86, 0.72, 0.92))
	draw_rect(Rect2(c.x - 3.5, c.y - 10.0, 7.0, 4.0), Color(0.85, 0.96, 0.98, 0.9))
	draw_rect(Rect2(c.x - 3.0, c.y - 13.0, 6.0, 3.0), Color(0.72, 0.52, 0.32, 1.0))
