extends Area2D
## 阶段 A 的练习靶：验证光弹能命中并扣血。阶段 B 会被正式敌人替换。

var max_hp := 40
var hp := 40
var tint := Color(0.796, 0.345, 0.431, 1.0)   # 紫红 #CB586E 附近，作为"敌人"提示色
var _flash := 0.0
var _radius := 34.0


func _ready() -> void:
	add_to_group("enemy")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = _radius
	shape.shape = circle
	add_child(shape)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.0)
		queue_redraw()


func take_damage(amount: int) -> void:
	hp -= amount
	_flash = 1.0
	print("DUMMY: 受到 %d 伤害，剩余 %d" % [amount, hp])
	if hp <= 0:
		print("DUMMY: 被击破")
		queue_free()


func _draw() -> void:
	var color := tint.lerp(Color(1, 1, 1, 1), _flash * 0.8)
	draw_circle(Vector2.ZERO, _radius + 6.0, Color(color.r, color.g, color.b, 0.15))
	draw_circle(Vector2.ZERO, _radius, Color(color.r, color.g, color.b, 0.85))
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 32, Color(0.918, 0.949, 0.969, 0.8), 2.0)
