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
const GROUND_SWAMP_TILE := "res://assets/smoke/layer2_swamp/ground_swamp_path.png"
const BG_SWAMP_HORIZON_TEX := "res://assets/smoke/layer2_swamp/bg_swamp_horizon.png"
const PUDDLE_SWAMP_TEX := "res://assets/smoke/layer2_swamp/prop_swamp_puddle.png"
const PILLAR_SWAMP_TEX := "res://assets/smoke/layer2_swamp/prop_swamp_pillar.png"
const LANTERN_SWAMP_TEX := "res://assets/smoke/layer2_swamp/prop_swamp_lantern.png"
const WALL_SWAMP_TEX := "res://assets/smoke/layer2_swamp/prop_swamp_wall.png"
const LOG_SWAMP_TEX := "res://assets/smoke/layer2_swamp/prop_swamp_log.png"
const CRYSTAL_SWAMP_TEX := "res://assets/smoke/layer2_swamp/prop_swamp_crystal.png"
const ARCH_SWAMP_TEX := "res://assets/smoke/layer2_swamp/door_swamp_arch.png"
const GROUND_SANCTUM_TILE := "res://assets/smoke/layer3_sanctum/ground_sanctum_path.png"
const BG_SANCTUM_HORIZON_TEX := "res://assets/smoke/layer3_sanctum/bg_sanctum_horizon.png"
const PILLAR_SANCTUM_TEX := "res://assets/smoke/layer3_sanctum/prop_sanctum_pillar.png"
const LANTERN_SANCTUM_TEX := "res://assets/smoke/layer3_sanctum/prop_sanctum_lantern.png"
const WALL_SANCTUM_TEX := "res://assets/smoke/layer3_sanctum/prop_sanctum_wall.png"
const LOG_SANCTUM_TEX := "res://assets/smoke/layer3_sanctum/prop_sanctum_log.png"
const CRYSTAL_SANCTUM_TEX := "res://assets/smoke/layer3_sanctum/prop_sanctum_crystal.png"
const ARCH_SANCTUM_TEX := "res://assets/smoke/layer3_sanctum/door_sanctum_arch.png"
const EVENT_CABIN_TEAPOT_TEX := "res://assets/smoke/events/event_cabin_teapot.png"
const EVENT_FADED_WATCH_TEX := "res://assets/smoke/events/event_faded_watch.png"
const EVENT_STONE_STELE_TEX := "res://assets/smoke/events/event_stone_stele.png"
const EVENT_DEEP_RIFT_TEX := "res://assets/smoke/events/event_deep_rift.png"
const EVENT_FIREFLY_JAR_TEX := "res://assets/smoke/events/event_firefly_jar.png"
const EVENT_BROKEN_ORGAN_TEX := "res://assets/smoke/events/event_broken_organ.png"
const EVENT_MIST_CAT_TEX := "res://assets/smoke/events/event_mist_cat.png"
const EVENT_BURNT_NOTES_TEX := "res://assets/smoke/events/event_burnt_notes.png"

