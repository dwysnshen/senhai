extends Node2D
const UiTheme := preload("res://scripts/core/ui_theme.gd")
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
		"pos": Vector2(1382.0, 317.0),
		"req_runs": 1,
		"req_clears": 0,
		"locked_title": "空置的营火木墩",
		"locked_tip": "首次出征归来后，或许会有迷途旅人在此歇脚。",
		"title": "旅人的旧行囊（已驻足）",
		"dialogue": "「营火还温热着……看来已经有人比你先一步踏入过森海了。等『平行旅伴』功能实装，这里就能召集最多 3 位同伴同行。」",
	},
	{
		"id": "merchant",
		"pos": Vector2(1720.0, 449.0),
		"req_runs": 2,
		"req_clears": 0,
		"locked_title": "木制空货架",
		"locked_tip": "出征 2 次后，行脚孢子商人或许会注意到这处营地。",
		"title": "孢子商人的货摊（筹备中）",
		"dialogue": "「货架已经擦拭干净，挂上了淡青色引路灯——行商正在深林小径赶来，未来可在此提前定制开局遗物。」",
	},
	{
		"id": "shrine",
		"pos": Vector2(1710.0, 778.0),
		"req_runs": 0,
		"req_clears": 1,
		"locked_title": "沉睡的苔藓石龛",
		"locked_tip": "击败第 1 层守卫并通关后，石龛将回应你的记忆。",
		"title": "森海回响石龛（已唤醒）",
		"dialogue": "「石龛中回荡着风与树叶的低语——你已证明自己能穿过迷雾。未来可在此切换更深层的挑战誓约。」",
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
var _hud_weapon_icon: TextureRect
var _codex_btn: Button
var _comic_btn: Button
var _comic_modal: Control
var _comic_title: Label
var _comic_speaker: Label
var _comic_line: Label
var _comic_page_lbl: Label
var _comic_page_root: Control
var _comic_frames: Array[Control] = []
var _comic_arts: Array[TextureRect] = []
var _comic_layer_nodes: Array = []
var _comic_borders: Array[UiTheme.OrnamentFrame] = []
var _comic_voice: AudioStreamPlayer
var _comic_sheets: Array = []
var _comic_sheet_idx := 0
var _comic_pages: Array = []
var _comic_idx := 0
var _comic_tween: Tween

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

# 图鉴弹窗
var _codex_modal: Control
var _codex_title: Label
var _codex_body: RichTextLabel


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
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 0.78 + 0.22 * sin(t * 2.2)
		if unlocked:
			draw_circle(Vector2(0, -14), 22.0, Color(0.95, 0.74, 0.38, 0.16 * pulse))
			draw_arc(Vector2(0, 0), 28.0, 0.0, TAU, 28, Color(0.961, 0.753, 0.396, 0.55 * pulse), 1.8, true)
			# 旅人/石龛点亮徽记
			var dia := PackedVector2Array([Vector2(0, -24), Vector2(7, -14), Vector2(0, -4), Vector2(-7, -14)])
			draw_colored_polygon(dia, Color(0.961, 0.753, 0.396, 0.88))
		else:
			draw_arc(Vector2(0, 0), 24.0, 0.0, TAU, 24, Color(0.498, 0.890, 0.878, 0.20 * pulse), 1.2, true)


func _ready() -> void:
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
	_build_codex_modal()
	_build_comic_modal()
	_setup_bgm("bgm_hub_test.ogg")
	SaveState.save_changed.connect(_refresh_all)
	_refresh_all()
	if not SaveState.seen_comics.has("act1_prologue"):
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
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

	# 右上：追忆漫画 + 图鉴 + 设置快捷入口
	_comic_btn = Button.new()
	_comic_btn.position = Vector2(816, 16)
	_comic_btn.size = Vector2(142, 40)
	_comic_btn.text = "追忆漫画 · 1幕"
	_comic_btn.add_theme_font_size_override("font_size", 13)
	UiTheme.style_button(_comic_btn, "amber")
	_comic_btn.focus_mode = Control.FOCUS_NONE
	_comic_btn.pressed.connect(func() -> void: _play_motion_comic("act1"))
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
	panel.position = Vector2(320, 440)
	panel.size = Vector2(640, 210)
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.95, Color(0.498, 0.890, 0.878, 0.72), 12, 2))
	_npc_modal.add_child(panel)
	var npc_orn := UiTheme.OrnamentFrame.new()
	npc_orn.size = panel.size
	npc_orn.accent_color = Color(0.498, 0.890, 0.878, 0.82)
	npc_orn.corner_len = 12.0
	panel.add_child(npc_orn)

	_npc_title_lbl = Label.new()
	_npc_title_lbl.position = Vector2(348, 458)
	_npc_title_lbl.size = Vector2(460, 28)
	_npc_title_lbl.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396))
	_npc_title_lbl.add_theme_font_size_override("font_size", 18)
	_npc_modal.add_child(_npc_title_lbl)

	_npc_body_lbl = Label.new()
	_npc_body_lbl.position = Vector2(348, 498)
	_npc_body_lbl.size = Vector2(584, 92)
	_npc_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_npc_body_lbl.add_theme_color_override("font_color", Color(0.90, 0.95, 0.98))
	_npc_body_lbl.add_theme_font_size_override("font_size", 15)
	_npc_modal.add_child(_npc_body_lbl)

	var close_b := Button.new()
	close_b.position = Vector2(834, 594)
	close_b.size = Vector2(102, 36)
	close_b.text = "知道了 [E]"
	UiTheme.style_button(close_b, "cyan")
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
		var is_new := unlocked_act1 and not SaveState.seen_comics.has("act1_prologue")
		_comic_btn.text = "★ 追忆 · 新章节" if is_new else "追忆漫画 · 1幕"
	if _codex_btn:
		var total_codex := RelicDB.RELICS.size() + RelicDB.DUOS.size() + 16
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
	if _comic_modal and _comic_modal.visible:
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
	_modal_open = true
	_npc_modal.visible = true
	_prompt_panel.visible = false
	_npc_title_lbl.text = str(slot["title"] if unlocked else slot["locked_title"])
	_npc_body_lbl.text = str(slot["dialogue"] if unlocked else slot["locked_tip"])
	Sfx.play("spore", -10.0)


