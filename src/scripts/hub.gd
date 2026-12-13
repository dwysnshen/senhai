extends Node2D
## 据点「灯下」：局外永久升级（光/步/根）、出发法器 3 选 1 与进入第 1 层地牢入口。

const GROUND := "res://assets/smoke/gemini/layer_ground.png"
const EDGE := "res://assets/smoke/gemini/layer_edge.png"
const LIGHT := "res://assets/smoke/gemini/layer_light.png"
const HERO_SCENE := preload("res://scenes/hero.tscn")
const RelicDB := preload("res://scripts/relic_db.gd")

var _hero: Node2D
var _bgm: AudioStreamPlayer
var _bank_label: Label
var _stats_label: Label
var _cards := {}
var _weapon_btns := {}
var _entering := false


func _ready() -> void:
	RunState.reset_run()
	InputRouter.testing = false

	_build_layers()
	_build_lantern_and_portal()

	var world := Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	_hero = HERO_SCENE.instantiate()
	_hero.position = Vector2(640.0, 480.0)
	world.add_child(_hero)

	_build_ui()
	_setup_bgm("bgm_hub_test.ogg")
	SaveState.save_changed.connect(_refresh_ui)
	_refresh_ui()


func _build_layers() -> void:
	var ground := Sprite2D.new()
	ground.texture = load(GROUND)
	ground.centered = false
	ground.z_index = -10
	ground.modulate = Color(0.86, 0.90, 0.96, 1.0)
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


func _build_lantern_and_portal() -> void:
	var lantern := LanternVisual.new()
	lantern.position = Vector2(640.0, 320.0)
	lantern.z_index = 1
	add_child(lantern)

	var portal := PortalVisual.new()
	portal.position = Vector2(640.0, 642.0)
	portal.z_index = 4
	add_child(portal)


func _build_ui() -> void:
	var top := ColorRect.new()
	top.position = Vector2(20, 14)
	top.size = Vector2(660, 44)
	top.color = Color(0.043, 0.106, 0.169, 0.78)
	top.z_index = 20
	add_child(top)

	_bank_label = Label.new()
	_bank_label.position = Vector2(36, 23)
	_bank_label.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	_bank_label.add_theme_font_size_override("font_size", 19)
	_bank_label.z_index = 21
	add_child(_bank_label)

	_stats_label = Label.new()
	_stats_label.position = Vector2(250, 24)
	_stats_label.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	_stats_label.add_theme_font_size_override("font_size", 16)
	_stats_label.z_index = 21
	add_child(_stats_label)

	var title := Label.new()
	title.position = Vector2(40, 74)
	title.text = "据点「灯下」 · 记忆升级"
	title.add_theme_color_override("font_color", Color(0.910, 0.635, 0.294))
	title.add_theme_font_size_override("font_size", 22)
	title.z_index = 21
	add_child(title)

	var defs := [
		{"key": "light", "title": "光（攻击）", "lv1": "光弹伤害 +2", "lv2": "射击频率 +15%"},
		{"key": "step", "title": "步（机动）", "lv1": "移动速度 +10%", "lv2": "冲刺冷却 -15%"},
		{"key": "root", "title": "根（生存）", "lv1": "最大生命 +1", "lv2": "开局护盾 +1"},
	]
	for i in defs.size():
		var d: Dictionary = defs[i]
		var box := ColorRect.new()
		box.position = Vector2(36, 114 + i * 116)
		box.size = Vector2(350, 102)
		box.color = Color(0.043, 0.106, 0.169, 0.78)
		box.z_index = 20
		add_child(box)

		var lbl := Label.new()
		lbl.position = Vector2(50, 124 + i * 116)
		lbl.size = Vector2(230, 82)
		lbl.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.z_index = 21
		add_child(lbl)

		var btn := Button.new()
		btn.position = Vector2(286, 146 + i * 116)
		btn.size = Vector2(88, 38)
		btn.z_index = 22
		var branch: String = d["key"]
		btn.pressed.connect(func() -> void: SaveState.buy_upgrade(branch))
		add_child(btn)

		_cards[branch] = {"label": lbl, "button": btn, "def": d}

	# 右侧：出发法器 3 选 1
	var w_title := Label.new()
	w_title.position = Vector2(890, 74)
	w_title.text = "出发法器 · 四选一（含右键技）"
	w_title.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	w_title.add_theme_font_size_override("font_size", 21)
	w_title.z_index = 21
	add_child(w_title)

	var w_ids := ["dew_wand", "tree_cannon", "azure_bell", "forest_blade"]
	for i in w_ids.size():
		var wid: String = w_ids[i]
		var wcfg: Dictionary = RelicDB.WEAPONS[wid]
		var wbtn := Button.new()
		wbtn.position = Vector2(890, 110 + i * 96)
		wbtn.size = Vector2(350, 86)
		wbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		wbtn.expand_icon = true
		var wtex := _load_tex("res://assets/smoke/weapons/weapon_%s.png" % wid)
		if wtex:
			wbtn.icon = wtex
		wbtn.z_index = 22
		wbtn.add_theme_font_size_override("font_size", 13)
		wbtn.pressed.connect(func() -> void:
			RunState.set_weapon(wid)
			Sfx.play("relic", -10.0)
			_refresh_weapon_btns()
		)
		add_child(wbtn)
		_weapon_btns[wid] = wbtn

	var start_btn := Button.new()
	start_btn.position = Vector2(980, 628)
	start_btn.size = Vector2(260, 52)
	start_btn.text = "进入第 1 层（出发）"
	start_btn.z_index = 22
	start_btn.pressed.connect(_start_run)
	add_child(start_btn)

	var hint := Label.new()
	hint.position = Vector2(24, 688)
	hint.text = "WASD 移动 · 左键射击 · 右键/Q 专属技 · 空格冲刺 · 选好法器走进下方光门出发"
	hint.add_theme_color_override("font_color", Color(0.561, 0.702, 0.788))
	hint.add_theme_font_size_override("font_size", 16)
	hint.z_index = 21
	add_child(hint)


