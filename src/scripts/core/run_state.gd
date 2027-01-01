extends Node
## RunState：一局内的全部玩法数值（ADR-008 第 2 条）。
##
## 生命、伤害、孢子、升级加成、无敌帧、法器与 4 派系共鸣都在这里；
## 场景与 UI 只通过信号刷新表现，不直接改数值。

signal health_changed(current: int, maximum: int)
signal spores_changed(total: int)
signal shield_changed(value: int)
signal potions_changed(count: int)
signal relics_changed(list: Array)
signal build_changed
signal player_died

const RelicDB := preload("res://scripts/relic_db.gd")

const BASE_MAX_HEALTH := 6
const BASE_LIGHT_DAMAGE := 10
const BASE_FIRE_RATE := 4.0
const BASE_MOVE_SPEED := 220.0
const BASE_DASH_COOLDOWN := 0.8

var selected_weapon := "forest_blade"
var blade_stance := "default"
var wand_stance := "default"
var bow_stance := "falcon"
var max_health := BASE_MAX_HEALTH
var health := BASE_MAX_HEALTH
var spores := 0
var shield := 0
var iframe_left := 0.0
var potions := 0
var combat_rooms_cleared := 0
enum Source { HERO, EAGLE, MOON, EFFECT }
var damage_by_source: Array[int] = []
var boss_by_source: Array[int] = []
var kills_by_source: Array[int] = []
var boss_kills_by_source: Array[int] = []
var effect_damage := {}
var boss_effect_damage := {}
var stats_active := false
var enemies_killed := 0
var run_elapsed := 0.0

class CombatTotals:
	var seconds := 0.0
	var basic := 0
	var skill := 0
	var effects := 0
	var rolls := 0
	var crits := 0

	func hit(lost: int, effect: bool, special: bool, crit: int) -> void:
		if effect:
			effects += lost
		elif special:
			skill += lost
		else:
			basic += lost
		# -1 表示没有暴击判定，例如固定伤害的爆裂。
		if crit >= 0:
			rolls += 1
			crits += crit

var combat := CombatTotals.new()
var boss_combat := CombatTotals.new()
var boss_times: Array[String] = []
var triggers := {}
var hp_lost := 0
var blocked := 0
var restored := 0
var relics: Array[String] = []
var weapon_aspects: Array[String] = []
var faction_counts := {"gold": 0, "aqua": 0, "thorn": 0, "void": 0}
var room_siphon_used := false
var rerolls_left := 0
var shop_discount := 1.0
var revive_left := 0
var potion_bonus_shield := false
var rest_extra_heal := false
var floor_refill_potion := false

# 遗物与局外升级的加成
var light_damage_bonus := 0
var damage_mult := 1.0
var extra_projectiles := 0
var fire_rate_mult := 1.0
var move_speed_mult := 1.0
var dash_cooldown_mult := 1.0
var skill_cooldown_mult := 1.0
var dash_iframe_bonus := 0.0
var pickup_radius_mult := 1.0
var spore_gain_mult := 1.0
var _oath_spore_mult := 1.0
var _spore_fraction := 0.0
var _spore_emit_pending := false
var crit_chance := 0.0
var merchant_intel_active := false
# 森海回响石龛 · 当局誓约状态
var oath_level := 0
var oath_enemy_hp_mult := 1.0
var oath_enemy_speed_mult := 1.0
var oath_boss_extra_mult := 1.0
var oath_no_potion := false

# 只在内存保留开局参数，重开沿用，返回营地时丢弃。
var debug_setup: Dictionary = {}
var debug_invincible := false
var debug_no_cd := false
var cheat_speed_mult := 1.0
var cheat_damage_mult := 1.0


func _process(delta: float) -> void:
	iframe_left = maxf(0.0, iframe_left - delta)


func set_weapon(wid: String) -> void:
	if RelicDB.WEAPONS.has(wid):
		selected_weapon = wid
		build_changed.emit()


