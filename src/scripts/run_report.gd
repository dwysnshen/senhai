extends Control
## 本局结算。只有战斗结束后才构建控件，不写入永久存档。

const UiTheme := preload("res://scripts/core/ui_theme.gd")
const DB := preload("res://scripts/relic_db.gd")
const CYAN := Color("7fe3e0")
const GOLD := Color("ffd37e")
const MUTED := Color("a8c4d5")
const NAMES := ["希露", "主鹰", "副鹰", "联动效果"]
const COLORS := [CYAN, GOLD, Color("b7caff"), Color("d7a5ec")]

var _total: Label
var _compare: Label
var _scope: Button
var _rows: Dictionary = {}
var _build: Label
var _build_text := ""
var _details: Button
var _scroll: ScrollContainer


func _label(parent: Control, pos: Vector2, width: float, text: String, font_size: int, tint: Color, right := false) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = Vector2(width, 26)
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if right:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	parent.add_child(label)
	return label


func _card(x: float, width: float, tint: Color) -> Panel:
	var card := Panel.new()
	card.position.x = x
	card.size = Vector2(width, 328)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_box(0.9, Color(tint, 0.5), 12, 1))
	add_child(card)
	return card


func present(floor_num: int, depth: int, max_depth: int) -> void:
	size = Vector2(992, 328)
	var card := _card(0, 526, CYAN)
	_total = _label(card, Vector2(22, 21), 336, "", 22, CYAN)
	_scope = Button.new()
	_scope.position = Vector2(360, 15)
	_scope.size = Vector2(144, 38)
	_scope.toggle_mode = true
	UiTheme.style_button(_scope, "cyan")
	_scope.toggled.connect(_show_damage)
	card.add_child(_scope)
	_label(card, Vector2(22, 62), 86, "伤害来源", 14, MUTED)
	_label(card, Vector2(124, 62), 204, "有效伤害", 14, MUTED, true)
	_label(card, Vector2(334, 62), 90, "占比", 14, MUTED, true)
	_label(card, Vector2(430, 62), 74, "击杀", 14, MUTED, true)
	for id in RunState.Source.size():
		if RunState.selected_weapon != "forest_bow" and id in [RunState.Source.EAGLE, RunState.Source.MOON]:
			continue
		var y := 96 + _rows.size() * 45
		_label(card, Vector2(22, y), 94, NAMES[id], 16, COLORS[id])
		var bar := ColorRect.new()
		bar.position = Vector2(22, y + 30)
		bar.size = Vector2(482, 5)
		bar.color = Color("20394d")
		card.add_child(bar)
		var fill := ColorRect.new()
		fill.color = COLORS[id]
		bar.add_child(fill)
		_rows[id] = {
			"amount": _label(card, Vector2(124, y), 204, "", 16, Color.WHITE, true),
			"share": _label(card, Vector2(334, y), 90, "", 16, COLORS[id], true),
			"kills": _label(card, Vector2(430, y), 74, "", 16, Color.WHITE, true),
			"fill": fill,
		}
	if RunState.selected_weapon == "forest_bow":
		_compare = _label(card, Vector2(22, 275), 482, "", 15, GOLD)
		_label(card, Vector2(22, 298), 482, "仅计实际扣血。合击、羽暴及独立遗物效果单列。", 13, MUTED)
	else:
		_label(card, Vector2(22, 220), 482, "仅计实际扣血，不含过量伤害。", 15, MUTED)
		_label(card, Vector2(22, 247), 482, "蚀影爆裂、荆棘、水泡等独立效果计入联动。", 15, MUTED)
	_show_build(_card(542, 450, GOLD), floor_num, depth, max_depth)
	_show_damage(false)


