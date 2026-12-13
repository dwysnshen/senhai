extends Node2D
## 第 1 层地牢（v0.2 立体化长房 2560×1280）：
## 同层双生态轮换池（【遗忘林道】 / 【迷雾浅滩】）+ 4 套地形拓扑（残道/双桥/圆坛/林荫）
## + 地面分区/浅水洼涟漪/残灯光晕/斜射光束/漂浮孢子尘 + 立体古树石拱门 + 掩体挡弹幕。

const GROUND_TILE := "res://assets/smoke/layer1_forest/ground_forest_path.png"
const PILLAR_TEX := "res://assets/smoke/open_world/poi_monolith.png"
const LANTERN_TEX := "res://assets/smoke/layer1_forest/prop_lantern_ruin.png"
const WALL_TEX := "res://assets/smoke/layer1_forest/prop_broken_wall.png"
const LOG_TEX := "res://assets/smoke/layer1_forest/prop_fallen_log.png"
const ARCH_TEX := "res://assets/smoke/layer1_forest/door_arch.png"
const BG_HORIZON_TEX := "res://assets/smoke/layer1_forest/bg_forest_horizon.png"
const FG_UNDERGROWTH_TEX := "res://assets/smoke/layer1_forest/fg_forest_undergrowth.png"
const PUDDLE_TEX := "res://assets/smoke/layer1_forest/prop_puddle.png"

const HERO_SCENE := preload("res://scenes/hero.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const POTION_SCRIPT := preload("res://scripts/potion_pickup.gd")
const RelicDB := preload("res://scripts/relic_db.gd")

const ROOM_W := 2800.0
const ROOM_H := 880.0
const TOTAL_DEPTH := 8

const DOOR_POS := {
	Vector2i.UP: Vector2(2535.0, 435.0),
	Vector2i.RIGHT: Vector2(2625.0, 580.0),
	Vector2i.DOWN: Vector2(2535.0, 725.0),
}

const DOOR_META := {
	"relic": {"title": "◆ 遗物", "color": Color(0.42, 0.90, 0.92)},
	"spores": {"title": "● 孢子+", "color": Color(0.38, 0.88, 0.68)},
	"rest": {"title": "✚ 休整", "color": Color(0.56, 0.94, 0.56)},
	"elite": {"title": "★ 精英", "color": Color(0.95, 0.68, 0.28)},
	"shop": {"title": "◈ 商人", "color": Color(0.98, 0.84, 0.36)},
	"event": {"title": "✧ 奇遇", "color": Color(0.76, 0.62, 0.98)},
	"boss": {"title": "☠ 守卫", "color": Color(0.92, 0.34, 0.44)},
	"next_floor": {"title": "✦ 第 2 层", "color": Color(0.35, 0.92, 0.96)},
}

const LAYER_POOLS := {
	"forgotten_road": {
		"name": "遗忘林道",
		"desc": "古道石砖 · 门池均衡稳健",
		"tint": Color(0.84, 0.90, 0.96, 1.0),
		"ray_color": Color(0.92, 0.84, 0.56, 0.055),
		"dust_color": Color(0.65, 0.92, 0.88, 0.55),
	},
	"mist_shoals": {
		"name": "迷雾浅滩",
		"desc": "荧光水泽 · 孢子与精英偏多",
		"tint": Color(0.74, 0.88, 0.95, 1.0),
		"ray_color": Color(0.42, 0.88, 0.90, 0.06),
		"dust_color": Color(0.48, 0.95, 0.82, 0.65),
	},
}

var _layer_pool := "forgotten_road"
var _floor_num := 1
var _depth := 1
var _boss_name := "第 1 层守卫 · 古树石傀儡"
var _layout := 0
var _room_type := "start"
var _room_cleared := false
var _chest_opened := false
var _history: Array[String] = ["start"]
var _doors: Array[Dictionary] = []
var _obstacles: Array[Dictionary] = []  # [{ "pos": Vector2, "radius": float, "blocks_bullets": bool }]
var _puddles: Array[Dictionary] = []    # [{ "pos": Vector2, "rx": float, "ry": float }]

var _world: Node2D
var _props_root: Node2D
var _doors_root: Node2D
var _puddles_root: Node2D
var _bg_root: Node2D
var _fg_root: Node2D
var _walk_floor_poly: Polygon2D
var _floor_deco: FloorDeco
var _atmo_layer: AtmosphereLayer
var _hero: Node2D
var _cam: Camera2D
var _chest_visual: ChestVisual
var _progress_bar: FloorProgressBar
var _door_hint_arrow: DoorHintArrow
var _bgm: AudioStreamPlayer
var _cur_bgm := ""
var _ripple_cd := 0.0

var _alive := 0
var _ended := false
var _settled := false
var _choosing_relic := false
var _transition_cd := 0.0
var _pending_choices: Array[String] = []
var _cur_door_faction := ""
var _starter_picked := false

var _hp_label: Label
var _spore_label: Label
var _potion_label: Label
var _relic_label: Label
var _room_label: Label
var _pool_label: Label
var _skill_label: Label
var _resonance_label: Label
var _modal_title: Label
var _boss_bar_bg: ColorRect
var _boss_bar_fill: ColorRect
var _boss_phase_tick: ColorRect
var _boss_label: Label
var _story_idx := 0
var _banner: Label
var _toast: Label
var _toast_left := 0.0
var _faction_pills: Dictionary = {}
var _relic_strip: HBoxContainer
var _res_banner: ColorRect
var _res_banner_lbl: Label
var _res_banner_left := 0.0
var _end_stats_lbl: Label
var _end_build_lbl: Label
var _end_panel: Control
var _relic_modal: Control
var _event_modal: Control
var _event_title: Label
var _event_btns: Array[Button] = []
var _event_mode := ""
var _shop_offers: Array[Dictionary] = []
var _relic_cards: Array[Button] = []


func _ready() -> void:
	RunState.reset_run()
	RunRNG.begin_run(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF)
	InputRouter.testing = false
	_layer_pool = "forgotten_road" if RunRNG.rng.randf() < 0.6 else "mist_shoals"

	_build_layers()

	_world = Node2D.new()
	_world.name = "YSortedWorld"
	_world.y_sort_enabled = true
	add_child(_world)

	_props_root = Node2D.new()
	_props_root.name = "Props"
	_props_root.y_sort_enabled = true
	_world.add_child(_props_root)

	_doors_root = Node2D.new()
	_doors_root.name = "Doors"
	_doors_root.y_sort_enabled = true
	_world.add_child(_doors_root)

	_chest_visual = ChestVisual.new()
	_chest_visual.position = Vector2(2040.0, 580.0)
	_chest_visual.visible = false
	_world.add_child(_chest_visual)

	_hero = HERO_SCENE.instantiate()
	_hero.position = Vector2(240.0, 650.0)
	_hero.move_bounds = Rect2(95.0, 340.0, ROOM_W - 190.0, 480.0)
	_hero.walk_clamp_fn = Callable(self, "_clamp_walkable")
	_world.add_child(_hero)

	_cam = Camera2D.new()
	_cam.limit_left = 0
	_cam.limit_top = 0
	_cam.limit_right = int(ROOM_W)
	_cam.limit_bottom = int(ROOM_H)
	_cam.zoom = Vector2(0.96, 0.96)
	_cam.position_smoothing_enabled = true
	_cam.position_smoothing_speed = 8.0
	_hero.add_child(_cam)

	_atmo_layer = AtmosphereLayer.new()
	var pcfg: Dictionary = LAYER_POOLS[_layer_pool]
	_atmo_layer.ray_color = pcfg["ray_color"]
	_atmo_layer.dust_color = pcfg["dust_color"]
	_atmo_layer.z_index = 6
	add_child(_atmo_layer)

	_build_hud()
	_build_relic_modal()

	RunState.health_changed.connect(_refresh_hud)
	RunState.shield_changed.connect(_refresh_hud)
	RunState.spores_changed.connect(_refresh_hud)
	RunState.potions_changed.connect(_refresh_hud)
	RunState.relics_changed.connect(_refresh_hud)
	RunState.player_died.connect(_on_player_died)

	_enter_stage(1, "start", false)


func _build_layers() -> void:
	var pcfg: Dictionary = LAYER_POOLS[_layer_pool]
	var bg := ColorRect.new()
	bg.color = Color(0.032, 0.070, 0.115)
	bg.size = Vector2(ROOM_W, ROOM_H)
	bg.z_index = -14
	add_child(bg)

	_walk_floor_poly = Polygon2D.new()
	_walk_floor_poly.texture = _load_tex(GROUND_TILE)
	_walk_floor_poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_walk_floor_poly.texture_scale = Vector2(1.0, 1.0 / 0.58)
	_walk_floor_poly.modulate = pcfg["tint"]
	_walk_floor_poly.z_index = -12
	add_child(_walk_floor_poly)

	_bg_root = Node2D.new()
	_bg_root.name = "BackgroundHorizon"
	_bg_root.z_index = -13
	add_child(_bg_root)

	_fg_root = Node2D.new()
	_fg_root.name = "ForegroundUndergrowth"
	_fg_root.z_index = 7
	add_child(_fg_root)

	_puddles_root = Node2D.new()
	_puddles_root.name = "Puddles"
	_puddles_root.z_index = -9
	add_child(_puddles_root)

	_floor_deco = FloorDeco.new()
	_floor_deco.room_size = Vector2(ROOM_W, ROOM_H)
	_floor_deco.is_shoals = (_layer_pool == "mist_shoals")
	_floor_deco.z_index = -10
	add_child(_floor_deco)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)

	_door_hint_arrow = DoorHintArrow.new()
	_door_hint_arrow.size = Vector2(1280.0, 720.0)
	_door_hint_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_door_hint_arrow)

	var panel := ColorRect.new()
	panel.position = Vector2(20, 12)
	panel.size = Vector2(760, 40)
	panel.color = Color(0.043, 0.106, 0.169, 0.80)
	hud.add_child(panel)

	_hp_label = _make_label(hud, Vector2(32, 20), 17, Color(0.918, 0.949, 0.969))
	_spore_label = _make_label(hud, Vector2(210, 20), 17, Color(0.498, 0.890, 0.878))
	_potion_label = _make_label(hud, Vector2(335, 20), 17, Color(0.32, 0.88, 0.72))
	_room_label = _make_label(hud, Vector2(495, 20), 17, Color(0.910, 0.635, 0.294))

	_skill_label = _make_label(hud, Vector2(24, 56), 14, Color(0.55, 0.94, 0.90))
	# 4 派系共鸣亮灯胶囊条
	var fac_row := HBoxContainer.new()
	fac_row.position = Vector2(22, 78)
	fac_row.add_theme_constant_override("separation", 8)
	hud.add_child(fac_row)
	for fid in ["gold", "aqua", "thorn", "void"]:
		var fcfg: Dictionary = RelicDB.FACTIONS[fid]
		var pill := ColorRect.new()
		pill.custom_minimum_size = Vector2(108, 22)
		pill.color = Color(0.05, 0.11, 0.17, 0.82)
		fac_row.add_child(pill)
		var lbl := Label.new()
		lbl.position = Vector2(6, 2)
		lbl.size = Vector2(96, 18)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", fcfg["color"])
		pill.add_child(lbl)
		_faction_pills[fid] = {"bg": pill, "lbl": lbl, "color": fcfg["color"], "name": fcfg["name"]}

	# 已持有遗物图标栏
	_relic_strip = HBoxContainer.new()
	_relic_strip.position = Vector2(22, 104)
	_relic_strip.add_theme_constant_override("separation", 6)
	hud.add_child(_relic_strip)

	_relic_label = _make_label(hud, Vector2(24, 134), 12, Color(0.75, 0.86, 0.94))
	_relic_label.visible = false
	_resonance_label = _make_label(hud, Vector2(24, 150), 12, Color(0.95, 0.85, 0.55))
	_resonance_label.visible = false

	# 共鸣/融合技激活横幅
	_res_banner = ColorRect.new()
	_res_banner.position = Vector2(290, 136)
	_res_banner.size = Vector2(700, 38)
	_res_banner.color = Color(0.06, 0.14, 0.22, 0.92)
	_res_banner.visible = false
	hud.add_child(_res_banner)
	_res_banner_lbl = Label.new()
	_res_banner_lbl.position = Vector2(12, 6)
	_res_banner_lbl.size = Vector2(676, 26)
	_res_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_banner_lbl.add_theme_font_size_override("font_size", 16)
	_res_banner_lbl.add_theme_color_override("font_color", Color(0.99, 0.90, 0.48))
	_res_banner.add_child(_res_banner_lbl)
	_pool_label = _make_label(hud, Vector2(1010, 62), 14, Color(0.66, 0.90, 0.92))

	_progress_bar = FloorProgressBar.new()
	_progress_bar.position = Vector2(1010, 14)
	hud.add_child(_progress_bar)

	_boss_bar_bg = ColorRect.new()
	_boss_bar_bg.position = Vector2(360, 56)
	_boss_bar_bg.size = Vector2(560, 20)
	_boss_bar_bg.color = Color(0.043, 0.106, 0.169, 0.88)
	_boss_bar_bg.visible = false
	hud.add_child(_boss_bar_bg)

	_boss_bar_fill = ColorRect.new()
	_boss_bar_fill.position = Vector2(362, 58)
	_boss_bar_fill.size = Vector2(556, 16)
	_boss_bar_fill.color = Color(0.82, 0.28, 0.38, 1.0)
	_boss_bar_fill.visible = false
	hud.add_child(_boss_bar_fill)

	_boss_phase_tick = ColorRect.new()
	_boss_phase_tick.position = Vector2(639, 56)
	_boss_phase_tick.size = Vector2(2, 20)
	_boss_phase_tick.color = Color(0.98, 0.90, 0.56, 0.85)
	_boss_phase_tick.visible = false
	hud.add_child(_boss_phase_tick)

	_boss_label = _make_label(hud, Vector2(360, 78), 15, Color(0.96, 0.94, 0.88))
	_boss_label.size = Vector2(560, 24)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.text = "☠ 第 1 层守卫 · 古树石傀儡"
	_boss_label.visible = false

	_toast = _make_label(hud, Vector2(240, 102), 18, Color(0.98, 0.95, 0.78))
	_toast.size = Vector2(800, 32)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.visible = false

	var end_layer := CanvasLayer.new()
	end_layer.layer = 30
	add_child(end_layer)

	_end_panel = Control.new()
	_end_panel.visible = false
	end_layer.add_child(_end_panel)

	var end_dim := ColorRect.new()
	end_dim.size = Vector2(1280, 720)
	end_dim.color = Color(0.01, 0.03, 0.06, 0.65)
	_end_panel.add_child(end_dim)

	var end_bg := ColorRect.new()
	end_bg.position = Vector2(250, 145)
	end_bg.size = Vector2(780, 430)
	end_bg.color = Color(0.043, 0.106, 0.169, 0.95)
	_end_panel.add_child(end_bg)

	var end_border := ColorRect.new()
	end_border.position = Vector2(250, 145)
	end_border.size = Vector2(780, 4)
	end_border.color = Color(0.45, 0.88, 0.86, 0.85)
	_end_panel.add_child(end_border)

	_banner = Label.new()
	_banner.position = Vector2(270, 166)
	_banner.size = Vector2(740, 44)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_color", Color(0.98, 0.88, 0.45))
	_banner.add_theme_font_size_override("font_size", 28)
	_end_panel.add_child(_banner)

	_end_stats_lbl = Label.new()
	_end_stats_lbl.position = Vector2(285, 224)
	_end_stats_lbl.size = Vector2(710, 120)
	_end_stats_lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 0.97))
	_end_stats_lbl.add_theme_font_size_override("font_size", 17)
	_end_panel.add_child(_end_stats_lbl)

	_end_build_lbl = Label.new()
	_end_build_lbl.position = Vector2(285, 348)
	_end_build_lbl.size = Vector2(710, 130)
	_end_build_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_build_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.88))
	_end_build_lbl.add_theme_font_size_override("font_size", 15)
	_end_panel.add_child(_end_build_lbl)

	var hub_btn := Button.new()
	hub_btn.position = Vector2(410, 504)
	hub_btn.size = Vector2(220, 46)
	hub_btn.text = "回到「灯下」（升级）"
	hub_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/hub.tscn"))
	_end_panel.add_child(hub_btn)

	var retry_btn := Button.new()
	retry_btn.position = Vector2(660, 504)
	retry_btn.size = Vector2(200, 46)
	retry_btn.text = "再来一局 [R]"
	retry_btn.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_end_panel.add_child(retry_btn)

	var hint := _make_label(hud, Vector2(24, 688), 15, Color(0.561, 0.702, 0.788, 0.9))
	hint.text = "WASD 移动 · 鼠标瞄准 · 左键连射 · 右键/Q 专属技 · 空格冲刺 · E 晨露瓶 · R 重开 · ESC 菜单"