func get_weapon_cfg() -> Dictionary:
	return RelicDB.WEAPONS.get(selected_weapon, RelicDB.WEAPONS["forest_blade"])


# 在扣血后、死亡连锁和结算前记账，过量伤害不计入。
func record_trigger(id: String) -> void:
	if stats_active:
		triggers[id] = triggers.get(id, 0) + 1


func record_damage(source: int, lost: int, boss: bool, killed: bool, effect := "", special := false, crit := -1) -> void:
	if not stats_active or lost <= 0:
		return
	var independent := source == Source.EFFECT or not effect.is_empty()
	combat.hit(lost, independent, special, crit)
	if boss:
		boss_combat.hit(lost, independent, special, crit)
	damage_by_source[source] += lost
	if not effect.is_empty():
		effect_damage[effect] = effect_damage.get(effect, 0) + lost
		if boss:
			boss_effect_damage[effect] = boss_effect_damage.get(effect, 0) + lost
	if boss:
		boss_by_source[source] += lost
		if killed:
			boss_kills_by_source[source] += 1
	if killed:
		kills_by_source[source] += 1
		enemies_killed += 1


func leave_debug_run() -> void:
	if not debug_setup.is_empty():
		selected_weapon = debug_setup.original_weapon
		debug_setup = {}


func reset_run() -> void:
	debug_invincible = false
	debug_no_cd = false
	cheat_damage_mult = 1.0
	cheat_speed_mult = 1.0
	max_health = BASE_MAX_HEALTH
	health = max_health
	spores = 0
	shield = 0
	iframe_left = 0.0
	light_damage_bonus = 0
	damage_mult = 1.0
	extra_projectiles = 0
	fire_rate_mult = 1.0
	move_speed_mult = 1.0
	dash_cooldown_mult = 1.0
	skill_cooldown_mult = 1.0
	dash_iframe_bonus = 0.0
	pickup_radius_mult = 1.0
	spore_gain_mult = 1.0
	_oath_spore_mult = 1.0
	_spore_fraction = 0.0
	_spore_emit_pending = false
	crit_chance = 0.0
	merchant_intel_active = false
	oath_level = 0
	oath_enemy_hp_mult = 1.0
	oath_enemy_speed_mult = 1.0
	oath_boss_extra_mult = 1.0
	oath_no_potion = false
	potions = 0
	combat_rooms_cleared = 0
	stats_active = true
	effect_damage.clear()
	boss_effect_damage.clear()
	for counters in [damage_by_source, boss_by_source, kills_by_source, boss_kills_by_source]:
		counters.resize(Source.size())
		counters.fill(0)
	enemies_killed = 0
	run_elapsed = 0.0
	combat = CombatTotals.new()
	boss_combat = CombatTotals.new()
	boss_times.clear()
	triggers.clear()
	hp_lost = 0
	blocked = 0
	restored = 0
	blade_stance = SaveState.blade_stance
	wand_stance = SaveState.wand_stance
	bow_stance = SaveState.bow_stance
	room_siphon_used = false
	rerolls_left = 0
	shop_discount = 1.0
	revive_left = 0
	potion_bonus_shield = false
	rest_extra_heal = false
	floor_refill_potion = false
	relics.clear()
	weapon_aspects.clear()
	faction_counts = {"gold": 0, "aqua": 0, "thorn": 0, "void": 0}

	# 模仿《失落城堡1》横向三线交错：每行第2阶固定为数值格，其余均为机制/便利格
	# 第1行「根 · 守望」：1开局盾+1 -> 2[数值]生命+1 -> 3休整多回1血 -> 4每局1次免死
	if SaveState.root_lv >= 1:
		shield += 1
	if SaveState.root_lv >= 2:
		max_health += 1
		health = max_health
	if SaveState.root_lv >= 3:
		rest_extra_heal = true
	if SaveState.root_lv >= 4:
		revive_left = 1

	# 第2行「炼 · 灵露」：1初始药水+1 -> 2[数值]伤害+2 -> 3饮药+1盾 -> 4跨层补1瓶药水
	if SaveState.step_lv >= 1:
		potions += 1
	if SaveState.step_lv >= 2:
		light_damage_bonus += 2
	if SaveState.step_lv >= 3:
		potion_bonus_shield = true
	if SaveState.step_lv >= 4:
		floor_refill_potion = true

	# 第3行「契 · 寻幽」：1开局30孢子 -> 2[数值]移速+8% -> 3三选一重骰+1 -> 4商店85折
	if SaveState.light_lv >= 1:
		spores += 30
	if SaveState.light_lv >= 2:
		move_speed_mult *= 1.08
	if SaveState.light_lv >= 3:
		rerolls_left = 1
	if SaveState.light_lv >= 4:
		shop_discount = 0.85

	health_changed.emit(health, max_health)
	spores_changed.emit(spores)
	shield_changed.emit(shield)
	potions_changed.emit(potions)
	relics_changed.emit(relics)
	build_changed.emit()


