extends Node2D
## 据点「灯下」：局外永久升级（光/步/根）、出发法器 3 选 1 与进入第 1 层地牢入口。

const GROUND := "res://assets/smoke/gemini/layer_ground.png"
const EDGE := "res://assets/smoke/gemini/layer_edge.png"
const LIGHT := "res://assets/smoke/gemini/layer_light.png"
const HERO_SCENE := preload("res://scenes/hero.tscn")
const RelicDB := preload("res://scripts/relic_db.gd")
const HERO_PORTRAIT := "res://assets/smoke/portraits/hero_sylva_hd.png"
const WEAPON_FLAVOR := {
	"dew_wand": "「灯下的晨露还带着余温……这根短杖最趁手，能稳稳照亮前方的林道。」",
	"tree_cannon": "「虽然沉了点，但一炮就能把挡路的甲虫和雾障一起轰开呢。」",
	"azure_bell": "「铃声会替我记住灵光的去向，就像先生说过的一样，不会迷路。」",
	"forest_blade": "「握紧光刃的时候，风声都会慢下来——这一次，我会走得更远。」",
}

var _hero: Node2D
var _bgm: AudioStreamPlayer
var _bank_label: Label
var _stats_label: Label
var _cards := {}
var _weapon_btns := {}
var _entering := false
var _codex_btn: Button
var _codex_modal: Control
var _codex_title: Label
var _codex_body: RichTextLabel
var _portrait_weapon_label: Label
var _portrait_stats_label: Label
var _portrait_flavor_label: Label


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

	_build_portrait_card()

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

	_codex_btn = Button.new()
	_codex_btn.position = Vector2(740, 628)
	_codex_btn.size = Vector2(220, 52)
	_codex_btn.text = "森海图鉴（0/25）"
	_codex_btn.z_index = 22
	_codex_btn.pressed.connect(func() -> void: _open_codex("relics"))
	add_child(_codex_btn)
	_build_codex_modal()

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
	if _portrait_weapon_label and RelicDB.WEAPONS.has(RunState.selected_weapon):
		var cur_id: String = RunState.selected_weapon
		var cur: Dictionary = RelicDB.WEAPONS[cur_id]
		var is_melee: bool = bool(cur.get("is_melee", false))
		var atk_label: String = "近战伤害" if is_melee else "光弹伤害"
		var rate_label: String = "攻速" if is_melee else "射速"
		_portrait_weapon_label.text = "手持：%s" % str(cur["name"])
		_portrait_weapon_label.add_theme_color_override("font_color", cur["color"] as Color)
		_portrait_stats_label.text = "%s %d · %s %s/s\n专属技冷却 %.1fs" % [
			atk_label, int(cur["damage"]), rate_label, str(float(cur["fire_rate"])), float(cur["skill_cd"])
		]
		_portrait_flavor_label.text = str(WEAPON_FLAVOR.get(cur_id, ""))


