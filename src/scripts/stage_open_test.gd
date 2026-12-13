extends Node2D
## stage_open_test：悲恸原野式大地图据点（POI）原型（3x3 屏幕 = 3840x2160）。
##
## 无缝平铺森海地面 + Camera2D 平滑跟随 + 5 处散落据点（遗物古树 / 3 处侵蚀石碑 / 守卫祭坛）
## + 屏幕边缘方向指引 + 右上角全图雷达，直接复用 v0.1 主角、怪物 AI、遗物与存档。

const HERO_SCENE := preload("res://scenes/hero.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const POTION_SCRIPT := preload("res://scripts/potion_pickup.gd")
const RELIC_DB := preload("res://scripts/relic_db.gd")

const GROUND_TEX := "res://assets/smoke/open_world/ground_seamless.png"
const TREE_TEX := "res://assets/smoke/open_world/poi_relic_tree.png"
const MONOLITH_TEX := "res://assets/smoke/open_world/poi_monolith.png"

const WORLD_W := 3840.0
const WORLD_H := 2160.0
const START_POS := Vector2(1920.0, 1080.0)

var _hero: Node2D
var _cam: Camera2D
var _entities: Node2D
var _pois_root: Node2D
var _pois: Array[Dictionary] = []
var _active_poi_idx := -1
var _cleared_combats := 0
var _run_finished := false
var _relic_picking := false
var _relic_panel: PanelContainer
var _relic_cards: Array[Dictionary] = []

var _hud_hp: Label
var _hud_spores: Label
var _hud_potion: Label
var _hud_goal: Label
var _hud_relics: Label
var _minimap: OpenMinimap
var _edge_nav: EdgeNav
var _toast_label: Label
var _toast_left := 0.0
var _bgm_player: AudioStreamPlayer
var _result_layer: CanvasLayer


func _ready() -> void:
	RunState.reset_run()
	RunRNG.begin_run(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF)
	_build_world()
	_build_pois()
	_spawn_hero()
	_build_hud()
	_setup_bgm("bgm_combat_test.ogg")
	_show_toast("沿着屏幕边缘光点探索森海据点，净化 2 处侵蚀点后挑战守卫！")


func _build_world() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.075, 0.12)
	bg.size = Vector2(WORLD_W, WORLD_H)
	bg.z_index = -10
	add_child(bg)

	var ground := TextureRect.new()
	ground.texture = _load_tex(GROUND_TEX)
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ground.stretch_mode = TextureRect.STRETCH_TILE
	ground.size = Vector2(WORLD_W, WORLD_H)
	ground.modulate = Color(0.80, 0.87, 0.94, 1.0)
	ground.z_index = -8
	add_child(ground)

	# 边界暗角与起始灯火光晕
	var border := WorldBorder.new()
	border.world_size = Vector2(WORLD_W, WORLD_H)
	border.z_index = -5
	add_child(border)

	var start_glow := StartGlow.new()
	start_glow.position = START_POS
	start_glow.z_index = -4
	add_child(start_glow)

	_pois_root = Node2D.new()
	_pois_root.name = "POIs"
	add_child(_pois_root)

	_entities = Node2D.new()
	_entities.name = "Entities"
	_entities.y_sort_enabled = true
	add_child(_entities)

	# 起点晨露瓶
	var pot := Node2D.new()
	pot.set_script(POTION_SCRIPT)
	pot.position = START_POS + Vector2(110.0, 20.0)
	_entities.add_child(pot)


