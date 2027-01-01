extends Node2D
const UiTheme := preload("res://scripts/core/ui_theme.gd")
const HubCodex := preload("res://scripts/hub/hub_codex.gd")
const HubComic := preload("res://scripts/hub/hub_comic.gd")
const HubMerchant := preload("res://scripts/hub/hub_merchant.gd")
const HubShrine := preload("res://scripts/hub/hub_shrine.gd")
## 据点「灯下」：2048×1152 可漫游大营地（Camera2D 跟随 + 中心「灯」互动局外成长 + 地上法器拾取切换 + 探索预留 NPC 席位）。

const CAMP_BG := "res://assets/smoke/ui/hub_camp_bg.jpg"
const CAMP_SIZE := Vector2(2048.0, 1152.0)
const HERO_SCENE := preload("res://scenes/hero.tscn")
const RelicDB := preload("res://scripts/relic_db.gd")
const HERO_PORTRAIT := "res://assets/smoke/portraits/hero_sylva_hd.png"

const LANTERN_POS := Vector2(1024.0, 520.0)
const LANTERN_LIGHT_POS := Vector2(1024.0, 392.0)
const PORTAL_POS := Vector2(1024.0, 1030.0)

const WEAPON_PEDESTALS := {
	"dew_wand": Vector2(358.0, 478.0),
	"forest_blade": Vector2(307.0, 576.0),
	"forest_bow": Vector2(256.0, 680.0),
}

const NPC_SLOTS := [
	{
		"id": "traveler",
		"pos": Vector2(1306.0, 364.0),
		"req_runs": 1,
		"req_clears": 0,
		"portrait": "res://assets/smoke/portraits/npc_camp_traveler.png",
		"sprite_height": 112.0,
		"locked_title": "空置的营火木墩",
		"locked_tip": "首次出征归来后，或许会有迷途旅人在此歇脚。",
		"title": "营火旅人 · 陆川",
		"dialogue": "「营火还温热着……看来已经有人比你先一步踏入过森海了。等『平行旅伴』功能实装，这里就能召集最多 3 位同伴同行。」",
	},
	{
		"id": "merchant",
		"pos": Vector2(1720.0, 461.0),
		"req_runs": 2,
		"req_clears": 0,
		"portrait": "res://assets/smoke/portraits/npc_spore_merchant.png",
		"sprite_height": 96.0,
		"locked_title": "木制空货架",
		"locked_tip": "出征 2 次后，行脚孢子商人或许会注意到这处营地。",
		"title": "孢子商人的货摊",
		"dialogue": "「亮晶晶的孢子……要换点出门用的小家伙吗？出发前随时都能原价退回哦！」",
	},
	{
		"id": "shrine",
		"pos": Vector2(1726.0, 787.0),
		"req_runs": 0,
		"req_clears": 1,
		"portrait": "res://assets/smoke/portraits/npc_echo_shrine.png",
		"sprite_height": 134.0,
		"locked_title": "沉睡的苔藓石龛",
		"locked_tip": "击败第 1 层守卫并通关后，石龛将回应你的记忆。",
		"title": "森海回响石龛（已唤醒）",
		"dialogue": "「石龛中回荡着风与树叶的低语——选择你要背负的誓约，以换取更丰厚的孢子回响。」",
	},
]

const WEAPON_FLAVOR := {
	"dew_wand": "「灯下的晨露还带着余温……这柄长杖最趁手，能稳稳照亮前方的林道。」",
	"forest_blade": "「纳刀入鞘、屏息听风——这一记居合，会把挡路的荆棘全部斩开。」",
	"forest_bow": "「拉开光弦的瞬间，连雾气尽头的枝叶都看得一清二楚呢。」",
}

var _hero: Node2D
var _cam: Camera2D
var _bgm: AudioStreamPlayer
var _entering := false
var _modal_open := false

# 常驻极简 HUD
var _hud_bank_lbl: Label
var _hud_stats_lbl: Label
var _hud_weapon_lbl: Label
var _stance_btn: Button
var _hud_weapon_icon: TextureRect
var _codex_btn: Button
var _comic_btn: Button
var _codex_mod: HubCodex
var _comic_mod: HubComic
var _merchant_mod: HubMerchant
var _shrine_mod: HubShrine

# 世界内可互动实体
var _ground_weapons := {}
var _npc_visuals := {}
var _prompt_panel: Panel
var _prompt_label: Label
var _near_target: Dictionary = {}

# 「灯下」成长弹窗
var _lamp_modal: Control
var _lamp_bank_lbl: Label
var _cards := {}
var _portrait_weapon_label: Label
var _portrait_stat_chips: Array[Label] = []
var _portrait_flavor_label: Label
var _talent_sel_branch := "root"
var _talent_sel_tier := 0
var _talent_sel_title: Label
var _talent_sel_state: Label
var _talent_sel_desc: Label
var _talent_unlock_btn: Button
var _talent_nodes := {}
var _talent_links := {}

# NPC 对话小窗
var _npc_modal: Control
var _npc_title_lbl: Label
var _npc_body_lbl: Label
var _npc_portrait_rect: TextureRect
var _npc_next_btn: Button
var _npc_cur_slot: Dictionary = {}
var _traveler_line_idx := 0

const TRAVELER_LINES := [
	{"req_runs": 1, "req_clears": 0, "title": "营火旅人 · 陆川（初遇）", "text": "「营火还温热着……看来已经有人比你先一步踏入过森海了。等『平行旅伴』功能实装，这里就能召集最多 3 位同伴同行。」"},
	{"req_runs": 2, "req_clears": 0, "title": "营火旅人 · 陆川（林间异变）", "text": "「我曾在迷雾浅滩见过一道焦黑的法阵——出手的人很急，几乎不顾自己的退路。你说，那位先生是不是有什么不得不独自面对的事？」"},
	{"req_runs": 3, "req_clears": 0, "title": "营火旅人 · 陆川（时间缝隙）", "text": "「森海里的雾气会吞掉时间。我在外头走了一个冬天，回到这堆营火旁，茶杯里的水却连凉都还没透。」"},
	{"req_runs": 0, "req_clears": 1, "title": "营火旅人 · 陆川（回响之证）", "text": "「连深处的守卫都挡不住你了……对了，东边的苔藓石龛已经醒了。要是嫌林海太安静，可以去试试背负几条『挑战誓约』。」"},
	{"req_runs": 0, "req_clears": 2, "title": "营火旅人 · 陆川（旧日余烬）", "text": "「你胸口那枚吊坠，每次望向圣殿方向时都会发烫吧？有些真相藏得太深，连森海本身都不敢轻易说出口。」"},
]