func light_damage() -> int:
	var base := int(get_weapon_cfg().get("damage", BASE_LIGHT_DAMAGE))
	return maxi(1, roundi(float(base + light_damage_bonus) * damage_mult * cheat_damage_mult))


func light_interval() -> float:
	var rate := float(get_weapon_cfg().get("fire_rate", BASE_FIRE_RATE))
	return 1.0 / (rate * fire_rate_mult)


func skill_cooldown() -> float:
	var cd := float(get_weapon_cfg().get("skill_cd", 3.2))
	if selected_weapon == "forest_bow":
		cd = RelicDB.BOW_STANCES[bow_stance].get("cd", cd)
	return maxf(1.0, cd * skill_cooldown_mult)


func move_speed() -> float:
	return BASE_MOVE_SPEED * move_speed_mult * cheat_speed_mult


func dash_cooldown() -> float:
	return BASE_DASH_COOLDOWN * dash_cooldown_mult


func has_relic(rid: String) -> bool:
	return relics.has(rid)


func has_resonance(faction: String, tier: int) -> bool:
	return int(faction_counts.get(faction, 0)) >= tier


func grant_iframe(duration: float) -> void:
	iframe_left = maxf(iframe_left, duration + dash_iframe_bonus)


func take_damage(amount: int) -> bool:
	if debug_invincible or iframe_left > 0.0:
		return false
	if shield > 0:
		if stats_active:
			blocked += 1
		shield -= 1
		iframe_left = 1.0
		shield_changed.emit(shield)
		return true
	if stats_active:
		hp_lost += mini(health, amount)
	health = maxi(0, health - amount)
	if health == 0 and revive_left > 0:
		revive_left -= 1
		health = maxi(2, max_health / 2)
		shield = maxi(shield, 1)
		iframe_left = 2.2
		health_changed.emit(health, max_health)
		shield_changed.emit(shield)
		return true
	iframe_left = 1.0
	health_changed.emit(health, max_health)
	if health == 0:
		player_died.emit()
	return true


func heal(amount: int) -> void:
	var previous := health
	health = mini(max_health, health + amount)
	if stats_active:
		restored += maxi(0, health - previous)
	health_changed.emit(health, max_health)


func add_spores(amount: int, combat := true) -> void:
	# 誓约与遗物分开计算，消除营地购买和局内拾取的顺序差异。
	if amount > 0:
		var exact := amount * _oath_spore_mult * (spore_gain_mult if combat else 1.0) + _spore_fraction
		amount = floori(exact + 0.000001)
		_spore_fraction = maxf(0.0, exact - amount)
	spores += amount
	if not _spore_emit_pending:
		_spore_emit_pending = true
		call_deferred("_flush_spores_signal")