func _close_modals() -> void:
	_modal_open = false
	if _lamp_modal:
		_lamp_modal.visible = false
	if _npc_modal:
		_npc_modal.visible = false
	if _codex_modal:
		_codex_modal.visible = false
	if _comic_modal:
		_comic_modal.visible = false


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
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not abs_path.begins_with("res://") and FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img:
			return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	return null


func _build_codex_modal() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 27
	add_child(layer)

	_codex_modal = Control.new()
	_codex_modal.size = Vector2(1280, 720)
	_codex_modal.visible = false
	layer.add_child(_codex_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.02, 0.05, 0.09, 0.84)
	_codex_modal.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(150, 64)
	panel.size = Vector2(980, 592)
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.96, Color(0.910, 0.635, 0.294, 0.62), 14, 2))
	_codex_modal.add_child(panel)
	var codex_orn := UiTheme.OrnamentFrame.new()
	codex_orn.size = panel.size
	codex_orn.accent_color = Color(0.961, 0.753, 0.396, 0.84)
	codex_orn.corner_len = 16.0
	codex_orn.show_center_wing = true
	panel.add_child(codex_orn)

	_codex_title = Label.new()
	_codex_title.position = Vector2(180, 82)
	_codex_title.size = Vector2(500, 32)
	_codex_title.add_theme_font_size_override("font_size", 22)
	_codex_title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.56))
	_codex_modal.add_child(_codex_title)

	var tab_r := Button.new()
	tab_r.position = Vector2(690, 80)
	tab_r.size = Vector2(120, 36)
	tab_r.text = "圣物图鉴"
	UiTheme.style_button(tab_r, "cyan")
	tab_r.pressed.connect(func() -> void: _open_codex("relics"))
	_codex_modal.add_child(tab_r)

	var tab_e := Button.new()
	tab_e.position = Vector2(822, 80)
	tab_e.size = Vector2(120, 36)
	tab_e.text = "怪物图鉴"
	UiTheme.style_button(tab_e, "cyan")
	tab_e.pressed.connect(func() -> void: _open_codex("enemies"))
	_codex_modal.add_child(tab_e)

	var close_b := Button.new()
	close_b.position = Vector2(970, 80)
	close_b.size = Vector2(120, 36)
	close_b.text = "关闭"
	UiTheme.style_button(close_b, "gold")
	close_b.pressed.connect(_close_modals)
	_codex_modal.add_child(close_b)

	_codex_body = RichTextLabel.new()
	_codex_body.position = Vector2(180, 132)
	_codex_body.size = Vector2(920, 498)
	_codex_body.bbcode_enabled = true
	_codex_body.add_theme_font_size_override("normal_font_size", 15)
	_codex_modal.add_child(_codex_body)