class BranchIconVisual extends Node2D:
	var branch_key := "light"

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 17.0, Color(0.06, 0.15, 0.23, 0.92))
		var col := Color(0.961, 0.753, 0.396) if branch_key == "light" else (Color(0.498, 0.890, 0.878) if branch_key == "step" else Color(0.55, 0.88, 0.62))
		draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.72), 1.4, true)
		if branch_key == "light":
			var pts := PackedVector2Array([
				Vector2(0, -10), Vector2(3, -3), Vector2(10, 0), Vector2(3, 3),
				Vector2(0, 10), Vector2(-3, 3), Vector2(-10, 0), Vector2(-3, -3)
			])
			draw_colored_polygon(pts, col)
		elif branch_key == "step":
			draw_line(Vector2(-8, 4), Vector2(6, -6), col, 2.2, true)
			draw_line(Vector2(-4, 8), Vector2(9, -2), col, 2.0, true)
			draw_line(Vector2(2, -6), Vector2(8, -6), col, 1.8, true)
		else:
			var shield := PackedVector2Array([
				Vector2(0, -9), Vector2(8, -5), Vector2(6, 5), Vector2(0, 10), Vector2(-6, 5), Vector2(-8, -5)
			])
			draw_polyline(PackedVector2Array([shield[0], shield[1], shield[2], shield[3], shield[4], shield[5], shield[0]]), col, 2.0, true)
			draw_line(Vector2(0, -5), Vector2(0, 6), col, 1.5, true)


class LanternAuraVisual extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 0.88 + 0.12 * sin(_t * 2.3) + 0.05 * sin(_t * 5.7)
		draw_circle(Vector2.ZERO, 28.0 * pulse, Color(0.95, 0.65, 0.25, 0.14))
		draw_circle(Vector2.ZERO, 13.0 * pulse, Color(1.0, 0.88, 0.56, 0.22))
		# 地面灯座微弱交互提示光环
		var base_pulse := 1.0 + sin(_t * 2.0) * 0.06
		draw_arc(Vector2(0, 146), 38.0 * base_pulse, 0.0, TAU, 36, Color(0.95, 0.72, 0.34, 0.22), 1.4, true)


class PortalVisual extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 1.0 + sin(_t * 3.0) * 0.06
		draw_arc(Vector2.ZERO, 52.0 * pulse, _t * 0.6, _t * 0.6 + PI * 1.4, 36, Color(0.498, 0.890, 0.878, 0.45), 2.2, true)
		draw_arc(Vector2.ZERO, 36.0 * pulse, -_t * 0.9, -_t * 0.9 + PI * 1.2, 28, Color(0.75, 0.98, 0.98, 0.36), 1.6, true)


class GroundWeaponVisual extends Node2D:
	var wid := ""
	var equipped := false
	var t := 0.0
	var sprite: Sprite2D

	func _process(delta: float) -> void:
		t += delta
		if sprite:
			sprite.position.y = -18.0 + sin(t * 2.6) * 4.0
		queue_redraw()

	func _draw() -> void:
		var ring_col := Color(0.961, 0.753, 0.396, 0.55) if equipped else Color(0.498, 0.890, 0.878, 0.42)
		draw_ellipse_ring(Vector2.ZERO, 30.0, 14.0, ring_col)

	func draw_ellipse_ring(center: Vector2, rx: float, ry: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 25:
			var ang := float(i) * TAU / 24.0
			pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
		draw_polyline(pts, col, 1.8, true)


class NpcSlotVisual extends Node2D:
	var unlocked := false
	var ready_badge := false
	var sprite: Sprite2D
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		if sprite:
			sprite.visible = unlocked
			if unlocked:
				sprite.position.y = -sprite.texture.get_height() * sprite.scale.y * 0.48 + sin(t * 2.1) * 1.8 if sprite.texture else -44.0
		queue_redraw()

	func _draw() -> void:
		var pulse := 0.78 + 0.22 * sin(t * 2.2)
		if unlocked:
			draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.34))
			draw_circle(Vector2.ZERO, 44.0, Color(0.02, 0.04, 0.07, 0.46))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_arc(Vector2(0, 0), 34.0, 0.0, TAU, 28, Color(0.961, 0.753, 0.396, 0.32 * pulse), 1.5, true)
			if ready_badge:
				draw_circle(Vector2(28, -86), 8.0, Color(0.42, 0.94, 0.82, 0.92 * pulse))
				draw_arc(Vector2(28, -86), 11.0, 0.0, TAU, 16, Color(0.96, 0.82, 0.44, 0.75 * pulse), 1.4, true)
		else:
			draw_arc(Vector2(0, 0), 24.0, 0.0, TAU, 24, Color(0.498, 0.890, 0.878, 0.20 * pulse), 1.2, true)


func _ready() -> void:
	RunState.leave_debug_run()
	RunState.reset_run()
	InputRouter.testing = false

	_build_layers()
	_build_world_interactables()

	var world := Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	_hero = HERO_SCENE.instantiate()
	_hero.position = Vector2(1024.0, 620.0)
	_hero.move_bounds = Rect2(190.0, 220.0, 1670.0, 845.0)
	world.add_child(_hero)

	_cam = Camera2D.new()
	_cam.enabled = true
	_cam.limit_left = 0
	_cam.limit_top = 0
	_cam.limit_right = int(CAMP_SIZE.x)
	_cam.limit_bottom = int(CAMP_SIZE.y)
	_cam.position_smoothing_enabled = true
	_cam.position_smoothing_speed = 6.5
	_hero.add_child(_cam)

	_build_hud()
	_build_lamp_modal()
	_build_npc_modal()
	_init_sub_modals()
	_setup_bgm("bgm_hub_test.ogg")
	SaveState.save_changed.connect(_refresh_all)
	_refresh_all()
	if SaveState.pending_comic_act != "":
		var target_act := SaveState.pending_comic_act
		SaveState.pending_comic_act = ""
		get_tree().create_timer(0.25, false).timeout.connect(func() -> void:
			if not _modal_open:
				_play_motion_comic(target_act)
		)
	elif not SaveState.seen_comics.has("act1_prologue"):
		get_tree().create_timer(0.35, false).timeout.connect(func() -> void:
			if not _modal_open:
				_play_motion_comic("act1")
		)


func _build_layers() -> void:
	var bg := Sprite2D.new()
	var tex := _load_tex(CAMP_BG)
	if tex:
		bg.texture = tex
	bg.centered = false
	bg.z_index = -10
	add_child(bg)