func _make_label(parent: Node, pos: Vector2, font_sz: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.position = pos
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	lbl.add_theme_constant_override("outline_size", 3)
	parent.add_child(lbl)
	return lbl


func _build_relic_modal() -> void:
	var modal_layer := CanvasLayer.new()
	modal_layer.layer = 40
	add_child(modal_layer)

	_relic_modal = Control.new()
	_relic_modal.position = Vector2.ZERO
	_relic_modal.size = Vector2(1280, 720)
	_relic_modal.visible = false
	modal_layer.add_child(_relic_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.02, 0.06, 0.10, 0.72)
	_relic_modal.add_child(dim)

	_modal_title = Label.new()
	var title := _modal_title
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

	_event_modal = Control.new()
	_event_modal.size = Vector2(1280, 720)
	_event_modal.visible = false
	modal_layer.add_child(_event_modal)

	var ev_dim := ColorRect.new()
	ev_dim.size = Vector2(1280, 720)
	ev_dim.color = Color(0.02, 0.06, 0.10, 0.72)
	_event_modal.add_child(ev_dim)

	_event_title = Label.new()
	_event_title.position = Vector2(240, 140)
	_event_title.size = Vector2(800, 44)
	_event_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_title.add_theme_color_override("font_color", Color(0.98, 0.90, 0.50))
	_event_title.add_theme_font_size_override("font_size", 24)
	_event_modal.add_child(_event_title)

	for i in 3:
		var ebtn := Button.new()
		ebtn.position = Vector2(215 + i * 295, 225)
		ebtn.size = Vector2(260, 220)
		var idx := i
		ebtn.pressed.connect(func() -> void: _on_event_btn(idx))
		_event_modal.add_child(ebtn)
		_event_btns.append(ebtn)

	var close_btn := Button.new()
	close_btn.position = Vector2(540, 480)
	close_btn.size = Vector2(200, 44)
	close_btn.text = "离开前往下一关"
	close_btn.pressed.connect(func() -> void: _close_event_modal())
	_event_modal.add_child(close_btn)


func _refresh_hud(_a = null, _b = null) -> void:
	_hp_label.text = "生命 %d/%d · 护盾 %d" % [RunState.health, RunState.max_health, RunState.shield]
	_spore_label.text = "孢子 %d" % RunState.spores
	_potion_label.text = "晨露瓶 %d/1 [E]" % RunState.potions
	var names: Array[String] = []
	for rid in RunState.relics:
		var info := RelicDB.get_item(rid)
		if not info.is_empty():
			names.append(info["name"])
	_relic_label.text = "遗物：" + ("、".join(names) if not names.is_empty() else "无")
	var fc: Dictionary = RunState.faction_counts
	_resonance_label.text = "共鸣：辉光(金)%d  灵泉(青)%d  荆棘(绿)%d  秘影(紫)%d" % [
		int(fc.get("gold", 0)), int(fc.get("aqua", 0)), int(fc.get("thorn", 0)), int(fc.get("void", 0))
	]
	for fid in _faction_pills.keys():
		var pdata: Dictionary = _faction_pills[fid]
		var cnt: int = int(fc.get(fid, 0))
		var bg := pdata["bg"] as ColorRect
		var lbl := pdata["lbl"] as Label
		var fcol: Color = pdata["color"]
		var pips := ""
		for pi in 4:
			pips += "●" if pi < cnt else "○"
		var tier_tag := " ★" if cnt >= 4 else (" ◆" if cnt >= 2 else "")
		lbl.text = "%s %s%s" % [pdata["name"], pips, tier_tag]
		if cnt >= 4:
			bg.color = Color(fcol.r * 0.38, fcol.g * 0.38, fcol.b * 0.38, 0.94)
		elif cnt >= 2:
			bg.color = Color(fcol.r * 0.24, fcol.g * 0.24, fcol.b * 0.24, 0.90)
		else:
			bg.color = Color(0.05, 0.11, 0.17, 0.80)

	if _relic_strip:
		for ch in _relic_strip.get_children():
			ch.queue_free()
		for rid in RunState.relics:
			var info := RelicDB.get_item(rid)
			if info.is_empty():
				continue
			var is_duo := bool(info.get("is_duo", false))
			var col := Color(0.98, 0.82, 0.36) if is_duo else Color(0.68, 0.90, 0.92)
			if not is_duo and RelicDB.FACTIONS.has(info.get("faction", "")):
				col = RelicDB.FACTIONS[info["faction"]]["color"]
			var chip := ColorRect.new()
			var item_n: String = str(info.get("name", rid))
			chip.custom_minimum_size = Vector2(float(item_n.length()) * 14.0 + 18.0, 22.0)
			chip.color = Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 0.88)
			chip.tooltip_text = "%s\n%s" % [item_n, str(info.get("desc", ""))]
			var clbl := Label.new()
			clbl.position = Vector2(6, 2)
			clbl.text = ("✦ " if is_duo else "◆ ") + item_n
			clbl.add_theme_font_size_override("font_size", 12)
			clbl.add_theme_color_override("font_color", col)
			chip.add_child(clbl)
			_relic_strip.add_child(chip)
	_update_skill_hud()
	var pcfg: Dictionary = LAYER_POOLS[_layer_pool]
	_pool_label.text = "生态池：【%s】" % pcfg["name"]

	var type_name := "起点"
	match _room_type:
		"relic":
			type_name = "遗物试炼"
		"spores":
			type_name = "孢子林地"
		"rest":
			type_name = "晨露休整"
		"shop":
			type_name = "孢子商摊"
		"event":
			type_name = "林间奇遇"
		"elite":
			type_name = "精英侵蚀"
		"boss":
			type_name = "第%d层守卫" % _floor_num
		"floor2_start":
			type_name = "幽沼入口"
	var status := "已清" if _room_cleared else "战斗中"
	if _floor_num == 2:
		_pool_label.text = "当前生态：荧光幽沼 · 深层秘境"
	_room_label.text = "第 %d 层 · 第 %d/%d 关 · %s（%s）" % [_floor_num, _depth, TOTAL_DEPTH, type_name, status]