func _open_codex(tab: String) -> void:
	if not _codex_modal:
		return
	_modal_open = true
	_codex_modal.visible = true
	var lines: Array[String] = []
	if tab == "relics":
		var total := RelicDB.RELICS.size() + RelicDB.DUOS.size()
		var unlocked_cnt := 0
		for k in RelicDB.RELICS.keys():
			var rid: String = str(k)
			var info: Dictionary = RelicDB.RELICS[rid]
			var got := SaveState.unlocked_relics.has(rid)
			if got:
				unlocked_cnt += 1
				lines.append("[color=#7FE3E0]■ %s[/color]（%s）— %s" % [info["name"], info["tag"], info["desc"]])
			else:
				lines.append("[color=#556B7A]□ ???（%s · 局内拾取解锁）[/color]" % info["tag"])
		lines.append("")
		lines.append("[color=#E8A24B]—— 双修融合技 ——[/color]")
		for dk in RelicDB.DUOS.keys():
			var did: String = str(dk)
			var dinfo: Dictionary = RelicDB.DUOS[did]
			var dgot := SaveState.unlocked_relics.has(did)
			if dgot:
				unlocked_cnt += 1
				lines.append("[color=#F6C453]★ %s[/color]（%s）— %s" % [dinfo["name"], dinfo["tag"], dinfo["desc"]])
			else:
				lines.append("[color=#556B7A]☆ ???（%s · 局内双修解锁）[/color]" % dinfo["tag"])
		_codex_title.text = "森海圣物图鉴（已解锁 %d / %d）" % [unlocked_cnt, total]
	else:
		var enemies := [
			{"id": "sprout", "name": "幼苗虫（第1层）", "hp": "44 HP", "tip": "蓄力扑跃近战，落地后有短暂硬直"},
			{"id": "beetle", "name": "荧甲虫（第1层）", "hp": "62 HP", "tip": "高频爬行逼近并直线红线冲锋"},
			{"id": "mushroom", "name": "孢子菌（第1层）", "hp": "96 HP", "tip": "紫光蓄力后喷吐三连散射毒弹"},
			{"id": "guard", "name": "第1层守卫 · 古树石傀儡", "hp": "920 HP", "tip": "半血进入狂暴二阶段，强化弹幕与冲锋并召唤幼苗虫"},
			{"id": "shield_beetle", "name": "晶壳沼泽巨龟（第2层）", "hp": "115 HP", "tip": "正面晶壳格挡 50% 伤害，绕背或重击可破防"},
			{"id": "totem", "name": "菌纹图腾（第2层）", "hp": "120 HP", "tip": "固定于场地，周期释放毒波并召唤幽沼鬼火"},
			{"id": "spore_mage", "name": "毒囊沼泽巨蛙（第2层）", "hp": "135 HP", "tip": "朝脚下抛射延迟毒沼陷阱圈并喷吐散射毒弹"},
			{"id": "abyss_stalker", "name": "深渊螳螂潜伏者（第2层）", "hp": "115 HP", "tip": "蓄力时隐匿身形，突进后立刻反身回砍第二段"},
			{"id": "swamp_wisp", "name": "幽沼鬼火（第2层）", "hp": "90 HP", "tip": "高速环绕飘移，发射旋转毒弹后瞬间闪烁换位"},
			{"id": "boss_abyss", "name": "第2层守卫 · 深渊荧光水母", "hp": "1450 HP", "tip": "双/四向螺旋涡流弹幕、三连毒爆点名，半血召唤图腾与鬼火"},
			{"id": "sanctum_rootling", "name": "金根幼苗（第3层）", "hp": "125 HP", "tip": "高速二连扑跳逼近，死亡时爆出四向琥珀碎屑弹"},
			{"id": "sanctum_sentinel", "name": "浮空双盾方尖碑（第3层）", "hp": "180 HP", "tip": "正面重盾减伤 65%，近身蓄力释放金色震地冲击波"},
			{"id": "sanctum_turret", "name": "圣殿灵晶炮塔（第3层）", "hp": "140 HP", "tip": "拉出金色狙击瞄准线，锁定后连射 3 发高速穿甲光束"},
			{"id": "sanctum_acolyte", "name": "浮空金羽祭灵（第3层）", "hp": "155 HP", "tip": "为残血队友治疗 18% 生命并释放十字回旋琥珀弹"},
			{"id": "sanctum_stalker", "name": "棘藤猎手（第3层）", "hp": "145 HP", "tip": "侧翼滑步包抄后突进，沿途留下延迟引爆的棘刺雷"},
			{"id": "boss_sanctum", "name": "表层关底 · 枯荣圣殿巨像", "hp": "2650 HP", "tip": "圣殿光柱矩阵、二连震地冲锋、旋转十字激光，半血召唤炮塔与祭灵护卫"},
		]
		var ecnt := 0
		for e in enemies:
			var got := SaveState.unlocked_enemies.has(e["id"])
			if got:
				ecnt += 1
				lines.append("[color=#7FE3E0]■ %s[/color]（%s）— %s" % [e["name"], e["hp"], e["tip"]])
			else:
				lines.append("[color=#556B7A]□ ???（击败后解锁图鉴）[/color]")
		_codex_title.text = "森海怪物图鉴（已遭遇 %d / %d）" % [ecnt, enemies.size()]
	_codex_body.text = "\n".join(lines)