func _build_pois() -> void:
	var rng := RunRNG.rng
	var specs := [
		{
			"id": "combat_nw", "kind": "combat", "title": "腐化石碑·西北",
			"pos": Vector2(780.0 + rng.randf_range(-120, 120), 540.0 + rng.randf_range(-90, 90)),
			"color": Color(0.95, 0.62, 0.25), "radius": 210.0, "tex": MONOLITH_TEX, "scale": 0.44
		},
		{
			"id": "combat_ne", "kind": "combat", "title": "腐化石碑·东北",
			"pos": Vector2(3060.0 + rng.randf_range(-120, 120), 540.0 + rng.randf_range(-90, 90)),
			"color": Color(0.95, 0.62, 0.25), "radius": 210.0, "tex": MONOLITH_TEX, "scale": 0.44
		},
		{
			"id": "combat_sw", "kind": "combat", "title": "腐化石碑·西南",
			"pos": Vector2(820.0 + rng.randf_range(-120, 120), 1620.0 + rng.randf_range(-90, 90)),
			"color": Color(0.95, 0.62, 0.25), "radius": 210.0, "tex": MONOLITH_TEX, "scale": 0.44
		},
		{
			"id": "relic_se", "kind": "relic", "title": "晶灵古树",
			"pos": Vector2(3040.0 + rng.randf_range(-100, 100), 1580.0 + rng.randf_range(-80, 80)),
			"color": Color(0.38, 0.90, 0.88), "radius": 185.0, "tex": TREE_TEX, "scale": 0.48
		},
		{
			"id": "boss_n", "kind": "boss", "title": "第 1 层守卫祭坛",
			"pos": Vector2(1920.0 + rng.randf_range(-140, 140), 340.0 + rng.randf_range(-40, 40)),
			"color": Color(0.96, 0.34, 0.40), "radius": 225.0, "tex": MONOLITH_TEX, "scale": 0.56
		},
	]
	for spec in specs:
		var node := Node2D.new()
		node.position = spec["pos"]
		_pois_root.add_child(node)

		var ring := PoiRing.new()
		ring.ring_radius = spec["radius"]
		ring.base_color = spec["color"]
		ring.z_index = -3
		node.add_child(ring)

		var prop := Sprite2D.new()
		prop.texture = _load_tex(spec["tex"])
		prop.scale = Vector2.ONE * spec["scale"]
		prop.offset = Vector2(0.0, -135.0)
		if spec["kind"] == "boss":
			prop.modulate = Color(1.15, 0.72, 0.75, 1.0)
		prop.z_index = -1
		node.add_child(prop)

		var lbl := Label.new()
		lbl.text = spec["title"]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.position = Vector2(-120.0, -175.0)
		lbl.size = Vector2(240.0, 26.0)
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", spec["color"])
		lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.10, 0.9))
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.z_index = 4
		node.add_child(lbl)

		spec["node"] = node
		spec["ring"] = ring
		spec["label"] = lbl
		spec["state"] = "idle"  # idle / active / cleared
		_pois.append(spec)


func _spawn_hero() -> void:
	_hero = HERO_SCENE.instantiate()
	_hero.position = START_POS
	_hero.move_bounds = Rect2(95.0, 110.0, WORLD_W - 190.0, WORLD_H - 195.0)
	_entities.add_child(_hero)

	_cam = Camera2D.new()
	_cam.limit_left = 0
	_cam.limit_top = 0
	_cam.limit_right = int(WORLD_W)
	_cam.limit_bottom = int(WORLD_H)
	_cam.position_smoothing_enabled = true
	_cam.position_smoothing_speed = 8.0
	_hero.add_child(_cam)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)

	_edge_nav = EdgeNav.new()
	_edge_nav.size = Vector2(1280.0, 720.0)
	hud.add_child(_edge_nav)

	var bar := ColorRect.new()
	bar.color = Color(0.043, 0.106, 0.169, 0.80)
	bar.position = Vector2(16, 12)
	bar.size = Vector2(810, 40)
	hud.add_child(bar)

	_hud_hp = _make_label(hud, Vector2(28, 20), 17, Color(0.95, 0.98, 1.0))
	_hud_spores = _make_label(hud, Vector2(215, 20), 17, Color(0.50, 0.90, 0.88))
	_hud_potion = _make_label(hud, Vector2(345, 20), 17, Color(0.75, 0.94, 0.88))
	_hud_goal = _make_label(hud, Vector2(515, 20), 17, Color(0.96, 0.86, 0.56))
	_hud_relics = _make_label(hud, Vector2(28, 56), 14, Color(0.84, 0.92, 0.98))

	_minimap = OpenMinimap.new()
	_minimap.position = Vector2(1068, 12)
	_minimap.size = Vector2(196, 110)
	hud.add_child(_minimap)

	_toast_label = _make_label(hud, Vector2(240, 648), 18, Color(0.98, 0.95, 0.78))
	_toast_label.size = Vector2(800, 32)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var hint := _make_label(hud, Vector2(24, 686), 14, Color(0.75, 0.84, 0.92, 0.88))
	hint.text = "大地图据点试玩（3x3 悲恸原野式）· WASD 移动 · 鼠标瞄准射击 · 空格冲刺 · E 晨露瓶 · ESC 菜单"


