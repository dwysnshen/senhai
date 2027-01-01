extends Node
## 营地「孢子商人的货摊」三栏出征前整备弹窗模块。

const UiTheme := preload("res://scripts/core/ui_theme.gd")
const RelicDB := preload("res://scripts/relic_db.gd")

const SUPPLY_DEFS := [
	{"id": "potion", "name": "满溢晨露瓶", "desc": "开局额外 +1 瓶药水", "cost": 40},
	{"id": "spores", "name": "旅途行囊", "desc": "开局额外 +40 局内孢子", "cost": 45},
	{"id": "reroll", "name": "灵光重骰符", "desc": "三选一重骰次数 +2", "cost": 55},
	{"id": "shield", "name": "临时护身苔", "desc": "开局额外 +2 护盾", "cost": 40},
]

var close_cb: Callable
var refresh_cb: Callable
var load_tex_cb: Callable

var _modal: Control
var _bank_lbl: Label
var _discount_lbl: Label
var _summary_lbl: Label
var _refund_relic_btn: Button
var _relic_box: VBoxContainer
var _supply_box: VBoxContainer
var _intel_btn: Button
var _intel_state: Label
var _reroll_btn: Button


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


func _notify_refresh() -> void:
	if refresh_cb.is_valid():
		refresh_cb.call()


