extends Node2D
## 阶段 C 可玩第 1 层地牢：8 房间带种子生成 + 清房开门 + 宝箱遗物三选一 + 晨露瓶(E) + 守卫战。

const GROUND := "res://assets/smoke/gemini/layer_ground.png"
const EDGE := "res://assets/smoke/gemini/layer_edge.png"
const LIGHT := "res://assets/smoke/gemini/layer_light.png"
const HERO_SCENE := preload("res://scenes/hero.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const POTION_SCRIPT := preload("res://scripts/potion_pickup.gd")
const DungeonGen := preload("res://scripts/dungeon_gen.gd")
const RelicDB := preload("res://scripts/relic_db.gd")

const DOOR_POS := {
	Vector2i.UP: Vector2(640.0, 224.0),
	Vector2i.DOWN: Vector2(640.0, 636.0),
	Vector2i.LEFT: Vector2(118.0, 425.0),
	Vector2i.RIGHT: Vector2(1162.0, 425.0),
}

const ENTRY_SPAWN := {
	Vector2i.UP: Vector2(640.0, 570.0),
	Vector2i.DOWN: Vector2(640.0, 282.0),
	Vector2i.LEFT: Vector2(1095.0, 425.0),
	Vector2i.RIGHT: Vector2(185.0, 425.0),
}

var _rooms := {}
var _cur_coord := Vector2i.ZERO
var _world: Node2D
var _hero: Node2D
var _door_visual: DoorVisual
var _chest_visual: ChestVisual
var _minimap: MinimapVisual
var _bgm: AudioStreamPlayer
var _cur_bgm := ""

var _alive := 0
var _ended := false
var _settled := false
var _choosing_relic := false
var _transition_cd := 0.0
var _pending_choices: Array[String] = []

var _hp_label: Label
var _spore_label: Label
var _potion_label: Label
var _relic_label: Label
var _room_label: Label
var _boss_bar_bg: ColorRect
var _boss_bar_fill: ColorRect
var _boss_label: Label
var _banner: Label
var _toast: Label
var _toast_left := 0.0
var _end_panel: Control
var _relic_modal: Control
var _relic_cards: Array[Button] = []


func _ready() -> void:
	RunState.reset_run()
	RunRNG.begin_run(20261213)
	InputRouter.testing = false
	_rooms = DungeonGen.generate(RunRNG.rng)

	_build_layers()
	_door_visual = DoorVisual.new()
	_door_visual.z_index = -1
	add_child(_door_visual)

	_world = Node2D.new()
	_world.name = "YSortedWorld"
	_world.y_sort_enabled = true
	add_child(_world)

	_chest_visual = ChestVisual.new()
	_chest_visual.position = Vector2(640.0, 420.0)
	_chest_visual.visible = false
	_world.add_child(_chest_visual)

	_hero = HERO_SCENE.instantiate()
	_hero.position = Vector2(640.0, 460.0)
	_world.add_child(_hero)

	_build_hud()
	_build_relic_modal()

	RunState.health_changed.connect(_refresh_hud)
	RunState.shield_changed.connect(_refresh_hud)
	RunState.spores_changed.connect(_refresh_hud)
	RunState.potions_changed.connect(_refresh_hud)
	RunState.relics_changed.connect(_refresh_hud)
	RunState.player_died.connect(_on_player_died)

	for c in _rooms.keys():
		print("[StageC] room ", c, " type=", _rooms[c]["type"], " nbs=", _rooms[c]["neighbors"])
	_enter_room(Vector2i.ZERO, false)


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
	panel.size = Vector2(720, 40)
	panel.color = Color(0.043, 0.106, 0.169, 0.72)
	panel.z_index = 20
	add_child(panel)

	_hp_label = _make_label(Vector2(32, 20), 17, Color(0.918, 0.949, 0.969))
	_spore_label = _make_label(Vector2(210, 20), 17, Color(0.498, 0.890, 0.878))
	_potion_label = _make_label(Vector2(335, 20), 17, Color(0.32, 0.88, 0.72))
	_room_label = _make_label(Vector2(495, 20), 17, Color(0.910, 0.635, 0.294))

	_relic_label = _make_label(Vector2(24, 58), 14, Color(0.75, 0.86, 0.94))

	_minimap = MinimapVisual.new()
	_minimap.position = Vector2(1100, 14)
	_minimap.z_index = 22
	add_child(_minimap)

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

	_boss_label = _make_label(Vector2(560, 80), 15, Color(0.918, 0.949, 0.969))
	_boss_label.text = "第 1 层守卫 · 古树石傀儡"
	_boss_label.visible = false

	_toast = _make_label(Vector2(390, 104), 18, Color(0.498, 0.890, 0.878))
	_toast.size = Vector2(500, 32)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.visible = false

	_end_panel = Control.new()
	_end_panel.visible = false
	_end_panel.z_index = 30
	add_child(_end_panel)

	var end_bg := ColorRect.new()
	end_bg.position = Vector2(270, 265)
	end_bg.size = Vector2(740, 210)
	end_bg.color = Color(0.043, 0.106, 0.169, 0.88)
	_end_panel.add_child(end_bg)

	_banner = Label.new()
	_banner.position = Vector2(290, 286)
	_banner.size = Vector2(700, 90)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	_banner.add_theme_font_size_override("font_size", 28)
	_end_panel.add_child(_banner)

	var hub_btn := Button.new()
	hub_btn.position = Vector2(410, 400)
	hub_btn.size = Vector2(220, 46)
	hub_btn.text = "回到「灯下」（升级）"
	hub_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/hub.tscn"))
	_end_panel.add_child(hub_btn)

	var retry_btn := Button.new()
	retry_btn.position = Vector2(660, 400)
	retry_btn.size = Vector2(200, 46)
	retry_btn.text = "再来一局 [R]"
	retry_btn.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_end_panel.add_child(retry_btn)

	var hint := _make_label(Vector2(24, 688), 16, Color(0.561, 0.702, 0.788))
	hint.text = "WASD 移动 · 鼠标瞄准 · 左键连射 · 空格/右键冲刺 · E 喝晨露瓶 · R 重开"


func _make_label(pos: Vector2, font_sz: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.position = pos
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.z_index = 21
	add_child(lbl)
	return lbl


func _build_relic_modal() -> void:
	_relic_modal = Control.new()
	_relic_modal.position = Vector2.ZERO
	_relic_modal.size = Vector2(1280, 720)
	_relic_modal.visible = false
	_relic_modal.z_index = 40
	add_child(_relic_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.02, 0.06, 0.10, 0.72)
	_relic_modal.add_child(dim)

	var title := Label.new()
	title.position = Vector2(340, 140)
	title.size = Vector2(600, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "森林遗物三选一（点击或按 1 / 2 / 3 选择）"
	title.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	title.add_theme_font_size_override("font_size", 24)
	_relic_modal.add_child(title)

	for i in 3:
		var btn := Button.new()
		btn.position = Vector2(215 + i * 295, 220)
		btn.size = Vector2(260, 250)
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = true
		var idx := i
		btn.pressed.connect(func() -> void: _pick_relic(idx))
		_relic_modal.add_child(btn)
		_relic_cards.append(btn)


func _refresh_hud(_a = null, _b = null) -> void:
	_hp_label.text = "生命 %d/%d · 护盾 %d" % [RunState.health, RunState.max_health, RunState.shield]
	_spore_label.text = "孢子 %d" % RunState.spores
	_potion_label.text = "晨露瓶 %d/1 [E]" % RunState.potions
	var names: Array[String] = []
	for rid in RunState.relics:
		if RelicDB.RELICS.has(rid):
			names.append(RelicDB.RELICS[rid]["name"])
	_relic_label.text = "遗物：" + ("、".join(names) if not names.is_empty() else "无")
	if _rooms.has(_cur_coord):
		var r: Dictionary = _rooms[_cur_coord]
		var rname := "起点"
		match r["type"]:
			"combat":
				rname = "战斗房 %d/5" % r["combat_order"]
			"treasure":
				rname = "宝箱房"
			"boss":
				rname = "守卫房"
		var dirs: Array[String] = []
		for nb in r["neighbors"]:
			var d: Vector2i = nb - _cur_coord
			if d == Vector2i.UP: dirs.append("上")
			elif d == Vector2i.DOWN: dirs.append("下")
			elif d == Vector2i.LEFT: dirs.append("左")
			elif d == Vector2i.RIGHT: dirs.append("右")
		_room_label.text = "%s (%s) 门:%s" % [rname, "已清" if r["cleared"] else "战斗中", "/".join(dirs)]


func _enter_room(coord: Vector2i, clear_transient := true) -> void:
	_cur_coord = coord
	var room: Dictionary = _rooms[coord]
	room["visited"] = true

	if clear_transient:
		for child in _world.get_children():
			if child != _hero and child != _chest_visual:
				child.queue_free()
		for child in get_children():
			if child.get_script() and child != self:
				var sp: String = child.get_script().resource_path
				if sp.ends_with("projectile.gd") or sp.ends_with("enemy_bullet.gd") or sp.ends_with("death_burst.gd"):
					child.queue_free()

	_boss_bar_bg.visible = false
	_boss_bar_fill.visible = false
	_boss_label.visible = false

	_chest_visual.visible = (room["type"] == "treasure" and not room["opened"])

	if room["type"] == "boss" and not room["cleared"]:
		_setup_bgm("bgm_boss_test.ogg")
	else:
		_setup_bgm("bgm_combat_test.ogg")

	if not room["cleared"]:
		_spawn_room_enemies(room)

	_door_visual.update_state(room, _rooms)
	_minimap.update_map(_rooms, _cur_coord)
	_refresh_hud()


func _spawn_room_enemies(room: Dictionary) -> void:
	var list: Array[String] = []
	if room["type"] == "boss":
		list = ["guard", "sprout", "sprout"]
	else:
		match room["combat_order"]:
			1:
				list = ["sprout", "sprout", "beetle"]
			2:
				list = ["sprout", "beetle", "beetle", "sprout"]
			3:
				list = ["sprout", "beetle", "mushroom"]
			4:
				list = ["beetle", "beetle", "mushroom", "sprout"]
			_:
				list = ["mushroom", "mushroom", "beetle", "sprout"]

	_alive = list.size()
	var has_boss := false
	for kind in list:
		var e := Area2D.new()
		e.set_script(ENEMY_SCRIPT)
		e.setup(kind)
		var sx := RunRNG.rng.randf_range(180.0, 1100.0)
		var sy := RunRNG.rng.randf_range(250.0, 590.0)
		if Vector2(sx, sy).distance_to(_hero.position) < 200.0:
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


func _process(delta: float) -> void:
	_transition_cd = maxf(0.0, _transition_cd - delta)
	if _toast_left > 0.0:
		_toast_left = maxf(0.0, _toast_left - delta)
		if _toast_left <= 0.0 and _toast:
			_toast.visible = false
	if _ended or _choosing_relic or not _rooms.has(_cur_coord):
		return

	var room: Dictionary = _rooms[_cur_coord]
	# 宝箱房触碰开启遗物三选一
	if room["type"] == "treasure" and not room["opened"]:
		if _hero.position.distance_to(_chest_visual.position) <= 56.0:
			room["opened"] = true
			_chest_visual.visible = false
			if RunState.potions < 1:
				var pot := Node2D.new()
				pot.set_script(POTION_SCRIPT)
				pot.position = Vector2(640.0, 495.0)
				_world.add_child(pot)
			_open_relic_picker()
			return

	# 清房后走进光门切换房间
	if room["cleared"] and _transition_cd <= 0.0:
		for nb in room["neighbors"]:
			var dir: Vector2i = nb - _cur_coord
			if DOOR_POS.has(dir) and _hero.position.distance_to(DOOR_POS[dir]) <= 38.0:
				_transition_cd = 0.45
				_hero.position = ENTRY_SPAWN[dir]
				_enter_room(nb, true)
				return


func _open_relic_picker() -> void:
	_choosing_relic = true
	_hero.input_locked = true
	_pending_choices = RelicDB.pick_three(RunState.relics, RunRNG.rng)
	for i in 3:
		var btn := _relic_cards[i]
		if i < _pending_choices.size():
			var rid := _pending_choices[i]
			var info: Dictionary = RelicDB.RELICS[rid]
			btn.visible = true
			btn.text = "[%d] %s（%s）\n\n%s" % [i + 1, info["name"], info["tag"], info["desc"]]
			btn.icon = RelicDB.load_icon(info["icon"])
		else:
			btn.visible = false
	_relic_modal.visible = true


func _show_toast(msg: String) -> void:
	if _toast:
		_toast.text = msg
		_toast.visible = true
		_toast_left = 1.8


func _pick_relic(idx: int) -> void:
	if not _choosing_relic or idx < 0 or idx >= _pending_choices.size():
		return
	var rid := _pending_choices[idx]
	Sfx.play("relic", -8.0)
	RunState.add_relic(rid)
	_show_toast("获得遗物：" + RelicDB.RELICS[rid]["name"])
	_choosing_relic = false
	_hero.input_locked = false
	_relic_modal.visible = false
	_refresh_hud()


func _on_boss_hp_changed(cur: int, maximum: int) -> void:
	var ratio := clampf(float(cur) / float(maxi(1, maximum)), 0.0, 1.0)
	_boss_bar_fill.size.x = 396.0 * ratio
	if cur <= 0:
		_boss_bar_bg.visible = false
		_boss_bar_fill.visible = false
		_boss_label.visible = false


func _on_enemy_died(_kind: String, is_boss: bool) -> void:
	_alive -= 1
	if _alive <= 0 and not _ended:
		var room: Dictionary = _rooms[_cur_coord]
		room["cleared"] = true
		if room["type"] == "combat":
			RunState.on_combat_room_cleared()
			if RunState.potions == 0 and (room["combat_order"] == 3 or RunRNG.rng.randf() < 0.3):
				var pot := Node2D.new()
				pot.set_script(POTION_SCRIPT)
				pot.position = Vector2(640.0, 425.0)
				_world.add_child(pot)
		_door_visual.update_state(room, _rooms)
		_minimap.update_map(_rooms, _cur_coord)
		_refresh_hud()
		if is_boss or room["type"] == "boss":
			_finish_run(true)


func _on_player_died() -> void:
	_finish_run(false)


func _finish_run(won: bool) -> void:
	_ended = true
	if not _settled:
		_settled = true
		SaveState.bank_run_spores(RunState.spores, won)
	var title := "第 1 层守卫已击败！" if won else "微光耗尽…"
	_banner.text = "%s 本局收集 %d 孢子（已存入灯下，累计 %d 孢子）" % [title, RunState.spores, SaveState.spores_bank]
	_end_panel.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _choosing_relic:
			if event.keycode == KEY_1:
				_pick_relic(0)
			elif event.keycode == KEY_2:
				_pick_relic(1)
			elif event.keycode == KEY_3:
				_pick_relic(2)
			return
		if event.keycode == KEY_R:
			get_tree().reload_current_scene()
		elif _ended and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
			get_tree().change_scene_to_file("res://scenes/hub.tscn")


func _setup_bgm(filename: String) -> void:
	if _cur_bgm == filename:
		return
	var path := ProjectSettings.globalize_path("res://../reports/smoke-test/" + filename)
	if not FileAccess.file_exists(path):
		return
	var stream := AudioStreamOggVorbis.load_from_file(path)
	if stream:
		_cur_bgm = filename
		stream.loop = true
		if not _bgm:
			_bgm = AudioStreamPlayer.new()
			_bgm.volume_db = Sfx.bgm_db()
			add_child(_bgm)
		Sfx.bgm_volume_changed.connect(func(db: float) -> void: _bgm.volume_db = db)
		_bgm.stream = stream
		_bgm.play()


class DoorVisual extends Node2D:
	var _room := {}
	var _rooms := {}
	var _t := 0.0

	func update_state(room: Dictionary, all_rooms: Dictionary) -> void:
		_room = room
		_rooms = all_rooms
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if _room.is_empty():
			return
		var cleared: bool = _room.get("cleared", false)
		var cur: Vector2i = _room.get("coord", Vector2i.ZERO)
		for nb in _room.get("neighbors", []):
			var dir: Vector2i = nb - cur
			if not DOOR_POS.has(dir):
				continue
			var p: Vector2 = DOOR_POS[dir]
			var nb_type: String = _rooms[nb]["type"] if _rooms.has(nb) else "combat"
			if not cleared:
				draw_circle(p, 22.0, Color(0.769, 0.345, 0.431, 0.30))
				draw_arc(p, 18.0, 0.0, TAU, 24, Color(0.910, 0.635, 0.294, 0.78), 2.5)
			else:
				var pulse := 1.0 + sin(_t * 4.0) * 0.1
				var ring_col := Color(0.498, 0.890, 0.878, 0.85)
				if nb_type == "boss":
					ring_col = Color(0.769, 0.345, 0.431, 0.92)
				elif nb_type == "treasure":
					ring_col = Color(0.910, 0.635, 0.294, 0.92)
				draw_circle(p, 24.0 * pulse, Color(ring_col.r, ring_col.g, ring_col.b, 0.22))
				draw_arc(p, 19.0 * pulse, 0.0, TAU, 24, ring_col, 2.5)
				draw_circle(p, 6.0, Color(0.92, 1.0, 1.0, 0.85))


class ChestVisual extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var bob := sin(_t * 3.0) * 3.0
		draw_circle(Vector2(0, 8), 28.0, Color(0.043, 0.106, 0.169, 0.42))
		draw_circle(Vector2(0, -10 + bob), 34.0, Color(0.910, 0.635, 0.294, 0.18))
		draw_rect(Rect2(-20, -24 + bob, 40, 28), Color(0.54, 0.38, 0.22, 1.0))
		draw_rect(Rect2(-20, -24 + bob, 40, 10), Color(0.910, 0.635, 0.294, 0.95))
		draw_rect(Rect2(-4, -15 + bob, 8, 8), Color(0.498, 0.890, 0.878, 1.0))


class MinimapVisual extends Node2D:
	var _rooms := {}
	var _cur := Vector2i.ZERO

	func update_map(rooms: Dictionary, cur: Vector2i) -> void:
		_rooms = rooms
		_cur = cur
		queue_redraw()

	func _draw() -> void:
		if _rooms.is_empty():
			return
		draw_rect(Rect2(0, 0, 164, 118), Color(0.043, 0.106, 0.169, 0.72))
		var center := Vector2(82, 59)
		var step := 22.0
		for c in _rooms.keys():
			var r: Dictionary = _rooms[c]
			var p1 := center + Vector2(c - _cur) * step
			if absf(p1.x - 82.0) > 68.0 or absf(p1.y - 59.0) > 46.0:
				continue
			for nb in r["neighbors"]:
				var p2 := center + Vector2(nb - _cur) * step
				if absf(p2.x - 82.0) <= 68.0 and absf(p2.y - 59.0) <= 46.0:
					draw_line(p1, p2, Color(0.75, 0.90, 0.96, 0.85), 3.0)
		for c in _rooms.keys():
			var r: Dictionary = _rooms[c]
			var pos := center + Vector2(c - _cur) * step
			if absf(pos.x - 82.0) > 68.0 or absf(pos.y - 59.0) > 46.0:
				continue
			var col := Color(0.28, 0.38, 0.46, 0.55)
			if c == _cur:
				col = Color(0.498, 0.890, 0.878, 0.95)
			elif r["type"] == "boss":
				col = Color(0.769, 0.345, 0.431, 0.85)
			elif r["type"] == "treasure":
				col = Color(0.910, 0.635, 0.294, 0.85)
			elif r["cleared"]:
				col = Color(0.561, 0.702, 0.788, 0.72)
			draw_rect(Rect2(pos - Vector2(7, 7), Vector2(14, 14)), col)
			if c == _cur:
				draw_rect(Rect2(pos - Vector2(8, 8), Vector2(16, 16)), Color(0.95, 1.0, 1.0, 0.9), false, 1.5)