func _build_world_interactables() -> void:
	# 1. 核心「森海之灯」光晕
	var lantern := LanternAuraVisual.new()
	lantern.position = LANTERN_LIGHT_POS
	lantern.z_index = 4
	add_child(lantern)

	# 2. 下方传送阵
	var portal := PortalVisual.new()
	portal.position = PORTAL_POS
	portal.z_index = 2
	add_child(portal)

	# 3. 左侧武器台：地上 3 把真实法器实体
	for wid in WEAPON_PEDESTALS.keys():
		var w_id: String = str(wid)
		var pos: Vector2 = WEAPON_PEDESTALS[w_id]
		var wv := GroundWeaponVisual.new()
		wv.wid = w_id
		wv.position = pos
		wv.z_index = 3

		var spr := Sprite2D.new()
		var wtex := _load_tex("res://assets/smoke/weapons/weapon_%s.png" % w_id)
		if wtex:
			spr.texture = wtex
		spr.scale = Vector2(0.24, 0.24)
		spr.position = Vector2(0.0, -18.0)
		wv.add_child(spr)
		wv.sprite = spr

		add_child(wv)
		_ground_weapons[w_id] = wv

	# 4. 右侧 3 处预留 NPC 席位
	for slot in NPC_SLOTS:
		var sid: String = str(slot["id"])
		var nv := NpcSlotVisual.new()
		nv.position = slot["pos"] as Vector2
		nv.z_index = 2
		var ntex := _load_tex(str(slot.get("portrait", "")))
		if ntex:
			var nsp := Sprite2D.new()
			nsp.texture = ntex
			nsp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			var target_h := float(slot.get("sprite_height", 104.0))
			var nsc := target_h / maxf(float(ntex.get_height()), 1.0)
			nsp.scale = Vector2(nsc, nsc)
			nsp.position = Vector2(0.0, -target_h * 0.48)
			nsp.visible = false
			nv.add_child(nsp)
			nv.sprite = nsp
		add_child(nv)
		_npc_visuals[sid] = nv

	# 5. 世界空间悬浮互动提示气泡
	_prompt_panel = Panel.new()
	_prompt_panel.size = Vector2(280, 38)
	_prompt_panel.add_theme_stylebox_override(
		"panel",
		UiTheme.make_panel_box(0.92, Color(0.961, 0.753, 0.396, 0.85), 8, 1, 3)
	)
	_prompt_panel.z_index = 30
	_prompt_panel.visible = false
	add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.position = Vector2(10, 0)
	_prompt_label.size = Vector2(260, 38)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 13)
	_prompt_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.90))
	_prompt_panel.add_child(_prompt_label)