func _make_label(parent: Node, pos: Vector2, sz: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	lbl.add_theme_constant_override("outline_size", 3)
	parent.add_child(lbl)
	return lbl


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left = maxf(0.0, _toast_left - delta)
		_toast_label.modulate.a = minf(1.0, _toast_left * 2.0)
		if _toast_left <= 0.0:
			_toast_label.text = ""

	_update_hud()
	if _minimap and _hero:
		_minimap.update_state(Vector2(WORLD_W, WORLD_H), _hero.position, _pois, _cleared_combats)
	if _edge_nav and _cam:
		var cam_center := _cam.get_screen_center_position()
		_edge_nav.update_nav(cam_center, _pois, _cleared_combats)

	if _run_finished:
		return
	if RunState.health <= 0:
		_finish_run(false)
		return
	if _relic_picking:
		return

	_check_poi_triggers()
	_check_active_poi_clear()


func _check_poi_triggers() -> void:
	if _active_poi_idx >= 0:
		return
	for i in _pois.size():
		var poi: Dictionary = _pois[i]
		if poi["state"] != "idle":
			continue
		var dist := _hero.position.distance_to(poi["pos"])
		if dist <= poi["radius"]:
			if poi["kind"] == "boss" and _cleared_combats < 2:
				poi["label"].text = "守卫祭坛（需净化 %d/2 处）" % _cleared_combats
				continue
			_activate_poi(i)
			break


func _activate_poi(idx: int) -> void:
	_active_poi_idx = idx
	var poi: Dictionary = _pois[idx]
	poi["state"] = "active"
	var ring: PoiRing = poi["ring"]
	ring.active_fight = true

	var kind: String = poi["kind"]
	if kind == "combat":
		_show_toast("触发据点战斗：%s！" % poi["title"])
		var count := RunRNG.rng.randi_range(3, 4)
		for k in count:
			var angle := (TAU / count) * k + RunRNG.rng.randf_range(-0.3, 0.3)
			var spawn_pos: Vector2 = poi["pos"] + Vector2.RIGHT.rotated(angle) * 145.0
			var kinds: Array[String] = ["beetle", "sprout", "mushroom"]
			_spawn_enemy(kinds[RunRNG.rng.randi() % kinds.size()], spawn_pos)
	elif kind == "relic":
		_show_toast("晶灵古树守护者苏醒！击败它们即可挑选遗物")
		_spawn_enemy("sprout", poi["pos"] + Vector2(-120.0, 50.0))
		_spawn_enemy("beetle", poi["pos"] + Vector2(120.0, 50.0))
	elif kind == "boss":
		_show_toast("第 1 层守卫降临！")
		_setup_bgm("bgm_boss_test.ogg")
		_spawn_enemy("guard", poi["pos"] + Vector2(0.0, -90.0))


func _spawn_enemy(kind: String, pos: Vector2) -> void:
	var e := Area2D.new()
	e.set_script(ENEMY_SCRIPT)
	e.setup(kind)
	e.position = Vector2(
		clampf(pos.x, 120.0, WORLD_W - 120.0),
		clampf(pos.y, 140.0, WORLD_H - 120.0)
	)
	_entities.add_child(e)


func _check_active_poi_clear() -> void:
	if _active_poi_idx < 0:
		return
	var alive := get_tree().get_nodes_in_group("enemy").size()
	if alive > 0:
		return
	var poi: Dictionary = _pois[_active_poi_idx]
	poi["state"] = "cleared"
	var ring: PoiRing = poi["ring"]
	ring.active_fight = false
	ring.cleared = true
	poi["label"].text = poi["title"] + "（已净化）"
	poi["label"].add_theme_color_override("font_color", Color(0.55, 0.68, 0.78, 0.75))

	var kind: String = poi["kind"]
	_active_poi_idx = -1
	if kind == "combat":
		_cleared_combats += 1
		RunState.on_combat_room_cleared()
		RunState.add_spores(6)
		if _cleared_combats == 2:
			_show_toast("已净化 2 处侵蚀点！第 1 层守卫祭坛（北方）已解锁！")
		else:
			_show_toast("据点已净化！获得 6 孢子")
	elif kind == "relic":
		_open_relic_picker()
	elif kind == "boss":
		_finish_run(true)


func _open_relic_picker() -> void:
	_relic_picking = true
	_hero.input_locked = true
	var choices: Array[String] = RELIC_DB.pick_three(RunState.relics, RunRNG.rng)
	if choices.is_empty():
		_relic_picking = false
		_hero.input_locked = false
		RunState.add_spores(10)
		_show_toast("遗物已全部拥有，获得 10 孢子！")
		return

	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)

	_relic_panel = PanelContainer.new()
	_relic_panel.position = Vector2(210, 175)
	_relic_panel.size = Vector2(860, 350)
	layer.add_child(_relic_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	_relic_panel.add_child(vbox)

	var title := Label.new()
	title.text = "晶灵古树的馈赠 · 选择 1 件遗物"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	vbox.add_child(title)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 20)
	vbox.add_child(hbox)

	_relic_cards.clear()
	for relic_id in choices:
		var r: Dictionary = RELIC_DB.RELICS.get(relic_id, {})
		if r.is_empty():
			continue
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(250, 230)
		btn.text = "%s\n\n%s" % [r["name"], r["desc"]]
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var tex: Texture2D = RELIC_DB.load_icon(r["icon"])
		if tex:
			btn.icon = tex
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			btn.expand_icon = true
		var chosen_id: String = relic_id
		var relic_name: String = r["name"]
		btn.pressed.connect(func() -> void:
			RunState.add_relic(chosen_id)
			Sfx.play("relic", -8.0)
			layer.queue_free()
			_relic_picking = false
			_hero.input_locked = false
			_show_toast("获得遗物：%s！" % relic_name)
		)
		hbox.add_child(btn)