func _flush_spores_signal() -> void:
	_spore_emit_pending = false
	spores_changed.emit(spores)


func add_max_health(amount: int) -> void:
	max_health += amount
	health += amount
	health_changed.emit(health, max_health)


func grant_shield(amount: int) -> void:
	shield = mini(4, shield + amount)
	shield_changed.emit(shield)


func add_potion(amount := 1) -> bool:
	if potions >= 1:
		return false
	potions = mini(1, potions + amount)
	potions_changed.emit(potions)
	return true


func use_potion() -> bool:
	if potions <= 0 or health <= 0 or health >= max_health:
		return false
	potions -= 1
	potions_changed.emit(potions)
	heal(2)
	if potion_bonus_shield:
		shield += 1
		shield_changed.emit(shield)
	return true


func add_relic(relic_id: String) -> Array[String]:
	## 返回本次新激活的共鸣提示列表
	var newly_activated: Array[String] = []
	if relics.has(relic_id):
		return newly_activated
	var info := RelicDB.get_item(relic_id)
	if info.is_empty():
		return newly_activated

	relics.append(relic_id)
	if debug_setup.is_empty():
		SaveState.unlock_relic(relic_id)
	match relic_id:
		"dewdrop":
			damage_mult *= 1.18
		"twin_leaf":
			extra_projectiles += 1
			damage_mult *= 0.88
		"dandelion":
			dash_cooldown_mult *= 0.72
		"bellflower":
			move_speed_mult *= 1.15
			dash_iframe_bonus += 0.12
		"bark":
			add_max_health(2)
		"fluorite":
			spore_gain_mult += 0.25
			grant_shield(2)
		"void_siphon":
			skill_cooldown_mult *= 0.75
		"sun_ember":
			light_damage_bonus += 4
			crit_chance += 0.12
		"amber_lens":
			fire_rate_mult *= 1.16
			damage_mult *= 1.10
		"spring_feather":
			move_speed_mult *= 1.12
			dash_cooldown_mult *= 0.85
			pickup_radius_mult *= 1.35
		"tide_hourglass":
			skill_cooldown_mult *= 0.78
			fire_rate_mult *= 1.10
		"moss_buckle":
			add_max_health(1)
			grant_shield(2)
		"thorn_crown":
			add_max_health(2)
			damage_mult *= 1.15
		"night_lantern":
			crit_chance += 0.15
			spore_gain_mult += 0.30
		"shadow_quill":
			light_damage_bonus += 3
			skill_cooldown_mult *= 0.82
			move_speed_mult *= 1.08
		"duo_gold_thorn":
			damage_mult *= 1.22
			crit_chance += 0.15
		"duo_aqua_void":
			dash_cooldown_mult *= 0.75
			skill_cooldown_mult *= 0.80
			move_speed_mult *= 1.12
			dash_iframe_bonus += 0.10

	if not info.get("is_duo", false):
		var fac: String = info.get("faction", "")
		if faction_counts.has(fac):
			var prev := int(faction_counts[fac])
			var now := prev + 1
			faction_counts[fac] = now
			if prev < 2 and now >= 2:
				newly_activated.append(RelicDB.RESONANCE_TIPS[fac][2])
				if fac == "gold":
					crit_chance += 0.20
				elif fac == "aqua":
					skill_cooldown_mult *= 0.78
			if prev < 4 and now >= 4:
				newly_activated.append(RelicDB.RESONANCE_TIPS[fac][4])

	relics_changed.emit(relics)
	build_changed.emit()
	return newly_activated


func weapon_and_stance() -> String:
	var stance: String = RelicDB.BLADE_STANCES[blade_stance].name
	match selected_weapon:
		"forest_bow":
			stance = RelicDB.BOW_STANCES[bow_stance].name
		"dew_wand":
			stance = RelicDB.WAND_STANCES[wand_stance].name
	return "%s  ·  %s" % [get_weapon_cfg().name, stance]