func _build_hud() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 15
	add_child(hud_layer)

	# 左上：极简状态徽章（孢子 + 出征 + 当前法器）
	var top := Panel.new()
	top.position = Vector2(20, 16)
	top.size = Vector2(468, 48)
	top.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.84, Color(0.28, 0.56, 0.64, 0.62), 10, 1, 4))
	hud_layer.add_child(top)

	_hud_bank_lbl = Label.new()
	_hud_bank_lbl.position = Vector2(36, 26)
	_hud_bank_lbl.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	_hud_bank_lbl.add_theme_font_size_override("font_size", 16)
	hud_layer.add_child(_hud_bank_lbl)

	_hud_stats_lbl = Label.new()
	_hud_stats_lbl.position = Vector2(150, 29)
	_hud_stats_lbl.add_theme_color_override("font_color", Color(0.80, 0.89, 0.94))
	_hud_stats_lbl.add_theme_font_size_override("font_size", 13)
	hud_layer.add_child(_hud_stats_lbl)

	_hud_weapon_icon = TextureRect.new()
	_hud_weapon_icon.position = Vector2(316, 22)
	_hud_weapon_icon.size = Vector2(34, 34)
	_hud_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hud_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud_layer.add_child(_hud_weapon_icon)

	_hud_weapon_lbl = Label.new()
	_hud_weapon_lbl.position = Vector2(356, 28)
	_hud_weapon_lbl.size = Vector2(124, 24)
	_hud_weapon_lbl.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396))
	_hud_weapon_lbl.add_theme_font_size_override("font_size", 14)
	hud_layer.add_child(_hud_weapon_lbl)

	_stance_btn = Button.new()
	_stance_btn.position = Vector2(486, 20)
	_stance_btn.size = Vector2(158, 34)
	_stance_btn.add_theme_font_size_override("font_size", 13)
	UiTheme.style_button(_stance_btn, "cyan")
	_stance_btn.focus_mode = Control.FOCUS_NONE
	_stance_btn.pressed.connect(func() -> void:
		if RunState.selected_weapon == "dew_wand":
			SaveState.cycle_wand_stance()
		elif RunState.selected_weapon == "forest_bow":
			SaveState.cycle_bow_stance()
		elif RunState.selected_weapon == "forest_blade":
			SaveState.cycle_blade_stance()
		_refresh_all()
	)
	hud_layer.add_child(_stance_btn)

	# 右上：追忆漫画 + 图鉴 + 设置快捷入口
	_comic_btn = Button.new()
	_comic_btn.position = Vector2(816, 16)
	_comic_btn.size = Vector2(142, 40)
	_comic_btn.text = "追忆漫画 · 1幕"
	_comic_btn.add_theme_font_size_override("font_size", 13)
	UiTheme.style_button(_comic_btn, "amber")
	_comic_btn.focus_mode = Control.FOCUS_NONE
	_comic_btn.pressed.connect(func() -> void:
		var unlocked_act5 := SaveState.clears >= 2 or SaveState.unlocked_enemies.has("dark_core")
		var unlocked_act4 := SaveState.clears >= 1 or SaveState.unlocked_enemies.has("boss_sanctum")
		var unlocked_act3 := SaveState.clears >= 1 or SaveState.unlocked_enemies.has("boss_abyss")
		var unlocked_act2 := SaveState.clears >= 1 or SaveState.unlocked_enemies.has("guard")
		if unlocked_act5 and (not SaveState.seen_comics.has("act5_true_end") or SaveState.seen_comics.has("act4_return")):
			_play_motion_comic("act5")
		elif unlocked_act4 and (not SaveState.seen_comics.has("act4_return") or SaveState.seen_comics.has("act3_theft")):
			_play_motion_comic("act4")
		elif unlocked_act3 and (not SaveState.seen_comics.has("act3_theft") or SaveState.seen_comics.has("act2_footprint")):
			_play_motion_comic("act3")
		elif unlocked_act2 and (not SaveState.seen_comics.has("act2_footprint") or SaveState.seen_comics.has("act1_prologue")):
			_play_motion_comic("act2")
		else:
			_play_motion_comic("act1")
	)
	hud_layer.add_child(_comic_btn)

	_codex_btn = Button.new()
	_codex_btn.position = Vector2(968, 16)
	_codex_btn.size = Vector2(170, 40)
	_codex_btn.text = "森海图鉴（0/25）"
	_codex_btn.add_theme_font_size_override("font_size", 13)
	UiTheme.style_button(_codex_btn, "cyan")
	_codex_btn.pressed.connect(func() -> void: _open_codex("relics"))
	hud_layer.add_child(_codex_btn)

	var set_btn := Button.new()
	set_btn.position = Vector2(1148, 16)
	set_btn.size = Vector2(112, 40)
	set_btn.text = "设置 [ESC]"
	set_btn.add_theme_font_size_override("font_size", 13)
	UiTheme.style_button(set_btn, "ghost")
	set_btn.pressed.connect(func() -> void: PauseMenu.toggle())
	hud_layer.add_child(set_btn)

	# 底部中央轻量操作引导
	var hint := Label.new()
	hint.position = Vector2(240, 686)
	hint.size = Vector2(800, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "WASD 漫游营地 · 靠近「初火之萼」或地上武器按 E 互动 · 走入下方符文阵进入第 1 层"
	hint.add_theme_color_override("font_color", Color(0.68, 0.84, 0.88, 0.86))
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_shadow_color", Color(0.02, 0.05, 0.09, 0.92))
	hint.add_theme_constant_override("shadow_offset_y", 2)
	hud_layer.add_child(hint)


func _build_lamp_modal() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 26
	add_child(layer)

	_lamp_modal = Control.new()
	_lamp_modal.size = Vector2(1280, 720)
	_lamp_modal.visible = false
	layer.add_child(_lamp_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.015, 0.04, 0.075, 0.80)
	_lamp_modal.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(180, 92)
	panel.size = Vector2(920, 536)
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.96, Color(0.910, 0.635, 0.294, 0.72), 14, 2))
	_lamp_modal.add_child(panel)
	var lamp_orn := UiTheme.OrnamentFrame.new()
	lamp_orn.size = panel.size
	lamp_orn.accent_color = Color(0.961, 0.753, 0.396, 0.88)
	lamp_orn.corner_len = 16.0
	lamp_orn.show_center_wing = true
	panel.add_child(lamp_orn)

	var title := Label.new()
	title.position = Vector2(210, 110)
	title.size = Vector2(460, 32)
	title.text = "◆ 初火之萼 · 灯下记忆强化"
	title.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396))
	title.add_theme_font_size_override("font_size", 22)
	_lamp_modal.add_child(title)

	_lamp_bank_lbl = Label.new()
	_lamp_bank_lbl.position = Vector2(700, 114)
	_lamp_bank_lbl.size = Vector2(240, 28)
	_lamp_bank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lamp_bank_lbl.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	_lamp_bank_lbl.add_theme_font_size_override("font_size", 17)
	_lamp_modal.add_child(_lamp_bank_lbl)

	var close_btn := Button.new()
	close_btn.position = Vector2(968, 108)
	close_btn.size = Vector2(106, 36)
	close_btn.text = "离开 [E]"
	UiTheme.style_button(close_btn, "gold")
	close_btn.pressed.connect(_close_modals)
	_lamp_modal.add_child(close_btn)

	# 左侧：希露档案卡片
	var pbox := Panel.new()
	pbox.position = Vector2(212, 162)
	pbox.size = Vector2(360, 434)
	pbox.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.86, Color(0.32, 0.60, 0.68, 0.50), 12, 1))
	_lamp_modal.add_child(pbox)

	var frame := Panel.new()
	frame.position = Vector2(228, 176)
	frame.size = Vector2(128, 180)
	frame.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.92, Color(0.498, 0.890, 0.878, 0.42), 8, 1))
	_lamp_modal.add_child(frame)

	var ptex: Texture2D = _load_tex(HERO_PORTRAIT)
	if ptex:
		var rect := TextureRect.new()
		rect.position = Vector2(230, 178)
		rect.size = Vector2(124, 176)
		rect.texture = ptex
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_lamp_modal.add_child(rect)

	var name_lbl := Label.new()
	name_lbl.position = Vector2(372, 178)
	name_lbl.size = Vector2(184, 24)
	name_lbl.text = "希露 · SYLVA"
	name_lbl.add_theme_color_override("font_color", Color(0.961, 0.86, 0.56))
	name_lbl.add_theme_font_size_override("font_size", 17)
	_lamp_modal.add_child(name_lbl)

	_portrait_weapon_label = Label.new()
	_portrait_weapon_label.position = Vector2(372, 206)
	_portrait_weapon_label.size = Vector2(184, 22)
	_portrait_weapon_label.add_theme_font_size_override("font_size", 13)
	_lamp_modal.add_child(_portrait_weapon_label)

	_portrait_stat_chips.clear()
	for ci in 3:
		var chip := Label.new()
		chip.position = Vector2(372, 236 + float(ci) * 28.0)
		chip.size = Vector2(180, 22)
		chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_theme_font_size_override("font_size", 12)
		chip.add_theme_color_override("font_color", Color(0.84, 0.94, 0.98))
		chip.add_theme_stylebox_override("normal", UiTheme.make_panel_box(0.75, Color(0.32, 0.60, 0.68, 0.48), 6, 1))
		_lamp_modal.add_child(chip)
		_portrait_stat_chips.append(chip)

	_portrait_flavor_label = Label.new()
	_portrait_flavor_label.position = Vector2(372, 324)
	_portrait_flavor_label.size = Vector2(184, 34)
	_portrait_flavor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portrait_flavor_label.add_theme_color_override("font_color", Color(0.62, 0.76, 0.84))
	_portrait_flavor_label.add_theme_font_size_override("font_size", 11)
	_lamp_modal.add_child(_portrait_flavor_label)

	# 左下：选中天赋节点详情与解锁区
	var det_box := Panel.new()
	det_box.position = Vector2(226, 368)
	det_box.size = Vector2(332, 214)
	det_box.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.92, Color(0.88, 0.72, 0.38, 0.65), 10, 1, 4))
	_lamp_modal.add_child(det_box)

	_talent_sel_title = Label.new()
	_talent_sel_title.position = Vector2(16, 12)
	_talent_sel_title.size = Vector2(300, 26)
	_talent_sel_title.add_theme_font_size_override("font_size", 16)
	_talent_sel_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.52))
	det_box.add_child(_talent_sel_title)

	_talent_sel_state = Label.new()
	_talent_sel_state.position = Vector2(16, 40)
	_talent_sel_state.size = Vector2(300, 22)
	_talent_sel_state.add_theme_font_size_override("font_size", 12)
	det_box.add_child(_talent_sel_state)

	_talent_sel_desc = Label.new()
	_talent_sel_desc.position = Vector2(16, 68)
	_talent_sel_desc.size = Vector2(300, 84)
	_talent_sel_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_talent_sel_desc.add_theme_font_size_override("font_size", 14)
	_talent_sel_desc.add_theme_color_override("font_color", Color(0.88, 0.94, 0.98))
	det_box.add_child(_talent_sel_desc)

	_talent_unlock_btn = Button.new()
	_talent_unlock_btn.position = Vector2(16, 160)
	_talent_unlock_btn.size = Vector2(300, 40)
	_talent_unlock_btn.add_theme_font_size_override("font_size", 14)
	UiTheme.style_button(_talent_unlock_btn, "cyan")
	_talent_unlock_btn.pressed.connect(func() -> void:
		var lv := SaveState.get_level(_talent_sel_branch)
		if _talent_sel_tier == lv and SaveState.buy_upgrade(_talent_sel_branch):
			Sfx.play("relic", -8.0)
			_talent_sel_tier = mini(_talent_sel_tier + 1, 3)
			_refresh_all()
	)
	det_box.add_child(_talent_unlock_btn)

	# 右侧：失落城堡风 3×4 可点击天赋树矩阵
	var defs := [
		{"key": "root", "title": "根 · 守望", "short": ["护盾+1", "生命+1", "休整+1", "萤火免死"], "levels": ["每局开局获得 +1 点护盾，提升前期容错。", "[数值] 最大生命上限 +1。", "进入休整房间时，额外多回复 1 点生命。", "每局拥有 1 次萤火免死：致命伤时保留 1 血并清弹幕。"]},
		{"key": "step", "title": "炼 · 灵露", "short": ["药水+1", "伤害+2", "饮药+盾", "跨层补药"], "levels": ["开局初始携带 1 瓶额外晨露恢复药水。", "[数值] 全武器基础伤害 +2。", "使用晨露瓶时，额外获得 +1 点护盾。", "每次跨入下一层时，自动补充 1 瓶晨露药水。"]},
		{"key": "light", "title": "契 · 寻幽", "short": ["孢子+30", "移速+8%", "可重骰", "商店85折"], "levels": ["开局自带 30 枚孢子，便于首层事件与商店消费。", "[数值] 移动速度永久 +8%。", "遗物三选一界面每局可免费重骰 1 次。", "地牢旅商全场商品享受 85 折优惠。"]},
	]
	_talent_nodes.clear()
	_talent_links.clear()
	for i in defs.size():
		var d: Dictionary = defs[i]
		var branch: String = d["key"]
		var y := 162.0 + float(i) * 148.0
		var box := Panel.new()
		box.position = Vector2(594, y)
		box.size = Vector2(476, 134)
		box.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.86, Color(0.28, 0.54, 0.62, 0.58), 10, 1, 4))
		_lamp_modal.add_child(box)

		var ico := BranchIconVisual.new()
		ico.branch_key = branch
		ico.position = Vector2(618, y + 24)
		ico.scale = Vector2(0.72, 0.72)
		_lamp_modal.add_child(ico)

		var n_lbl := Label.new()
		n_lbl.position = Vector2(642, y + 10)
		n_lbl.size = Vector2(380, 24)
		n_lbl.add_theme_color_override("font_color", Color(0.945, 0.969, 0.988))
		n_lbl.add_theme_font_size_override("font_size", 15)
		_lamp_modal.add_child(n_lbl)

		var row_nodes: Array[Button] = []
		var row_links: Array[ColorRect] = []
		for ti in 4:
			var nx := 608.0 + float(ti) * 114.0
			if ti > 0:
				var link := ColorRect.new()
				link.position = Vector2(nx - 14.0, y + 79.0)
				link.size = Vector2(14.0, 3.0)
				_lamp_modal.add_child(link)
				row_links.append(link)
			var nb := Button.new()
			nb.position = Vector2(nx, y + 42)
			nb.size = Vector2(100, 76)
			nb.add_theme_font_size_override("font_size", 12)
			var b_cap := branch
			var t_cap := ti
			nb.pressed.connect(func() -> void:
				if _talent_sel_branch == b_cap and _talent_sel_tier == t_cap:
					var clv := SaveState.get_level(b_cap)
					if t_cap == clv and SaveState.buy_upgrade(b_cap):
						Sfx.play("relic", -8.0)
						_talent_sel_tier = mini(t_cap + 1, 3)
						_refresh_all()
						return
				_talent_sel_branch = b_cap
				_talent_sel_tier = t_cap
				Sfx.play("spore", -14.0)
				_refresh_all()
			)
			_lamp_modal.add_child(nb)
			row_nodes.append(nb)

		_talent_nodes[branch] = row_nodes
		_talent_links[branch] = row_links
		_cards[branch] = {"name": n_lbl, "def": d}