func _refresh_weapon_btns() -> void:
	for wid in _weapon_btns.keys():
		var btn: Button = _weapon_btns[wid]
		var wcfg: Dictionary = RelicDB.WEAPONS[wid]
		var active: bool = (RunState.selected_weapon == str(wid))
		var mark := "★ [已装备] " if active else "   "
		btn.text = "%s%s（%s）\n%s" % [mark, wcfg["name"], wcfg["role"], wcfg["desc"]]
		btn.modulate = Color(1.0, 0.96, 0.75) if active else Color(0.84, 0.90, 0.96)


func _refresh_ui() -> void:
	_bank_label.text = "库存孢子：%d" % SaveState.spores_bank
	_stats_label.text = "出征 %d 次 · 通关 %d 次 | 存档: savedata/save.json" % [SaveState.runs_played, SaveState.clears]
	for branch in _cards.keys():
		var card: Dictionary = _cards[branch]
		var d: Dictionary = card["def"]
		var lv := SaveState.get_level(branch)
		var cost := SaveState.next_cost(branch)
		var lbl: Label = card["label"]
		var btn: Button = card["button"]
		lbl.text = "%s  Lv %d/2\n1级: %s (10孢子)\n2级: %s (16孢子)" % [d["title"], lv, d["lv1"], d["lv2"]]
		if cost < 0:
			btn.text = "已满级"
			btn.disabled = true
		else:
			btn.text = "升级(%d)" % cost
			btn.disabled = (SaveState.spores_bank < cost)
	_refresh_weapon_btns()


func _process(_delta: float) -> void:
	if _entering:
		return
	if _hero.position.distance_to(Vector2(640.0, 642.0)) <= 38.0:
		_start_run()


func _start_run() -> void:
	if _entering:
		return
	_entering = true
	get_tree().change_scene_to_file("res://scenes/stage_c.tscn")


func _setup_bgm(filename: String) -> void:
	var stream := Sfx.load_bgm(filename)
	if stream:
		_bgm = AudioStreamPlayer.new()
		_bgm.volume_db = Sfx.bgm_db()
		_bgm.stream = stream
		add_child(_bgm)
		Sfx.bgm_volume_changed.connect(func(db: float) -> void: _bgm.volume_db = db)
		_bgm.play()


class LanternVisual extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 1.0 + sin(_t * 2.4) * 0.08
		draw_circle(Vector2(0, 12), 34.0, Color(0.043, 0.106, 0.169, 0.45))
		draw_circle(Vector2(0, -18), 58.0 * pulse, Color(0.910, 0.635, 0.294, 0.16))
		draw_circle(Vector2(0, -18), 26.0 * pulse, Color(0.98, 0.85, 0.55, 0.28))
		draw_rect(Rect2(-12, -2, 24, 16), Color(0.35, 0.42, 0.48, 1.0))
		draw_rect(Rect2(-9, -28, 18, 26), Color(0.910, 0.635, 0.294, 0.92))
		draw_circle(Vector2(0, -16), 6.0, Color(1.0, 0.96, 0.80, 1.0))


class PortalVisual extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 1.0 + sin(_t * 3.8) * 0.1
		draw_circle(Vector2.ZERO, 28.0 * pulse, Color(0.498, 0.890, 0.878, 0.22))
		draw_arc(Vector2.ZERO, 22.0 * pulse, 0.0, TAU, 28, Color(0.498, 0.890, 0.878, 0.90), 2.5)
		draw_circle(Vector2.ZERO, 7.0, Color(0.92, 1.0, 1.0, 0.92))


func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img:
		return ImageTexture.create_from_image(img)
	return null
