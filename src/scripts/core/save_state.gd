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