func _build_comic_modal() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 30
	add_child(cl)

	_comic_voice = AudioStreamPlayer.new()
	cl.add_child(_comic_voice)

	_comic_modal = Control.new()
	_comic_modal.size = Vector2(1280, 720)
	_comic_modal.visible = false
	cl.add_child(_comic_modal)

	var bg := ColorRect.new()
	bg.size = Vector2(1280, 720)
	bg.color = Color(0.02, 0.03, 0.06, 0.96)
	_comic_modal.add_child(bg)

	_comic_title = Label.new()
	_comic_title.position = Vector2(80, 14)
	_comic_title.size = Vector2(800, 32)
	_comic_title.add_theme_font_size_override("font_size", 20)
	_comic_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.52))
	_comic_modal.add_child(_comic_title)

	var skip_btn := Button.new()
	skip_btn.position = Vector2(1086, 12)
	skip_btn.size = Vector2(114, 34)
	skip_btn.text = "跳过 [ESC]"
	skip_btn.add_theme_font_size_override("font_size", 13)
	UiTheme.style_button(skip_btn, "ghost")
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.pressed.connect(_close_modals)
	_comic_modal.add_child(skip_btn)

	# DNF 式多页分镜画布（1120x512），支持每篇 2-4 页、每页 3-4 格动态排版
	_comic_page_root = Control.new()
	_comic_page_root.position = Vector2(80, 52)
	_comic_page_root.size = Vector2(1120, 512)
	_comic_modal.add_child(_comic_page_root)

	var sub_panel := Panel.new()
	sub_panel.position = Vector2(80, 578)
	sub_panel.size = Vector2(1120, 122)
	sub_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.92, Color(0.88, 0.72, 0.38, 0.72), 10, 1, 6))
	_comic_modal.add_child(sub_panel)

	_comic_speaker = Label.new()
	_comic_speaker.position = Vector2(24, 14)
	_comic_speaker.size = Vector2(520, 26)
	_comic_speaker.add_theme_font_size_override("font_size", 15)
	_comic_speaker.add_theme_color_override("font_color", Color(0.98, 0.82, 0.44))
	sub_panel.add_child(_comic_speaker)

	_comic_line = Label.new()
	_comic_line.position = Vector2(24, 44)
	_comic_line.size = Vector2(900, 64)
	_comic_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comic_line.add_theme_font_size_override("font_size", 18)
	_comic_line.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98))
	sub_panel.add_child(_comic_line)

	_comic_page_lbl = Label.new()
	_comic_page_lbl.position = Vector2(940, 16)
	_comic_page_lbl.size = Vector2(156, 24)
	_comic_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_comic_page_lbl.add_theme_font_size_override("font_size", 13)
	_comic_page_lbl.add_theme_color_override("font_color", Color(0.65, 0.80, 0.88))
	sub_panel.add_child(_comic_page_lbl)

	var next_btn := Button.new()
	next_btn.position = Vector2(956, 62)
	next_btn.size = Vector2(140, 42)
	next_btn.text = "下一格 [空格]"
	next_btn.add_theme_font_size_override("font_size", 14)
	UiTheme.style_button(next_btn, "cyan")
	next_btn.focus_mode = Control.FOCUS_NONE
	next_btn.pressed.connect(_advance_comic)
	sub_panel.add_child(next_btn)


class CastShadow extends Control:
	var tex: Texture2D
	var sprite_size: Vector2 = Vector2(100, 100)
	var dir: Vector2 = Vector2.ZERO
	var shadow_alpha: float = 0.44
	var contact_tex: Texture2D

	func _draw() -> void:
		var w := sprite_size.x
		var h := sprite_size.y
		if contact_tex:
			var cw := maxf(w * 0.78, 36.0)
			var ch := maxf(cw * 0.24, 12.0)
			draw_texture_rect(contact_tex, Rect2((w - cw) * 0.5, h - ch * 0.65, cw, ch), false, Color(1.0, 1.0, 1.0, 1.0))
		if not tex or dir.length() < 0.05:
			return
		var tsize := tex.get_size()
		if tsize.x <= 1.0 or tsize.y <= 1.0:
			return
		var sc := minf(w / tsize.x, h / tsize.y)
		var dw := tsize.x * sc
		var dh := tsize.y * sc
		var dx := (w - dw) * 0.5
		var dy := (h - dh) * 0.5
		var foot_y := dy + dh
		var sy := clampf(0.26 + absf(dir.y) * 0.16, 0.22, 0.44)
		var skew := dir.x * 0.72
		var x_axis := Vector2(1.0, 0.0)
		var y_axis: Vector2
		var origin: Vector2
		if dir.y <= 0.0:
			y_axis = Vector2(-skew, sy)
			origin = Vector2(skew * foot_y, foot_y * (1.0 - sy))
		else:
			y_axis = Vector2(-skew, -sy)
			origin = Vector2(skew * foot_y, foot_y * (1.0 + sy))
		draw_set_transform_matrix(Transform2D(x_axis, y_axis, origin))
		draw_texture_rect(tex, Rect2(dx, dy, dw, dh), false, Color(0.01, 0.02, 0.05, shadow_alpha))
		draw_set_transform_matrix(Transform2D.IDENTITY)