func _build_npc_modal() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 26
	add_child(layer)

	_npc_modal = Control.new()
	_npc_modal.size = Vector2(1280, 720)
	_npc_modal.visible = false
	layer.add_child(_npc_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.015, 0.04, 0.075, 0.68)
	_npc_modal.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(240, 420)
	panel.size = Vector2(800, 236)
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.95, Color(0.498, 0.890, 0.878, 0.72), 12, 2))
	_npc_modal.add_child(panel)
	var npc_orn := UiTheme.OrnamentFrame.new()
	npc_orn.size = panel.size
	npc_orn.accent_color = Color(0.498, 0.890, 0.878, 0.82)
	npc_orn.corner_len = 12.0
	panel.add_child(npc_orn)

	_npc_portrait_rect = TextureRect.new()
	_npc_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_npc_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_npc_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_npc_portrait_rect.position = Vector2(258, 434)
	_npc_portrait_rect.size = Vector2(176, 206)
	_npc_modal.add_child(_npc_portrait_rect)

	_npc_title_lbl = Label.new()
	_npc_title_lbl.position = Vector2(452, 444)
	_npc_title_lbl.size = Vector2(480, 28)
	_npc_title_lbl.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396))
	_npc_title_lbl.add_theme_font_size_override("font_size", 19)
	_npc_modal.add_child(_npc_title_lbl)

	_npc_body_lbl = Label.new()
	_npc_body_lbl.position = Vector2(452, 484)
	_npc_body_lbl.size = Vector2(560, 106)
	_npc_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_npc_body_lbl.add_theme_color_override("font_color", Color(0.90, 0.95, 0.98))
	_npc_body_lbl.add_theme_font_size_override("font_size", 15)
	_npc_modal.add_child(_npc_body_lbl)

	_npc_next_btn = Button.new()
	_npc_next_btn.position = Vector2(780, 598)
	_npc_next_btn.size = Vector2(118, 36)
	_npc_next_btn.text = "换个话题"
	UiTheme.style_button(_npc_next_btn, "ghost")
	_npc_next_btn.focus_mode = Control.FOCUS_NONE
	_npc_next_btn.visible = false
	_npc_next_btn.pressed.connect(_next_traveler_line)
	_npc_modal.add_child(_npc_next_btn)

	var close_b := Button.new()
	close_b.position = Vector2(910, 598)
	close_b.size = Vector2(106, 36)
	close_b.text = "知道了 [E]"
	UiTheme.style_button(close_b, "cyan")
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(_close_modals)
	_npc_modal.add_child(close_b)