func _update_skill_hud() -> void:
	if not _skill_label:
		return
	var wname: String = RunState.get_weapon_cfg().get("name", "晨露短杖")
	var cd := 0.0
	if _hero and _hero.has_method("skill_cooldown_left"):
		cd = _hero.skill_cooldown_left()
	var cd_str := "就绪 [右键/Q]" if cd <= 0.05 else ("冷却 %.1fs" % cd)
	_skill_label.text = "法器：%s · 专属技：%s" % [wname, cd_str]


func _enter_stage(depth: int, rtype: String, clear_transient := true) -> void:
	_depth = depth
	_room_type = rtype
	_room_cleared = false
	_chest_opened = false
	_doors.clear()
	if _history.size() < depth:
		_history.append(rtype)

	if clear_transient:
		for child in _world.get_children():
			if child != _hero and child != _chest_visual and child != _props_root and child != _doors_root:
				child.queue_free()
		for child in get_children():
			if child.get_script() and child != self:
				var sp: String = child.get_script().resource_path
				if sp.ends_with("projectile.gd") or sp.ends_with("enemy_bullet.gd") or sp.ends_with("death_burst.gd"):
					child.queue_free()

	_layout = _pick_layout(depth, rtype)
	_build_room_environment(depth, _layout)
	var start_yb: Vector2 = _walk_y_bounds(220.0, _layout)
	_hero.position = Vector2(220.0, (start_yb.x + start_yb.y) * 0.5)
	if _cam:
		_cam.reset_smoothing()
	_boss_bar_bg.visible = false
	_boss_bar_fill.visible = false
	_boss_phase_tick.visible = false
	_boss_label.visible = false
	_chest_visual.visible = false

	if _room_type == "boss":
		_setup_bgm("bgm_boss_test.ogg")
	else:
		_setup_bgm("bgm_combat_test.ogg")

	if _room_type == "floor2_start":
		_room_cleared = true
		_roll_next_doors()
		if RunState.health < RunState.max_health:
			RunState.heal(1)
		else:
			RunState.grant_shield(1)
		_show_res_banner("✦ 踏入第 2 层【荧光幽沼】 · 深层生态开启！")
		_show_toast("幽沼灵泉回复了些许状态，选择前方拱门继续深入！")
	elif _room_type == "start":
		_room_cleared = true
		_roll_next_doors()
		var pcfg: Dictionary = LAYER_POOLS[_layer_pool]
		_show_toast("第 1 层【%s】· %s · 挑选起手祝福后出发！" % [pcfg["name"], pcfg["desc"]])
		if not _starter_picked:
			_starter_picked = true
			call_deferred("_open_starter_blessing")
	elif _room_type == "rest":
		_room_cleared = true
		_roll_next_doors()
		call_deferred("_open_rest_modal")
		_show_toast("抵达晨露营火：选择一项休整祝福！")
	elif _room_type == "shop":
		_room_cleared = true
		_roll_next_doors()
		call_deferred("_open_shop_modal")
		_show_toast("遇见林间孢子商人：可用孢子采购补给！")
	elif _room_type == "event":
		_room_cleared = true
		_roll_next_doors()
		call_deferred("_open_story_event_modal")
		_show_toast("踏入林间奇遇遗迹：倾听旧日回响……")
	else:
		_spawn_room_enemies()

	_rebuild_door_arches()
	_progress_bar.update_progress(_depth, TOTAL_DEPTH, _history)
	_refresh_hud()


func _pick_layout(depth: int, rtype: String) -> int:
	# 0: 林间残道, 1: 双桥浅滩, 2: 古树圆坛, 3: 错位林荫
	if depth == 1:
		return 0
	if rtype == "relic" or rtype == "elite" or rtype == "boss":
		return 2
	if _layer_pool == "mist_shoals":
		return 1 if RunRNG.rng.randf() < 0.6 else 3
	return RunRNG.rng.randi_range(0, 3)


static func _smooth_band(x: float, pts: Array) -> Vector2:
	if x <= pts[0][0]:
		return Vector2(pts[0][1], pts[0][2])
	for i in range(pts.size() - 1):
		var x0: float = pts[i][0]
		var x1: float = pts[i + 1][0]
		if x <= x1:
			var t: float = clampf((x - x0) / maxf(1.0, x1 - x0), 0.0, 1.0)
			var st: float = t * t * (3.0 - 2.0 * t)
			return Vector2(
				lerpf(pts[i][1], pts[i + 1][1], st),
				lerpf(pts[i][2], pts[i + 1][2], st)
			)
	var last: Array = pts[pts.size() - 1]
	return Vector2(last[1], last[2])


func _walk_y_bounds(x: float, layout: int) -> Vector2:
	# 对标《失落城堡2》画面比例：上方~41%远景林木、中部~45%可行走地面、下方~14-20%前景草丛栅栏
	if layout == 1:
		return _smooth_band(x, [
			[0.0, 455.0, 645.0],
			[420.0, 460.0, 650.0],
			[960.0, 380.0, 775.0],
			[1420.0, 455.0, 705.0],
			[1940.0, 370.0, 770.0],
			[2480.0, 395.0, 765.0],
			[ROOM_W, 400.0, 760.0],
		])
	elif layout == 2:
		return _smooth_band(x, [
			[0.0, 480.0, 675.0],
			[460.0, 475.0, 670.0],
			[920.0, 355.0, 790.0],
			[1920.0, 355.0, 790.0],
			[2460.0, 395.0, 765.0],
			[ROOM_W, 400.0, 760.0],
		])
	elif layout == 3:
		return _smooth_band(x, [
			[0.0, 500.0, 690.0],
			[440.0, 495.0, 685.0],
			[980.0, 365.0, 745.0],
			[1650.0, 405.0, 785.0],
			[2440.0, 395.0, 765.0],
			[ROOM_W, 400.0, 760.0],
		])
	return _smooth_band(x, [
		[0.0, 480.0, 675.0],
		[460.0, 475.0, 670.0],
		[960.0, 365.0, 775.0],
		[1880.0, 370.0, 770.0],
		[2450.0, 395.0, 765.0],
		[ROOM_W, 400.0, 760.0],
	])