func _finish_run(victory: bool) -> void:
	_run_finished = true
	_hero.input_locked = true
	SaveState.bank_run_spores(RunState.spores, victory)

	_result_layer = CanvasLayer.new()
	_result_layer.layer = 40
	add_child(_result_layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(370, 210)
	panel.size = Vector2(540, 290)
	_result_layer.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var ttl := Label.new()
	ttl.text = "大地图守卫讨伐成功！" if victory else "探索失败"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 26)
	vbox.add_child(ttl)

	var info := Label.new()
	info.text = "本局带回孢子：%d · 累计库存：%d" % [RunState.spores, SaveState.spores_bank]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 18)
	vbox.add_child(info)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 20)
	vbox.add_child(btns)

	var retry := Button.new()
	retry.text = "再探一次大地图"
	retry.custom_minimum_size = Vector2(180, 46)
	retry.pressed.connect(func() -> void:
		get_tree().reload_current_scene()
	)
	btns.add_child(retry)

	var hub_btn := Button.new()
	hub_btn.text = "回到据点「灯下」"
	hub_btn.custom_minimum_size = Vector2(180, 46)
	hub_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/hub.tscn")
	)
	btns.add_child(hub_btn)


func _update_hud() -> void:
	_hud_hp.text = "生命 %d/%d · 护盾 %d" % [RunState.health, RunState.max_health, RunState.shield]
	_hud_spores.text = "孢子 %d" % RunState.spores
	_hud_potion.text = "晨露瓶 %d/1 [E]" % RunState.potions
	_hud_goal.text = "净化据点 %d/2（解锁守卫）" % mini(2, _cleared_combats)
	var names: Array[String] = []
	for id in RunState.relics:
		var info: Dictionary = RELIC_DB.RELICS.get(id, {})
		if not info.is_empty():
			names.append(str(info["name"]))
	_hud_relics.text = "遗物：" + ("、".join(names) if not names.is_empty() else "无")


func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_left = 3.5


func _setup_bgm(filename: String) -> void:
	var stream := Sfx.load_bgm(filename)
	if stream:
		if _bgm_player == null:
			_bgm_player = AudioStreamPlayer.new()
			_bgm_player.volume_db = Sfx.bgm_db()
			add_child(_bgm_player)
			Sfx.bgm_volume_changed.connect(func(db: float) -> void: _bgm_player.volume_db = db)
		_bgm_player.stream = stream
		_bgm_player.play()