func _refresh_all() -> void:
	_hud_bank_lbl.text = "◆ 孢子 %d" % SaveState.spores_bank
	_hud_stats_lbl.text = "出征 %d · 通关 %d" % [SaveState.runs_played, SaveState.clears]
	if _lamp_bank_lbl:
		_lamp_bank_lbl.text = "库存孢子：%d" % SaveState.spores_bank

	# 更新手持武器 HUD 与地上武器实体虚实状态
	var cur_id: String = RunState.selected_weapon
	if RelicDB.WEAPONS.has(cur_id):
		var cur: Dictionary = RelicDB.WEAPONS[cur_id]
		_hud_weapon_lbl.text = str(cur["name"])
		if _stance_btn:
			var stance: Dictionary = {}
			match cur_id:
				"dew_wand": stance = RelicDB.WAND_STANCES[SaveState.wand_stance]
				"forest_bow": stance = RelicDB.BOW_STANCES[SaveState.bow_stance]
				"forest_blade": stance = RelicDB.BLADE_STANCES[SaveState.blade_stance]
			_stance_btn.visible = not stance.is_empty()
			if _stance_btn.visible:
				_stance_btn.text = "形态：%s（%s）" % [stance.name, stance.role]
				_stance_btn.tooltip_text = stance.desc
		var wtex := _load_tex("res://assets/smoke/weapons/weapon_%s.png" % cur_id)
		if wtex:
			_hud_weapon_icon.texture = wtex
		if _portrait_weapon_label:
			var is_melee: bool = bool(cur.get("is_melee", false))
			_portrait_weapon_label.text = "手持 · %s" % str(cur["name"])
			_portrait_weapon_label.add_theme_color_override("font_color", cur["color"] as Color)
			if _portrait_stat_chips.size() >= 3:
				_portrait_stat_chips[0].text = "%s %d" % ["近战" if is_melee else "伤害", int(cur["damage"])]
				_portrait_stat_chips[1].text = "%s %s/s" % ["攻速" if is_melee else "射速", str(float(cur["fire_rate"]))]
				_portrait_stat_chips[2].text = "专属技 %.1fs" % float(cur["skill_cd"])
			_portrait_flavor_label.text = str(WEAPON_FLAVOR.get(cur_id, ""))
			if cur_id == "forest_bow" and _portrait_stat_chips.size() >= 3:
				_portrait_weapon_label.text += " · " + RelicDB.BOW_STANCES[SaveState.bow_stance].name
				_portrait_stat_chips[0].text = "基础 %d" % int(cur.damage)
				_portrait_stat_chips[1].text = RelicDB.BOW_STANCES[SaveState.bow_stance].role
				_portrait_stat_chips[2].text = "专属技 %.1fs" % RelicDB.BOW_STANCES[SaveState.bow_stance].get("cd", cur.skill_cd)
			if cur_id == "dew_wand" and _portrait_stat_chips.size() >= 3:
				if SaveState.wand_stance == "rain":
					_portrait_stat_chips[0].text = "散射 ×3"
					_portrait_stat_chips[1].text = "射速 %.2f/s" % (float(cur.fire_rate) * 0.85)
				elif SaveState.wand_stance == "orbit":
					_portrait_stat_chips[0].text = "直击 %d" % (int(cur.damage) + RelicDB.ORBIT_CONTACT_BONUS)
					_portrait_stat_chips[1].text = "灵球 ×3"

	for wid in _ground_weapons.keys():
		var wv: GroundWeaponVisual = _ground_weapons[wid]
		var is_eq := (str(wid) == cur_id)
		wv.equipped = is_eq
		if wv.sprite:
			wv.sprite.modulate = Color(0.55, 0.72, 0.80, 0.35) if is_eq else Color(1.0, 1.0, 1.0, 1.0)

	# 更新 NPC 席位解锁状态
	for slot in NPC_SLOTS:
		var sid: String = str(slot["id"])
		var unlocked := (SaveState.runs_played >= int(slot["req_runs"])) and (SaveState.clears >= int(slot["req_clears"]))
		if _npc_visuals.has(sid):
			var nv: NpcSlotVisual = _npc_visuals[sid]
			nv.unlocked = unlocked
			nv.ready_badge = (sid == "merchant" and SaveState.has_merchant_loadout()) or (sid == "shrine" and SaveState.total_oath_level() > 0)

	# 更新失落城堡风 3×4 天赋树节点与详情面板
	for branch in _cards.keys():
		var card: Dictionary = _cards[branch]
		var d: Dictionary = card["def"]
		var lv := SaveState.get_level(branch)
		var name_lbl: Label = card["name"]
		name_lbl.text = "%s  （%d / 4）" % [d["title"], lv]
		var shorts: Array = d["short"]
		var row_nodes: Array = _talent_nodes[branch]
		var row_links: Array = _talent_links[branch]
		for li in row_links.size():
			var lk: ColorRect = row_links[li]
			lk.color = Color(0.94, 0.76, 0.36, 0.90) if (li + 1) <= lv else Color(0.28, 0.38, 0.46, 0.55)
		for ti in 4:
			var nb: Button = row_nodes[ti]
			var ncost: int = SaveState.UPGRADE_COSTS[ti]
			var is_sel: bool = (_talent_sel_branch == branch and _talent_sel_tier == ti)
			if ti < lv:
				nb.text = "%s\n✓ 已激活" % shorts[ti]
				UiTheme.style_button(nb, "gold" if is_sel else "amber")
			elif ti == lv:
				nb.text = "%s\n◆ %d 孢子" % [shorts[ti], ncost]
				UiTheme.style_button(nb, "gold" if is_sel else "cyan")
			else:
				nb.text = "%s\n◇ %d 孢子" % [shorts[ti], ncost]
				UiTheme.style_button(nb, "cyan" if is_sel else "ghost")
			nb.modulate = Color(1.08, 1.08, 1.08, 1.0) if is_sel else (Color(1.0, 1.0, 1.0, 1.0) if ti <= lv else Color(0.72, 0.78, 0.84, 0.88))

	if _cards.has(_talent_sel_branch) and _talent_sel_title:
		var sd: Dictionary = _cards[_talent_sel_branch]["def"]
		var slv := SaveState.get_level(_talent_sel_branch)
		var scost: int = SaveState.UPGRADE_COSTS[_talent_sel_tier]
		_talent_sel_title.text = "%s · 第 %d 阶" % [sd["title"], _talent_sel_tier + 1]
		_talent_sel_desc.text = str(sd["levels"][_talent_sel_tier])
		if _talent_sel_tier < slv:
			_talent_sel_state.text = "状态：已永久激活"
			_talent_sel_state.add_theme_color_override("font_color", Color(0.55, 0.92, 0.68))
			_talent_unlock_btn.text = "已激活"
			_talent_unlock_btn.disabled = true
		elif _talent_sel_tier == slv:
			var can_buy := SaveState.spores_bank >= scost
			_talent_sel_state.text = "状态：可解锁（需 %d 孢子）" % scost if can_buy else "状态：孢子不足（需 %d 孢子）" % scost
			_talent_sel_state.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878) if can_buy else Color(0.95, 0.56, 0.45))
			_talent_unlock_btn.text = "点击激活此天赋 (%d 孢子)" % scost
			_talent_unlock_btn.disabled = not can_buy
		else:
			_talent_sel_state.text = "状态：未解锁（需先激活第 %d 阶）" % _talent_sel_tier
			_talent_sel_state.add_theme_color_override("font_color", Color(0.68, 0.74, 0.82))
			_talent_unlock_btn.text = "需先解锁前置天赋 (%d 孢子)" % scost
			_talent_unlock_btn.disabled = true

	if _comic_btn:
		var unlocked_act1 := SaveState.runs_played >= 1 or SaveState.unlocked_enemies.has("guard")
		var unlocked_act2 := SaveState.clears >= 1 or SaveState.unlocked_enemies.has("guard")
		var unlocked_act3 := SaveState.clears >= 1 or SaveState.unlocked_enemies.has("boss_abyss")
		var unlocked_act4 := SaveState.clears >= 1 or SaveState.unlocked_enemies.has("boss_sanctum")
		var unlocked_act5 := SaveState.clears >= 2 or SaveState.unlocked_enemies.has("dark_core")
		var new_act5 := unlocked_act5 and not SaveState.seen_comics.has("act5_true_end")
		var new_act4 := unlocked_act4 and not SaveState.seen_comics.has("act4_return")
		var new_act3 := unlocked_act3 and not SaveState.seen_comics.has("act3_theft")
		var new_act2 := unlocked_act2 and not SaveState.seen_comics.has("act2_footprint")
		var new_act1 := unlocked_act1 and not SaveState.seen_comics.has("act1_prologue")
		if new_act5:
			_comic_btn.text = "★ 真结局 · 第5幕"
		elif new_act4:
			_comic_btn.text = "★ 追忆 · 第4幕"
		elif new_act3:
			_comic_btn.text = "★ 追忆 · 第3幕"
		elif new_act2:
			_comic_btn.text = "★ 追忆 · 第2幕"
		elif new_act1:
			_comic_btn.text = "★ 追忆 · 新章节"
		elif unlocked_act5:
			_comic_btn.text = "追忆漫画 · 全5幕"
		elif unlocked_act4:
			_comic_btn.text = "追忆漫画 · 4幕"
		elif unlocked_act3:
			_comic_btn.text = "追忆漫画 · 3幕"
		elif unlocked_act2:
			_comic_btn.text = "追忆漫画 · 2幕"
		else:
			_comic_btn.text = "追忆漫画 · 1幕"
	if _codex_btn:
		var total_codex := RelicDB.RELICS.size() + RelicDB.DUOS.size() + 17
		var unlocked_codex := SaveState.unlocked_relics.size() + SaveState.unlocked_enemies.size()
		_codex_btn.text = "森海图鉴（%d/%d）" % [unlocked_codex, total_codex]


