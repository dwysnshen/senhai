extends Node
## SaveState：局外永久存档、设置（音量）与据点「灯下」升级（保存到 savedata/save.json）。

signal save_changed

const UPGRADE_COSTS := [10, 16, 35, 65]

var spores_bank := 0
var light_lv := 0
var step_lv := 0
var root_lv := 0
var runs_played := 0
var clears := 0
var bgm_vol := 0.75
var sfx_vol := 0.80
var unlocked_relics: Array[String] = []
var unlocked_enemies: Array[String] = []
var seen_comics: Array[String] = []
# 孢子商人（仅对下一次出征生效，出发前可原价退回）
var merchant_relic := ""
var merchant_supplies: Array[String] = []
var merchant_intel := false
var merchant_stock: Array[String] = []
var merchant_paid: Dictionary = {}
# 森海回响石龛 · 挑战誓约
var shrine_oaths: Dictionary = {}
var max_oath_clear := 0
# 森海太刀出发前形态（苍月 / 影鞘 / 裂月）
var blade_stance := "default"
var wand_stance := "default"
var bow_stance := "falcon"
# 跨场景临时标记（不落盘）：从结算页直达指定幕数追忆漫画
var pending_comic_act := ""


static func save_dir() -> String:
	if OS.has_feature("android") or OS.has_feature("ios"):
		return OS.get_user_data_dir().path_join("savedata")
	if OS.has_feature("template"):
		return OS.get_executable_path().get_base_dir().path_join("savedata")
	return ProjectSettings.globalize_path("res://../savedata").simplify_path()


static func save_path() -> String:
	return save_dir().path_join("save.json")


func _ready() -> void:
	load_save()


func load_save() -> void:
	var path := save_path()
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	spores_bank = int(d.get("spores_bank", 0))
	light_lv = clampi(int(d.get("light_lv", 0)), 0, 4)
	step_lv = clampi(int(d.get("step_lv", 0)), 0, 4)
	root_lv = clampi(int(d.get("root_lv", 0)), 0, 4)
	runs_played = int(d.get("runs_played", 0))
	clears = int(d.get("clears", 0))
	bgm_vol = clampf(float(d.get("bgm_vol", 0.75)), 0.0, 1.0)
	sfx_vol = clampf(float(d.get("sfx_vol", 0.80)), 0.0, 1.0)
	unlocked_relics.clear()
	for r in d.get("unlocked_relics", []):
		unlocked_relics.append(str(r))
	unlocked_enemies.clear()
	for e in d.get("unlocked_enemies", []):
		unlocked_enemies.append(str(e))
	seen_comics.clear()
	for c in d.get("seen_comics", []):
		seen_comics.append(str(c))
	merchant_relic = str(d.get("merchant_relic", ""))
	merchant_supplies.clear()
	for s in d.get("merchant_supplies", []):
		merchant_supplies.append(str(s))
	merchant_intel = bool(d.get("merchant_intel", false))
	merchant_stock.clear()
	for st in d.get("merchant_stock", []):
		merchant_stock.append(str(st))
	var mp: Variant = d.get("merchant_paid", {})
	merchant_paid = mp.duplicate() if typeof(mp) == TYPE_DICTIONARY else {}
	var so: Variant = d.get("shrine_oaths", {})
	shrine_oaths = so.duplicate() if typeof(so) == TYPE_DICTIONARY else {}
	max_oath_clear = maxi(0, int(d.get("max_oath_clear", 0)))
	blade_stance = str(d.get("blade_stance", "default"))
	wand_stance = str(d.get("wand_stance", "default"))
	if not RunState.RelicDB.WAND_STANCES.has(wand_stance):
		wand_stance = "default"
	RunState.wand_stance = wand_stance
	bow_stance = str(d.get("bow_stance", "falcon"))
	if not RunState.RelicDB.BOW_STANCES.has(bow_stance):
		bow_stance = "falcon"
	RunState.bow_stance = bow_stance
	if not (blade_stance in ["default", "iai_sheath", "crescent_edge"]):
		blade_stance = "default"
	save_changed.emit()


func write_save() -> void:
	DirAccess.make_dir_recursive_absolute(save_dir())
	var data := {
		"spores_bank": spores_bank,
		"light_lv": light_lv,
		"step_lv": step_lv,
		"root_lv": root_lv,
		"runs_played": runs_played,
		"clears": clears,
		"bgm_vol": bgm_vol,
		"sfx_vol": sfx_vol,
		"unlocked_relics": unlocked_relics,
		"unlocked_enemies": unlocked_enemies,
		"seen_comics": seen_comics,
		"merchant_relic": merchant_relic,
		"merchant_supplies": merchant_supplies,
		"merchant_intel": merchant_intel,
		"merchant_stock": merchant_stock,
		"merchant_paid": merchant_paid,
		"shrine_oaths": shrine_oaths,
		"max_oath_clear": max_oath_clear,
		"blade_stance": blade_stance,
		"wand_stance": wand_stance,
		"bow_stance": bow_stance,
	}
	var file := FileAccess.open(save_path(), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))