func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img:
		return ImageTexture.create_from_image(img)
	return null


class WorldBorder extends Node2D:
	var world_size := Vector2(3840.0, 2160.0)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, world_size), Color(0.03, 0.08, 0.14, 0.85), false, 32.0)


class StartGlow extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2.ZERO, 150.0, Color(0.95, 0.82, 0.45, 0.08))
		draw_circle(Vector2.ZERO, 75.0, Color(0.98, 0.88, 0.56, 0.14))


class PoiRing extends Node2D:
	var ring_radius := 200.0
	var base_color := Color(0.95, 0.62, 0.25)
	var active_fight := false
	var cleared := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if cleared:
			draw_arc(Vector2.ZERO, ring_radius * 0.7, 0.0, TAU, 48, Color(0.45, 0.65, 0.72, 0.22), 2.0)
			return
		var pulse := 1.0 + sin(_t * 2.5) * 0.03
		var alpha := 0.55 if active_fight else 0.34
		draw_arc(Vector2.ZERO, ring_radius * pulse, 0.0, TAU, 64, Color(base_color.r, base_color.g, base_color.b, alpha), 3.5)
		draw_circle(Vector2.ZERO, 55.0, Color(base_color.r, base_color.g, base_color.b, 0.10))
		# 冲天微光柱（悲恸原野式远距离指引）
		draw_rect(Rect2(-10.0, -520.0, 20.0, 520.0), Color(base_color.r, base_color.g, base_color.b, 0.08))
		draw_rect(Rect2(-3.0, -520.0, 6.0, 520.0), Color(base_color.r, base_color.g, base_color.b, 0.18))


class OpenMinimap extends Control:
	var _world := Vector2(3840.0, 2160.0)
	var _player := Vector2.ZERO
	var _pois: Array[Dictionary] = []
	var _cleared_combats := 0

	func update_state(world: Vector2, player: Vector2, pois: Array[Dictionary], cleared_combats: int) -> void:
		_world = world
		_player = player
		_pois = pois
		_cleared_combats = cleared_combats
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.085, 0.14, 0.85))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.62, 0.72, 0.45), false, 1.5)
		for p in _pois:
			var pt := Vector2(p["pos"].x / _world.x * size.x, p["pos"].y / _world.y * size.y)
			var col: Color = p["color"]
			if p["state"] == "cleared":
				col = Color(0.35, 0.45, 0.52, 0.5)
			elif p["kind"] == "boss" and _cleared_combats < 2:
				col = Color(0.55, 0.30, 0.35, 0.65)
			draw_circle(pt, 5.0, col)
		var pp := Vector2(_player.x / _world.x * size.x, _player.y / _world.y * size.y)
		draw_circle(pp, 4.5, Color(0.95, 1.0, 1.0))


class EdgeNav extends Control:
	var _cam_center := Vector2(640.0, 360.0)
	var _pois: Array[Dictionary] = []
	var _cleared_combats := 0

	func update_nav(cam_center: Vector2, pois: Array[Dictionary], cleared_combats: int) -> void:
		_cam_center = cam_center
		_pois = pois
		_cleared_combats = cleared_combats
		queue_redraw()

	func _draw() -> void:
		var half := Vector2(640.0, 360.0)
		for p in _pois:
			if p["state"] == "cleared":
				continue
			if p["kind"] == "boss" and _cleared_combats < 2:
				continue
			var rel: Vector2 = p["pos"] - _cam_center
			if absf(rel.x) <= half.x - 40.0 and absf(rel.y) <= half.y - 40.0:
				continue
			var dir := rel.normalized()
			var sx := (half.x - 46.0) / maxf(0.001, absf(dir.x))
			var sy := (half.y - 46.0) / maxf(0.001, absf(dir.y))
			var edge_pos := half + dir * minf(sx, sy)
			var col: Color = p["color"]
			var perp := Vector2(-dir.y, dir.x)
			var pts := PackedVector2Array([
				edge_pos + dir * 11.0,
				edge_pos - dir * 7.0 + perp * 8.0,
				edge_pos - dir * 7.0 - perp * 8.0,
			])
			draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.90))