func _make_comic_radial_tex(col: Color, w: int = 64, h: int = 32) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := (w - 1) * 0.5
	var cy := (h - 1) * 0.5
	for y in h:
		for x in w:
			var dx := (x - cx) / maxf(cx, 1.0)
			var dy := (y - cy) / maxf(cy, 1.0)
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = pow(a, 1.35) * col.a
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)


func _comic_layout_rects(layout_id: String, count: int) -> Array[Rect2]:
	if count >= 4:
		if layout_id == "4_top1_mid2_bot1":
			return [
				Rect2(0, 0, 1120, 162),
				Rect2(0, 174, 552, 162),
				Rect2(568, 174, 552, 162),
				Rect2(0, 348, 1120, 164),
			]
		return [
			Rect2(0, 0, 620, 250),
			Rect2(634, 0, 486, 250),
			Rect2(0, 262, 486, 250),
			Rect2(500, 262, 620, 250),
		]
	if layout_id == "3_top1_bot2":
		return [
			Rect2(0, 0, 1120, 250),
			Rect2(0, 262, 552, 250),
			Rect2(568, 262, 552, 250),
		]
	return [
		Rect2(0, 0, 620, 250),
		Rect2(634, 0, 486, 250),
		Rect2(0, 262, 1120, 250),
	]


func _build_comic_sheet(sheet_idx: int) -> void:
	if sheet_idx < 0 or sheet_idx >= _comic_sheets.size() or not _comic_page_root:
		_close_modals()
		return
	_comic_sheet_idx = sheet_idx
	for ch in _comic_page_root.get_children():
		ch.queue_free()
	_comic_frames.clear()
	_comic_arts.clear()
	_comic_layer_nodes.clear()
	_comic_borders.clear()

	var sheet: Dictionary = _comic_sheets[sheet_idx]
	_comic_pages = sheet.get("panels", [])
	var rects := _comic_layout_rects(str(sheet.get("layout", "3_top2_bot1")), _comic_pages.size())
	for i in mini(_comic_pages.size(), rects.size()):
		var r: Rect2 = rects[i]
		var holder := Control.new()
		holder.position = r.position
		holder.size = r.size
		holder.pivot_offset = r.size * 0.5
		holder.clip_contents = true
		holder.visible = true
		_comic_page_root.add_child(holder)

		var bg_tex := TextureRect.new()
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.custom_minimum_size = Vector2.ZERO
		bg_tex.texture = _load_tex(str(_comic_pages[i]["tex"]))
		bg_tex.position = Vector2.ZERO
		bg_tex.size = r.size
		bg_tex.pivot_offset = r.size * 0.5
		bg_tex.modulate = Color(0.24, 0.26, 0.34, 1.0)
		holder.add_child(bg_tex)

		var layer_root := Control.new()
		layer_root.position = Vector2.ZERO
		layer_root.size = r.size
		holder.add_child(layer_root)
		for linfo in _comic_pages[i].get("layers", []):
			var lpos: Vector2 = linfo["pos"]
			var lsize: Vector2 = linfo["size"]
			var ltint: Color = linfo.get("tint", Color(1.0, 1.0, 1.0, 1.0))
			var dl: float = float(linfo["delay"])
			var du: float = float(linfo["dur"])
			var ltex := _load_tex(str(linfo["tex"]))
			if bool(linfo.get("shadow", false)):
				var sh := CastShadow.new()
				sh.tex = ltex
				sh.sprite_size = lsize
				sh.dir = linfo.get("shadow_dir", Vector2.ZERO)
				sh.shadow_alpha = float(linfo.get("shadow_alpha", 0.46))
				sh.contact_tex = _make_comic_radial_tex(Color(0.01, 0.02, 0.04, 0.74), 64, 24)
				sh.position = lpos
				sh.size = lsize
				sh.pivot_offset = lsize * 0.5
				sh.modulate = Color(1.0, 1.0, 1.0, 0.0)
				sh.set_meta("target_pos", lpos)
				sh.set_meta("offset", linfo["offset"])
				sh.set_meta("scale_from", linfo["scale"])
				sh.set_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
				sh.set_meta("delay", dl)
				sh.set_meta("dur", du)
				layer_root.add_child(sh)
			if linfo.has("glow"):
				var gcol: Color = linfo["glow"]
				var gl_s := maxf(lsize.x, lsize.y) * 1.45
				var gl_pos := lpos + lsize * 0.5 - Vector2(gl_s, gl_s) * 0.5
				var gl := TextureRect.new()
				gl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				gl.stretch_mode = TextureRect.STRETCH_SCALE
				gl.texture = _make_comic_radial_tex(gcol, 64, 64)
				gl.position = gl_pos
				gl.size = Vector2(gl_s, gl_s)
				gl.pivot_offset = gl.size * 0.5
				gl.modulate = Color(1.0, 1.0, 1.0, 0.0)
				gl.set_meta("target_pos", gl_pos)
				gl.set_meta("offset", linfo["offset"])
				gl.set_meta("scale_from", linfo["scale"])
				gl.set_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
				gl.set_meta("delay", dl)
				gl.set_meta("dur", du)
				layer_root.add_child(gl)
			var sp := TextureRect.new()
			sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			sp.custom_minimum_size = Vector2.ZERO
			sp.texture = ltex
			sp.position = lpos
			sp.size = lsize
			sp.pivot_offset = lsize * 0.5
			sp.modulate = Color(ltint.r, ltint.g, ltint.b, 0.0)
			sp.set_meta("target_pos", lpos)
			sp.set_meta("offset", linfo["offset"])
			sp.set_meta("scale_from", linfo["scale"])
			sp.set_meta("target_tint", ltint)
			sp.set_meta("delay", dl)
			sp.set_meta("dur", du)
			layer_root.add_child(sp)
			sp.set_size(lsize)

		var brd := UiTheme.OrnamentFrame.new()
		brd.position = Vector2.ZERO
		brd.size = r.size
		brd.accent_color = Color(0.96, 0.78, 0.40, 0.88)
		brd.corner_len = 12.0
		holder.add_child(brd)

		_comic_frames.append(holder)
		_comic_arts.append(bg_tex)
		_comic_layer_nodes.append(layer_root)
		_comic_borders.append(brd)
	_show_comic_page(0)