func bank_run_spores(amount: int, cleared: bool) -> void:
	spores_bank += maxi(0, amount)
	runs_played += 1
	if cleared:
		clears += 1
	write_save()
	save_changed.emit()


func add_bank_spores(amount: int) -> void:
	spores_bank = maxi(0, spores_bank + amount)
	write_save()
	save_changed.emit()


func reset_bank_spores() -> void:
	spores_bank = 0
	write_save()
	save_changed.emit()


func set_volumes(bgm: float, sfx: float) -> void:
	bgm_vol = clampf(bgm, 0.0, 1.0)
	sfx_vol = clampf(sfx, 0.0, 1.0)
	write_save()


func get_level(branch: String) -> int:
	match branch:
		"light":
			return light_lv
		"step":
			return step_lv
		"root":
			return root_lv
	return 0


func next_cost(branch: String) -> int:
	var lv := get_level(branch)
	if lv < 0 or lv >= UPGRADE_COSTS.size():
		return -1
	return UPGRADE_COSTS[lv]


func buy_upgrade(branch: String) -> bool:
	var cost := next_cost(branch)
	if cost < 0 or spores_bank < cost:
		return false
	spores_bank -= cost
	match branch:
		"light":
			light_lv += 1
		"step":
			step_lv += 1
		"root":
			root_lv += 1
		_:
			return false
	write_save()
	save_changed.emit()
	return true


func unlock_relic(rid: String) -> void:
	if rid.is_empty() or unlocked_relics.has(rid):
		return
	unlocked_relics.append(rid)
	write_save()
	save_changed.emit()


func unlock_enemy(kind: String) -> void:
	if kind.is_empty() or unlocked_enemies.has(kind):
		return
	unlocked_enemies.append(kind)
	write_save()
	save_changed.emit()

func mark_comic_seen(cid: String) -> void:
	if cid.is_empty() or seen_comics.has(cid):
		return
	seen_comics.append(cid)
	write_save()
	save_changed.emit()


const MERCHANT_BASE_RELICS := [
	"dewdrop", "twin_leaf", "gold_prism", "dandelion",
	"bellflower", "aqua_bubble", "bark", "fluorite",
	"thorn_briar", "void_spores", "void_echo", "void_siphon",
]
const MERCHANT_RELIC_COST := 140
const MERCHANT_REROLL_COST := 15
const MERCHANT_INTEL_COST := 300
const MERCHANT_SUPPLY_COSTS := {
	"potion": 40,
	"spores": 45,
	"reroll": 55,
	"shield": 40,
}


func merchant_discount() -> float:
	return 0.85 if light_lv >= 4 else 1.0


func merchant_price(base_cost: int) -> int:
	return maxi(1, int(round(float(base_cost) * merchant_discount())))


func ensure_merchant_stock(force_reroll: bool = false) -> void:
	if not force_reroll and not merchant_stock.is_empty():
		return
	var pool: Array[String] = []
	for rid in unlocked_relics:
		if MERCHANT_BASE_RELICS.has(rid):
			pool.append(rid)
	# 若存档尚未解锁任何基础遗物，保底从全基础池随机展示，避免货架空白
	if pool.is_empty():
		for rid in MERCHANT_BASE_RELICS:
			pool.append(rid)
	pool.shuffle()
	merchant_stock.clear()
	for i in mini(3, pool.size()):
		merchant_stock.append(pool[i])
	write_save()


func reroll_merchant_stock() -> bool:
	var cost := merchant_price(MERCHANT_REROLL_COST)
	if spores_bank < cost:
		return false
	spores_bank -= cost
	ensure_merchant_stock(true)
	save_changed.emit()
	return true


func merchant_relic_refund() -> int:
	if merchant_relic.is_empty():
		return 0
	return int(merchant_paid.get("relic", merchant_price(MERCHANT_RELIC_COST)))


func toggle_merchant_relic(rid: String) -> bool:
	var old_refund := merchant_relic_refund()
	if merchant_relic == rid:
		spores_bank += old_refund
		merchant_relic = ""
		merchant_paid.erase("relic")
		write_save()
		save_changed.emit()
		return true
	var cost := merchant_price(MERCHANT_RELIC_COST)
	if spores_bank + old_refund < cost:
		return false
	spores_bank = spores_bank + old_refund - cost
	merchant_relic = rid
	merchant_paid["relic"] = cost
	write_save()
	save_changed.emit()
	return true