const HERO_SCENE := preload("res://scenes/hero.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const POTION_SCRIPT := preload("res://scripts/potion_pickup.gd")
const RelicDB := preload("res://scripts/relic_db.gd")
const UiTheme := preload("res://scripts/core/ui_theme.gd")

const ROOM_H := 880.0
var _room_w := 2800.0
var _walk_band: Array = []
const TOTAL_DEPTH := 10
const MAX_FLOORS := 3

func _door_pos(dir: Vector2i) -> Vector2:
	if dir == Vector2i.UP:
		return Vector2(_room_w - 265.0, 435.0)
	if dir == Vector2i.DOWN:
		return Vector2(_room_w - 265.0, 725.0)
	return Vector2(_room_w - 175.0, 580.0)

const DOOR_META := {
	"relic": {"title": "◆ 遗物", "color": Color(0.42, 0.90, 0.92)},
	"spores": {"title": "● 孢子+", "color": Color(0.38, 0.88, 0.68)},
	"rest": {"title": "✚ 休整", "color": Color(0.56, 0.94, 0.56)},
	"elite": {"title": "★ 精英", "color": Color(0.95, 0.68, 0.28)},
	"shop": {"title": "◈ 商人", "color": Color(0.98, 0.84, 0.36)},
	"event": {"title": "✧ 奇遇", "color": Color(0.76, 0.62, 0.98)},
	"forge": {"title": "★ 灵锻", "color": Color(0.98, 0.78, 0.32)},
	"boss": {"title": "☠ 守卫", "color": Color(0.92, 0.34, 0.44)},
	"next_floor": {"title": "✦ 下一层", "color": Color(0.35, 0.92, 0.96)},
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
var _dark_core_spawned := false
var _true_end_cleared := false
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
var _bg_rect: ColorRect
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
var _boss_elapsed := 0.0
var _settled := false
var _choosing_relic := false
var _picking_aspect := false
var _pending_wave: Array[String] = []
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
var _boss_bar_bg: Panel
var _boss_bar_fill: ColorRect
var _boss_phase_tick: ColorRect
var _hp_bar_visual: HpBarVisual
var _shield_chip: Label
var _weapon_hud_icon: TextureRect
var _boss_label: Label
var _story_idx := 0
var _banner: Label
var _toast: Label
var _toast_left := 0.0
var _faction_pills: Dictionary = {}
var _relic_strip: HBoxContainer
var _res_banner: Panel
var _res_banner_lbl: Label
var _res_banner_left := 0.0
const RunReport := preload("res://scripts/run_report.gd")
var _report: RunReport
var _end_panel: Control
var _end_comic_btn: Button
var _end_comic_act := ""
var _relic_modal: Control
var _event_modal: Control
var _event_title: Label
var _event_btns: Array[Button] = []
var _vn_panel: Panel
var _vn_art: TextureRect
var _vn_art_title: Label
var _vn_tag: Label
var _vn_story: Label
var _vn_btns: Array[Button] = []
var _event_close_btn: Button
var _event_mode := ""
var _shop_offers: Array[Dictionary] = []
var _relic_cards: Array[Button] = []
var _reroll_btn: Button
var _relic_picker_mode := "relic"


func _ready() -> void:
	RunState.reset_run()
	var setup := RunState.debug_setup
	if setup.is_empty():
		RunState.apply_merchant_loadout()
	else:
		RunState.set_weapon(setup.weapon)
		match setup.weapon:
			"forest_blade": RunState.blade_stance = setup.stance
			"forest_bow": RunState.bow_stance = setup.stance
			"dew_wand": RunState.wand_stance = setup.stance
		for aspect in setup.aspects:
			RunState.add_aspect(aspect)
		for rid in setup.relics:
			RunState.add_relic(rid)
	RunState.apply_shrine_oaths()
	RunRNG.begin_run(int(setup.get("seed", int(Time.get_unix_time_from_system()) & 0x7FFFFFFF)))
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
	_hero.move_bounds = Rect2(95.0, 340.0, _room_w - 190.0, 480.0)
	_hero.walk_clamp_fn = Callable(self, "_clamp_walkable")
	_world.add_child(_hero)

	_cam = Camera2D.new()
	_cam.limit_left = 0
	_cam.limit_top = 0
	_cam.limit_right = int(_room_w)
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

	if setup.is_empty():
		_enter_stage(1, "start", false)
	else:
		_starter_picked = true
		debug_room(setup.floor_num, setup.room)
		var badge := Label.new()
		badge.position = Vector2(846, 688)
		badge.size = Vector2(410, 22)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.text = "调试局  ·  不计进度    种子 %d    [=] 工具" % RunRNG.current_seed
		badge.add_theme_font_size_override("font_size", 14)
		badge.add_theme_color_override("font_color", Color("ffd584"))
		badge.add_theme_constant_override("outline_size", 5)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_relic_modal.get_parent().add_child(badge)


func _build_layers() -> void:
	var pcfg: Dictionary = LAYER_POOLS[_layer_pool]
	var bg := ColorRect.new()
	bg.color = Color(0.032, 0.070, 0.115)
	_bg_rect = bg
	_bg_rect.size = Vector2(_room_w, ROOM_H)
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
	_floor_deco.room_size = Vector2(_room_w, ROOM_H)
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

	# 左上：生产级雕花武器徽章 + 锥形金属血条框 + 技能/药瓶/护盾/孢子槽位
	var hud_frame := TextureRect.new()
	hud_frame.position = Vector2(14, 10)
	hud_frame.size = Vector2(390, 127)
	hud_frame.texture = _load_tex("res://assets/smoke/ui/ui_hud_bar_frame.png")
	hud_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud_frame)

	_weapon_hud_icon = TextureRect.new()
	_weapon_hud_icon.position = Vector2(49, 46)
	_weapon_hud_icon.size = Vector2(54, 54)
	_weapon_hud_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_hud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_hud_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_weapon_hud_icon)

	_hp_bar_visual = HpBarVisual.new()
	_hp_bar_visual.position = Vector2(138, 63)
	_hp_bar_visual.size = Vector2(230, 20)
	_hp_bar_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_hp_bar_visual)

	_hp_label = _make_label(hud, Vector2(148, 66), 12, Color(0.99, 0.97, 0.96))
	_hp_label.size = Vector2(222, 19)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# 护盾徽章槽（血条右侧）
	var shield_ico := TextureRect.new()
	shield_ico.position = Vector2(412, 57)
	shield_ico.size = Vector2(30, 30)
	shield_ico.texture = _load_tex("res://assets/smoke/ui/ui_icon_shield_crest.png")
	shield_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shield_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud.add_child(shield_ico)

	_shield_chip = Label.new()
	_shield_chip.position = Vector2(444, 62)
	_shield_chip.size = Vector2(54, 22)
	_shield_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shield_chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shield_chip.add_theme_font_size_override("font_size", 12)
	_shield_chip.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
	_shield_chip.add_theme_stylebox_override("normal", UiTheme.make_panel_box(0.86, Color(0.38, 0.72, 0.90, 0.72), 6, 1))
	hud.add_child(_shield_chip)

	# 晨露瓶圆环槽位 + 专属技圆环槽位 + 孢子晶簇计数
	var pot_ring := TextureRect.new()
	pot_ring.position = Vector2(144, 96)
	pot_ring.size = Vector2(42, 42)
	pot_ring.texture = _load_tex("res://assets/smoke/ui/ui_slot_ring.png")
	pot_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pot_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud.add_child(pot_ring)

	var pot_ico := TextureRect.new()
	pot_ico.position = Vector2(152, 104)
	pot_ico.size = Vector2(26, 26)
	pot_ico.texture = _load_tex("res://assets/smoke/ui/ui_icon_potion_vial.png")
	pot_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pot_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud.add_child(pot_ico)

	_potion_label = _make_label(hud, Vector2(190, 108), 13, Color(0.45, 0.94, 0.76))

	var skl_ring := TextureRect.new()
	skl_ring.position = Vector2(288, 96)
	skl_ring.size = Vector2(42, 42)
	skl_ring.texture = _load_tex("res://assets/smoke/ui/ui_slot_ring.png")
	skl_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skl_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud.add_child(skl_ring)

	var skl_ico := TextureRect.new()
	skl_ico.position = Vector2(296, 104)
	skl_ico.size = Vector2(26, 26)
	skl_ico.texture = _load_tex("res://assets/smoke/ui/ui_icon_dawn_lotus.png")
	skl_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skl_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud.add_child(skl_ico)

	_skill_label = _make_label(hud, Vector2(334, 108), 13, Color(0.961, 0.753, 0.396))

	var spr_ico := TextureRect.new()
	spr_ico.position = Vector2(452, 102)
	spr_ico.size = Vector2(30, 30)
	spr_ico.texture = _load_tex("res://assets/smoke/ui/ui_icon_spore_crystal.png")
	spr_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spr_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud.add_child(spr_ico)

	_spore_label = _make_label(hud, Vector2(486, 108), 14, Color(0.498, 0.890, 0.878))

	# 4 派系共鸣亮灯胶囊条（下移避免遮挡 HUD 底部圆环）
	var fac_row := HBoxContainer.new()
	fac_row.position = Vector2(20, 148)
	fac_row.add_theme_constant_override("separation", 8)
	hud.add_child(fac_row)
	for fid in ["gold", "aqua", "thorn", "void"]:
		var fcfg: Dictionary = RelicDB.FACTIONS[fid]
		var pill := Panel.new()
		pill.custom_minimum_size = Vector2(110, 24)
		pill.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.82, Color(0.24, 0.44, 0.52, 0.50), 6, 1))
		fac_row.add_child(pill)
		var lbl := Label.new()
		lbl.position = Vector2(8, 3)
		lbl.size = Vector2(94, 18)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", fcfg["color"])
		pill.add_child(lbl)
		_faction_pills[fid] = {"bg": pill, "lbl": lbl, "color": fcfg["color"], "name": fcfg["name"]}

	# 已持有遗物图标栏
	_relic_strip = HBoxContainer.new()
	_relic_strip.position = Vector2(20, 178)
	_relic_strip.add_theme_constant_override("separation", 6)
	hud.add_child(_relic_strip)

	_relic_label = _make_label(hud, Vector2(24, 148), 12, Color(0.75, 0.86, 0.94))
	_relic_label.visible = false
	_resonance_label = _make_label(hud, Vector2(24, 164), 12, Color(0.95, 0.85, 0.55))
	_resonance_label.visible = false

	# 共鸣/融合技激活横幅
	_res_banner = Panel.new()
	_res_banner.position = Vector2(290, 136)
	_res_banner.size = Vector2(700, 42)
	_res_banner.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.94, Color(0.961, 0.753, 0.396, 0.85), 10, 2))
	_res_banner.visible = false
	hud.add_child(_res_banner)
	_attach_ornament(_res_banner, Color(0.961, 0.753, 0.396, 0.90), 12.0, false)
	_res_banner_lbl = Label.new()
	_res_banner_lbl.position = Vector2(12, 8)
	_res_banner_lbl.size = Vector2(676, 26)
	_res_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_banner_lbl.add_theme_font_size_override("font_size", 16)
	_res_banner_lbl.add_theme_color_override("font_color", Color(0.99, 0.90, 0.48))
	_res_banner.add_child(_res_banner_lbl)

	# 右上：层数进度 + 关卡胶囊
	var right_box := Panel.new()
	right_box.position = Vector2(968, 12)
	right_box.size = Vector2(294, 72)
	right_box.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.86, Color(0.28, 0.56, 0.64, 0.62), 10, 1))
	hud.add_child(right_box)
	_attach_ornament(right_box, Color(0.498, 0.890, 0.878, 0.72), 10.0, false)

	_progress_bar = FloorProgressBar.new()
	_progress_bar.position = Vector2(986, 16)
	hud.add_child(_progress_bar)

	_room_label = _make_label(hud, Vector2(980, 44), 13, Color(0.910, 0.635, 0.294))
	_pool_label = _make_label(hud, Vector2(980, 62), 12, Color(0.66, 0.90, 0.92))

	_boss_bar_bg = Panel.new()
	_boss_bar_bg.position = Vector2(360, 20)
	_boss_bar_bg.size = Vector2(560, 20)
	_boss_bar_bg.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.92, Color(0.910, 0.635, 0.294, 0.72), 6, 1))
	_boss_bar_bg.visible = false
	hud.add_child(_boss_bar_bg)
	_attach_ornament(_boss_bar_bg, Color(0.961, 0.753, 0.396, 0.85), 8.0, false)

	_boss_bar_fill = ColorRect.new()
	_boss_bar_fill.position = Vector2(362, 22)
	_boss_bar_fill.size = Vector2(556, 16)
	_boss_bar_fill.color = Color(0.82, 0.28, 0.38, 1.0)
	_boss_bar_fill.visible = false
	hud.add_child(_boss_bar_fill)
	var boss_hi := ColorRect.new()
	boss_hi.position = Vector2(0, 1)
	boss_hi.size = Vector2(556, 3)
	boss_hi.color = Color(1.0, 1.0, 1.0, 0.24)
	boss_hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar_fill.add_child(boss_hi)

	_boss_phase_tick = ColorRect.new()
	_boss_phase_tick.position = Vector2(639, 20)
	_boss_phase_tick.size = Vector2(2, 20)
	_boss_phase_tick.color = Color(0.98, 0.90, 0.56, 0.85)
	_boss_phase_tick.visible = false
	hud.add_child(_boss_phase_tick)

	_boss_label = _make_label(hud, Vector2(360, 42), 15, Color(0.96, 0.94, 0.88))
	_boss_label.size = Vector2(560, 24)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.text = "☠ 第 1 层守卫 · 古树石傀儡"
	_boss_label.visible = false

	_toast = _make_label(hud, Vector2(502, 102), 16, Color(0.98, 0.95, 0.78))
	_toast.size = Vector2(760, 32)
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

	var end_bg := Panel.new()
	end_bg.position = Vector2(116, 78)
	end_bg.size = Vector2(1048, 564)
	end_bg.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.96, Color(0.910, 0.635, 0.294, 0.76), 14, 2))
	_end_panel.add_child(end_bg)
	_attach_ornament(end_bg, Color(0.961, 0.753, 0.396, 0.88), 18.0, true)

	_banner = Label.new()
	_banner.position = Vector2(150, 101)
	_banner.size = Vector2(980, 44)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_color", Color(0.98, 0.88, 0.45))
	_banner.add_theme_font_size_override("font_size", 28)
	_end_panel.add_child(_banner)

	_report = RunReport.new()
	_report.position = Vector2(144, 158)
	_end_panel.add_child(_report)

	var hub_btn := Button.new()
	hub_btn.position = Vector2(400, 506)
	hub_btn.size = Vector2(228, 48)
	hub_btn.text = "回到「灯下」（强化）"
	UiTheme.style_button(hub_btn, "cyan")
	hub_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/hub.tscn"))
	_end_panel.add_child(hub_btn)

	var retry_btn := Button.new()
	retry_btn.position = Vector2(652, 506)
	retry_btn.size = Vector2(228, 48)
	retry_btn.text = "◆ 再来一局 [R]"
	UiTheme.style_button(retry_btn, "gold")
	retry_btn.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_end_panel.add_child(retry_btn)

	_end_comic_btn = Button.new()
	_end_comic_btn.position = Vector2(490, 566)
	_end_comic_btn.size = Vector2(300, 44)
	_end_comic_btn.visible = false
	UiTheme.style_button(_end_comic_btn, "amber")
	_end_comic_btn.pressed.connect(func() -> void:
		if _end_comic_act != "":
			SaveState.pending_comic_act = _end_comic_act
		get_tree().change_scene_to_file("res://scenes/hub.tscn")
	)
	_end_panel.add_child(_end_comic_btn)

	var hint := _make_label(hud, Vector2(24, 688), 15, Color(0.561, 0.702, 0.788, 0.9))
	hint.text = "WASD 移动 · 鼠标瞄准 · 左键连射 · 右键/Q 专属技 · 空格冲刺 · E 晨露瓶 · R 重开 · ESC 菜单"
	if RunState.selected_weapon == "forest_bow":
		_update_bow_hint(hint)
		RunState.build_changed.connect(_update_bow_hint.bind(hint))
	if RunState.selected_weapon == "dew_wand":
		var stance: Dictionary = RelicDB.WAND_STANCES[RunState.wand_stance]
		var actions := "左键连射 · 右键/Q 扇形光羽"
		if RunState.wand_stance == "orbit":
			actions = "按住左键扩环，松开收环 · 右键/Q 原地展开星界"
		elif RunState.wand_stance == "rain":
			actions = "左键三发散射 · 右键/Q 七枚光羽"
		hint.text = "%s · WASD 移动 · %s · 空格冲刺 · E 晨露瓶 · R 重开 · ESC 菜单" % [stance.name, actions]


func _update_bow_hint(hint: Label) -> void:
	var bow: Dictionary = RelicDB.BOW_STANCES[RunState.bow_stance]
	var action: String = "连珠散射" if RunState.has_aspect("bow_rapid_volley") else bow.action
	hint.text = "%s · 左键%s · 右键/Q %s · 空格冲刺 · E 晨露瓶 · R 重开 · ESC 菜单" % [bow.name, action, bow.skill]


