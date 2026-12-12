extends Node2D
## 阶段 B 可玩战斗竞技场：3 波战斗 + 第 1 层守卫 Boss + 孢子拾取 + 胜负重开。

const GROUND := "res://assets/smoke/gemini/layer_ground.png"
const EDGE := "res://assets/smoke/gemini/layer_edge.png"
const LIGHT := "res://assets/smoke/gemini/layer_light.png"
const HERO_SCENE := preload("res://scenes/hero.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")

const WAVES := [
	["sprout", "sprout", "sprout", "beetle", "beetle"],
	["beetle", "beetle", "sprout", "sprout", "mushroom", "mushroom"],
	["guard", "sprout", "sprout"],
]

var _world: Node2D
var _hero: Node2D
var _wave_idx := 0
var _alive := 0
var _ended := false
var _bgm: AudioStreamPlayer

var _hp_label: Label
var _spore_label: Label
var _wave_label: Label
var _boss_bar_bg: ColorRect
var _boss_bar_fill: ColorRect
var _boss_label: Label
var _banner: Label


func _ready() -> void:
	RunState.reset_run()
	RunRNG.begin_run(20261213)
	InputRouter.testing = false

	_build_layers()
	_world = Node2D.new()
	_world.name = "YSortedWorld"
	_world.y_sort_enabled = true
	add_child(_world)

	_hero = HERO_SCENE.instantiate()
	_hero.position = Vector2(640, 480)
	_world.add_child(_hero)

	_build_hud()
	_setup_bgm("bgm_combat_test.ogg")
	RunState.health_changed.connect(_refresh_hud)
	RunState.shield_changed.connect(_refresh_hud)
	RunState.spores_changed.connect(_refresh_hud)
	RunState.player_died.connect(_on_player_died)
	_refresh_hud()
	_start_wave(0)


func _build_layers() -> void:
	var ground := Sprite2D.new()
	ground.texture = load(GROUND)
	ground.centered = false
	ground.z_index = -10
	add_child(ground)

	if ResourceLoader.exists(EDGE):
		var edge := Sprite2D.new()
		edge.texture = load(EDGE)
		edge.centered = false
		edge.z_index = 2
		add_child(edge)

	var light := Sprite2D.new()
	light.texture = load(LIGHT)
	light.centered = false
	light.z_index = 3
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = mat
	add_child(light)


func _build_hud() -> void:
	var panel := ColorRect.new()
	panel.position = Vector2(20, 12)
	panel.size = Vector2(540, 40)
	panel.color = Color(0.043, 0.106, 0.169, 0.70)
	panel.z_index = 20
	add_child(panel)

	_hp_label = Label.new()
	_hp_label.position = Vector2(32, 20)
	_hp_label.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	_hp_label.add_theme_font_size_override("font_size", 18)
	_hp_label.z_index = 21
	add_child(_hp_label)

	_spore_label = Label.new()
	_spore_label.position = Vector2(230, 20)
	_spore_label.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	_spore_label.add_theme_font_size_override("font_size", 18)
	_spore_label.z_index = 21
	add_child(_spore_label)

	_wave_label = Label.new()
	_wave_label.position = Vector2(390, 20)
	_wave_label.add_theme_color_override("font_color", Color(0.910, 0.635, 0.294))
	_wave_label.add_theme_font_size_override("font_size", 18)
	_wave_label.z_index = 21
	add_child(_wave_label)

	_boss_bar_bg = ColorRect.new()
	_boss_bar_bg.position = Vector2(440, 62)
	_boss_bar_bg.size = Vector2(400, 16)
	_boss_bar_bg.color = Color(0.043, 0.106, 0.169, 0.85)
	_boss_bar_bg.visible = false
	_boss_bar_bg.z_index = 20
	add_child(_boss_bar_bg)

	_boss_bar_fill = ColorRect.new()
	_boss_bar_fill.position = Vector2(442, 64)
	_boss_bar_fill.size = Vector2(396, 12)
	_boss_bar_fill.color = Color(0.769, 0.345, 0.431, 1.0)
	_boss_bar_fill.visible = false
	_boss_bar_fill.z_index = 21
	add_child(_boss_bar_fill)

	_boss_label = Label.new()
	_boss_label.position = Vector2(560, 80)
	_boss_label.text = "第 1 层守卫 · 古树石傀儡"
	_boss_label.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	_boss_label.add_theme_font_size_override("font_size", 15)
	_boss_label.visible = false
	_boss_label.z_index = 21
	add_child(_boss_label)

	_banner = Label.new()
	_banner.position = Vector2(290, 310)
	_banner.size = Vector2(700, 90)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	_banner.add_theme_font_size_override("font_size", 32)
	_banner.visible = false
	_banner.z_index = 30
	add_child(_banner)

	var hint := Label.new()
	hint.position = Vector2(24, 688)
	hint.text = "WASD 移动 · 鼠标瞄准 · 左键连射 · 空格/右键冲刺 · R 重开"
	hint.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	hint.add_theme_font_size_override("font_size", 16)
	hint.z_index = 21
	add_child(hint)