func _process(_delta: float) -> void:
	if _entering:
		return

	# 约束主角在营地可走范围内
	if _hero:
		_hero.position.x = clampf(_hero.position.x, 190.0, 1860.0)
		_hero.position.y = clampf(_hero.position.y, 220.0, 1065.0)
		_hero.input_locked = _modal_open

	# 检测传送阵触发
	if not _modal_open and _hero.position.distance_to(PORTAL_POS) <= 52.0:
		_start_run()
		return

	_update_proximity_prompt()


func _update_proximity_prompt() -> void:
	_near_target.clear()
	if _modal_open or not _hero:
		_prompt_panel.visible = false
		return

	var hp := _hero.position
	# 1. 检测地上武器（76px）
	var best_dist := 9999.0
	for wid in WEAPON_PEDESTALS.keys():
		var pos: Vector2 = WEAPON_PEDESTALS[wid]
		var d := hp.distance_to(pos)
		if d <= 78.0 and d < best_dist:
			best_dist = d
			var wcfg: Dictionary = RelicDB.WEAPONS[str(wid)]
			var eq := (str(wid) == RunState.selected_weapon)
			_near_target = {
				"type": "weapon",
				"id": str(wid),
				"pos": pos + Vector2(-140, -76),
				"text": "%s（已装备）" % wcfg["name"] if eq else "[E] 拾取 · %s" % wcfg["name"],
			}

	# 2. 检测中心「森海之灯」（105px）
	if _near_target.is_empty():
		var dl := hp.distance_to(LANTERN_POS)
		if dl <= 105.0:
			_near_target = {
				"type": "lamp",
				"pos": LANTERN_POS + Vector2(-140, -172),
				"text": "[E] 凝视「初火之萼」（灯下强化）",
			}

	# 3. 检测预留 NPC 席位（92px）
	if _near_target.is_empty():
		for slot in NPC_SLOTS:
			var pos: Vector2 = slot["pos"] as Vector2
			if hp.distance_to(pos) <= 92.0:
				var unlocked := (SaveState.runs_played >= int(slot["req_runs"])) and (SaveState.clears >= int(slot["req_clears"]))
				_near_target = {
					"type": "npc",
					"slot": slot,
					"unlocked": unlocked,
					"pos": pos + Vector2(-140, -68),
					"text": "[E] %s" % (slot["title"] if unlocked else slot["locked_title"]),
				}
				break

	if _near_target.is_empty():
		_prompt_panel.visible = false
	else:
		_prompt_panel.position = _near_target["pos"] as Vector2
		_prompt_label.text = str(_near_target["text"])
		_prompt_panel.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if _comic_mod and _comic_mod.is_open():
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_E:
				_advance_comic()
				get_viewport().set_input_as_handled()
				return
			elif event.keycode == KEY_ESCAPE:
				_close_modals()
				get_viewport().set_input_as_handled()
				return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			if _modal_open:
				_close_modals()
				get_viewport().set_input_as_handled()
				return
			if not _near_target.is_empty():
				_trigger_near_target()
				get_viewport().set_input_as_handled()
				return
		elif event.keycode == KEY_ESCAPE and _modal_open:
			_close_modals()
			get_viewport().set_input_as_handled()
			return