func _make_label(parent: Node, pos: Vector2, font_sz: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.position = pos
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	lbl.add_theme_constant_override("outline_size", 3)
	parent.add_child(lbl)
	return lbl


func _attach_ornament(parent: Control, accent: Color, corner_len := 12.0, center_wing := false) -> UiTheme.OrnamentFrame:
	var orn := UiTheme.OrnamentFrame.new()
	orn.size = parent.size
	orn.accent_color = accent
	orn.corner_len = corner_len
	orn.show_center_wing = center_wing
	parent.add_child(orn)
	return orn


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
	title.position = Vector2(340, 114)
	title.size = Vector2(600, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "森林遗物三选一（点击或按 1 / 2 / 3 选择）"
	title.add_theme_color_override("font_color", Color(0.918, 0.949, 0.969))
	title.add_theme_font_size_override("font_size", 24)
	_relic_modal.add_child(title)

	for i in 3:
		var btn := Button.new()
		btn.position = Vector2(198 + i * 302, 168)
		btn.size = Vector2(276, 408)
		btn.text = ""
		btn.flat = true
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var frame_tex := TextureRect.new()
		frame_tex.name = "CardFrame"
		frame_tex.position = Vector2.ZERO
		frame_tex.size = btn.size
		frame_tex.texture = _load_tex("res://assets/smoke/ui/ui_relic_card_frame.png")
		frame_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(frame_tex)

		var altar := AltarRingVisual.new()
		altar.name = "AltarRing"
		altar.position = Vector2(58, 84)
		altar.size = Vector2(160, 120)
		altar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(altar)

		var key_lbl := Label.new()
		key_lbl.name = "KeyTag"
		key_lbl.position = Vector2(196, 68)
		key_lbl.size = Vector2(40, 20)
		key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		key_lbl.text = "[%d]" % (i + 1)
		key_lbl.add_theme_font_size_override("font_size", 12)
		key_lbl.add_theme_color_override("font_color", Color(0.75, 0.86, 0.90))
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(key_lbl)

		var tag_lbl := Label.new()
		tag_lbl.name = "TagLbl"
		tag_lbl.position = Vector2(46, 68)
		tag_lbl.size = Vector2(174, 20)
		tag_lbl.add_theme_font_size_override("font_size", 12)
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tag_lbl)

		var ico_rect := TextureRect.new()
		ico_rect.name = "IconRect"
		ico_rect.position = Vector2(88, 94)
		ico_rect.size = Vector2(100, 100)
		ico_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ico_rect)

		var name_lbl := Label.new()
		name_lbl.name = "NameLbl"
		name_lbl.position = Vector2(28, 206)
		name_lbl.size = Vector2(220, 30)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 19)
		name_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.name = "DescLbl"
		desc_lbl.position = Vector2(32, 248)
		desc_lbl.size = Vector2(212, 130)
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 14)
		desc_lbl.add_theme_color_override("font_color", Color(0.78, 0.90, 0.94))
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(desc_lbl)

		var hint := Label.new()
		hint.name = "DuoHint"
		hint.position = Vector2(0, 408)
		hint.size = Vector2(276, 48)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 13)
		hint.add_theme_color_override("font_color", Color("9de8d5"))
		hint.add_theme_color_override("font_outline_color", Color("081c29"))
		hint.add_theme_constant_override("outline_size", 4)
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(hint)

		var idx := i
		btn.pressed.connect(func() -> void: _pick_relic(idx))
		_relic_modal.add_child(btn)
		_relic_cards.append(btn)

	_reroll_btn = Button.new()
	_reroll_btn.position = Vector2(525, 636)
	_reroll_btn.size = Vector2(230, 44)
	_reroll_btn.text = "重骰刷新"
	_reroll_btn.add_theme_font_size_override("font_size", 16)
	UiTheme.style_button(_reroll_btn, "cyan")
	_reroll_btn.pressed.connect(_on_reroll_pressed)
	_relic_modal.add_child(_reroll_btn)
	var guide := Label.new()
	guide.position = Vector2(794, 646)
	guide.text = "Esc  查看构筑与双修条件"
	guide.add_theme_font_size_override("font_size", 15)
	guide.add_theme_color_override("font_color", Color("f6cf88"))
	_relic_modal.add_child(guide)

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
		UiTheme.style_button(ebtn, "cyan")
		_attach_ornament(ebtn, Color(0.910, 0.635, 0.294, 0.78), 12.0, false)
		var idx := i
		ebtn.pressed.connect(func() -> void: _on_event_btn(idx))
		_event_modal.add_child(ebtn)
		_event_btns.append(ebtn)

	_vn_panel = Panel.new()
	_vn_panel.position = Vector2(140, 108)
	_vn_panel.size = Vector2(1000, 504)
	_vn_panel.visible = false
	if _event_close_btn:
		_event_close_btn.position = Vector2(540, 480)
	_vn_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.95, Color(0.36, 0.66, 0.76, 0.85), 14, 2, 10))
	_event_modal.add_child(_vn_panel)

	var art_frame := Panel.new()
	art_frame.position = Vector2(18, 18)
	art_frame.size = Vector2(440, 468)
	art_frame.clip_contents = true
	art_frame.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.98, Color(0.85, 0.70, 0.38, 0.72), 10, 1, 0))
	_vn_panel.add_child(art_frame)

	_vn_art = TextureRect.new()
	_vn_art.position = Vector2.ZERO
	_vn_art.size = Vector2(440, 468)
	_vn_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vn_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art_frame.add_child(_vn_art)

	var art_bar := ColorRect.new()
	art_bar.position = Vector2(0, 426)
	art_bar.size = Vector2(440, 42)
	art_bar.color = Color(0.03, 0.06, 0.10, 0.72)
	art_frame.add_child(art_bar)

	_vn_art_title = Label.new()
	_vn_art_title.position = Vector2(14, 432)
	_vn_art_title.size = Vector2(412, 30)
	_vn_art_title.add_theme_font_size_override("font_size", 18)
	_vn_art_title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	art_frame.add_child(_vn_art_title)

	_vn_tag = Label.new()
	_vn_tag.position = Vector2(482, 22)
	_vn_tag.size = Vector2(490, 26)
	_vn_tag.add_theme_font_size_override("font_size", 15)
	_vn_tag.add_theme_color_override("font_color", Color(0.50, 0.88, 0.90))
	_vn_panel.add_child(_vn_tag)

	_vn_story = Label.new()
	_vn_story.position = Vector2(482, 56)
	_vn_story.size = Vector2(490, 150)
	_vn_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vn_story.add_theme_font_size_override("font_size", 16)
	_vn_story.add_theme_color_override("font_color", Color(0.90, 0.94, 0.97))
	_vn_panel.add_child(_vn_story)

	for vi in 3:
		var vbtn := Button.new()
		vbtn.position = Vector2(482, 224 + vi * 86)
		vbtn.size = Vector2(490, 74)
		vbtn.add_theme_font_size_override("font_size", 15)
		UiTheme.style_button(vbtn, "cyan")
		var vidx := vi
		vbtn.pressed.connect(func() -> void: _on_event_btn(vidx))
		_vn_panel.add_child(vbtn)
		_vn_btns.append(vbtn)

	_event_close_btn = Button.new()
	_event_close_btn.position = Vector2(540, 480)
	_event_close_btn.size = Vector2(200, 44)
	_event_close_btn.text = "离开前往下一关"
	UiTheme.style_button(_event_close_btn, "gold")
	_event_close_btn.pressed.connect(func() -> void: _close_event_modal())
	_event_modal.add_child(_event_close_btn)


func _refresh_hud(_a = null, _b = null) -> void:
	_hp_label.text = "HP %d / %d" % [RunState.health, RunState.max_health]
	if _hp_bar_visual:
		_hp_bar_visual.update_hp(RunState.health, RunState.max_health)
	if _shield_chip:
		_shield_chip.text = "护盾 +%d" % RunState.shield if RunState.shield > 0 else "护盾 0"
		_shield_chip.modulate.a = 1.0 if RunState.shield > 0 else 0.55
	if _weapon_hud_icon:
		var wtex := _load_tex("res://assets/smoke/weapons/weapon_%s.png" % RunState.selected_weapon)
		if wtex:
			_weapon_hud_icon.texture = wtex
	_spore_label.text = "◆ 孢子 %d" % RunState.spores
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
		var bg := pdata["bg"] as Panel
		var lbl := pdata["lbl"] as Label
		var fcol: Color = pdata["color"]
		var pips := ""
		for pi in 4:
			pips += "●" if pi < cnt else "○"
		var tier_tag := " ★" if cnt >= 4 else (" ◆" if cnt >= 2 else "")
		lbl.text = "%s %s%s" % [pdata["name"], pips, tier_tag]
		if cnt >= 4:
			bg.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.94, fcol, 6, 2))
		elif cnt >= 2:
			bg.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.88, Color(fcol.r, fcol.g, fcol.b, 0.72), 6, 1))
		else:
			bg.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.80, Color(0.24, 0.44, 0.52, 0.45), 6, 1))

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
			var chip := Panel.new()
			var item_n: String = str(info.get("name", rid))
			chip.custom_minimum_size = Vector2(float(item_n.length()) * 14.0 + 20.0, 24.0)
			chip.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.88, Color(col.r, col.g, col.b, 0.65), 6, 1))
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
		"forge":
			type_name = "武器灵锻屋"
		"floor2_start":
			type_name = "古树心核入口" if _floor_num >= 3 else "幽沼入口"
	var status := "已清" if _room_cleared else "战斗中"
	if _floor_num == 2:
		_pool_label.text = "当前生态：荧光幽沼 · 2/3 层"
	elif _floor_num >= 3:
		_pool_label.text = "当前生态：枯荣圣殿 · 表层关底 3/3 层"
	_room_label.text = "第 %d 层 · 第 %d/%d 关 · %s（%s）" % [_floor_num, _depth, TOTAL_DEPTH, type_name, status]



func _update_skill_hud() -> void:
	if not _skill_label:
		return
	var wname: String = RunState.get_weapon_cfg().get("name", "晨露短杖")
	if RunState.selected_weapon == "dew_wand" and RunState.wand_stance == "orbit":
		wname = "星界展开"
	elif RunState.selected_weapon == "forest_bow":
		wname = RelicDB.BOW_STANCES[RunState.bow_stance].skill
	var cd := 0.0
	if _hero and _hero.has_method("skill_cooldown_left"):
		cd = _hero.skill_cooldown_left()
	var ready_hint := "就绪" if RunState.selected_weapon in ["dew_wand", "forest_bow"] else "就绪 [右键/Q]"
	var cd_str := ready_hint if cd <= 0.05 else ("冷却 %.1fs" % cd)
	_skill_label.text = "%s · %s" % [wname, cd_str]


func _enter_stage(depth: int, rtype: String, clear_transient := true) -> void:
	_depth = depth
	_boss_elapsed = 0.0
	_room_type = rtype
	_room_cleared = false
	_chest_opened = false
	_doors.clear()
	if _history.size() < depth:
		_history.append(rtype)

	if clear_transient:
		_hero.reset_iai()
		_hero.reset_wand()
		_hero.reset_bow()
		for child in _world.get_children():
			if child != _hero and child != _chest_visual and child != _props_root and child != _doors_root:
				child.queue_free()
		for child in get_children():
			if child.get_script() and child != self:
				var sp: String = child.get_script().resource_path
				if sp.ends_with("projectile.gd") or sp.ends_with("enemy_bullet.gd") or sp.ends_with("death_burst.gd"):
					child.queue_free()

	if rtype in ["start", "floor2_start", "rest", "shop", "event", "forge"]:
		_room_w = 1480.0
	elif rtype in ["elite", "boss"]:
		_room_w = 2800.0
	else:
		var widths := [2280.0, 2520.0, 2760.0]
		_room_w = widths[RunRNG.rng.randi() % widths.size()]
	if _hero:
		_hero.move_bounds = Rect2(95.0, 340.0, _room_w - 190.0, 480.0)
	if _cam:
		_cam.limit_right = int(_room_w)
	if _bg_rect:
		_bg_rect.size = Vector2(_room_w, ROOM_H)
	if _floor_deco:
		_floor_deco.room_size = Vector2(_room_w, ROOM_H)
	_layout = _pick_layout(depth, rtype)
	_gen_walk_band(_room_w, _layout, rtype)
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
	elif _room_type == "forge":
		_room_cleared = true
		_chest_opened = false
		_chest_visual.position = Vector2(_room_w * 0.56, 580.0)
		_chest_visual.visible = true
		_roll_next_doors()
		_show_toast("踏入武器灵锻屋：靠近金色灵锻台改造你的武器机制！")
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