func build_summary() -> String:
	var groups := {"灵锻": [], "共鸣": [], "双修": [], "遗物": []}
	for aspect in weapon_aspects:
		groups["灵锻"].append(RelicDB.get_item(aspect).get("name", aspect))
	for faction in faction_counts:
		var count: int = faction_counts[faction]
		if count >= 2:
			groups["共鸣"].append("%s·%d件" % [RelicDB.FACTIONS[faction].name, 4 if count >= 4 else 2])
	for rid in relics:
		var item := RelicDB.get_item(rid)
		groups["双修" if item.get("is_duo", false) else "遗物"].append(item.get("name", rid))
	var lines := PackedStringArray()
	for group in groups:
		lines.append(group + "    " + ("、".join(groups[group]) if groups[group] else "无"))
	return "\n\n".join(lines)


func on_enemy_hit() -> void:
	if not room_siphon_used and has_relic("void_siphon") and stats_active:
		room_siphon_used = true
		record_trigger("void_siphon")
		grant_shield(1)


func on_combat_room_entered() -> void:
	room_siphon_used = false
	if has_resonance("thorn", 4) and shield == 0:
		grant_shield(1)


func on_combat_room_cleared() -> void:
	combat_rooms_cleared += 1
	if relics.has("bark") and combat_rooms_cleared % 3 == 0:
		record_trigger("bark")
		heal(1)
	if relics.has("moss_buckle") and combat_rooms_cleared % 2 == 0:
		record_trigger("moss_buckle")
		grant_shield(1)
	if relics.has("duo_gold_thorn") and combat_rooms_cleared % 2 == 0:
		record_trigger("duo_gold_thorn")
		heal(1)
		grant_shield(1)
	if has_resonance("thorn", 2) and health >= max_health:
		add_spores(3)


func has_aspect(aspect_id: String) -> bool:
	return weapon_aspects.has(aspect_id)


func add_aspect(aspect_id: String) -> bool:
	if weapon_aspects.has(aspect_id):
		return false
	weapon_aspects.append(aspect_id)
	build_changed.emit()
	return true


func apply_merchant_loadout() -> void:
	if not SaveState.has_merchant_loadout():
		return
	var r_id := SaveState.merchant_relic
	if not r_id.is_empty() and RelicDB.RELICS.has(r_id):
		add_relic(r_id)
	for sid in SaveState.merchant_supplies:
		match sid:
			"potion":
				potions += 1
			"spores":
				spores += 40
			"reroll":
				rerolls_left += 2
			"shield":
				shield += 2
	if SaveState.merchant_intel:
		merchant_intel_active = true
	SaveState.consume_merchant_loadout()
	health_changed.emit(health, max_health)
	spores_changed.emit(spores)
	shield_changed.emit(shield)
	potions_changed.emit(potions)
	build_changed.emit()


func apply_shrine_oaths() -> void:
	oath_level = SaveState.total_oath_level()
	if oath_level <= 0:
		return
	var hp_lv := SaveState.get_oath_lv("oath_hp")
	if hp_lv == 1:
		oath_enemy_hp_mult = 1.20
	elif hp_lv >= 2:
		oath_enemy_hp_mult = 1.40
	var spd_lv := SaveState.get_oath_lv("oath_spd")
	if spd_lv == 1:
		oath_enemy_speed_mult = 1.15
	elif spd_lv >= 2:
		oath_enemy_speed_mult = 1.30
	if SaveState.get_oath_lv("oath_boss") >= 1:
		oath_boss_extra_mult = 1.25
	if SaveState.get_oath_lv("oath_no_potion") >= 1:
		oath_no_potion = true
		potions = 0
		floor_refill_potion = false
	if SaveState.get_oath_lv("oath_price") >= 1:
		shop_discount *= 1.30
	_oath_spore_mult = SaveState.oath_spore_mult()
	potions_changed.emit(potions)
	build_changed.emit()