func _setup_bgm(filename: String) -> void:
	var path := ProjectSettings.globalize_path("res://../reports/smoke-test/" + filename)
	if not FileAccess.file_exists(path):
		return
	var stream := AudioStreamOggVorbis.load_from_file(path)
	if stream:
		stream.loop = true
		if not _bgm:
			_bgm = AudioStreamPlayer.new()
			_bgm.volume_db = Sfx.bgm_db()
			add_child(_bgm)
		Sfx.bgm_volume_changed.connect(func(db: float) -> void: _bgm.volume_db = db)
		_bgm.stream = stream
		_bgm.play()


func _refresh_hud(_a = null, _b = null) -> void:
	_hp_label.text = "生命 %d/%d · 护盾 %d" % [RunState.health, RunState.max_health, RunState.shield]
	_spore_label.text = "孢子 %d" % RunState.spores
	_wave_label.text = "波次 %d/%d" % [mini(_wave_idx + 1, WAVES.size()), WAVES.size()]


func _start_wave(idx: int) -> void:
	_wave_idx = idx
	_refresh_hud()
	var list: Array = WAVES[idx]
	_alive = list.size()
	var has_boss := false
	for kind in list:
		var e := Area2D.new()
		e.set_script(ENEMY_SCRIPT)
		e.setup(kind)
		var sx := RunRNG.rng.randf_range(160.0, 1120.0)
		var sy := RunRNG.rng.randf_range(240.0, 600.0)
		if Vector2(sx, sy).distance_to(_hero.position) < 180.0:
			sx = 1040.0 if _hero.position.x < 640.0 else 240.0
		e.position = Vector2(sx, sy)
		e.died.connect(_on_enemy_died)
		if kind == "guard":
			has_boss = true
			e.boss_hp_changed.connect(_on_boss_hp_changed)
		_world.add_child(e)
	if has_boss:
		_boss_bar_bg.visible = true
		_boss_bar_fill.visible = true
		_boss_bar_fill.size.x = 396.0
		_boss_label.visible = true
		_setup_bgm("bgm_boss_test.ogg")


func _on_boss_hp_changed(cur: int, maximum: int) -> void:
	var ratio := clampf(float(cur) / float(maxi(1, maximum)), 0.0, 1.0)
	_boss_bar_fill.size.x = 396.0 * ratio
	if cur <= 0:
		_boss_bar_bg.visible = false
		_boss_bar_fill.visible = false
		_boss_label.visible = false


func _on_enemy_died(_kind: String, _is_boss: bool) -> void:
	_alive -= 1
	if _alive <= 0 and not _ended:
		if _wave_idx + 1 < WAVES.size():
			await get_tree().create_timer(1.1).timeout
			if not _ended:
				_start_wave(_wave_idx + 1)
		else:
			_ended = true
			_banner.text = "守卫已击败！共收集 %d 孢子\n按 R 键再来一局" % RunState.spores
			_banner.visible = true


func _on_player_died() -> void:
	_ended = true
	_banner.text = "微光耗尽… 本局收集 %d 孢子\n按 R 键重开" % RunState.spores
	_banner.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_tree().reload_current_scene()