func _gen_walk_band(rw: float, layout: int, rtype: String) -> void:
	var e_top := RunRNG.rng.randf_range(465.0, 495.0)
	var e_bot := e_top + RunRNG.rng.randf_range(185.0, 210.0)
	var pts: Array = [[0.0, e_top, e_bot], [minf(360.0, rw * 0.25), e_top, e_bot]]
	if rtype in ["start", "floor2_start", "rest", "shop", "event", "forge"]:
		var mid_x := rw * 0.52
		pts.append([mid_x, RunRNG.rng.randf_range(375.0, 405.0), RunRNG.rng.randf_range(750.0, 780.0)])
	else:
		var mid0 := rw * 0.34
		var mid1 := rw * 0.52
		var mid2 := rw * 0.70
		if layout == 1:
			# 束腰双滩
			pts.append([mid0, RunRNG.rng.randf_range(365.0, 395.0), RunRNG.rng.randf_range(760.0, 785.0)])
			pts.append([mid1, RunRNG.rng.randf_range(445.0, 475.0), RunRNG.rng.randf_range(685.0, 715.0)])
			pts.append([mid2, RunRNG.rng.randf_range(360.0, 390.0), RunRNG.rng.randf_range(760.0, 790.0)])
		elif layout == 2:
			# 宽阔古坛
			pts.append([mid0, RunRNG.rng.randf_range(348.0, 372.0), RunRNG.rng.randf_range(775.0, 800.0)])
			pts.append([mid2, RunRNG.rng.randf_range(348.0, 372.0), RunRNG.rng.randf_range(775.0, 800.0)])
		elif layout == 3:
			# S型错位林道
			var flip := RunRNG.rng.randf() < 0.5
			pts.append([mid0, 360.0 if flip else 415.0, 735.0 if flip else 785.0])
			pts.append([mid2, 415.0 if flip else 360.0, 785.0 if flip else 735.0])
		else:
			# 波浪起伏古道
			pts.append([mid0, RunRNG.rng.randf_range(365.0, 405.0), RunRNG.rng.randf_range(745.0, 780.0)])
			pts.append([mid1, RunRNG.rng.randf_range(385.0, 425.0), RunRNG.rng.randf_range(725.0, 760.0)])
			pts.append([mid2, RunRNG.rng.randf_range(360.0, 395.0), RunRNG.rng.randf_range(755.0, 788.0)])
	pts.append([rw - 340.0, 395.0, 765.0])
	pts.append([rw, 400.0, 760.0])
	_walk_band = pts


func _walk_y_bounds(x: float, _layout_id: int) -> Vector2:
	if _walk_band.is_empty():
		return Vector2(400.0, 760.0)
	return _smooth_band(x, _walk_band)


func _clamp_walkable(pos: Vector2, margin: float = 24.0) -> Vector2:
	var cx: float = clampf(pos.x, 95.0, _room_w - 95.0)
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
	while sx <= _room_w + 1.0:
		var cx := minf(sx, _room_w)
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
		_walk_floor_poly.texture = _load_tex(GROUND_SANCTUM_TILE if _floor_num >= 3 else (GROUND_SWAMP_TILE if _floor_num == 2 else GROUND_TILE))
		var pcfg_env: Dictionary = LAYER_POOLS[_layer_pool]
		_walk_floor_poly.modulate = Color(0.96, 0.92, 0.84, 1.0) if _floor_num >= 3 else (Color(0.88, 0.94, 0.98, 1.0) if _floor_num == 2 else pcfg_env["tint"])
	if _atmo_layer:
		if _floor_num >= 3:
			_atmo_layer.ray_color = Color(0.98, 0.72, 0.34, 0.085)
			_atmo_layer.dust_color = Color(1.0, 0.84, 0.45, 0.88)
		elif _floor_num == 2:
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
		var bg_tex := _load_tex(BG_SANCTUM_HORIZON_TEX if _floor_num >= 3 else (BG_SWAMP_HORIZON_TEX if _floor_num == 2 else BG_HORIZON_TEX))
		if bg_tex:
			var bg_h := 450.0
			var bg_sc := bg_h / float(bg_tex.get_height())
			var bw := float(bg_tex.get_width()) * bg_sc
			var b_count := ceili(_room_w / bw) + 1
			for i in b_count:
				var px := float(i) * bw
				var mid_x := clampf(px + bw * 0.5, 0.0, _room_w)
				var yb := _walk_y_bounds(mid_x, layout)
				var bsp := Sprite2D.new()
				bsp.texture = bg_tex
				bsp.centered = false
				bsp.position = Vector2(px, yb.x + 28.0 - bg_h)
				bsp.scale = Vector2(bg_sc, bg_sc)
				bsp.flip_h = (i % 2 == 1)
				if _floor_num >= 3:
					bsp.modulate = Color(0.96, 0.88, 0.74, 1.0)
				elif _floor_num == 2:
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
			var f_count := ceili(_room_w / fw) + 1
			for i in f_count:
				var px := float(i) * fw
				var mid_x := clampf(px + fw * 0.5, 0.0, _room_w)
				var yb := _walk_y_bounds(mid_x, layout)
				var fsp := Sprite2D.new()
				fsp.texture = fg_tex
				fsp.centered = false
				fsp.position = Vector2(px, yb.y - 54.0)
				fsp.scale = Vector2(fg_sc, fg_sc)
				fsp.flip_h = (i % 2 == 1)
				fsp.modulate = Color(0.76, 0.68, 0.44, 0.96) if _floor_num >= 3 else (Color(0.38, 0.62, 0.88, 0.96) if _floor_num == 2 else Color(0.84, 0.92, 0.96, 0.96))
				_fg_root.add_child(fsp)

	# 自适应房间宽度的随机浅水洼
	_puddles.clear()
	var p_cnt := 1 if _room_w < 1800.0 else 2
	for pi in p_cnt:
		var px_p := _room_w * (0.48 if p_cnt == 1 else (0.38 if pi == 0 else 0.65)) + RunRNG.rng.randf_range(-90.0, 90.0)
		var py_b := _walk_y_bounds(px_p, layout)
		var py_p := RunRNG.rng.randf_range(py_b.x + 85.0, py_b.y - 85.0)
		_puddles.append({"pos": Vector2(px_p, py_p), "rx": RunRNG.rng.randf_range(110.0, 140.0), "ry": RunRNG.rng.randf_range(40.0, 50.0)})
	_floor_deco.update_deco(layout, _puddles, top_pts, bot_pts)
	if _puddles_root:
		for pc in _puddles_root.get_children():
			pc.queue_free()
		var p_tex := _load_tex(PUDDLE_SWAMP_TEX if _floor_num >= 2 else PUDDLE_TEX)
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

	var lantern_tex := LANTERN_SANCTUM_TEX if _floor_num >= 3 else (LANTERN_SWAMP_TEX if _floor_num == 2 else LANTERN_TEX)
	var wall_tex := WALL_SANCTUM_TEX if _floor_num >= 3 else (WALL_SWAMP_TEX if _floor_num == 2 else WALL_TEX)
	var log_tex := LOG_SANCTUM_TEX if _floor_num >= 3 else (LOG_SWAMP_TEX if _floor_num == 2 else LOG_TEX)
	var pillar_tex := PILLAR_SANCTUM_TEX if _floor_num >= 3 else (PILLAR_SWAMP_TEX if _floor_num == 2 else PILLAR_TEX)
	var accent_tex := CRYSTAL_SANCTUM_TEX if _floor_num >= 3 else (CRYSTAL_SWAMP_TEX if _floor_num == 2 else PILLAR_TEX)

	# 贴地路灯（自适应房间长度）
	_add_prop(lantern_tex, Vector2(320.0, _walk_y_bounds(320.0, layout).x + 22.0), 0.34, 20.0, false, true, 0.43)
	_add_prop(lantern_tex, Vector2(_room_w * 0.5, _walk_y_bounds(_room_w * 0.5, layout).x + 24.0), 0.34, 20.0, false, true, 0.43)
	_add_prop(lantern_tex, Vector2(_room_w - 480.0, 430.0), 0.34, 20.0, false, true, 0.43)
	_add_prop(lantern_tex, Vector2(_room_w - 480.0, 725.0), 0.34, 20.0, false, true, 0.43)

	if _room_w < 1800.0:
		_add_prop(pillar_tex, Vector2(_room_w * 0.42, _walk_y_bounds(_room_w * 0.42, layout).x + 42.0), 0.34, 34.0, true, false, 0.47)
		_add_prop(accent_tex, Vector2(_room_w * 0.62, _walk_y_bounds(_room_w * 0.62, layout).y - 42.0), 0.32, 32.0, true, false, 0.47)
		return

	# 有规律的随机战术掩体（避开出生点与右侧门廊）
	var prop_pool := [wall_tex, log_tex, pillar_tex, accent_tex]
	var segs := 4 if _room_w >= 2600.0 else 3
	var span_x := (_room_w - 1100.0) / float(segs)
	for si in segs:
		var tx := 620.0 + (float(si) + 0.5) * span_x + RunRNG.rng.randf_range(-span_x * 0.22, span_x * 0.22)
		var tyb := _walk_y_bounds(tx, layout)
		var top_side := (si % 2 == 0) if RunRNG.rng.randf() < 0.75 else (RunRNG.rng.randf() < 0.5)
		var ty := tyb.x + RunRNG.rng.randf_range(55.0, 95.0) if top_side else tyb.y - RunRNG.rng.randf_range(55.0, 95.0)
		var tex_pick: String = prop_pool[RunRNG.rng.randi() % prop_pool.size()]
		var is_tall := (tex_pick == pillar_tex or tex_pick == accent_tex)
		_add_prop(tex_pick, Vector2(tx, ty), 0.34 if is_tall else 0.42, 36.0 if is_tall else 42.0, true, false, 0.47 if is_tall else 0.27)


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

	var arch_tex := _load_tex(ARCH_SANCTUM_TEX if _floor_num >= 3 else (ARCH_SWAMP_TEX if _floor_num == 2 else ARCH_TEX))
	if not _room_cleared:
		for dir in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
			_spawn_door_node(_door_pos(dir), arch_tex, Color(0.82, 0.36, 0.44), "封印中", false)
		return

	for d in _doors:
		var dir: Vector2i = d["dir"]
		if not dir in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
			continue
		var meta: Dictionary = DOOR_META.get(d["type"], {"title": "下一关", "color": Color(0.5, 0.9, 0.9)})
		var title_txt := str(meta["title"])
		var col: Color = meta["color"]
		var fac: String = d.get("faction", "")
		if d["type"] == "relic" and RelicDB.FACTIONS.has(fac):
			var fcfg: Dictionary = RelicDB.FACTIONS[fac]
			title_txt = "◆ %s遗物" % fcfg["name"]
			col = fcfg["color"]
		_spawn_door_node(_door_pos(dir), arch_tex, col, title_txt, true)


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

	if _depth == 4 and RunState.weapon_aspects.size() < _floor_num and not chosen_types.has("forge"):
		chosen_types[0] = "forge"
	elif _depth >= 5 and _floor_num >= 2 and RunState.weapon_aspects.size() < 2 and not chosen_types.has("forge"):
		chosen_types[0] = "forge"
	if (_depth == 3 or _depth == 7) and RunState.health <= RunState.max_health - 2 and not chosen_types.has("rest"):
		chosen_types[chosen_types.size() - 1] = "rest"

	var f_list := ["gold", "aqua", "thorn", "void"]
	for i in door_count:
		var fac := ""
		if chosen_types[i] == "relic":
			fac = f_list[RunRNG.rng.randi() % f_list.size()]
		_doors.append({"dir": dirs[i], "type": chosen_types[i], "faction": fac})