func _play_motion_comic(act_id: String) -> void:
	if not _comic_modal:
		return
	_close_modals()
	_modal_open = true
	_comic_modal.visible = true
	if get_viewport().gui_get_focus_owner():
		get_viewport().gui_release_focus()
	_comic_idx = 0
	_comic_sheet_idx = 0
	_comic_sheets.clear()
	if act_id == "act1":
		SaveState.mark_comic_seen("act1_prologue")
		_comic_title.text = "序章 · 第一幕《熄灭前夜的约定》"
		_comic_sheets = [
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act1_p1_bg.png",
						"voice": "res://assets/audio/voice/act1_p1.wav",
						"speaker": "奥林（先生） · 记忆中的声音",
						"line": "「记住，火苗要朝里护着……千万别让森林里的东西看见它。」",
						"zoom_from": Vector2(1.00, 1.00), "zoom_to": Vector2(1.05, 1.05),
						"pos_from": Vector2(-4, 0), "pos_to": Vector2(4, -3),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_p1_orin.png", "pos": Vector2(124, 34), "size": Vector2(138, 210), "offset": Vector2(-34, 10), "scale": Vector2(0.95, 0.95), "delay": 0.14, "dur": 0.45, "shadow": true, "tint": Color(1.0, 0.94, 0.84, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_p1_sylva.png", "pos": Vector2(388, 70), "size": Vector2(82, 174), "offset": Vector2(34, 10), "scale": Vector2(0.95, 0.95), "delay": 0.24, "dur": 0.45, "shadow": true, "tint": Color(1.0, 0.94, 0.84, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act1_s1_p2_bg.png",
						"voice": "res://assets/audio/voice/act1_p2.wav",
						"speaker": "旁白 · 五十年后的暴雨清晨",
						"line": "五十年后的某个清晨，檐下那盏从未摇晃过的风灯，第一次发出了将熄的嗡鸣。",
						"zoom_from": Vector2(1.04, 1.04), "zoom_to": Vector2(1.00, 1.00),
						"pos_from": Vector2(6, -2), "pos_to": Vector2(-4, 2),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_p1_lantern.png", "pos": Vector2(106, 100), "size": Vector2(40, 56), "offset": Vector2(0, 14), "scale": Vector2(0.80, 0.80), "delay": 0.14, "dur": 0.42, "shadow": true, "glow": Color(1.0, 0.72, 0.30, 0.48), "tint": Color(0.96, 0.92, 0.86, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_s1_p2_sylva.png", "pos": Vector2(246, 26), "size": Vector2(132, 218), "offset": Vector2(34, 10), "scale": Vector2(0.94, 0.94), "delay": 0.24, "dur": 0.46, "shadow": true, "tint": Color(0.90, 0.93, 0.98, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act1_s1_p3_bg.png",
						"voice": "res://assets/audio/voice/act1_p3.wav",
						"speaker": "旁白 · 空荡的木桩",
						"line": "先生不见了。木桩上只留半封被水渍洇开的旧信，最后一行勉强辨认出三个字——『别找我』。",
						"zoom_from": Vector2(1.00, 1.00), "zoom_to": Vector2(1.05, 1.05),
						"pos_from": Vector2(0, 4), "pos_to": Vector2(-6, -2),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_s1_p3_letter.png", "pos": Vector2(204, 178), "size": Vector2(68, 52), "offset": Vector2(-12, 12), "scale": Vector2(0.78, 0.78), "delay": 0.16, "dur": 0.42, "shadow": true, "tint": Color(0.92, 0.92, 0.96, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_p2_orin.png", "pos": Vector2(548, 18), "size": Vector2(114, 228), "offset": Vector2(36, 8), "scale": Vector2(0.92, 0.92), "delay": 0.28, "dur": 0.48, "shadow": true, "tint": Color(0.95, 0.95, 0.98, 1.0)},
						],
					},
				],
			},
			{
				"layout": "3_top2_bot1",
				"panels": [
					{
						"tex": "res://assets/smoke/comics/act1_s2_p1_bg.png",
						"voice": "res://assets/audio/voice/act1_p4.wav",
						"speaker": "希露 · 语音",
						"line": "「不对……昨天这里明明还开着白花，怎么一夜之间全枯了？」",
						"zoom_from": Vector2(1.00, 1.00), "zoom_to": Vector2(1.05, 1.05),
						"pos_from": Vector2(-4, 0), "pos_to": Vector2(4, -3),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_s2_p1_sylva.png", "pos": Vector2(388, 18), "size": Vector2(124, 222), "offset": Vector2(34, 10), "scale": Vector2(0.94, 0.94), "delay": 0.20, "dur": 0.46, "shadow": true, "tint": Color(0.90, 0.91, 0.97, 1.0)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act1_s2_p2_bg.png",
						"voice": "res://assets/audio/voice/act1_p5.wav",
						"speaker": "旁白 · 共振的初火",
						"line": "怀里那枚先生从小禁止她摘下的「初火之萼」吊坠，正朝着圣殿方向剧烈发烫共振。",
						"zoom_from": Vector2(1.04, 1.04), "zoom_to": Vector2(1.00, 1.00),
						"pos_from": Vector2(6, -2), "pos_to": Vector2(-4, 2),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_s2_p2_sylva.png", "pos": Vector2(56, 14), "size": Vector2(166, 242), "offset": Vector2(-32, 10), "scale": Vector2(0.95, 0.95), "delay": 0.16, "dur": 0.44, "tint": Color(0.92, 0.94, 0.98, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_s2_p2_calyx.png", "pos": Vector2(284, 62), "size": Vector2(118, 152), "offset": Vector2(0, 18), "scale": Vector2(0.74, 0.74), "delay": 0.30, "dur": 0.45, "glow": Color(0.32, 0.90, 0.94, 0.40)},
						],
					},
					{
						"tex": "res://assets/smoke/comics/act1_p3_bg.png",
						"voice": "res://assets/audio/voice/act1_p6.wav",
						"speaker": "希露 · 语音",
						"line": "「先生，您到底瞒着我去了哪里……这一次，我一定要亲眼看到真相。」",
						"zoom_from": Vector2(1.00, 1.00), "zoom_to": Vector2(1.05, 1.05),
						"pos_from": Vector2(0, 4), "pos_to": Vector2(-6, -2),
						"layers": [
							{"tex": "res://assets/smoke/comics/act1_p3_lantern.png", "pos": Vector2(342, 4), "size": Vector2(44, 76), "offset": Vector2(0, -24), "scale": Vector2(0.88, 0.88), "delay": 0.14, "dur": 0.44, "glow": Color(1.0, 0.75, 0.34, 0.50), "tint": Color(0.96, 0.93, 0.88, 1.0)},
							{"tex": "res://assets/smoke/comics/act1_p3_sylva.png", "pos": Vector2(246, 22), "size": Vector2(150, 208), "offset": Vector2(-52, 8), "scale": Vector2(0.93, 0.93), "delay": 0.26, "dur": 0.48, "shadow": true, "tint": Color(0.94, 0.96, 0.95, 1.0)},
						],
					},
				],
			},
		]
	_build_comic_sheet(0)