func toggle_merchant_supply(sid: String) -> bool:
	if not MERCHANT_SUPPLY_COSTS.has(sid):
		return false
	var pkey := "sup_" + sid
	if merchant_supplies.has(sid):
		var refund := int(merchant_paid.get(pkey, merchant_price(int(MERCHANT_SUPPLY_COSTS[sid]))))
		spores_bank += refund
		merchant_supplies.erase(sid)
		merchant_paid.erase(pkey)
		write_save()
		save_changed.emit()
		return true
	if merchant_supplies.size() >= 2:
		return false
	var cost := merchant_price(int(MERCHANT_SUPPLY_COSTS[sid]))
	if spores_bank < cost:
		return false
	spores_bank -= cost
	merchant_supplies.append(sid)
	merchant_paid[pkey] = cost
	write_save()
	save_changed.emit()
	return true


func toggle_merchant_intel() -> bool:
	if merchant_intel:
		var refund := int(merchant_paid.get("intel", merchant_price(MERCHANT_INTEL_COST)))
		spores_bank += refund
		merchant_intel = false
		merchant_paid.erase("intel")
		write_save()
		save_changed.emit()
		return true
	var cost := merchant_price(MERCHANT_INTEL_COST)
	if spores_bank < cost:
		return false
	spores_bank -= cost
	merchant_intel = true
	merchant_paid["intel"] = cost
	write_save()
	save_changed.emit()
	return true


func has_merchant_loadout() -> bool:
	return not merchant_relic.is_empty() or not merchant_supplies.is_empty() or merchant_intel


func consume_merchant_loadout() -> void:
	merchant_relic = ""
	merchant_supplies.clear()
	merchant_intel = false
	merchant_paid.clear()
	ensure_merchant_stock(true)
	save_changed.emit()


const OATH_DEFS := [
	{
		"id": "oath_hp",
		"name": "荆棘之潮",
		"max_lv": 2,
		"desc": ["常规", "敌人生命 +20%", "敌人生命 +40%"],
		"spore_bonus": [0.0, 0.15, 0.35],
	},
	{
		"id": "oath_spd",
		"name": "疾影追猎",
		"max_lv": 2,
		"desc": ["常规", "敌人移速 +15%", "敌人移速 +30%"],
		"spore_bonus": [0.0, 0.15, 0.30],
	},
	{
		"id": "oath_no_potion",
		"name": "孤影无露",
		"max_lv": 1,
		"desc": ["常规", "开局无药水且跨层不自动补药"],
		"spore_bonus": [0.0, 0.25],
	},
	{
		"id": "oath_price",
		"name": "枯竭商路",
		"max_lv": 1,
		"desc": ["常规", "局内商人商品价格 +30%"],
		"spore_bonus": [0.0, 0.20],
	},
	{
		"id": "oath_boss",
		"name": "深渊低语",
		"max_lv": 1,
		"desc": ["常规", "各层守卫生命额外 +25%"],
		"spore_bonus": [0.0, 0.30],
	},
]


func get_oath_lv(oid: String) -> int:
	return maxi(0, int(shrine_oaths.get(oid, 0)))


func cycle_oath(oid: String) -> void:
	for od in OATH_DEFS:
		if str(od["id"]) == oid:
			var ml := int(od["max_lv"])
			var cur := get_oath_lv(oid)
			var nxt := (cur + 1) % (ml + 1)
			if nxt == 0:
				shrine_oaths.erase(oid)
			else:
				shrine_oaths[oid] = nxt
			write_save()
			save_changed.emit()
			return


func clear_oaths() -> void:
	if shrine_oaths.is_empty():
		return
	shrine_oaths.clear()
	write_save()
	save_changed.emit()


func total_oath_level() -> int:
	var total := 0
	for od in OATH_DEFS:
		total += get_oath_lv(str(od["id"]))
	return total


func oath_spore_mult() -> float:
	var bonus := 0.0
	for od in OATH_DEFS:
		var lv := mini(get_oath_lv(str(od["id"])), int(od["max_lv"]))
		bonus += float(od["spore_bonus"][lv])
	return 1.0 + bonus


func record_oath_clear(lv: int) -> void:
	if lv > max_oath_clear:
		max_oath_clear = lv
		write_save()
		save_changed.emit()


func cycle_bow_stance() -> void:
	var order := RunState.RelicDB.BOW_STANCES.keys()
	bow_stance = order[(order.find(bow_stance) + 1) % order.size()]
	RunState.bow_stance = bow_stance
	write_save()
	save_changed.emit()


func cycle_wand_stance() -> void:
	var order := RunState.RelicDB.WAND_STANCES.keys()
	wand_stance = order[(order.find(wand_stance) + 1) % order.size()]
	RunState.wand_stance = wand_stance
	write_save()
	save_changed.emit()


func cycle_blade_stance() -> String:
	var order := ["default", "iai_sheath", "crescent_edge"]
	var idx := order.find(blade_stance)
	blade_stance = order[(idx + 1) % order.size()]
	RunState.blade_stance = blade_stance
	write_save()
	save_changed.emit()
	return blade_stance