func _spawn_room_enemies() -> void:
	_pending_wave.clear()
	var list: Array[String] = []
	if _floor_num >= 3:
		if _room_type == "boss":
			list = ["boss_sanctum", "sanctum_sentinel", "sanctum_acolyte"]
		elif _room_type == "elite":
			list = ["sanctum_sentinel", "sanctum_turret", "sanctum_acolyte", "sanctum_stalker"]
			_pending_wave = ["sanctum_sentinel", "sanctum_stalker", "sanctum_acolyte"]
		else:
			list = ["sanctum_stalker", "sanctum_acolyte", "sanctum_rootling", "sanctum_turret"]
			_pending_wave = ["sanctum_stalker", "sanctum_acolyte", "sanctum_sentinel"]
	elif _floor_num == 2:
		if _room_type == "boss":
			list = ["boss_abyss", "shield_beetle", "spore_mage"]
		elif _room_type == "elite":
			list = ["shield_beetle", "totem", "spore_mage", "abyss_stalker"]
			_pending_wave = ["abyss_stalker", "spore_mage"]
		elif _depth <= 3:
			list = ["abyss_stalker", "swamp_wisp", "spore_mage", "abyss_stalker"]
		else:
			list = ["spore_mage", "abyss_stalker", "shield_beetle", "totem"]
			_pending_wave = ["abyss_stalker", "swamp_wisp", "spore_mage"]
	else:
		if _room_type == "boss":
			list = ["guard", "sprout", "sprout", "beetle"]
		elif _room_type == "elite":
			list = ["mushroom", "mushroom", "beetle", "beetle", "sprout"]
		elif _depth <= 2:
			list = ["sprout", "sprout", "beetle", "beetle"]
		elif _depth <= 5:
			list = ["sprout", "beetle", "mushroom", "beetle", "sprout"]
		else:
			list = ["mushroom", "beetle", "beetle", "sprout", "mushroom"]

	_alive = list.size()
	for idx in list.size():
		var kind := list[idx]
		var e := Area2D.new()
		e.set_script(ENEMY_SCRIPT)
		e.setup(kind)
		if _floor_num == 2 and not e.is_boss:
			var mult := 1.40 if kind in ["spore_mage", "abyss_stalker"] else 1.65
			e.max_hp = roundi(float(e.max_hp) * mult)
			e.hp = e.max_hp
			e.spore_drop += 1
		elif _floor_num >= 3 and not e.is_boss:
			var mult3 := 2.05 if kind in ["spore_mage", "abyss_stalker"] else 2.45
			e.max_hp = roundi(float(e.max_hp) * mult3)
			e.hp = e.max_hp
			e.spore_drop += 2
		e.move_bounds = Rect2(95.0, 340.0, _room_w - 190.0, 480.0)
		e.walk_clamp_fn = Callable(self, "_clamp_walkable")
		var sx := _room_w - 640.0 if (kind == "guard" or kind == "boss_abyss" or kind == "boss_sanctum") else RunRNG.rng.randf_range(minf(780.0, _room_w * 0.36), _room_w - 420.0)
		var syb: Vector2 = _walk_y_bounds(sx, _layout)
		var sy := 580.0 if (kind == "guard" or kind == "boss_abyss" or kind == "boss_sanctum") else RunRNG.rng.randf_range(syb.x + 48.0, syb.y - 48.0)
		e.position = Vector2(sx, sy)
		e.died.connect(_on_enemy_died)
		if kind == "totem" or kind == "sanctum_turret":
			e.summon_requested.connect(_on_boss_summon)
		if kind == "guard" or kind == "boss_abyss" or kind == "boss_sanctum":
			_boss_name = "表层关底 · 枯荣圣殿巨像" if kind == "boss_sanctum" else ("第 2 层守卫 · 荧光幽沼主宰" if kind == "boss_abyss" else "第 1 层守卫 · 古树石傀儡")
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
	e.move_bounds = Rect2(95.0, 340.0, _room_w - 190.0, 480.0)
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
		if not _room_cleared and _alive > 0 and not _hero.input_locked and RunState.stats_active:
			RunState.combat.seconds += delta
			if _room_type == "boss":
				_boss_elapsed += delta
				RunState.boss_combat.seconds += delta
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
		var show_hint := _room_cleared and not _doors.is_empty() and cam_center.x < _room_w - 860.0
		_door_hint_arrow.update_hint(show_hint)

	if _ended or _choosing_relic:
		return

	if _room_cleared and (_room_type == "relic" or _room_type == "elite" or _room_type == "forge") and not _chest_opened:
		if _hero.position.distance_to(_chest_visual.position) <= 58.0:
			_chest_opened = true
			_chest_visual.visible = false
			if _room_type == "forge":
				_open_forge_picker()
			else:
				_open_relic_picker()
			return

	var can_enter_door := _room_cleared and ((_room_type != "relic" and _room_type != "elite" and _room_type != "forge") or _chest_opened)
	if can_enter_door and _transition_cd <= 0.0:
		for d in _doors:
			var dir: Vector2i = d["dir"]
			if dir in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN] and _hero.position.distance_to(_door_pos(dir)) <= 50.0:
				_transition_cd = 0.45
				_cur_door_faction = str(d.get("faction", ""))
				if str(d["type"]) == "next_floor":
					_play_floor_transition(_floor_num + 1)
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
	if _ended or RelicDB.available_starters(RunState.relics).is_empty():
		return
	_choosing_relic = true
	_hero.input_locked = true
	_relic_picker_mode = "starter"
	_pending_choices = RelicDB.pick_starter_three(RunRNG.rng, RunState.relics)
	if _modal_title:
		_modal_title.text = "起手核心祝福三选一（定下本局流派，点击或按 1 / 2 / 3）" if _pending_choices.size() == 3 else "起手核心祝福（点击选择一项）"
	_populate_relic_cards()
	_relic_modal.visible = true


func _open_forge_picker() -> void:
	var choices := RelicDB.pick_weapon_aspects(RunState.selected_weapon, RunState.weapon_aspects, RunRNG.rng)
	if choices.is_empty():
		_open_relic_picker()
		return
	_choosing_relic = true
	_picking_aspect = true
	_hero.input_locked = true
	_relic_picker_mode = "forge"
	_pending_choices = choices
	_populate_relic_cards()
	_relic_modal.visible = true


func _merchant_intel_pool() -> Array[String]:
	var out: Array[String] = []
	if _floor_num != 1 or not RunState.merchant_intel_active:
		return out
	for key in RelicDB.RELICS.keys():
		if not SaveState.unlocked_relics.has(str(key)):
			out.append(str(key))
	return out


func _open_relic_picker() -> void:
	_choosing_relic = true
	_picking_aspect = false
	_hero.input_locked = true
	var duos := RelicDB.eligible_duos(RunState.relics, RunState.faction_counts)
	_relic_picker_mode = "relic"
	_pending_choices = RelicDB.pick_three(RunState.relics, RunRNG.rng, _cur_door_faction, duos, _merchant_intel_pool(), _floor_num)
	if _modal_title:
		_modal_title.text = "森林遗物三选一（点击或按 1 / 2 / 3 选择）"
	_populate_relic_cards()
	_relic_modal.visible = true


func _can_reroll() -> bool:
	if not _choosing_relic or RunState.rerolls_left <= 0:
		return false
	if _relic_picker_mode == "starter":
		return RelicDB.available_starters(RunState.relics).size() > _pending_choices.size()
	if _relic_picker_mode == "forge":
		var pool := RelicDB.available_weapon_aspects(RunState.selected_weapon, RunState.weapon_aspects)
		return pool.size() > _pending_choices.size()
	return true


func _populate_relic_cards() -> void:
	_toast.visible = false
	var count := _pending_choices.size()
	if _relic_picker_mode == "forge":
		match count:
			1: _modal_title.text = "★ 武器灵锻 · 最后一项（点击或按 1 领取）"
			2: _modal_title.text = "★ 武器灵锻二选一（点击或按 1 / 2）"
			3: _modal_title.text = "★ 武器灵锻三选一（点击或按 1 / 2 / 3）"
	if _reroll_btn:
		_reroll_btn.visible = _can_reroll()
		_reroll_btn.text = "重骰刷新（剩余 %d 次）" % RunState.rerolls_left
	for i in 3:
		var btn := _relic_cards[i]
		if i < count:
			btn.position.x = (_relic_modal.size.x - btn.size.x) * 0.5 + (i - (count - 1) * 0.5) * 302.0
			var rid := _pending_choices[i]
			var hint := btn.get_node("DuoHint") as Label
			hint.text = RelicDB.duo_preview(rid, RunState.relics, RunState.faction_counts)
			var info: Dictionary = RelicDB.get_item(rid)
			btn.visible = true
			var is_duo := bool(info.get("is_duo", false))
			var rinfo := RelicDB.get_rarity_info(info)
			var rname := str(rinfo.get("name", "普通"))
			var rcol: Color = rinfo.get("color", Color(0.78, 0.84, 0.88))
			var rkey := str(info.get("rarity", "duo" if is_duo else "common"))
			var cframe := btn.get_node_or_null("CardFrame") as TextureRect
			if cframe:
				if is_duo:
					cframe.modulate = Color(1.10, 1.02, 0.86)
				elif rkey == "epic":
					cframe.modulate = Color(1.04, 0.94, 1.12)
				elif rkey == "rare":
					cframe.modulate = Color(0.92, 1.02, 1.10)
				else:
					cframe.modulate = Color(1.0, 1.0, 1.0)
			var fcol := Color(0.961, 0.753, 0.396) if is_duo else Color(0.498, 0.890, 0.878)
			if not is_duo and RelicDB.FACTIONS.has(info.get("faction", "")):
				fcol = RelicDB.FACTIONS[info["faction"]]["color"]
			var hband := btn.get_node_or_null("HeaderBand") as ColorRect
			if hband:
				hband.color = Color(rcol.r, rcol.g, rcol.b, 0.20 if rkey != "common" else 0.14)
			var altar := btn.get_node_or_null("AltarRing") as AltarRingVisual
			if altar:
				altar.set_ring_color(fcol)
			var corn := btn.get_node_or_null("CardOrn") as UiTheme.OrnamentFrame
			if corn:
				corn.accent_color = Color(rcol.r, rcol.g, rcol.b, 0.92)
				corn.queue_redraw()
			var tag_lbl := btn.get_node("TagLbl") as Label
			var ico_rect := btn.get_node("IconRect") as TextureRect
			var name_lbl := btn.get_node("NameLbl") as Label
			var desc_lbl := btn.get_node("DescLbl") as Label
			if tag_lbl:
				tag_lbl.text = ("★ [%s] " % rname if is_duo else "[%s] " % rname) + str(info["tag"])
				if _picking_aspect and RunState.selected_weapon == "dew_wand":
					tag_lbl.text = "灵锻 · %s" % RelicDB.WAND_STANCES[RunState.wand_stance].name
				elif _picking_aspect and RunState.selected_weapon == "forest_bow":
					tag_lbl.text = "灵锻 · %s" % RelicDB.BOW_STANCES[RunState.bow_stance].name
				tag_lbl.add_theme_color_override("font_color", rcol)
			if ico_rect:
				ico_rect.texture = RelicDB.load_icon(info["icon"])
			if name_lbl:
				name_lbl.text = str(info["name"])
			if desc_lbl:
				desc_lbl.position.x = 56 if _picking_aspect else 32
				desc_lbl.size.x = 164 if _picking_aspect else 212
				desc_lbl.text = str(info["desc"])
				if RunState.selected_weapon == "dew_wand" and RunState.wand_stance == "orbit":
					desc_lbl.text = RelicDB.ORBIT_DESCRIPTIONS.get(rid, desc_lbl.text)
				elif RunState.selected_weapon == "forest_bow":
					var tips: Dictionary = RelicDB.BOW_ASPECT_TIPS[RunState.bow_stance]
					desc_lbl.text = tips.get(rid, RelicDB.BOW_DESCRIPTIONS.get(rid, desc_lbl.text))
		else:
			btn.visible = false


