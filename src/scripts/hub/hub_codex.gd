extends Node
## 营地「森海图鉴」弹窗模块（圣物图鉴 + 17 种怪物图鉴）。

const UiTheme := preload("res://scripts/core/ui_theme.gd")
const RelicDB := preload("res://scripts/relic_db.gd")

var close_cb: Callable

var _modal: Control
var _title: Label
var _body: RichTextLabel


func _ready() -> void:
	_build_modal()


func is_open() -> bool:
	return _modal != null and _modal.visible


func close() -> void:
	if _modal:
		_modal.visible = false


func _request_close() -> void:
	if close_cb.is_valid():
		close_cb.call()
	else:
		close()


func _build_modal() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 27
	add_child(layer)

	_modal = Control.new()
	_modal.size = Vector2(1280, 720)
	_modal.visible = false
	layer.add_child(_modal)

	var dim := ColorRect.new()
	dim.size = Vector2(1280, 720)
	dim.color = Color(0.02, 0.05, 0.09, 0.84)
	_modal.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(150, 64)
	panel.size = Vector2(980, 592)
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.96, Color(0.910, 0.635, 0.294, 0.62), 14, 2))
	_modal.add_child(panel)
	var codex_orn := UiTheme.OrnamentFrame.new()
	codex_orn.size = panel.size
	codex_orn.accent_color = Color(0.961, 0.753, 0.396, 0.84)
	codex_orn.corner_len = 16.0
	codex_orn.show_center_wing = true
	panel.add_child(codex_orn)

	_title = Label.new()
	_title.position = Vector2(180, 82)
	_title.size = Vector2(500, 32)
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.56))
	_modal.add_child(_title)

	var tab_r := Button.new()
	tab_r.position = Vector2(690, 80)
	tab_r.size = Vector2(120, 36)
	tab_r.text = "圣物图鉴"
	UiTheme.style_button(tab_r, "cyan")
	tab_r.pressed.connect(func() -> void: open("relics"))
	_modal.add_child(tab_r)

	var tab_e := Button.new()
	tab_e.position = Vector2(822, 80)
	tab_e.size = Vector2(120, 36)
	tab_e.text = "怪物图鉴"
	UiTheme.style_button(tab_e, "cyan")
	tab_e.pressed.connect(func() -> void: open("enemies"))
	_modal.add_child(tab_e)

	var close_b := Button.new()
	close_b.position = Vector2(970, 80)
	close_b.size = Vector2(120, 36)
	close_b.text = "关闭"
	UiTheme.style_button(close_b, "gold")
	close_b.pressed.connect(_request_close)
	_modal.add_child(close_b)

	_body = RichTextLabel.new()
	_body.position = Vector2(180, 132)
	_body.size = Vector2(920, 498)
	_body.bbcode_enabled = true
	_body.add_theme_font_size_override("normal_font_size", 15)
	_modal.add_child(_body)


func open(tab: String) -> void:
	if not _modal:
		return
	_modal.visible = true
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
				var rinfo := RelicDB.get_rarity_info(info)
				lines.append("[color=#%s]■ [%s] %s[/color]（%s）— %s" % [rinfo["color"].to_html(false), rinfo["name"], info["name"], info["tag"], info["desc"]])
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
				lines.append("[color=#556B7A]☆ ???（%s）[/color]" % dinfo["tag"])
			var needs := PackedStringArray()
			for condition in RelicDB.duo_progress(did, [], {}).conditions:
				needs.append("（%s）" % condition.name if " 或 " in condition.name else condition.name)
			lines.append("     [color=#89C8C5]候选条件   %s[/color]" % "  +  ".join(needs))
		_title.text = "森海圣物图鉴（已解锁 %d / %d）" % [unlocked_cnt, total]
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
			{"id": "dark_core", "name": "真结局 · 蚀心暗核", "hp": "3400 HP", "tip": "二周目怀表觉醒的终局暗影；蚀心裂隙、逆时瞬闪、暗渊螺旋，半血唤影二阶段"},
		]
		var ecnt := 0
		for e in enemies:
			var got := SaveState.unlocked_enemies.has(e["id"])
			if got:
				ecnt += 1
				lines.append("[color=#7FE3E0]■ %s[/color]（%s）— %s" % [e["name"], e["hp"], e["tip"]])
			else:
				lines.append("[color=#556B7A]□ ???（击败后解锁图鉴）[/color]")
		_title.text = "森海怪物图鉴（已遭遇 %d / %d）" % [ecnt, enemies.size()]
	_body.text = "\n".join(lines)