func _clamp_walkable(pos: Vector2, margin: float = 24.0) -> Vector2:
	var cx: float = clampf(pos.x, 95.0, ROOM_W - 95.0)
	var yb: Vector2 = _walk_y_bounds(cx, _layout)
	var cy: float = clampf(pos.y, yb.x + margin, yb.y - margin)
	return Vector2(cx, cy)


func _build_room_environment(depth: int, layout: int) -> void:
	for c in _props_root.get_children():
		c.queue_free()
	_obstacles.clear()
	_puddles.clear()

	# 重建不规则「有窄有宽」可行走地面多边形
	var top_pts: Array[Vector2] = []
	var bot_pts: Array[Vector2] = []
	var step_x := 60.0
	var sx := 0.0
	while sx <= ROOM_W + 1.0:
		var cx := minf(sx, ROOM_W)
		var yb := _walk_y_bounds(cx, layout)
		top_pts.append(Vector2(cx, yb.x))
		bot_pts.append(Vector2(cx, yb.y))
		sx += step_x
	var poly_pts := PackedVector2Array()
	for p in top_pts:
		poly_pts.append(p)
	for i in range(bot_pts.size() - 1, -1, -1):
		poly_pts.append(bot_pts[i])
	if _walk_floor_poly:
		_walk_floor_poly.polygon = poly_pts
		var pcfg_env: Dictionary = LAYER_POOLS[_layer_pool]
		_walk_floor_poly.modulate = Color(0.42, 0.56, 0.86, 1.0) if _floor_num >= 2 else pcfg_env["tint"]
	if _atmo_layer:
		if _floor_num >= 2:
			_atmo_layer.ray_color = Color(0.32, 0.88, 0.98, 0.085)
			_atmo_layer.dust_color = Color(0.45, 0.96, 1.0, 0.85)
		else:
			var pcfg_fx: Dictionary = LAYER_POOLS[_layer_pool]
			_atmo_layer.ray_color = pcfg_fx["ray_color"]
			_atmo_layer.dust_color = pcfg_fx["dust_color"]

	# 远景森林下压至上缘 top_y(x)，填满屏幕上方 ~41% 空间，营造《失落城堡2》低视角纵深
	if _bg_root:
		for bc in _bg_root.get_children():
			bc.queue_free()
		var bg_tex := _load_tex(BG_HORIZON_TEX)
		if bg_tex:
			var bg_h := 450.0
			var bg_sc := bg_h / float(bg_tex.get_height())
			var bw := float(bg_tex.get_width()) * bg_sc
			var b_count := ceili(ROOM_W / bw) + 1
			for i in b_count:
				var px := float(i) * bw
				var mid_x := clampf(px + bw * 0.5, 0.0, ROOM_W)
				var yb := _walk_y_bounds(mid_x, layout)
				var bsp := Sprite2D.new()
				bsp.texture = bg_tex
				bsp.centered = false
				bsp.position = Vector2(px, yb.x + 28.0 - bg_h)
				bsp.scale = Vector2(bg_sc, bg_sc)
				bsp.flip_h = (i % 2 == 1)
				if _floor_num >= 2:
					bsp.modulate = Color(0.36, 0.52, 0.85, 1.0)
				else:
					bsp.modulate = Color(0.84, 0.94, 0.98, 1.0) if _layer_pool == "mist_shoals" else Color(0.92, 0.95, 0.98, 1.0)
				_bg_root.add_child(bsp)

	# 沿当前地形下缘贴合摆放前景蕨类/木栅栏，包住下方 ~18% 前景区
	if _fg_root:
		for fc in _fg_root.get_children():
			fc.queue_free()
		var fg_tex := _load_tex(FG_UNDERGROWTH_TEX)
		if fg_tex:
			var fg_sc := 215.0 / float(fg_tex.get_height())
			var fw := float(fg_tex.get_width()) * fg_sc
			var f_count := ceili(ROOM_W / fw) + 1
			for i in f_count:
				var px := float(i) * fw
				var mid_x := clampf(px + fw * 0.5, 0.0, ROOM_W)
				var yb := _walk_y_bounds(mid_x, layout)
				var fsp := Sprite2D.new()
				fsp.texture = fg_tex
				fsp.centered = false
				fsp.position = Vector2(px, yb.y - 54.0)
				fsp.scale = Vector2(fg_sc, fg_sc)
				fsp.flip_h = (i % 2 == 1)
				fsp.modulate = Color(0.38, 0.62, 0.88, 0.96) if _floor_num >= 2 else Color(0.84, 0.92, 0.96, 0.96)
				_fg_root.add_child(fsp)

	# 低视角透视浅水洼（落在收紧后的宽阔区低洼处）
	if layout == 1:
		_puddles = [
			{"pos": Vector2(1080, 600), "rx": 140.0, "ry": 50.0},
			{"pos": Vector2(1980, 630), "rx": 135.0, "ry": 48.0},
		]
	elif _layer_pool == "mist_shoals":
		_puddles = [
			{"pos": Vector2(1140, 685), "rx": 130.0, "ry": 46.0},
			{"pos": Vector2(1780, 465), "rx": 135.0, "ry": 48.0},
		]
	else:
		_puddles = [
			{"pos": Vector2(1220, 690), "rx": 115.0, "ry": 42.0},
			{"pos": Vector2(1820, 455), "rx": 120.0, "ry": 44.0},
		]
	_floor_deco.update_deco(layout, _puddles, top_pts, bot_pts)
	if _puddles_root:
		for pc in _puddles_root.get_children():
			pc.queue_free()
		var p_tex := _load_tex(PUDDLE_TEX)
		if p_tex:
			for w in _puddles:
				var psp := Sprite2D.new()
				psp.texture = p_tex
				psp.position = w["pos"]
				var p_sx := (float(w["rx"]) * 2.1) / float(p_tex.get_width())
				var p_sy := (float(w["ry"]) * 2.3) / float(p_tex.get_height())
				psp.scale = Vector2(p_sx, p_sy)
				if _floor_num >= 2:
					psp.modulate = Color(0.55, 0.96, 1.0, 1.0)
				else:
					psp.modulate = Color(0.86, 0.96, 1.0, 0.92) if _layer_pool == "mist_shoals" else Color(0.82, 0.90, 0.96, 0.88)
				_puddles_root.add_child(psp)

	# 贴地路灯（沿窄路入口与宽阔区边缘分布）
	_add_prop(LANTERN_TEX, Vector2(360, _walk_y_bounds(360.0, layout).x + 22.0), 0.34, 20.0, false, true, 0.43)
	_add_prop(LANTERN_TEX, Vector2(1420, _walk_y_bounds(1420.0, layout).x + 24.0), 0.34, 20.0, false, true, 0.43)
	_add_prop(LANTERN_TEX, Vector2(2260, 430), 0.34, 20.0, false, true, 0.43)
	_add_prop(LANTERN_TEX, Vector2(2260, 725), 0.34, 20.0, false, true, 0.43)

	# 窄路出口外侧装点断墙，强化林道收窄感
	_add_prop(WALL_TEX, Vector2(540, _walk_y_bounds(540.0, layout).x + 20.0), 0.38, 40.0, true, false, 0.29)

	if depth == 1:
		_add_prop(LOG_TEX, Vector2(980, 695), 0.42, 42.0, true, false, 0.25)
		_add_prop(WALL_TEX, Vector2(1280, 465), 0.42, 44.0, true, false, 0.29)
		_add_prop(PILLAR_TEX, Vector2(1385, 495), 0.32, 34.0, true, false, 0.47)
		_add_prop(LOG_TEX, Vector2(1710, 680), 0.42, 42.0, true, false, 0.25)
		_add_prop(WALL_TEX, Vector2(2040, 455), 0.38, 40.0, true, false, 0.29)
		return

	if layout == 0:
		_add_prop(WALL_TEX, Vector2(960, 455), 0.42, 44.0, true, false, 0.29)
		_add_prop(LOG_TEX, Vector2(1045, 500), 0.38, 40.0, true, false, 0.25)
		_add_prop(LOG_TEX, Vector2(1410, 690), 0.43, 44.0, true, false, 0.25)
		_add_prop(PILLAR_TEX, Vector2(1520, 720), 0.33, 36.0, true, false, 0.47)
		_add_prop(WALL_TEX, Vector2(1860, 460), 0.42, 44.0, true, false, 0.29)
	elif layout == 1:
		_add_prop(LOG_TEX, Vector2(1420, 580), 0.44, 44.0, true, false, 0.25)
		_add_prop(PILLAR_TEX, Vector2(1020, 515), 0.34, 38.0, true, false, 0.47)
		_add_prop(WALL_TEX, Vector2(1100, 705), 0.40, 42.0, true, false, 0.29)
		_add_prop(PILLAR_TEX, Vector2(1820, 610), 0.34, 38.0, true, false, 0.47)
		_add_prop(WALL_TEX, Vector2(1980, 440), 0.40, 42.0, true, false, 0.29)
	elif layout == 2:
		_add_prop(PILLAR_TEX, Vector2(1080, 450), 0.34, 38.0, true, false, 0.47)
		_add_prop(PILLAR_TEX, Vector2(1080, 710), 0.34, 38.0, true, false, 0.47)
		_add_prop(PILLAR_TEX, Vector2(1820, 450), 0.34, 38.0, true, false, 0.47)
		_add_prop(PILLAR_TEX, Vector2(1820, 710), 0.34, 38.0, true, false, 0.47)
		_add_prop(LOG_TEX, Vector2(860, 720), 0.40, 42.0, true, false, 0.25)
	else:
		_add_prop(WALL_TEX, Vector2(980, 475), 0.42, 44.0, true, false, 0.29)
		_add_prop(LOG_TEX, Vector2(1420, 670), 0.43, 44.0, true, false, 0.25)
		_add_prop(PILLAR_TEX, Vector2(1515, 710), 0.33, 36.0, true, false, 0.47)
		_add_prop(WALL_TEX, Vector2(1940, 470), 0.42, 44.0, true, false, 0.29)