func _open_rest_modal() -> void:
	if not _event_modal:
		return
	_event_mode = "rest"
	if _vn_panel:
		_vn_panel.visible = false
	_event_title.visible = true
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
	if _vn_panel:
		_vn_panel.visible = false
	_event_title.visible = true
	_hero.input_locked = true
	_shop_offers.clear()
	var candidates: Array[String] = RelicDB.pick_three(RunState.relics, RunRNG.rng, "", [], [], _floor_num)
	var rid: String = ""
	for cand in candidates:
		if not RunState.has_relic(cand):
			rid = cand
			break
	var c_atk := maxi(1, roundi(18.0 * RunState.shop_discount))
	var c_shield := maxi(1, roundi(12.0 * RunState.shop_discount))
	var c_hp := maxi(1, roundi(16.0 * RunState.shop_discount))
	if rid != "":
		var info := RelicDB.get_item(rid)
		var rkey := str(info.get("rarity", "duo" if bool(info.get("is_duo", false)) else "common"))
		var rname := str(RelicDB.get_rarity_info(info).get("name", "普通"))
		var base_price := 22.0
		if rkey == "rare":
			base_price = 32.0
		elif rkey == "epic":
			base_price = 45.0
		elif rkey == "duo":
			base_price = 50.0
		var c_relic := maxi(1, roundi(base_price * RunState.shop_discount))
		_shop_offers.append({"kind": "relic", "id": rid, "cost": c_relic, "bought": false, "text": "[%s] %s\n%s\n\n价格：%d 孢子" % [rname, info["name"], info["desc"], c_relic]})
	else:
		_shop_offers.append({"kind": "atk", "id": "", "cost": c_atk, "bought": false, "text": "精炼晶石\n普攻伤害 +2\n\n价格：%d 孢子" % c_atk})
	_shop_offers.append({"kind": "shield", "id": "", "cost": c_shield, "bought": false, "text": "晨露补给\n+1 护盾 并补满药瓶\n\n价格：%d 孢子" % c_shield})
	_shop_offers.append({"kind": "hp", "id": "", "cost": c_hp, "bought": false, "text": "森海生命果\n生命上限 +1 并回 2 血\n\n价格：%d 孢子" % c_hp})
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
			RunState.heal(3 if RunState.rest_extra_heal else 2)
			Sfx.play("heal", -8.0)
		_refresh_shop_modal()
		_refresh_hud()
	elif _event_mode == "event":
		if _story_idx == 0:
			if idx == 0 and RunState.health > 1:
				RunState.health = maxi(1, RunState.health - 1)
				RunState.health_changed.emit(RunState.health, RunState.max_health)
				RunState.add_spores(6, false)
				_grant_random_event_relic()
				Sfx.play("relic", -8.0)
				_show_toast("怀表指针倒转了一格……获得了未知遗物！")
			elif idx == 1:
				RunState.add_spores(8, false)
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
		elif _story_idx == 2:
			if idx == 0 and RunState.max_health > 2:
				RunState.max_health = maxi(2, RunState.max_health - 1)
				RunState.health = mini(RunState.health, RunState.max_health)
				RunState.health_changed.emit(RunState.health, RunState.max_health)
				RunState.add_spores(12, false)
				_grant_random_event_relic()
				Sfx.play("relic", -8.0)
				_show_toast("裂隙回响：以血脉换取了遗物与 12 孢子！")
			elif idx == 1:
				RunState.grant_shield(2)
				Sfx.play("heal", -8.0)
				_show_toast("微光凝成双层护盾！")
		elif _story_idx == 3:
			if idx == 0:
				RunState.grant_shield(1)
				Sfx.play("heal", -8.0)
				_show_toast("定神凝气，获得 1 点护盾。")
			elif idx == 1:
				RunState.add_spores(28, false)
				Sfx.play("spore", -6.0)
				_show_toast("从壶底取出备急晶石，获得 28 孢子。")
			else:
				RunState.heal(2)
				Sfx.play("heal", -8.0)
				_show_toast("茶香散去疲惫，回复 2 点生命。")
		elif _story_idx == 4:
			if idx == 0:
				RunState.grant_shield(2)
				RunState.move_speed_mult *= 1.06
				RunState.build_changed.emit()
				Sfx.play("heal", -8.0)
				_show_toast("萤火萦绕周身：获得 2 点护盾与 6% 移速。")
			elif idx == 1:
				RunState.add_spores(36, false)
				Sfx.play("spore", -6.0)
				_show_toast("收拢罐底凝结的萤晶，获得 36 孢子。")
			else:
				RunState.heal(2)
				RunState.add_potion(1)
				Sfx.play("heal", -8.0)
				_show_toast("暖光抚平旧伤，回复 2 点生命并补满药瓶。")
		elif _story_idx == 5:
			if idx == 0 and RunState.spores >= 12:
				RunState.spores -= 12
				RunState.spores_changed.emit(RunState.spores)
				RunState.light_damage_bonus += 2
				RunState.move_speed_mult *= 1.06
				RunState.build_changed.emit()
				Sfx.play("relic", -8.0)
				_show_toast("琴音重续：普攻 +2，移速 +6%！")
			elif idx == 1:
				RunState.add_spores(32, false)
				RunState.grant_shield(1)
				Sfx.play("spore", -6.0)
				_show_toast("拾起琴箱暗格中的孢子与护符，获得 32 孢子与 1 护盾。")
			else:
				RunState.add_max_health(1)
				Sfx.play("heal", -8.0)
				_show_toast("古圣殿余音洗礼：生命上限 +1！")
		elif _story_idx == 6:
			if idx == 0 and RunState.potions >= 1:
				RunState.potions = maxi(0, RunState.potions - 1)
				RunState.potions_changed.emit(RunState.potions)
				RunState.add_spores(18, false)
				_grant_random_event_relic()
				Sfx.play("relic", -8.0)
				_show_toast("猫妖舔净晨露，叼来一件遗物与 18 孢子！")
			elif idx == 1:
				RunState.grant_shield(2)
				RunState.add_spores(15, false)
				Sfx.play("heal", -8.0)
				_show_toast("猫妖甩尾留下一缕护光：+2 护盾，+15 孢子。")
			elif idx == 2 and RunState.spores >= 18:
				RunState.spores -= 18
				RunState.spores_changed.emit(RunState.spores)
				RunState.add_max_health(1)
				RunState.heal(1)
				Sfx.play("heal", -8.0)
				_show_toast("换来一枚温润猫眼石：生命上限 +1 并回复 1 点生命。")
		elif _story_idx == 7:
			if idx == 0 and RunState.health > 1:
				RunState.health = maxi(1, RunState.health - 1)
				RunState.health_changed.emit(RunState.health, RunState.max_health)
				RunState.light_damage_bonus += 2
				RunState.add_spores(24, false)
				RunState.grant_shield(1)
				RunState.build_changed.emit()
				Sfx.play("relic", -8.0)
				_show_toast("读懂窃火手稿：普攻 +2，+24 孢子，+1 护盾！")
			elif idx == 1:
				RunState.heal(3)
				Sfx.play("heal", -8.0)
				_show_toast("合上灰烬中的往事，安心回复 3 点生命。")
			elif idx == 2 and RunState.spores >= 22:
				RunState.spores -= 22
				RunState.spores_changed.emit(RunState.spores)
				_grant_random_event_relic()
				Sfx.play("relic", -8.0)
				_show_toast("重燃残页法阵，从中凝出 1 件未知遗物！")
		_close_event_modal()


func _grant_random_event_relic() -> void:
	var cands: Array[String] = RelicDB.pick_three(RunState.relics, RunRNG.rng)
	for cand in cands:
		if not RunState.has_relic(cand):
			var newly := RunState.add_relic(cand)
			if not newly.is_empty():
				_show_res_banner("★ 激活共鸣：%s" % " ｜ ".join(newly))
			break