func _build_portrait_card() -> void:
	var box := ColorRect.new()
	box.position = Vector2(36, 472)
	box.size = Vector2(350, 204)
	box.color = Color(0.043, 0.106, 0.169, 0.84)
	box.z_index = 20
	add_child(box)

	var frame := ColorRect.new()
	frame.position = Vector2(44, 480)
	frame.size = Vector2(144, 188)
	frame.color = Color(0.075, 0.165, 0.245, 0.92)
	frame.z_index = 21
	add_child(frame)

	var portrait_tex: Texture2D = _load_tex(HERO_PORTRAIT)
	if portrait_tex:
		var rect := TextureRect.new()
		rect.position = Vector2(44, 480)
		rect.size = Vector2(144, 188)
		rect.texture = portrait_tex
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.z_index = 22
		add_child(rect)

	var name_lbl := Label.new()
	name_lbl.position = Vector2(198, 482)
	name_lbl.size = Vector2(180, 26)
	name_lbl.text = "希露 · Sylva"
	name_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.56))
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.z_index = 21
	add_child(name_lbl)

	_portrait_weapon_label = Label.new()
	_portrait_weapon_label.position = Vector2(198, 509)
	_portrait_weapon_label.size = Vector2(180, 22)
	_portrait_weapon_label.add_theme_font_size_override("font_size", 14)
	_portrait_weapon_label.z_index = 21
	add_child(_portrait_weapon_label)

	_portrait_stats_label = Label.new()
	_portrait_stats_label.position = Vector2(198, 535)
	_portrait_stats_label.size = Vector2(180, 40)
	_portrait_stats_label.add_theme_color_override("font_color", Color(0.78, 0.88, 0.94))
	_portrait_stats_label.add_theme_font_size_override("font_size", 12)
	_portrait_stats_label.z_index = 21
	add_child(_portrait_stats_label)

	_portrait_flavor_label = Label.new()
	_portrait_flavor_label.position = Vector2(198, 579)
	_portrait_flavor_label.size = Vector2(178, 90)
	_portrait_flavor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portrait_flavor_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	_portrait_flavor_label.add_theme_font_size_override("font_size", 13)
	_portrait_flavor_label.z_index = 21
	add_child(_portrait_flavor_label)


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
	if _codex_btn:
		var total_codex := RelicDB.RELICS.size() + RelicDB.DUOS.size() + 9
		var unlocked_codex := SaveState.unlocked_relics.size() + SaveState.unlocked_enemies.size()
		_codex_btn.text = "森海图鉴（%d/%d）" % [unlocked_codex, total_codex]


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


func _build_codex_modal() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 25
	add_child(layer)

	_codex_modal = Control.new()
	_codex_modal.size = Vector2(1280, 720)
	_codex_modal.visible = false
	layer.add_child(_codex_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.02, 0.05, 0.09, 0.84)
	_codex_modal.add_child(dim)

	var panel := ColorRect.new()
	panel.position = Vector2(150, 64)
	panel.size = Vector2(980, 592)
	panel.color = Color(0.055, 0.118, 0.184, 0.96)
	_codex_modal.add_child(panel)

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
	tab_r.pressed.connect(func() -> void: _open_codex("relics"))
	_codex_modal.add_child(tab_r)

	var tab_e := Button.new()
	tab_e.position = Vector2(822, 80)
	tab_e.size = Vector2(120, 36)
	tab_e.text = "怪物图鉴"
	tab_e.pressed.connect(func() -> void: _open_codex("enemies"))
	_codex_modal.add_child(tab_e)

	var close_b := Button.new()
	close_b.position = Vector2(970, 80)
	close_b.size = Vector2(120, 36)
	close_b.text = "关闭"
	close_b.pressed.connect(func() -> void: _codex_modal.visible = false)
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
			{"id": "sprout", "name": "幼苗虫", "hp": "18 HP", "tip": "蓄力扑跃近战，落地后有短暂硬直"},
			{"id": "beetle", "name": "荧甲虫", "hp": "24 HP", "tip": "高频爬行逼近并直线红线冲锋"},
			{"id": "mushroom", "name": "孢子菌", "hp": "48 HP", "tip": "紫光蓄力后喷吐三连散射毒弹"},
			{"id": "shield_beetle", "name": "盾甲精英", "hp": "52 HP", "tip": "正面晶木盾格挡 50% 伤害，绕后或重击可破盾"},
			{"id": "totem", "name": "召唤图腾", "hp": "56 HP", "tip": "固定于场地，每 4.2 秒召唤一只幼苗虫，需优先拆除"},
			{"id": "guard", "name": "第1层守卫 · 古树石傀儡", "hp": "360 HP", "tip": "半血进入狂暴二阶段，强化弹幕与冲锋并召唤小怪"},
			{"id": "spore_mage", "name": "幽沼法师（第2层）", "hp": "46 HP", "tip": "保持中距走位并喷吐 5 枚扇形幽沼毒弹"},
			{"id": "abyss_stalker", "name": "深渊潜行者（第2层）", "hp": "38 HP", "tip": "高速逼近后短蓄力极速冲锋突袭"},
			{"id": "boss_abyss", "name": "第2层守卫 · 荧光幽沼主宰", "hp": "520 HP", "tip": "四套弹幕/冲锋循环，半血后召唤深渊潜行者"},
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