func _add_prop(tex_path: String, pos: Vector2, sc: float, col_r: float, blocks_bullets: bool, is_lantern: bool, base_ratio: float = 0.35) -> void:
	var node := Node2D.new()
	node.position = pos
	var sh := PropShadow.new()
	sh.radius = col_r
	sh.is_lantern = is_lantern
	sh.z_index = -1
	node.add_child(sh)
	var tex := _load_tex(tex_path)
	if tex:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.scale = Vector2(sc, sc)
		# 按贴图实际非透明底边高度贴地，避免平躺倒木/断墙悬空
		sp.offset = Vector2(0.0, -float(tex.get_height()) * base_ratio)
		sp.modulate = Color(0.86, 0.91, 0.97, 1.0)
		node.add_child(sp)
	_props_root.add_child(node)
	_obstacles.append({"pos": pos, "radius": col_r, "blocks_bullets": blocks_bullets})


func _rebuild_door_arches() -> void:
	for c in _doors_root.get_children():
		c.queue_free()

	var arch_tex := _load_tex(ARCH_TEX)
	if not _room_cleared:
		for dir in DOOR_POS.keys():
			_spawn_door_node(DOOR_POS[dir], arch_tex, Color(0.82, 0.36, 0.44), "封印中", false)
		return

	for d in _doors:
		var dir: Vector2i = d["dir"]
		if not DOOR_POS.has(dir):
			continue
		var meta: Dictionary = DOOR_META.get(d["type"], {"title": "下一关", "color": Color(0.5, 0.9, 0.9)})
		var title_txt := str(meta["title"])
		var col: Color = meta["color"]
		var fac: String = d.get("faction", "")
		if d["type"] == "relic" and RelicDB.FACTIONS.has(fac):
			var fcfg: Dictionary = RelicDB.FACTIONS[fac]
			title_txt = "◆ %s遗物" % fcfg["name"]
			col = fcfg["color"]
		_spawn_door_node(DOOR_POS[dir], arch_tex, col, title_txt, true)


func _spawn_door_node(pos: Vector2, arch_tex: Texture2D, col: Color, title_txt: String, open: bool) -> void:
	var node := Node2D.new()
	node.position = pos
	var portal := DoorPortalFX.new()
	portal.base_color = col
	portal.is_open = open
	portal.z_index = -1
	node.add_child(portal)

	if arch_tex:
		var sp := Sprite2D.new()
		sp.texture = arch_tex
		sp.scale = Vector2(0.46, 0.46)
		sp.offset = Vector2(0.0, -arch_tex.get_height() * 0.42)
		sp.modulate = Color(0.88, 0.93, 0.98, 1.0) if open else Color(0.55, 0.62, 0.72, 0.85)
		node.add_child(sp)

	if open:
		var bg := ColorRect.new()
		bg.position = Vector2(-52.0, -148.0)
		bg.size = Vector2(104.0, 26.0)
		bg.color = Color(0.03, 0.08, 0.14, 0.86)
		bg.z_index = 4
		node.add_child(bg)

		var lbl := Label.new()
		lbl.position = Vector2(-52.0, -146.0)
		lbl.size = Vector2(104.0, 24.0)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.text = title_txt
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", col)
		lbl.z_index = 5
		node.add_child(lbl)

	_doors_root.add_child(node)


func _roll_next_doors() -> void:
	_doors.clear()
	if _depth >= TOTAL_DEPTH:
		return
	if _depth == TOTAL_DEPTH - 1:
		_doors.append({"dir": Vector2i.RIGHT, "type": "boss"})
		return

	var dirs: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
	var door_count := 2 if (_depth == 1 or RunRNG.rng.randf() < 0.55) else 3
	if door_count == 2:
		if RunRNG.rng.randf() < 0.5:
			dirs = [Vector2i.UP, Vector2i.DOWN]
		else:
			dirs = [Vector2i.UP, Vector2i.RIGHT]

	var pool: Array[String] = []
	if _layer_pool == "mist_shoals":
		pool = ["spores", "spores", "relic"]
		if _depth >= 2:
			pool.append("elite")
			pool.append("rest")
			pool.append("shop")
			pool.append("event")
	else:
		pool = ["relic", "spores", "spores"]
		if _depth >= 2:
			pool.append("rest")
			pool.append("shop")
			pool.append("event")
		if _depth >= 3:
			pool.append("elite")

	var chosen_types: Array[String] = []
	for i in door_count:
		var candidate: String = pool[RunRNG.rng.randi() % pool.size()]
		var guard := 0
		while chosen_types.has(candidate) and guard < 6 and pool.size() > chosen_types.size():
			candidate = pool[RunRNG.rng.randi() % pool.size()]
			guard += 1
		chosen_types.append(candidate)

	if _depth == 3 and RunState.health <= RunState.max_health - 2 and not chosen_types.has("rest"):
		chosen_types[chosen_types.size() - 1] = "rest"

	var f_list := ["gold", "aqua", "thorn", "void"]
	for i in door_count:
		var fac := ""
		if chosen_types[i] == "relic":
			fac = f_list[RunRNG.rng.randi() % f_list.size()]
		_doors.append({"dir": dirs[i], "type": chosen_types[i], "faction": fac})


func _spawn_room_enemies() -> void:
	var list: Array[String] = []
	if _floor_num >= 2:
		if _room_type == "boss":
			list = ["boss_abyss", "shield_beetle", "spore_mage"]
		elif _room_type == "elite":
			list = ["shield_beetle", "totem", "spore_mage", "abyss_stalker"]
		elif _depth <= 3:
			list = ["abyss_stalker", "abyss_stalker", "spore_mage", "sprout"]
		else:
			list = ["spore_mage", "abyss_stalker", "shield_beetle", "totem", "mushroom"]
	else:
		if _room_type == "boss":
			list = ["guard", "sprout", "sprout", "beetle"]
		elif _room_type == "elite":
			list = ["shield_beetle", "totem", "mushroom", "beetle", "sprout"]
		elif _depth <= 2:
			list = ["sprout", "sprout", "beetle", "beetle"]
		elif _depth <= 4:
			list = ["sprout", "beetle", "shield_beetle", "mushroom", "totem"]
		else:
			list = ["shield_beetle", "totem", "mushroom", "beetle", "beetle", "sprout"]

	_alive = list.size()
	for idx in list.size():
		var kind := list[idx]
		var e := Area2D.new()
		e.set_script(ENEMY_SCRIPT)
		e.setup(kind)
		e.move_bounds = Rect2(95.0, 340.0, ROOM_W - 190.0, 480.0)
		e.walk_clamp_fn = Callable(self, "_clamp_walkable")
		var sx := 2140.0 if (kind == "guard" or kind == "boss_abyss") else RunRNG.rng.randf_range(920.0, 2380.0)
		var syb: Vector2 = _walk_y_bounds(sx, _layout)
		var sy := 580.0 if (kind == "guard" or kind == "boss_abyss") else RunRNG.rng.randf_range(syb.x + 48.0, syb.y - 48.0)
		e.position = Vector2(sx, sy)
		e.died.connect(_on_enemy_died)
		if kind == "totem":
			e.summon_requested.connect(_on_boss_summon)
		if kind == "guard" or kind == "boss_abyss":
			_boss_name = "第 2 层守卫 · 荧光幽沼主宰" if kind == "boss_abyss" else "第 1 层守卫 · 古树石傀儡"
			_boss_bar_bg.visible = true
			_boss_bar_fill.visible = true
			_boss_bar_fill.size.x = 556.0
			_boss_bar_fill.color = Color(0.32, 0.72, 0.94, 1.0) if kind == "boss_abyss" else Color(0.82, 0.28, 0.38, 1.0)
			_boss_phase_tick.visible = true
			_boss_label.visible = true
			_boss_label.text = "☠ %s  %d / %d" % [_boss_name, e.hp, e.max_hp]
			e.boss_hp_changed.connect(_on_boss_hp_changed)
			e.boss_phase_changed.connect(_on_boss_phase_changed)
			e.summon_requested.connect(_on_boss_summon)
		_world.add_child(e)
	RunState.on_combat_room_entered()
	_refresh_hud()



func _on_boss_summon(kind: String, pos: Vector2) -> void:
	if _ended:
		return
	var e := Area2D.new()
	e.set_script(ENEMY_SCRIPT)
	e.setup(kind)
	e.move_bounds = Rect2(95.0, 340.0, ROOM_W - 190.0, 480.0)
	e.walk_clamp_fn = Callable(self, "_clamp_walkable")
	e.position = _clamp_walkable(pos, 40.0)
	e.died.connect(_on_enemy_died)
	_alive += 1
	_world.add_child.call_deferred(e)