func _load_tex(res_path: String) -> Texture2D:
	if load_tex_cb.is_valid():
		return load_tex_cb.call(res_path)
	if ResourceLoader.exists(res_path):
		return load(res_path) as Texture2D
	return null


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
	dim.color = Color(0.015, 0.04, 0.075, 0.74)
	_modal.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(88, 72)
	panel.size = Vector2(1104, 576)
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.96, Color(0.498, 0.890, 0.878, 0.78), 14, 2))
	_modal.add_child(panel)
	var orn := UiTheme.OrnamentFrame.new()
	orn.size = panel.size
	orn.accent_color = Color(0.961, 0.753, 0.396, 0.85)
	orn.corner_len = 14.0
	panel.add_child(orn)

	var title := Label.new()
	title.position = Vector2(30, 18)
	title.size = Vector2(460, 32)
	title.text = "◆ 孢子商人的货摊（仅下一次出征生效）"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396))
	panel.add_child(title)

	_bank_lbl = Label.new()
	_bank_lbl.position = Vector2(610, 22)
	_bank_lbl.size = Vector2(210, 26)
	_bank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bank_lbl.add_theme_font_size_override("font_size", 16)
	_bank_lbl.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	panel.add_child(_bank_lbl)

	_discount_lbl = Label.new()
	_discount_lbl.position = Vector2(828, 24)
	_discount_lbl.size = Vector2(130, 24)
	_discount_lbl.add_theme_font_size_override("font_size", 13)
	_discount_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.44))
	panel.add_child(_discount_lbl)

	var close_b := Button.new()
	close_b.position = Vector2(968, 16)
	close_b.size = Vector2(110, 34)
	close_b.text = "离开 [E]"
	UiTheme.style_button(close_b, "ghost")
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(_request_close)
	panel.add_child(close_b)

	# 左侧立绘与备战状态栏
	var left_card := Panel.new()
	left_card.position = Vector2(26, 68)
	left_card.size = Vector2(236, 480)
	left_card.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.85, Color(0.498, 0.890, 0.878, 0.42), 10, 1))
	panel.add_child(left_card)

	var port := TextureRect.new()
	port.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port.position = Vector2(14, 16)
	port.size = Vector2(208, 248)
	port.texture = _load_tex("res://assets/smoke/portraits/npc_spore_merchant.png")
	left_card.add_child(port)

	var quote := Label.new()
	quote.position = Vector2(16, 268)
	quote.size = Vector2(204, 48)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.text = "「亮晶晶的孢子换出门补给——出发前都能原价退回哦！」"
	quote.add_theme_font_size_override("font_size", 13)
	quote.add_theme_color_override("font_color", Color(0.86, 0.93, 0.96))
	left_card.add_child(quote)

	_summary_lbl = Label.new()
	_summary_lbl.position = Vector2(16, 318)
	_summary_lbl.size = Vector2(204, 96)
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.add_theme_font_size_override("font_size", 13)
	_summary_lbl.add_theme_color_override("font_color", Color(0.961, 0.78, 0.42))
	left_card.add_child(_summary_lbl)

	# 退回入口跟随备战记录，即使刷新后货架上已没有这件遗物。
	_refund_relic_btn = Button.new()
	_refund_relic_btn.position = Vector2(16, 426)
	_refund_relic_btn.size = Vector2(204, 36)
	_refund_relic_btn.add_theme_font_size_override("font_size", 14)
	_refund_relic_btn.focus_mode = Control.FOCUS_NONE
	UiTheme.style_button(_refund_relic_btn, "gold")
	_refund_relic_btn.pressed.connect(func() -> void:
		if not SaveState.merchant_relic.is_empty():
			_toggle_relic(SaveState.merchant_relic)
	)
	left_card.add_child(_refund_relic_btn)

	# 左栏：开局契约遗物（1/3）
	var col1 := Panel.new()
	col1.position = Vector2(278, 68)
	col1.size = Vector2(272, 480)
	col1.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.82, Color(0.498, 0.890, 0.878, 0.42), 10, 1))
	panel.add_child(col1)
	var c1_t := Label.new()
	c1_t.position = Vector2(16, 14)
	c1_t.size = Vector2(240, 24)
	c1_t.text = "① 开局契约遗物（限 1 件）"
	c1_t.add_theme_font_size_override("font_size", 15)
	c1_t.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396))
	col1.add_child(c1_t)

	_relic_box = VBoxContainer.new()
	_relic_box.position = Vector2(14, 48)
	_relic_box.size = Vector2(244, 360)
	_relic_box.add_theme_constant_override("separation", 10)
	col1.add_child(_relic_box)

	_reroll_btn = Button.new()
	_reroll_btn.position = Vector2(16, 424)
	_reroll_btn.size = Vector2(240, 38)
	UiTheme.style_button(_reroll_btn, "ghost")
	_reroll_btn.focus_mode = Control.FOCUS_NONE
	_reroll_btn.pressed.connect(func() -> void:
		if SaveState.reroll_merchant_stock():
			Sfx.play("spore", -8.0)
			refresh()
			_notify_refresh()
	)
	col1.add_child(_reroll_btn)

	# 中栏：出征补给袋（限 2 项）
	var col2 := Panel.new()
	col2.position = Vector2(566, 68)
	col2.size = Vector2(262, 480)
	col2.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.82, Color(0.498, 0.890, 0.878, 0.42), 10, 1))
	panel.add_child(col2)
	var c2_t := Label.new()
	c2_t.position = Vector2(16, 14)
	c2_t.size = Vector2(230, 24)
	c2_t.text = "② 出征补给袋（限 2 项）"
	c2_t.add_theme_font_size_override("font_size", 15)
	c2_t.add_theme_color_override("font_color", Color(0.498, 0.890, 0.878))
	col2.add_child(c2_t)

	_supply_box = VBoxContainer.new()
	_supply_box.position = Vector2(14, 48)
	_supply_box.size = Vector2(234, 414)
	_supply_box.add_theme_constant_override("separation", 10)
	col2.add_child(_supply_box)

	# 右栏：旧货情报（方案 A）
	var col3 := Panel.new()
	col3.position = Vector2(844, 68)
	col3.size = Vector2(234, 480)
	col3.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.82, Color(0.961, 0.753, 0.396, 0.48), 10, 1))
	panel.add_child(col3)
	var c3_t := Label.new()
	c3_t.position = Vector2(16, 14)
	c3_t.size = Vector2(202, 24)
	c3_t.text = "③ 旧货情报（收集向）"
	c3_t.add_theme_font_size_override("font_size", 15)
	c3_t.add_theme_color_override("font_color", Color(0.961, 0.753, 0.396))
	col3.add_child(c3_t)

	var intel_desc := Label.new()
	intel_desc.position = Vector2(16, 62)
	intel_desc.size = Vector2(202, 190)
	intel_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intel_desc.text = "「商人在第 1 层的林间旧货堆里标出了你还没见过的遗物痕迹。」\n\n效果：下一次出征第 1 层的遗物三选一，大幅提高未收录遗物的出现权重。\n\n不直接增加开局战力，适合后期收集图鉴与消化库存孢子。"
	intel_desc.add_theme_font_size_override("font_size", 13)
	intel_desc.add_theme_color_override("font_color", Color(0.88, 0.93, 0.96))
	col3.add_child(intel_desc)

	_intel_state = Label.new()
	_intel_state.position = Vector2(16, 368)
	_intel_state.size = Vector2(202, 28)
	_intel_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intel_state.add_theme_font_size_override("font_size", 13)
	col3.add_child(_intel_state)

	_intel_btn = Button.new()
	_intel_btn.position = Vector2(16, 404)
	_intel_btn.size = Vector2(202, 48)
	UiTheme.style_button(_intel_btn, "gold")
	_intel_btn.focus_mode = Control.FOCUS_NONE
	_intel_btn.pressed.connect(func() -> void:
		if SaveState.toggle_merchant_intel():
			Sfx.play("relic", -8.0)
			refresh()
			_notify_refresh()
	)
	col3.add_child(_intel_btn)