func _open_story_event_modal() -> void:
	if not _event_modal:
		return
	_event_mode = "event"
	_hero.input_locked = true
	for eb in _event_btns:
		eb.visible = false
	_event_title.visible = false
	if _vn_panel:
		_vn_panel.visible = true
	if _event_close_btn:
		_event_close_btn.position = Vector2(540, 626)
	_story_idx = RunRNG.rng.randi() % 8
	for vb in _vn_btns:
		vb.visible = true
		vb.disabled = false
	if _story_idx == 0:
		_vn_art.texture = _load_tex(EVENT_FADED_WATCH_TEX)
		_vn_art_title.text = "奇遇 · 褪色的怀表残响"
		_vn_tag.text = "「 记忆残响 · 时间锚点 」"
		_vn_story.text = "林间落叶下躺着半枚生锈的黄铜怀表，盖内刻着模糊的「Orin」字样。指针正逆向轻轻颤动，仿佛要把一段尘封的记忆拽回眼前。"
		_vn_btns[0].text = "倾听指针深处的回音\n[ 代价：-1 当前生命 → 1 件随机遗物 + 6 孢子 ]"
		_vn_btns[0].disabled = RunState.health <= 1
		_vn_btns[1].text = "合上表盖继续前行\n[ 效果：+8 孢子，+1 护盾 ]"
		_vn_btns[2].visible = false
	elif _story_idx == 1:
		_vn_art.texture = _load_tex(EVENT_STONE_STELE_TEX)
		_vn_art_title.text = "奇遇 · 古树石龛碑文"
		_vn_tag.text = "「 森海遗迹 · 往昔留言 」"
		_vn_story.text = "残破石碑被藤蔓缠绕，上面刻着一行刚硬却温柔的字迹：「等她醒来时，别再忘了回家的路。」碑座旁还留着微弱的净化微光。"
		_vn_btns[0].text = "以 8 枚孢子擦拭碑文\n[ 代价：-8 孢子 → 生命上限 +1，普攻 +1，移速 +5% ]"
		_vn_btns[0].disabled = RunState.spores < 8
		_vn_btns[1].text = "默念碑文后静心离去\n[ 效果：回复 2 生命并补满药瓶 ]"
		_vn_btns[2].visible = false
	elif _story_idx == 2:
		_vn_art.texture = _load_tex(EVENT_DEEP_RIFT_TEX)
		_vn_art_title.text = "奇遇 · 深海微光裂隙"
		_vn_tag.text = "「 森海异象 · 孢子涡流 」"
		_vn_story.text = "空气撕开了一道幽蓝色的窄缝，里面飘散着从未见过的纯净灵光与旧日回声。触碰它或许会付出代价，却也可能换来远超寻常的力量。"
		_vn_btns[0].text = "伸手探入微光裂隙\n[ 代价：生命上限 -1（至少留 2）→ 随机遗物 + 12 孢子 ]"
		_vn_btns[0].disabled = RunState.max_health <= 2
		_vn_btns[1].text = "以武器封存裂隙余光\n[ 效果：+2 护盾 ]"
		_vn_btns[2].visible = false
	elif _story_idx == 3:
		_vn_art.texture = _load_tex(EVENT_CABIN_TEAPOT_TEX)
		_vn_art_title.text = "奇遇 · 苔痕下的旧茶壶"
		_vn_tag.text = "「 记忆残响 · 灯下旧物 」"
		_vn_story.text = "苔藓缝隙里半埋着一只缺口的旧陶壶，壶底还刻着笨拙的小猫记号。你忽然想起某个雨夜，先生把温热茶杯推到你手边，风灯在窗前轻轻晃着琥珀光。"
		_vn_btns[0].text = "握紧先生教过的暖手诀，定定神\n[ 效果：+1 护盾 ]"
		_vn_btns[1].text = "撬开壶底藏着的备急晶石\n[ 效果：+28 孢子 ]"
		_vn_btns[2].text = "在灯影旁歇一口气再赶路\n[ 效果：回复 2 点生命 ]"
	elif _story_idx == 4:
		_vn_art.texture = _load_tex(EVENT_FIREFLY_JAR_TEX)
		_vn_art_title.text = "奇遇 · 萤火标本罐"
		_vn_tag.text = "「 记忆残响 · 童年收藏 」"
		_vn_story.text = "腐朽树桩上静静立着一只系着麻绳的玻璃罐，数十点金色萤火还在瓶中打转。罐底压着褪色字条：「等下次停雨，就一起放回林子吧。」"
		_vn_btns[0].text = "拔开木塞，让萤光为你引路\n[ 效果：+2 护盾，移速 +6% ]"
		_vn_btns[1].text = "收拢罐底凝结的萤晶\n[ 效果：+36 孢子 ]"
		_vn_btns[2].text = "借着暖光包扎旧伤\n[ 效果：回复 2 点生命并补满药瓶 ]"
	elif _story_idx == 5:
		_vn_art.texture = _load_tex(EVENT_BROKEN_ORGAN_TEX)
		_vn_art_title.text = "奇遇 · 断弦的旧风琴"
		_vn_tag.text = "「 森海遗迹 · 圣殿余音 」"
		_vn_story.text = "荒废石廊的彩色窗光下，一座攀满青苔的旧风琴静静伫立。琴键缝隙里钻出了发光的蓝伞菇，轻风穿过残破风管，竟哼出半句熟悉的安眠调。"
		_vn_btns[0].text = "以 12 枚孢子修补断管奏响旧曲\n[ 代价：-12 孢子 → 普攻 +2，移速 +6% ]"
		_vn_btns[0].disabled = RunState.spores < 12
		_vn_btns[1].text = "撬开琴箱暗格搜寻旧物\n[ 效果：+32 孢子，+1 护盾 ]"
		_vn_btns[2].text = "靠在琴凳上聆听余音\n[ 效果：生命上限 +1 ]"
	elif _story_idx == 6:
		_vn_art.texture = _load_tex(EVENT_MIST_CAT_TEX)
		_vn_art_title.text = "奇遇 · 雾中流浪猫妖"
		_vn_tag.text = "「 森海异象 · 交易之契 」"
		_vn_story.text = "薄雾散开一角，一只颈挂铜铃的三花猫妖端坐在石灯笼上，脚边搁着鼓鼓囊囊的旧布袋。它眯起金瞳晃了晃尾巴，似乎只肯与带够诚意的旅人做买卖。"
		_vn_btns[0].text = "献出一瓶晨露药水交换布袋\n[ 代价：-1 药水 → 随机遗物 + 18 孢子 ]"
		_vn_btns[0].disabled = RunState.potions < 1
		_vn_btns[1].text = "挠挠下巴，讨一份临行祝福\n[ 效果：+2 护盾，+15 孢子 ]"
		_vn_btns[2].text = "以 18 枚孢子换取猫眼石护身\n[ 代价：-18 孢子 → 生命上限 +1，回复 1 点生命 ]"
		_vn_btns[2].disabled = RunState.spores < 18
	else:
		_vn_art.texture = _load_tex(EVENT_BURNT_NOTES_TEX)
		_vn_art_title.text = "奇遇 · 烧焦的旧笔记本"
		_vn_tag.text = "「 记忆残响 · 窃火真相 」"
		_vn_story.text = "冰冷石台上摊着一册被暗火灼黑的笔记本，残余的羽毛笔尖仍在隐隐冒烟。模糊的星阵图旁写着一行仓促批注：「若初火终将熄灭，便用记忆作薪——」"
		_vn_btns[0].text = "忍痛以指尖余温映出残字\n[ 代价：-1 当前生命 → 普攻 +2，+24 孢子，+1 护盾 ]"
		_vn_btns[0].disabled = RunState.health <= 1
		_vn_btns[1].text = "不再深究，静心阖上旧页\n[ 效果：回复 3 点生命 ]"
		_vn_btns[2].text = "投入 22 枚孢子重燃残页法阵\n[ 代价：-22 孢子 → 1 件随机遗物 ]"
		_vn_btns[2].disabled = RunState.spores < 22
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
	var newly: Array[String] = []
	if _picking_aspect:
		RunState.add_aspect(rid)
		_picking_aspect = false
		_show_res_banner("★ 武器灵锻完成：%s" % str(RelicDB.get_item(rid).get("name", "")))
	else:
		newly = RunState.add_relic(rid)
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


func _on_enemy_died(kind: String, is_boss: bool, skipped := false) -> void:
	if RunState.debug_setup.is_empty():
		SaveState.unlock_enemy(kind)
	_alive -= 1
	if RunState.selected_weapon == "forest_bow":
		_hero._bow.gain(8)
	if is_boss and not _ended:
		if not skipped:
			RunState.boss_times.append("%s   %.2f 秒" % [_boss_name, _boss_elapsed])
		_boss_elapsed = 0.0
		_room_cleared = true
		_alive = 0
		for rem in get_tree().get_nodes_in_group("enemy"):
			var rn := rem as Node
			if rn and is_instance_valid(rn):
				rn.queue_free()
		RunState.on_combat_room_cleared()
		get_tree().call_group("spore_pickup", "trigger_magnet_all")
		Sfx.play("relic", -8.0)
		if _floor_num < MAX_FLOORS:
			if RunState.health < RunState.max_health:
				RunState.heal(2)
			else:
				RunState.grant_shield(1)
			_doors.clear()
			_doors.append({"dir": Vector2i.RIGHT, "type": "next_floor", "faction": ""})
			_rebuild_door_arches()
			var next_name := "第 2 层 · 荧光幽沼" if _floor_num == 1 else "第 3 层 · 枯荣圣殿"
			_show_res_banner("★ 第 %d 层守卫已击败！右侧开启【%s】传送门！" % [_floor_num, next_name])
			_show_toast("状态已略微恢复，前往右侧拱门深入下一层！")
			_refresh_hud()
		else:
			# 二周目（持有【停走的黄铜怀表】）击败圣殿巨像后触发真结局 Boss「蚀心暗核」
			if kind == "boss_sanctum" and SaveState.clears >= 1 and not _dark_core_spawned:
				_spawn_dark_core_boss()
				return
			if kind == "dark_core":
				_true_end_cleared = true
			_finish_run(true)
		return
	if _alive <= 1 and not _pending_wave.is_empty() and not _ended:
		var wave := _pending_wave.duplicate()
		_pending_wave.clear()
		for wk in wave:
			var wx := RunRNG.rng.randf_range(minf(820.0, _room_w * 0.38), _room_w - 440.0)
			var wyb := _walk_y_bounds(wx, _layout)
			_on_boss_summon(wk, Vector2(wx, RunRNG.rng.randf_range(wyb.x + 48.0, wyb.y - 48.0)))
		_show_toast("⚠ 增援波次涌现！")
	if _alive <= 0 and not _ended and not _room_cleared:
		get_tree().call_group("spore_pickup", "trigger_magnet_all")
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
			_chest_visual.position = Vector2(clampf(_hero.position.x + 140.0, 400.0, _room_w - 480.0), clampf(_hero.position.y, 400.0, 920.0))
			_chest_visual.visible = true
			_show_toast("精英击破！+8 孢子，开启宝箱挑选遗物")
		elif _room_type == "relic":
			_chest_visual.position = Vector2(clampf(_hero.position.x + 140.0, 400.0, _room_w - 480.0), clampf(_hero.position.y, 400.0, 920.0))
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
	if _ended:
		return
	_ended = true
	RunState.stats_active = false
	_hero.reset_iai()
	_hero.reset_wand()
	_hero.reset_bow()
	_hero.input_locked = true
	if not _settled and RunState.debug_setup.is_empty():
		_settled = true
		SaveState.bank_run_spores(RunState.spores, won)
		if won and RunState.oath_level > 0:
			SaveState.record_oath_clear(RunState.oath_level)
	if won:
		if _true_end_cleared:
			_banner.text = "★ 真结局达成！蚀心暗核已斩碎 · 灯下重逢"
		elif _floor_num >= 3:
			_banner.text = "★ 一周目通关！枯荣圣殿巨像已击败 · 获得【停走的黄铜怀表】"
		else:
			_banner.text = "★ 通关！森海守卫已击败"
	else:
		_banner.text = "✦ 微光耗尽… 本次探险结束"
	_banner.add_theme_color_override("font_color", Color(0.98, 0.88, 0.45) if won else Color(0.95, 0.52, 0.56))

	_report.present(_floor_num, _depth, TOTAL_DEPTH)
	if not RunState.debug_setup.is_empty():
		_banner.text = "调试局结束 · 不计入正式进度"
		_end_comic_btn.visible = false
	elif _end_comic_btn:
		if won and _true_end_cleared:
			_end_comic_act = "act5"
			_end_comic_btn.text = "▶ 观看真结局漫画 · 第 5 幕"
			_end_comic_btn.visible = true
		elif won and _floor_num >= 3:
			_end_comic_act = "act4"
			_end_comic_btn.text = "▶ 观看结局漫画 · 第 4 幕"
			_end_comic_btn.visible = true
		else:
			_end_comic_act = ""
			_end_comic_btn.visible = false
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
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not abs_path.begins_with("res://") and FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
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
		var h := 24.0
		var start_x := 16.0
		var step := (w - 32.0) / float(maxi(1, _total - 1))
		var cy := 12.0
		draw_line(Vector2(start_x, cy), Vector2(start_x + step * (_total - 1), cy), Color(0.32, 0.54, 0.62, 0.55), 2.5, true)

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