func _show_comic_page(idx: int) -> void:
	if idx < 0 or idx >= _comic_pages.size() or idx >= _comic_frames.size():
		_close_modals()
		return
	_comic_idx = idx
	var pg: Dictionary = _comic_pages[idx]
	_comic_speaker.text = str(pg["speaker"])
	_comic_line.text = str(pg["line"])
	_comic_page_lbl.text = "第 %d/%d 页 · %d/%d 格" % [_comic_sheet_idx + 1, _comic_sheets.size(), idx + 1, _comic_pages.size()]
	if _comic_voice:
		_comic_voice.stop()
		var vpath := str(pg.get("voice", ""))
		if vpath != "" and FileAccess.file_exists(vpath):
			var vstream := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(vpath))
			if vstream:
				_comic_voice.stream = vstream
				_comic_voice.volume_db = Sfx.sfx_db()
				_comic_voice.play()
	Sfx.play("spore", -10.0)
	for i in _comic_frames.size():
		if i < idx:
			_comic_frames[i].modulate = Color(0.54, 0.58, 0.66, 1.0)
			_comic_arts[i].modulate = Color(1.0, 1.0, 1.0, 1.0)
			for sp in _comic_layer_nodes[i].get_children():
				sp.modulate = sp.get_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
				sp.position = sp.get_meta("target_pos")
				sp.scale = Vector2.ONE
		elif i > idx:
			_comic_frames[i].modulate = Color(1.0, 1.0, 1.0, 1.0)
			_comic_arts[i].modulate = Color(0.24, 0.26, 0.34, 1.0)
			for sp in _comic_layer_nodes[i].get_children():
				sp.modulate.a = 0.0
	var cur_frame := _comic_frames[idx]
	var cur_art := _comic_arts[idx]
	cur_frame.modulate = Color(1.0, 1.0, 1.0, 1.0)
	cur_frame.scale = Vector2(0.985, 0.985)
	cur_art.scale = Vector2.ONE
	cur_art.position = Vector2.ZERO
	_comic_line.visible_ratio = 0.0
	if _comic_tween and _comic_tween.is_valid():
		_comic_tween.kill()
	_comic_tween = create_tween()
	_comic_tween.set_parallel(true)
	_comic_tween.tween_property(cur_frame, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_comic_tween.tween_property(cur_art, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for sp in _comic_layer_nodes[idx].get_children():
		var tpos: Vector2 = sp.get_meta("target_pos")
		var off: Vector2 = sp.get_meta("offset")
		var sc: Vector2 = sp.get_meta("scale_from")
		var dl: float = float(sp.get_meta("delay"))
		var du: float = float(sp.get_meta("dur"))
		sp.position = tpos + off
		sp.scale = sc
		var tt: Color = sp.get_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
		sp.modulate = Color(tt.r, tt.g, tt.b, 0.0)
		_comic_tween.tween_property(sp, "modulate:a", tt.a, du * 0.72).set_delay(dl)
		_comic_tween.tween_property(sp, "position", tpos, du).set_delay(dl).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_comic_tween.tween_property(sp, "scale", Vector2.ONE, du).set_delay(dl).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_comic_tween.tween_property(_comic_line, "visible_ratio", 1.0, 1.15)


func _advance_comic() -> void:
	if _comic_line and _comic_line.visible_ratio < 0.98:
		if _comic_tween and _comic_tween.is_valid():
			_comic_tween.kill()
		if _comic_idx < _comic_frames.size():
			_comic_frames[_comic_idx].modulate = Color(1.0, 1.0, 1.0, 1.0)
			_comic_frames[_comic_idx].scale = Vector2.ONE
			_comic_arts[_comic_idx].modulate = Color(1.0, 1.0, 1.0, 1.0)
			for sp in _comic_layer_nodes[_comic_idx].get_children():
				sp.modulate = sp.get_meta("target_tint", Color(1.0, 1.0, 1.0, 1.0))
				sp.position = sp.get_meta("target_pos")
				sp.scale = Vector2.ONE
		_comic_line.visible_ratio = 1.0
		return
	if _comic_idx + 1 < _comic_pages.size():
		_show_comic_page(_comic_idx + 1)
	elif _comic_sheet_idx + 1 < _comic_sheets.size():
		_build_comic_sheet(_comic_sheet_idx + 1)
	else:
		if _comic_voice:
			_comic_voice.stop()
		_close_modals()