func _process(delta: float) -> void:
	_transition_cd = maxf(0.0, _transition_cd - delta)
	_ripple_cd = maxf(0.0, _ripple_cd - delta)
	if not _ended and not _choosing_relic and RunState.health > 0:
		RunState.run_elapsed += delta
	if _toast_left > 0.0:
		_toast_left = maxf(0.0, _toast_left - delta)
		if _toast_left <= 0.0 and _toast:
			_toast.visible = false
	if _res_banner_left > 0.0:
		_res_banner_left = maxf(0.0, _res_banner_left - delta)
		if _res_banner_left <= 0.0 and _res_banner:
			_res_banner.visible = false

	_resolve_obstacle_collisions()
	_check_water_ripples()
	_update_skill_hud()

	if _door_hint_arrow and _cam:
		var cam_center := _cam.get_screen_center_position()
		var show_hint := _room_cleared and not _doors.is_empty() and cam_center.x < ROOM_W - 860.0
		_door_hint_arrow.update_hint(show_hint)

	if _ended or _choosing_relic:
		return

	if _room_cleared and (_room_type == "relic" or _room_type == "elite") and not _chest_opened:
		if _hero.position.distance_to(_chest_visual.position) <= 58.0:
			_chest_opened = true
			_chest_visual.visible = false
			_open_relic_picker()
			return

	var can_enter_door := _room_cleared and ((_room_type != "relic" and _room_type != "elite") or _chest_opened)
	if can_enter_door and _transition_cd <= 0.0:
		for d in _doors:
			var dir: Vector2i = d["dir"]
			if DOOR_POS.has(dir) and _hero.position.distance_to(DOOR_POS[dir]) <= 50.0:
				_transition_cd = 0.45
				_cur_door_faction = str(d.get("faction", ""))
				if str(d["type"]) == "next_floor":
					_floor_num += 1
					_history = ["start"]
					_enter_stage(1, "floor2_start", true)
				else:
					_enter_stage(_depth + 1, d["type"], true)
				return


func _resolve_obstacle_collisions() -> void:
	if _obstacles.is_empty():
		return
	for p in _obstacles:
		var c: Vector2 = p["pos"]
		var r: float = p["radius"]
		if _hero:
			var d := _hero.position - c
			var dist := d.length()
			if dist > 0.01 and dist < r + 18.0:
				_hero.position = c + (d / dist) * (r + 18.0)
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Node2D
			if not en:
				continue
			var d := en.position - c
			var dist := d.length()
			if dist > 0.01 and dist < r + 24.0:
				en.position = c + (d / dist) * (r + 24.0)

	# 掩体阻挡子弹
	for child in get_children():
		if child.get_script() and child != self:
			var sp: String = child.get_script().resource_path
			if sp.ends_with("projectile.gd") or sp.ends_with("enemy_bullet.gd"):
				var bpos: Vector2 = (child as Node2D).global_position
				for p in _obstacles:
					if p["blocks_bullets"] and bpos.distance_to(p["pos"]) <= float(p["radius"]) * 0.85:
						if child.has_method("reflect_on_obstacle") and child.reflect_on_obstacle(p["pos"]):
							break
						child.queue_free()
						break


func _check_water_ripples() -> void:
	if _ripple_cd > 0.0 or not _hero or InputRouter.move.length() < 0.1:
		return
	for w in _puddles:
		var c: Vector2 = w["pos"]
		var rx: float = w["rx"]
		var ry: float = w["ry"]
		var norm := Vector2((_hero.position.x - c.x) / rx, (_hero.position.y - c.y) / ry)
		if norm.length() <= 1.0:
			_ripple_cd = 0.24
			var rip := WaterRipple.new()
			rip.position = _hero.position
			rip.z_index = -7
			add_child(rip)
			return


func _open_starter_blessing() -> void:
	if _ended:
		return
	_choosing_relic = true
	_hero.input_locked = true
	_pending_choices = RelicDB.pick_starter_three(RunRNG.rng)
	if _modal_title:
		_modal_title.text = "起手核心祝福三选一（定下本局流派，点击或按 1 / 2 / 3）"
	_populate_relic_cards()
	_relic_modal.visible = true


func _open_relic_picker() -> void:
	_choosing_relic = true
	_hero.input_locked = true
	var duos := RelicDB.eligible_duos(RunState.relics, RunState.faction_counts)
	_pending_choices = RelicDB.pick_three(RunState.relics, RunRNG.rng, _cur_door_faction, duos)
	if _modal_title:
		_modal_title.text = "森林遗物三选一（点击或按 1 / 2 / 3 选择）"
	_populate_relic_cards()
	_relic_modal.visible = true


func _populate_relic_cards() -> void:
	for i in 3:
		var btn := _relic_cards[i]
		if i < _pending_choices.size():
			var rid := _pending_choices[i]
			var info: Dictionary = RelicDB.get_item(rid)
			btn.visible = true
			btn.text = "[%d] %s（%s）\n\n%s" % [i + 1, info["name"], info["tag"], info["desc"]]
			btn.icon = RelicDB.load_icon(info["icon"])
			btn.modulate = Color(1.0, 0.92, 0.65) if info.get("is_duo", false) else Color.WHITE
		else:
			btn.visible = false


func _open_rest_modal() -> void:
	if not _event_modal:
		return
	_event_mode = "rest"
	_hero.input_locked = true
	_event_title.text = "✦ 晨露营火 · 选择一项休整祝福"
	_event_btns[0].visible = true
	_event_btns[0].disabled = false
	_event_btns[0].position = Vector2(310, 225)
	_event_btns[0].text = "饮用晨露泉\n\n恢复 3 点生命（满血转 +1 护盾）\n并补满晨露药瓶"
	_event_btns[1].visible = true
	_event_btns[1].disabled = false
	_event_btns[1].position = Vector2(710, 225)
	_event_btns[1].text = "篝火磨砺法器\n\n本局普攻伤害永久 +2\n专属技冷却缩短 10%"
	_event_btns[2].visible = false
	_event_modal.visible = true


func _open_shop_modal() -> void:
	if not _event_modal:
		return
	_event_mode = "shop"
	_hero.input_locked = true
	_shop_offers.clear()
	var candidates: Array[String] = RelicDB.pick_three(RunState.relics, RunRNG.rng)
	var rid: String = ""
	for cand in candidates:
		if not RunState.has_relic(cand):
			rid = cand
			break
	if rid != "":
		var info := RelicDB.get_item(rid)
		_shop_offers.append({"kind": "relic", "id": rid, "cost": 12, "bought": false, "text": "遗物：%s\n%s\n\n价格：12 孢子" % [info["name"], info["desc"]]})
	else:
		_shop_offers.append({"kind": "atk", "id": "", "cost": 10, "bought": false, "text": "精炼晶石\n普攻伤害 +2\n\n价格：10 孢子"})
	_shop_offers.append({"kind": "shield", "id": "", "cost": 6, "bought": false, "text": "晨露补给\n+1 护盾 并补满药瓶\n\n价格：6 孢子"})
	_shop_offers.append({"kind": "hp", "id": "", "cost": 10, "bought": false, "text": "森海生命果\n生命上限 +1 并回 2 血\n\n价格：10 孢子"})
	_refresh_shop_modal()
	_event_modal.visible = true


func _refresh_shop_modal() -> void:
	_event_title.text = "◈ 林间孢子商人（当前拥有：%d 孢子）" % RunState.spores
	for i in 3:
		var b := _event_btns[i]
		b.position = Vector2(215 + i * 295, 225)
		b.visible = true
		var offer: Dictionary = _shop_offers[i]
		if bool(offer["bought"]):
			b.text = "已售罄"
			b.disabled = true
		else:
			b.text = str(offer["text"])
			b.disabled = RunState.spores < int(offer["cost"])


func _on_event_btn(idx: int) -> void:
	if _event_mode == "rest":
		if idx == 0:
			if RunState.health < RunState.max_health:
				RunState.heal(3)
			else:
				RunState.grant_shield(1)
			RunState.add_potion(1)
			Sfx.play("heal", -8.0)
			_show_toast("饮用晨露泉：状态已恢复！")
		elif idx == 1:
			RunState.light_damage_bonus += 2
			RunState.skill_cooldown_mult *= 0.90
			RunState.build_changed.emit()
			Sfx.play("relic", -8.0)
			_show_toast("篝火磨砺完成：普攻 +2，技能冷却缩短！")
		_close_event_modal()
	elif _event_mode == "shop":
		if idx < 0 or idx >= _shop_offers.size():
			return
		var offer: Dictionary = _shop_offers[idx]
		var cost: int = int(offer["cost"])
		if bool(offer["bought"]) or RunState.spores < cost:
			return
		RunState.spores -= cost
		RunState.spores_changed.emit(RunState.spores)
		offer["bought"] = true
		var kind: String = str(offer["kind"])
		if kind == "relic":
			var newly := RunState.add_relic(str(offer["id"]))
			Sfx.play("relic", -8.0)
			if not newly.is_empty():
				_show_res_banner("★ 激活共鸣：%s" % " ｜ ".join(newly))
		elif kind == "atk":
			RunState.light_damage_bonus += 2
			RunState.build_changed.emit()
			Sfx.play("relic", -8.0)
		elif kind == "shield":
			RunState.grant_shield(1)
			RunState.add_potion(1)
			Sfx.play("heal", -8.0)
		elif kind == "hp":
			RunState.add_max_health(1)
			RunState.heal(2)
			Sfx.play("heal", -8.0)
		_refresh_shop_modal()
		_refresh_hud()
	elif _event_mode == "event":
		if _story_idx == 0:
			if idx == 0 and RunState.health > 1:
				RunState.health = maxi(1, RunState.health - 1)
				RunState.health_changed.emit(RunState.health, RunState.max_health)
				RunState.add_spores(6)
				var cands: Array[String] = RelicDB.pick_three(RunState.relics, RunRNG.rng)
				for cand in cands:
					if not RunState.has_relic(cand):
						var newly := RunState.add_relic(cand)
						if not newly.is_empty():
							_show_res_banner("★ 激活共鸣：%s" % " ｜ ".join(newly))
						break
				Sfx.play("relic", -8.0)
				_show_toast("怀表指针倒转了一格……获得了未知遗物！")
			elif idx == 1:
				RunState.add_spores(8)
				RunState.grant_shield(1)
				Sfx.play("heal", -8.0)
				_show_toast("稳住心神，收获 8 孢子与 1 点护盾。")
		elif _story_idx == 1:
			if idx == 0 and RunState.spores >= 8:
				RunState.spores -= 8
				RunState.spores_changed.emit(RunState.spores)
				RunState.add_max_health(1)
				RunState.light_damage_bonus += 1
				RunState.move_speed_mult *= 1.05
				RunState.build_changed.emit()
				Sfx.play("relic", -8.0)
				_show_toast("碑文泛起微光：体魄与法器同时得到祝福！")
			elif idx == 1:
				RunState.heal(2)
				RunState.add_potion(1)
				Sfx.play("heal", -8.0)
				_show_toast("静心祈愿：回复生命并补满药瓶。")
		else:
			if idx == 0 and RunState.max_health > 2:
				RunState.max_health = maxi(2, RunState.max_health - 1)
				RunState.health = mini(RunState.health, RunState.max_health)
				RunState.health_changed.emit(RunState.health, RunState.max_health)
				RunState.add_spores(12)
				var cands2: Array[String] = RelicDB.pick_three(RunState.relics, RunRNG.rng)
				for cand2 in cands2:
					if not RunState.has_relic(cand2):
						var newly2 := RunState.add_relic(cand2)
						if not newly2.is_empty():
							_show_res_banner("★ 激活共鸣：%s" % " ｜ ".join(newly2))
						break
				Sfx.play("relic", -8.0)
				_show_toast("裂隙回响：以血脉换取了遗物与 12 孢子！")
			elif idx == 1:
				RunState.grant_shield(2)
				Sfx.play("heal", -8.0)
				_show_toast("微光凝成双层护盾！")
		_close_event_modal()