func _trigger_near_target() -> void:
	var t := str(_near_target.get("type", ""))
	if t == "weapon":
		var wid := str(_near_target["id"])
		if wid != RunState.selected_weapon:
			RunState.set_weapon(wid)
			Sfx.play("relic", -10.0)
			_refresh_all()
	elif t == "lamp":
		_open_lamp_modal()
	elif t == "npc":
		var slot: Dictionary = _near_target["slot"]
		var unlocked := bool(_near_target["unlocked"])
		_open_npc_modal(slot, unlocked)


func _open_lamp_modal() -> void:
	_modal_open = true
	_lamp_modal.visible = true
	_prompt_panel.visible = false
	Sfx.play("spore", -10.0)
	_refresh_all()


func _open_npc_modal(slot: Dictionary, unlocked: bool) -> void:
	if unlocked and str(slot.get("id", "")) == "merchant":
		_open_merchant_modal()
		return
	if unlocked and str(slot.get("id", "")) == "shrine":
		_open_shrine_modal()
		return
	_modal_open = true
	_npc_modal.visible = true
	_prompt_panel.visible = false
	_npc_cur_slot = slot
	var is_traveler := unlocked and str(slot.get("id", "")) == "traveler"
	if _npc_next_btn:
		var tlines := _unlocked_traveler_lines() if is_traveler else []
		_npc_next_btn.visible = tlines.size() > 1
	if is_traveler:
		var tlines2 := _unlocked_traveler_lines()
		_traveler_line_idx = clampi(_traveler_line_idx, 0, maxi(0, tlines2.size() - 1))
		if not tlines2.is_empty():
			var item: Dictionary = tlines2[_traveler_line_idx]
			_npc_title_lbl.text = str(item["title"])
			_npc_body_lbl.text = str(item["text"])
		else:
			_npc_title_lbl.text = str(slot["title"])
			_npc_body_lbl.text = str(slot["dialogue"])
	else:
		_npc_title_lbl.text = str(slot["title"] if unlocked else slot["locked_title"])
		_npc_body_lbl.text = str(slot["dialogue"] if unlocked else slot["locked_tip"])
	if _npc_portrait_rect:
		var ppath := str(slot.get("portrait", "")) if unlocked else ""
		_npc_portrait_rect.texture = _load_tex(ppath) if not ppath.is_empty() else null
		_npc_portrait_rect.visible = unlocked and (_npc_portrait_rect.texture != null)
	Sfx.play("spore", -10.0)


func _unlocked_traveler_lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in TRAVELER_LINES:
		if SaveState.runs_played >= int(item["req_runs"]) and SaveState.clears >= int(item["req_clears"]):
			out.append(item)
	return out


func _next_traveler_line() -> void:
	var tlines := _unlocked_traveler_lines()
	if tlines.is_empty():
		return
	_traveler_line_idx = (_traveler_line_idx + 1) % tlines.size()
	var item: Dictionary = tlines[_traveler_line_idx]
	_npc_title_lbl.text = str(item["title"])
	_npc_body_lbl.text = str(item["text"])
	Sfx.play("spore", -10.0)


func _close_modals() -> void:
	_modal_open = false
	if _lamp_modal:
		_lamp_modal.visible = false
	if _npc_modal:
		_npc_modal.visible = false
	if _merchant_mod:
		_merchant_mod.close()
	if _shrine_mod:
		_shrine_mod.close()
	if _codex_mod:
		_codex_mod.close()
	if _comic_mod:
		_comic_mod.close()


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


func _init_sub_modals() -> void:
	_merchant_mod = HubMerchant.new()
	_merchant_mod.close_cb = _close_modals
	_merchant_mod.refresh_cb = _refresh_all
	_merchant_mod.load_tex_cb = _load_tex
	add_child(_merchant_mod)

	_shrine_mod = HubShrine.new()
	_shrine_mod.close_cb = _close_modals
	_shrine_mod.refresh_cb = _refresh_all
	_shrine_mod.load_tex_cb = _load_tex
	add_child(_shrine_mod)

	_codex_mod = HubCodex.new()
	_codex_mod.close_cb = _close_modals
	add_child(_codex_mod)

	_comic_mod = HubComic.new()
	_comic_mod.close_cb = _close_modals
	_comic_mod.open_cb = func() -> void:
		_close_modals()
		_modal_open = true
	_comic_mod.load_tex_cb = _load_tex
	add_child(_comic_mod)


func _open_codex(tab: String) -> void:
	_close_modals()
	_modal_open = true
	if _codex_mod:
		_codex_mod.open(tab)


func _play_motion_comic(act_id: String) -> void:
	if _comic_mod:
		_comic_mod.play(act_id)


func _advance_comic() -> void:
	if _comic_mod:
		_comic_mod.advance()


func _open_merchant_modal() -> void:
	_close_modals()
	_modal_open = true
	_prompt_panel.visible = false
	if _merchant_mod:
		_merchant_mod.open()


func _open_shrine_modal() -> void:
	_close_modals()
	_modal_open = true
	_prompt_panel.visible = false
	if _shrine_mod:
		_shrine_mod.open()