func open() -> void:
	SaveState.ensure_merchant_stock(false)
	_modal.visible = true
	Sfx.play("spore", -10.0)
	refresh()


func _toggle_relic(rid: String) -> void:
	if SaveState.toggle_merchant_relic(rid):
		Sfx.play("relic", -8.0)
		refresh()
		_notify_refresh()


func refresh() -> void:
	if not _modal:
		return
	_bank_lbl.text = "库存孢子：%d" % SaveState.spores_bank
	_discount_lbl.text = "★ 寻幽 85 折生效" if SaveState.light_lv >= 4 else ""

	var sum_lines: Array[String] = ["已备战："]
	_refund_relic_btn.visible = not SaveState.merchant_relic.is_empty()
	if _refund_relic_btn.visible:
		_refund_relic_btn.text = "退回遗物（返还 %d 孢子）" % SaveState.merchant_relic_refund()
		sum_lines.append("• 遗物：" + str(RelicDB.get_item(SaveState.merchant_relic).get("name", SaveState.merchant_relic)))
	for sid in SaveState.merchant_supplies:
		for sdef in SUPPLY_DEFS:
			if sdef["id"] == sid:
				sum_lines.append("• 补给：" + str(sdef["name"]))
	if SaveState.merchant_intel:
		sum_lines.append("• 旧货情报（生效中）")
	if sum_lines.size() == 1:
		sum_lines.append("（尚未选购，空手出发）")
	_summary_lbl.text = "\n".join(sum_lines)

	for ch in _relic_box.get_children():
		ch.queue_free()
	var rcost := SaveState.merchant_price(SaveState.MERCHANT_RELIC_COST)
	for rid in SaveState.merchant_stock:
		var info := RelicDB.get_item(rid)
		var owned_pick := (SaveState.merchant_relic == rid)
		var b := Button.new()
		b.custom_minimum_size = Vector2(244, 102)
		b.focus_mode = Control.FOCUS_NONE
		var rname := str(info.get("name", rid))
		var rdesc := str(info.get("desc", ""))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%s\n%s\n[%s]" % [rname, rdesc, "已备战 · 点击退回" if owned_pick else ("%d 孢子购买" % rcost)]
		b.add_theme_font_size_override("font_size", 13)
		UiTheme.style_button(b, "gold" if owned_pick else "cyan")
		b.pressed.connect(_toggle_relic.bind(rid))
		_relic_box.add_child(b)

	var rrcost := SaveState.merchant_price(SaveState.MERCHANT_REROLL_COST)
	_reroll_btn.text = "刷新货架（%d 孢子）" % rrcost
	_reroll_btn.disabled = SaveState.spores_bank < rrcost

	for ch in _supply_box.get_children():
		ch.queue_free()
	for sdef in SUPPLY_DEFS:
		var sid: String = str(sdef["id"])
		var picked := SaveState.merchant_supplies.has(sid)
		var scost := SaveState.merchant_price(int(sdef["cost"]))
		var b := Button.new()
		b.custom_minimum_size = Vector2(234, 88)
		b.focus_mode = Control.FOCUS_NONE
		var full := (not picked and SaveState.merchant_supplies.size() >= 2)
		var status := "已备战 · 点击退回" if picked else ("已选满 2 项" if full else ("%d 孢子购买" % scost))
		b.text = "%s\n%s\n[%s]" % [sdef["name"], sdef["desc"], status]
		b.add_theme_font_size_override("font_size", 13)
		UiTheme.style_button(b, "gold" if picked else "ghost")
		b.disabled = full
		b.pressed.connect(func() -> void:
			if SaveState.toggle_merchant_supply(sid):
				Sfx.play("spore", -8.0)
				refresh()
				_notify_refresh()
		)
		_supply_box.add_child(b)

	var icost := SaveState.merchant_price(SaveState.MERCHANT_INTEL_COST)
	if SaveState.merchant_intel:
		_intel_state.text = "★ 已购入，第 1 层生效"
		_intel_state.add_theme_color_override("font_color", Color(0.42, 0.94, 0.82))
		_intel_btn.text = "退回情报（原价退款）"
		UiTheme.style_button(_intel_btn, "cyan")
	else:
		_intel_state.text = "未购入 · 可消化溢出孢子"
		_intel_state.add_theme_color_override("font_color", Color(0.75, 0.84, 0.90))
		_intel_btn.text = "购入旧货情报（%d 孢子）" % icost
		UiTheme.style_button(_intel_btn, "gold")