func _open_story_event_modal() -> void:
	if not _event_modal:
		return
	_event_mode = "event"
	_hero.input_locked = true
	_story_idx = RunRNG.rng.randi() % 3
	_event_btns[0].visible = true
	_event_btns[0].disabled = false
	_event_btns[0].position = Vector2(310, 225)
	_event_btns[1].visible = true
	_event_btns[1].disabled = false
	_event_btns[1].position = Vector2(710, 225)
	_event_btns[2].visible = false
	if _story_idx == 0:
		_event_title.text = "✧ 奇遇 · 褪色的怀表残响（指针正逆向颤动……）"
		_event_btns[0].text = "倾听指针的回音\n\n献祭 1 点当前生命\n获得 1 件随机遗物与 6 孢子"
		_event_btns[0].disabled = RunState.health <= 1
		_event_btns[1].text = "收起怀表继续前行\n\n获得 8 孢子与 1 点护盾"
	elif _story_idx == 1:
		_event_title.text = "✧ 奇遇 · 古树碑文（刻着“等她醒来时，别再忘了回家的路”）"
		_event_btns[0].text = "以孢子擦拭碑文（8 孢子）\n\n生命上限 +1，普攻 +1，移速 +5%"
		_event_btns[0].disabled = RunState.spores < 8
		_event_btns[1].text = "默念碑文离去\n\n回复 2 点生命并补满晨露药瓶"
	else:
		_event_title.text = "✧ 奇遇 · 深海微光裂隙（时间循环的余烬在缝隙中闪烁）"
		_event_btns[0].text = "伸手触碰裂隙\n\n生命上限 -1（至少留 2）\n获得 1 件随机遗物与 12 孢子"
		_event_btns[0].disabled = RunState.max_health <= 2
		_event_btns[1].text = "封存裂隙微光\n\n获得 2 点护盾"
	_event_modal.visible = true


func _close_event_modal() -> void:
	if _event_modal:
		_event_modal.visible = false
	_hero.input_locked = false
	_refresh_hud()


func _show_res_banner(msg: String) -> void:
	if _res_banner and _res_banner_lbl:
		_res_banner_lbl.text = msg
		_res_banner.visible = true
		_res_banner_left = 3.4


func _show_toast(msg: String) -> void:
	if _toast:
		_toast.text = msg
		_toast.visible = true
		_toast_left = 2.8


func _pick_relic(idx: int) -> void:
	if not _choosing_relic or idx < 0 or idx >= _pending_choices.size():
		return
	var rid := _pending_choices[idx]
	Sfx.play("relic", -8.0)
	var newly := RunState.add_relic(rid)
	_choosing_relic = false
	_hero.input_locked = false
	_relic_modal.visible = false
	if _depth > 1 or _doors.is_empty():
		_roll_next_doors()
		_rebuild_door_arches()
	var r_info := RelicDB.get_item(rid)
	var item_name := str(r_info.get("name", rid))
	if not newly.is_empty():
		_show_toast("获得：%s！" % item_name)
		_show_res_banner("★ 激活共鸣：%s" % " ｜ ".join(newly))
	elif bool(r_info.get("is_duo", false)):
		_show_toast("获得融合技：%s！" % item_name)
		_show_res_banner("✦ 习得双修融合技【%s】" % item_name)
	else:
		_show_toast("获得：%s！前往右侧拱门进入下一关" % item_name)
	_refresh_hud()


func _on_boss_hp_changed(cur: int, maximum: int) -> void:
	var ratio := clampf(float(cur) / float(maxi(1, maximum)), 0.0, 1.0)
	_boss_bar_fill.size.x = 556.0 * ratio
	var phase_tag := "【狂暴二阶段】" if cur <= maximum / 2 else ""
	_boss_label.text = "☠ %s%s  %d / %d" % [_boss_name, phase_tag, maxi(0, cur), maximum]
	if cur <= 0:
		_boss_bar_bg.visible = false
		_boss_bar_fill.visible = false
		_boss_phase_tick.visible = false
		_boss_label.visible = false


func _on_boss_phase_changed(phase: int) -> void:
	if phase >= 2:
		_boss_bar_fill.color = Color(0.98, 0.44, 0.18, 1.0)
		_show_res_banner("☠ %s进入狂暴二阶段！" % _boss_name)
		if _hero:
			_hero._shake_left = maxf(_hero._shake_left, 0.28)


func _on_enemy_died(kind: String, is_boss: bool) -> void:
	SaveState.unlock_enemy(kind)
	_alive -= 1
	RunState.enemies_killed += 1
	if is_boss and not _ended:
		_room_cleared = true
		_alive = 0
		for rem in get_tree().get_nodes_in_group("enemy"):
			var rn := rem as Node
			if rn and is_instance_valid(rn):
				rn.queue_free()
		RunState.on_combat_room_cleared()
		Sfx.play("relic", -8.0)
		if _floor_num == 1:
			if RunState.health < RunState.max_health:
				RunState.heal(2)
			else:
				RunState.grant_shield(1)
			_doors.clear()
			_doors.append({"dir": Vector2i.RIGHT, "type": "next_floor", "faction": ""})
			_rebuild_door_arches()
			_show_res_banner("★ 第 1 层守卫已击败！右侧开启【第 2 层 · 荧光幽沼】传送门！")
			_show_toast("状态已略微恢复，前往右侧蓝色拱门深入第 2 层！")
			_refresh_hud()
		else:
			_finish_run(true)
		return
	if _alive <= 0 and not _ended and not _room_cleared:
		_room_cleared = true
		RunState.on_combat_room_cleared()
		Sfx.play("relic", -13.0)
		if _room_type == "boss":
			if _floor_num >= 2:
				_finish_run(true)
			return

		if _room_type == "spores":
			RunState.add_spores(6)
			_show_toast("清场成功！额外收获 +6 孢子，前往右侧拱门")
		elif _room_type == "elite":
			RunState.add_spores(8)
			_chest_visual.position = Vector2(clampf(_hero.position.x + 140.0, 400.0, 2320.0), clampf(_hero.position.y, 400.0, 920.0))
			_chest_visual.visible = true
			_show_toast("精英击破！+8 孢子，开启宝箱挑选遗物")
		elif _room_type == "relic":
			_chest_visual.position = Vector2(clampf(_hero.position.x + 140.0, 400.0, 2320.0), clampf(_hero.position.y, 400.0, 920.0))
			_chest_visual.visible = true
			_show_toast("清场成功！开启晶灵宝箱挑选遗物")
		else:
			_show_toast("清场成功！前往右侧拱门")

		if RunState.potions == 0 and RunRNG.rng.randf() < 0.28:
			var pot := Node2D.new()
			pot.set_script(POTION_SCRIPT)
			pot.position = Vector2(clampf(_hero.position.x - 80.0, 220.0, 2360.0), clampf(_hero.position.y + 40.0, 380.0, 940.0))
			_world.add_child(pot)

		if _room_type != "relic" and _room_type != "elite":
			_roll_next_doors()
		_rebuild_door_arches()
		_refresh_hud()


func _on_player_died() -> void:
	_finish_run(false)