func _show_damage(boss_only: bool) -> void:
	var damage := RunState.boss_by_source if boss_only else RunState.damage_by_source
	var kills := RunState.boss_kills_by_source if boss_only else RunState.kills_by_source
	var total := 0
	for amount in damage:
		total += amount
	_total.text = ("首领伤害" if boss_only else "全局伤害") + "   %d" % total
	_scope.text = "查看全局" if boss_only else "仅看首领"
	if _compare:
		var direct := total - damage[RunState.Source.EFFECT]
		_compare.text = "希露 / 灵鹰合计（不含联动）    —"
		if direct > 0:
			var hero_pct := damage[RunState.Source.HERO] * 100.0 / direct
			_compare.text = "希露 / 灵鹰合计（不含联动）    %.1f%% / %.1f%%" % [hero_pct, 100.0 - hero_pct]
	for id in _rows:
		var row: Dictionary = _rows[id]
		var ratio := float(damage[id]) / total if total > 0 else 0.0
		row.amount.text = str(damage[id])
		row.share.text = "%.1f%%" % (ratio * 100.0) if total else "—"
		row.kills.text = str(kills[id])
		row.fill.size = Vector2(482 * ratio, 5)
	var details := RunState.boss_effect_damage if boss_only else RunState.effect_damage
	var lines := PackedStringArray()
	for rid in details:
		lines.append("%s  %d" % [DB.get_item(rid).get("name", rid), details[rid]])
	_scroll.scroll_vertical = 0
	if _details.button_pressed:
		_build.text = _metrics(boss_only, total)
		return
	_build.text = _build_text
	if not lines.is_empty():
		_build.text += "\n\n遗物直接伤害（已计入上表）\n" + "\n".join(lines)


func _metrics(boss_only: bool, total: int) -> String:
	var data := RunState.boss_combat if boss_only else RunState.combat
	var lines := PackedStringArray()
	var dps := "%.1f" % (total / data.seconds) if data.seconds > 0 else "—"
	lines.append("%s %.2f 秒    DPS  %s" % ["首领战" if boss_only else "有效战斗", data.seconds, dps])
	var rate := "%.1f%%" % (data.crits * 100.0 / data.rolls) if data.rolls else "—"
	lines.append("暴击 %d / %d    实际暴击率 %s" % [data.crits, data.rolls, rate])
	for row in [["普攻与自主攻击", data.basic], ["专属技", data.skill], ["独立效果与联动", data.effects]]:
		var pct := "%.1f%%" % (row[1] * 100.0 / total) if total else "—"
		lines.append("%s    %d   ·   %s" % [row[0], row[1], pct])
	lines.append("仅统计可暴击的有效命中。光刺在此归入独立效果。")
	lines.append("\n首领击杀用时")
	lines.append("\n".join(RunState.boss_times) if RunState.boss_times else "尚无击杀")
	lines.append("\n全局生存    受伤 %d 点    挡伤 %d 次    治疗 %d 点" % [RunState.hp_lost, RunState.blocked, RunState.restored])
	lines.append("全局触发次数（按发动计，不按弹数计）")
	if RunState.triggers.is_empty():
		lines.append("暂无记录")
	for id in RunState.triggers:
		lines.append("%s   × %d" % [DB.get_item(id).get("name", id), RunState.triggers[id]])
	lines.append("\n地图种子   %d" % RunRNG.current_seed)
	return "\n".join(lines)


func _show_build(card: Panel, floor_num: int, depth: int, max_depth: int) -> void:
	_label(card, Vector2(22, 18), 270, RunState.weapon_and_stance(), 20, GOLD)
	_details = Button.new()
	_details.position = Vector2(298, 12)
	_details.size = Vector2(130, 38)
	_details.text = "战斗指标"
	_details.toggle_mode = true
	UiTheme.style_button(_details, "gold")
	_details.toggled.connect(func(show_stats: bool) -> void:
		_details.text = "本局构筑" if show_stats else "战斗指标"
		_show_damage(_scope.button_pressed)
	)
	card.add_child(_details)
	var sec := int(RunState.run_elapsed)
	_label(card, Vector2(22, 56), 404, "第 %d 层   %d / %d 关      %02d:%02d      击杀 %d" % [
		floor_num, depth, max_depth, floori(sec / 60.0), sec % 60, RunState.enemies_killed], 16, Color.WHITE)
	_label(card, Vector2(22, 84), 404, "孢子 +%d（累计 %d）    生命 %d/%d    护盾 %d" % [
		RunState.spores, SaveState.spores_bank, RunState.health, RunState.max_health, RunState.shield], 15, MUTED)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(22, 127)
	_scroll.size = Vector2(408, 184)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(_scroll)
	_build_text = RunState.build_summary()
	_build = _label(_scroll, Vector2.ZERO, 388, _build_text, 15, Color("d3ebe8"))
	_build.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