class HpBarVisual extends Control:
	var _hp := 10
	var _max_hp := 10

	func update_hp(hp: int, max_hp: int) -> void:
		_hp = hp
		_max_hp = maxi(1, max_hp)
		queue_redraw()

	func _draw() -> void:
		var bw := size.x
		var bh := size.y
		var ratio := clampf(float(_hp) / float(_max_hp), 0.0, 1.0)
		var fw := (bw - 2.0) * ratio
		if fw > 1.0:
			draw_rect(Rect2(1.0, 1.0, fw, bh - 2.0), Color(0.82, 0.24, 0.34, 0.95))
			draw_rect(Rect2(1.0, 1.0, fw, 4.0), Color(1.0, 0.72, 0.76, 0.42))
		if _max_hp > 1 and _max_hp <= 24:
			var seg_w := (bw - 2.0) / float(_max_hp)
			for i in range(1, _max_hp):
				var sx := 1.0 + seg_w * float(i)
				draw_line(Vector2(sx, 1.0), Vector2(sx, bh - 1.0), Color(0.03, 0.07, 0.12, 0.55), 1.0)


class AltarRingVisual extends Control:
	var ring_color := Color(0.498, 0.890, 0.878, 0.85)

	func set_ring_color(col: Color) -> void:
		ring_color = col
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		# 柔和法阵底辉
		draw_circle(c, 58.0, Color(ring_color.r, ring_color.g, ring_color.b, 0.07))
		draw_circle(c, 42.0, Color(ring_color.r, ring_color.g, ring_color.b, 0.10))
		# 外圈虚线符文环
		var segs := 16
		for i in segs:
			if i % 2 == 0:
				var a0 := TAU * float(i) / float(segs)
				var a1 := TAU * float(i + 0.72) / float(segs)
				draw_arc(c, 54.0, a0, a1, 6, Color(ring_color.r, ring_color.g, ring_color.b, 0.42), 1.2, true)
		draw_arc(c, 46.0, 0.0, TAU, 32, Color(ring_color.r, ring_color.g, ring_color.b, 0.25), 1.0, true)
		# 四向星芒点缀
		for d in [Vector2(0, -56), Vector2(56, 0), Vector2(0, 56), Vector2(-56, 0)]:
			var p: Vector2 = c + (d as Vector2)
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(0, -3.5), p + Vector2(3.5, 0), p + Vector2(0, 3.5), p + Vector2(-3.5, 0)
			]), Color(ring_color.r, ring_color.g, ring_color.b, 0.72))

func _play_floor_transition(to_floor: int) -> void:
	if _hero:
		_hero.input_locked = true
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.05, 0.10, 0.0)
	layer.add_child(bg)

	var ray_a := ColorRect.new()
	ray_a.position = Vector2(220.0, -80.0)
	ray_a.size = Vector2(180.0, 960.0)
	ray_a.rotation = 0.24
	ray_a.color = Color(1.0, 0.80, 0.36, 0.0) if to_floor >= 3 else Color(0.28, 0.88, 0.96, 0.0)
	layer.add_child(ray_a)

	var ray_b := ColorRect.new()
	ray_b.position = Vector2(680.0, -100.0)
	ray_b.size = Vector2(240.0, 980.0)
	ray_b.rotation = 0.22
	ray_b.color = Color(1.0, 0.86, 0.48, 0.0) if to_floor >= 3 else Color(0.45, 0.72, 1.0, 0.0)
	layer.add_child(ray_b)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	vbox.custom_minimum_size = Vector2(820.0, 140.0)
	vbox.position = Vector2(-410.0, -70.0)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	layer.add_child(vbox)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "第 三 层 · 枯 荣 圣 殿" if to_floor >= 3 else "第 二 层 · 荧 光 幽 沼"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 0.0) if to_floor >= 3 else Color(0.48, 0.95, 0.98, 0.0))
	vbox.add_child(title)

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.text = "穿过窒息的荧光幽沼，古树核心的琥珀天光自坍塌穹顶倾泻而下" if to_floor >= 3 else "林冠合拢遮断天光，前方是菌光涌动的深邃幽沼"
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84, 0.0) if to_floor >= 3 else Color(0.76, 0.90, 0.96, 0.0))
	vbox.add_child(sub)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(bg, "color", Color(0.05, 0.07, 0.13, 0.96) if to_floor >= 3 else Color(0.02, 0.05, 0.10, 0.96), 0.55)
	tw.tween_property(title, "theme_override_colors/font_color:a", 1.0, 0.65).set_delay(0.25)
	tw.tween_property(sub, "theme_override_colors/font_color:a", 0.92, 0.65).set_delay(0.40)
	if to_floor >= 3:
		tw.tween_property(bg, "color", Color(0.16, 0.13, 0.08, 0.92), 0.95).set_delay(0.65)
		tw.tween_property(ray_a, "color:a", 0.22, 0.85).set_delay(0.65)
		tw.tween_property(ray_b, "color:a", 0.18, 0.85).set_delay(0.80)
	else:
		tw.tween_property(ray_a, "color:a", 0.16, 0.75).set_delay(0.55)
		tw.tween_property(ray_b, "color:a", 0.12, 0.75).set_delay(0.65)

	tw.chain().tween_callback(func() -> void:
		_floor_num = to_floor
		_history = ["start"]
		if RunState.floor_refill_potion:
			RunState.add_potion(1)
		_enter_stage(1, "floor2_start", true)
		if _hero:
			_hero.input_locked = false
	)
	tw.chain().set_parallel(true)
	tw.tween_property(bg, "color:a", 0.0, 0.65).set_delay(0.35)
	tw.tween_property(ray_a, "color:a", 0.0, 0.55).set_delay(0.35)
	tw.tween_property(ray_b, "color:a", 0.0, 0.55).set_delay(0.35)
	tw.tween_property(title, "theme_override_colors/font_color:a", 0.0, 0.50).set_delay(0.30)
	tw.tween_property(sub, "theme_override_colors/font_color:a", 0.0, 0.50).set_delay(0.30)
	tw.chain().tween_callback(layer.queue_free)

func debug_room(floor_num: int, room: String) -> void:
	if RunState.debug_setup.is_empty() or _ended or _hero.input_locked:
		return
	_floor_num = clampi(floor_num, 1, MAX_FLOORS)
	_history = ["start"]
	_pending_wave.clear()
	_alive = 0
	_dark_core_spawned = false
	_cur_door_faction = ""
	_transition_cd = 0.45
	_enter_stage(TOTAL_DEPTH if room == "boss" else 2, room)


func debug_clear() -> void:
	if RunState.debug_setup.is_empty() or _ended or _hero.input_locked or _room_cleared:
		return
	# 跳过增援和掉落，沿用房间完成逻辑，不伪造伤害或击杀数据。
	_pending_wave.clear()
	var boss := ""
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not enemy.is_queued_for_deletion():
			if enemy.is_boss:
				boss = enemy.enemy_type
			enemy.queue_free()
	get_tree().call_group("enemy_bullet", "queue_free")
	_alive = 1
	_on_enemy_died(boss, not boss.is_empty(), true)


func debug_jump_to(target: String) -> void:
	if target == "floor2":
		_floor_num = 2
		_history = ["start"]
		_enter_stage(1, "floor2_start", true)
	elif target == "floor3":
		_floor_num = 3
		_history = ["start"]
		_enter_stage(1, "floor2_start", true)
	elif target == "forge":
		_enter_stage(maxi(2, _depth), "forge", true)
	elif target == "boss":
		_enter_stage(TOTAL_DEPTH, "boss", true)

func _on_reroll_pressed() -> void:
	if not _can_reroll():
		return
	RunState.rerolls_left -= 1
	Sfx.play("spore", -6.0)
	if _relic_picker_mode == "starter":
		_pending_choices = RelicDB.pick_starter_three(RunRNG.rng, RunState.relics, _pending_choices)
	elif _relic_picker_mode == "forge":
		_pending_choices = RelicDB.pick_weapon_aspects(RunState.selected_weapon, RunState.weapon_aspects, RunRNG.rng, _pending_choices)
	else:
		var duos := RelicDB.eligible_duos(RunState.relics, RunState.faction_counts)
		_pending_choices = RelicDB.pick_three(RunState.relics, RunRNG.rng, _cur_door_faction, duos, _merchant_intel_pool(), _floor_num)
	_populate_relic_cards()

func _spawn_dark_core_boss() -> void:
	_boss_elapsed = 0.0
	_dark_core_spawned = true
	_room_cleared = false
	_alive = 1
	if RunState.health < RunState.max_health:
		RunState.heal(2)
	RunState.grant_shield(1)
	var e := Area2D.new()
	e.set_script(ENEMY_SCRIPT)
	e.setup("dark_core")
	e.move_bounds = Rect2(95.0, 340.0, _room_w - 190.0, 480.0)
	e.walk_clamp_fn = Callable(self, "_clamp_walkable")
	e.position = Vector2(_room_w - 640.0, 580.0)
	e.died.connect(_on_enemy_died)
	_boss_name = "真结局隐藏关底 · 蚀心暗核"
	_boss_bar_bg.visible = true
	_boss_bar_fill.visible = true
	_boss_bar_fill.size.x = 556.0
	_boss_bar_fill.color = Color(0.76, 0.24, 0.96, 1.0)
	_boss_phase_tick.visible = true
	_boss_label.visible = true
	_boss_label.text = "☠ %s  %d / %d" % [_boss_name, e.hp, e.max_hp]
	e.boss_hp_changed.connect(_on_boss_hp_changed)
	e.boss_phase_changed.connect(_on_boss_phase_changed)
	e.summon_requested.connect(_on_boss_summon)
	_world.add_child(e)
	Sfx.play("enemy_die", -2.0)
	_show_res_banner("✦ 【停走的黄铜怀表】指针倒转！真结局 Boss【蚀心暗核】破封现身！")
	_show_toast("怀表共振已回复 2 生命与 1 护盾，直面寄生于树心的黑暗源头！")
	_refresh_hud()