func _finish_run(won: bool) -> void:
	_ended = true
	if not _settled:
		_settled = true
		SaveState.bank_run_spores(RunState.spores, won)
	_banner.text = "★ 通关！荧光幽沼主宰已击败" if won else "✦ 微光耗尽… 本次探险结束"
	_banner.add_theme_color_override("font_color", Color(0.98, 0.88, 0.45) if won else Color(0.95, 0.52, 0.56))

	var sec := int(RunState.run_elapsed)
	var time_str := "%02d:%02d" % [sec / 60, sec % 60]
	var wname: String = str(RunState.get_weapon_cfg().get("name", "晨露短杖"))
	if _end_stats_lbl:
		_end_stats_lbl.text = "使用法器：%s          推进深度：第 %d / %d 关\n本局耗时：%s               击杀魔物：%d 只\n本局孢子：+%d（灯下累计 %d）     剩余生命：%d/%d · 护盾 %d" % [
			wname, _depth, TOTAL_DEPTH,
			time_str, RunState.enemies_killed,
			RunState.spores, SaveState.spores_bank,
			RunState.health, RunState.max_health, RunState.shield
		]

	var res_list: Array[String] = []
	for fid in ["gold", "aqua", "thorn", "void"]:
		var cnt: int = int(RunState.faction_counts.get(fid, 0))
		if cnt >= 4:
			res_list.append("%s(4件)" % RelicDB.FACTIONS[fid]["name"])
		elif cnt >= 2:
			res_list.append("%s(2件)" % RelicDB.FACTIONS[fid]["name"])
	var relic_names: Array[String] = []
	var duo_names: Array[String] = []
	for rid in RunState.relics:
		var info := RelicDB.get_item(rid)
		if info.is_empty():
			continue
		if bool(info.get("is_duo", false)):
			duo_names.append(str(info.get("name", rid)))
		else:
			relic_names.append(str(info.get("name", rid)))
	if _end_build_lbl:
		_end_build_lbl.text = "激活共鸣：%s\n双修融合：%s\n持有遗物：%s" % [
			("、".join(res_list) if not res_list.is_empty() else "无"),
			("、".join(duo_names) if not duo_names.is_empty() else "无"),
			("、".join(relic_names) if not relic_names.is_empty() else "无")
		]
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
	var stream := Sfx.load_bgm(filename)
	if stream:
		_cur_bgm = filename
		if not _bgm:
			_bgm = AudioStreamPlayer.new()
			_bgm.volume_db = Sfx.bgm_db()
			add_child(_bgm)
			Sfx.bgm_volume_changed.connect(func(db: float) -> void: _bgm.volume_db = db)
		_bgm.stream = stream
		_bgm.play()


func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img:
		return ImageTexture.create_from_image(img)
	return null


class FloorDeco extends Node2D:
	var room_size := Vector2(2800.0, 880.0)
	var is_shoals := false
	var _layout := 0
	var _puddles: Array[Dictionary] = []
	var _top_pts: Array[Vector2] = []
	var _bot_pts: Array[Vector2] = []

	func update_deco(layout: int, puddles: Array[Dictionary], top_pts: Array[Vector2], bot_pts: Array[Vector2]) -> void:
		_layout = layout
		_puddles = puddles
		_top_pts = top_pts
		_bot_pts = bot_pts
		queue_redraw()

	func _draw() -> void:
		if _top_pts.size() >= 2 and _bot_pts.size() >= 2:
			# 上下林缘柔暗过渡带（不再画生硬的绿色圆圈占位）
			var top_arr := PackedVector2Array(_top_pts)
			var bot_arr := PackedVector2Array(_bot_pts)
			draw_polyline(top_arr, Color(0.02, 0.05, 0.07, 0.65), 22.0, true)
			draw_polyline(top_arr, Color(0.24, 0.36, 0.22, 0.28), 5.0, true)
			draw_polyline(bot_arr, Color(0.02, 0.05, 0.07, 0.58), 18.0, true)

			# 沿着地形中心线蜿蜒延伸的林间土路
			var trail_pts := PackedVector2Array()
			for i in range(0, _top_pts.size(), 3):
				var mid_y: float = (_top_pts[i].y + _bot_pts[i].y) * 0.5 + sin(float(i) * 0.55) * 20.0
				trail_pts.append(Vector2(_top_pts[i].x, mid_y))
			var last_idx := _top_pts.size() - 1
			trail_pts.append(Vector2(_top_pts[last_idx].x, (_top_pts[last_idx].y + _bot_pts[last_idx].y) * 0.5))
			draw_polyline(trail_pts, Color(0.38, 0.30, 0.22, 0.25), 115.0, true)
			draw_polyline(trail_pts, Color(0.46, 0.36, 0.26, 0.16), 62.0, true)

		# 古树圆坛房间：扁椭圆符文阵
		if _layout == 2:
			draw_set_transform(Vector2(1440.0, 580.0), 0.0, Vector2(1.0, 0.44))
			draw_circle(Vector2.ZERO, 210.0, Color(0.32, 0.56, 0.66, 0.09))
			draw_arc(Vector2.ZERO, 195.0, 0.0, TAU, 64, Color(0.42, 0.78, 0.82, 0.22), 4.0)
			draw_arc(Vector2.ZERO, 120.0, 0.0, TAU, 48, Color(0.92, 0.78, 0.48, 0.16), 2.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class PropShadow extends Node2D:
	var radius := 40.0
	var is_lantern := false
	var _t := 0.0

	func _process(delta: float) -> void:
		if is_lantern:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2(0.0, -2.0), 0.0, Vector2(1.08, 0.30))
		draw_circle(Vector2.ZERO, radius * 0.90, Color(0.02, 0.05, 0.08, 0.28))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if is_lantern:
			var pulse := 1.0 + sin(_t * 2.4) * 0.12
			draw_circle(Vector2(0, -48), 78.0 * pulse, Color(0.52, 0.92, 0.84, 0.08))
			draw_circle(Vector2(0, -48), 38.0 * pulse, Color(0.95, 0.90, 0.62, 0.13))


class WaterRipple extends Node2D:
	var _t := 0.42
	func _process(delta: float) -> void:
		_t -= delta
		if _t <= 0.0:
			queue_free()
		else:
			queue_redraw()
	func _draw() -> void:
		var p := 1.0 - (_t / 0.42)
		var r := lerpf(10.0, 34.0, p)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(0.62, 0.94, 0.96, 0.45 * (1.0 - p)), 1.8)


class AtmosphereLayer extends Node2D:
	var ray_color := Color(0.92, 0.84, 0.56, 0.055)
	var dust_color := Color(0.65, 0.92, 0.88, 0.55)
	var _t := 0.0
	var _motes: Array[Vector3] = []

	func _ready() -> void:
		for i in 36:
			_motes.append(Vector3(randf_range(80.0, 2720.0), randf_range(140.0, 1050.0), randf_range(0.4, 1.3)))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# 斜射林间光束
		for i in 4:
			var bx := 320.0 + i * 560.0
			var pts := PackedVector2Array([
				Vector2(bx, 0.0),
				Vector2(bx + 190.0, 0.0),
				Vector2(bx + 470.0, 1280.0),
				Vector2(bx + 220.0, 1280.0),
			])
			draw_colored_polygon(pts, ray_color)
		# 漂浮孢子光尘
		for m in _motes:
			var px := fmod(m.x + _t * 14.0 * m.z, 2560.0)
			var py := m.y + sin(_t * 1.4 * m.z + m.x * 0.01) * 18.0
			var a := (0.45 + 0.35 * sin(_t * 2.2 + m.y)) * dust_color.a
			draw_circle(Vector2(px, py), 2.8 * m.z, Color(dust_color.r, dust_color.g, dust_color.b, a))


class DoorPortalFX extends Node2D:
	var base_color := Color(0.45, 0.90, 0.90)
	var is_open := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if not is_open:
			draw_circle(Vector2(0, -34), 26.0, Color(0.76, 0.32, 0.40, 0.24))
			return
		var pulse := 1.0 + sin(_t * 3.8) * 0.1
		draw_circle(Vector2(0, -40), 34.0 * pulse, Color(base_color.r, base_color.g, base_color.b, 0.22))
		draw_circle(Vector2(0, -40), 18.0 * pulse, Color(base_color.r, base_color.g, base_color.b, 0.48))
		draw_circle(Vector2(0, -40), 8.0, Color(0.95, 1.0, 1.0, 0.85))


class DoorHintArrow extends Control:
	var _show := false
	var _t := 0.0

	func update_hint(show_hint: bool) -> void:
		_show = show_hint

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if not _show:
			return
		var bounce := sin(_t * 5.0) * 6.0
		var base := Vector2(1228.0 + bounce, 360.0)
		draw_rect(Rect2(1118.0, 326.0, 146.0, 68.0), Color(0.03, 0.08, 0.14, 0.72))
		var pts := PackedVector2Array([base + Vector2(16, 0), base + Vector2(-4, -12), base + Vector2(-4, 12)])
		draw_colored_polygon(pts, Color(0.498, 0.890, 0.878, 0.95))
		draw_string(ThemeDB.fallback_font, Vector2(1126.0, 366.0), "拱门在右侧", HORIZONTAL_ALIGNMENT_LEFT, 100.0, 15, Color(0.92, 0.98, 1.0))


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


class FloorProgressBar extends Node2D:
	var _depth := 1
	var _total := 8
	var _history: Array[String] = []

	func update_progress(depth: int, total: int, history: Array[String]) -> void:
		_depth = depth
		_total = total
		_history = history.duplicate()
		queue_redraw()

	func _draw() -> void:
		var w := 252.0
		var h := 44.0
		draw_rect(Rect2(0, 0, w, h), Color(0.043, 0.106, 0.169, 0.78))
		draw_rect(Rect2(0, 0, w, h), Color(0.35, 0.62, 0.72, 0.45), false, 1.5)
		var start_x := 22.0
		var step := (w - 44.0) / float(maxi(1, _total - 1))
		var cy := 22.0
		draw_line(Vector2(start_x, cy), Vector2(start_x + step * (_total - 1), cy), Color(0.35, 0.50, 0.60, 0.6), 2.5)
		for i in _total:
			var px := start_x + step * i
			var col := Color(0.28, 0.38, 0.46, 0.75)
			if i == _total - 1:
				col = Color(0.92, 0.34, 0.44, 0.95)
			elif i < _history.size():
				var meta: Dictionary = DOOR_META.get(_history[i], {"color": Color(0.56, 0.70, 0.79)})
				col = meta["color"]
			var r := 8.0 if (i + 1 == _depth) else (6.5 if i == _total - 1 else 5.0)
			draw_circle(Vector2(px, cy), r, col)
			if i + 1 == _depth:
				draw_arc(Vector2(px, cy), r + 3.0, 0.0, TAU, 20, Color(0.95, 1.0, 1.0, 0.95), 1.8)
