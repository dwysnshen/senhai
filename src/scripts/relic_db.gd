extends RefCounted
class_name RelicDB
## 法器、4 大派系遗物、同色共鸣与双修融合技定义（A+B 融合 BD 系统 v0.1）。

const WEAPONS := {
	"dew_wand": {
		"name": "晨露短杖",
		"role": "均衡连射",
		"desc": "左键：轻快光弹连射（4.4发/秒）\n右键：扇形 5 枚光羽爆发（CD 3.0s）",
		"damage": 10,
		"fire_rate": 4.4,
		"speed": 520.0,
		"pierce": 0,
		"homing": 0.0,
		"knockback": 1.0,
		"skill_cd": 3.0,
		"color": Color(0.50, 0.90, 0.88),
		"radius": 5.6,
	},
	"tree_cannon": {
		"name": "古树重炮",
		"role": "贯穿重击",
		"desc": "左键：穿透 2 怪的重击光弹（2.4发/秒）\n右键：发射高伤贯穿光炮（CD 4.2s）",
		"damage": 18,
		"fire_rate": 2.4,
		"speed": 460.0,
		"pierce": 2,
		"homing": 0.0,
		"knockback": 1.85,
		"skill_cd": 4.2,
		"color": Color(0.95, 0.75, 0.34),
		"radius": 8.4,
	},
	"azure_bell": {
		"name": "幽蓝铃铛",
		"role": "追踪护体",
		"desc": "左键：微追踪浮游光蝶（3.8发/秒）\n右键：召唤 3 枚护体星环撞怪消弹（CD 4.5s）",
		"damage": 9,
		"fire_rate": 3.8,
		"speed": 430.0,
		"pierce": 0,
		"homing": 3.6,
		"knockback": 0.85,
		"skill_cd": 4.5,
		"color": Color(0.54, 0.78, 0.98),
		"radius": 6.0,
	},
	"forest_blade": {
		"name": "森海光刃",
		"role": "近战横扫",
		"desc": "左键：弧形光刃近战横扫（可劈消弹幕）\n右键：突进旋风新月斩 + 穿透剑气（CD 3.2s）",
		"damage": 16,
		"fire_rate": 3.0,
		"speed": 560.0,
		"pierce": 2,
		"homing": 0.0,
		"knockback": 1.65,
		"skill_cd": 3.2,
		"color": Color(0.38, 0.96, 0.72),
		"radius": 10.0,
		"is_melee": true,
	},
}

const FACTIONS := {
	"gold": {"name": "辉光", "short": "金", "color": Color(0.96, 0.78, 0.30)},
	"aqua": {"name": "灵泉", "short": "青", "color": Color(0.36, 0.88, 0.92)},
	"thorn": {"name": "荆棘", "short": "绿", "color": Color(0.45, 0.90, 0.52)},
	"void": {"name": "秘影", "short": "紫", "color": Color(0.76, 0.52, 0.96)},
}

const RESONANCE_TIPS := {
	"gold": {
		2: "辉光2件共鸣：暴击率 +18%（1.6倍伤害）",
		4: "辉光4件共鸣：所有光弹可额外弹射墙壁 1 次",
	},
	"aqua": {
		2: "灵泉2件共鸣：专属技冷却 -20%，水泡带减速",
		4: "灵泉4件共鸣：冲刺额外生成 2 个连锁水泡",
	},
	"thorn": {
		2: "荆棘2件共鸣：满血清房额外 +2 孢子",
		4: "荆棘4件共鸣：进入战斗房自动获得 1 层护盾",
	},
	"void": {
		2: "秘影2件共鸣：蚀影爆裂伤害 +50% 并波及周围",
		4: "秘影4件共鸣：蚀影爆裂使敌人额外易伤 20%",
	},
}

const RELICS := {
	# ---- 辉光（金）：弹幕/暴击/分裂 ----
	"dewdrop": {
		"name": "辉光露珠",
		"faction": "gold",
		"tag": "辉光·金",
		"desc": "光弹基础伤害 +3，弹速微幅提升",
		"icon": "res://assets/smoke/gemini/icons/icon_droplet.png",
		"is_duo": false,
	},
	"twin_leaf": {
		"name": "双生金叶",
		"faction": "gold",
		"tag": "辉光·金",
		"desc": "每次多射 1 发光弹，单发伤害 -1",
		"icon": "res://assets/smoke/gemini/icons/icon_leaf.png",
		"is_duo": false,
	},
	"gold_prism": {
		"name": "折光棱晶",
		"faction": "gold",
		"tag": "辉光·金",
		"desc": "光弹命中后向两侧分裂 2 枚小光刺（45%伤害）",
		"icon": "res://assets/smoke/gemini/icons/icon_fluorite.png",
		"is_duo": false,
	},
	# ---- 灵泉（青）：机动/水泡/冷却 ----
	"dandelion": {
		"name": "灵泉蒲公英",
		"faction": "aqua",
		"tag": "灵泉·青",
		"desc": "冲刺冷却 -28%，冲刺后短时移速更快",
		"icon": "res://assets/smoke/gemini/icons/icon_dandelion.png",
		"is_duo": false,
	},
	"bellflower": {
		"name": "风铃水泽",
		"faction": "aqua",
		"tag": "灵泉·青",
		"desc": "移速 +15%，冲刺无敌帧 +0.12s",
		"icon": "res://assets/smoke/gemini/icons/icon_bellflower.png",
		"is_duo": false,
	},
	"aqua_bubble": {
		"name": "浮光水泡",
		"faction": "aqua",
		"tag": "灵泉·青",
		"desc": "冲刺留下水泡（1秒后或被光弹穿过时爆裂）",
		"icon": "res://assets/smoke/gemini/icons/icon_droplet.png",
		"is_duo": false,
	},
	# ---- 荆棘（绿）：生存/护盾/反击 ----
	"bark": {
		"name": "森海古皮",
		"faction": "thorn",
		"tag": "荆棘·绿",
		"desc": "最大生命 +2，每清 3 个战斗房回 1 血",
		"icon": "res://assets/smoke/gemini/icons/icon_bark.png",
		"is_duo": false,
	},
	"fluorite": {
		"name": "萤石护心",
		"faction": "thorn",
		"tag": "荆棘·绿",
		"desc": "孢子吸附范围翻倍，护盾 +1",
		"icon": "res://assets/smoke/gemini/icons/icon_fluorite.png",
		"is_duo": false,
	},
	"thorn_briar": {
		"name": "反击荆棘",
		"faction": "thorn",
		"tag": "荆棘·绿",
		"desc": "受伤或擦弹冲刺时，向四周射出 8 枚荆棘刺",
		"icon": "res://assets/smoke/gemini/icons/icon_leaf.png",
		"is_duo": false,
	},
	# ---- 秘影（紫）：蚀影/连爆/汲取 ----
	"void_spores": {
		"name": "蚀影孢子",
		"faction": "void",
		"tag": "秘影·紫",
		"desc": "命中叠加蚀影标记，满 3 层触发 14 伤害爆裂",
		"icon": "res://assets/smoke/gemini/icons/icon_dandelion.png",
		"is_duo": false,
	},
	"void_echo": {
		"name": "幽影回响",
		"faction": "void",
		"tag": "秘影·紫",
		"desc": "击败敌人时在原地产生暗影冲击波（12 伤害）",
		"icon": "res://assets/smoke/gemini/icons/icon_bellflower.png",
		"is_duo": false,
	},
	"void_siphon": {
		"name": "夜露汲取",
		"faction": "void",
		"tag": "秘影·紫",
		"desc": "专属技冷却 -25%，每房首击中敌人回 1 护盾",
		"icon": "res://assets/smoke/gemini/icons/icon_bark.png",
		"is_duo": false,
	},
}

const DUOS := {
	"duo_prism_bubble": {
		"name": "双修·折射棱镜泡",
		"req": ["gold", "aqua"],
		"tag": "双修融合 · 辉光×灵泉",
		"desc": "光弹穿过水泡直接引爆，并向四周溅射 4 枚追踪水针",
		"icon": "res://assets/smoke/gemini/icons/icon_fluorite.png",
		"is_duo": true,
	},
	"duo_thorn_void": {
		"name": "双修·穿刺毒蔓",
		"req": ["thorn", "void"],
		"tag": "双修融合 · 荆棘×秘影",
		"desc": "反击荆棘刺附带 2 层蚀影，蚀影爆裂范围扩大 50%",
		"icon": "res://assets/smoke/gemini/icons/icon_leaf.png",
		"is_duo": true,
	},
	"duo_gold_void": {
		"name": "双修·星蚀射线",
		"req": ["gold", "void"],
		"tag": "双修融合 · 辉光×秘影",
		"desc": "触发蚀影爆裂时额外向附近敌人射出 3 枚追踪光弹",
		"icon": "res://assets/smoke/gemini/icons/icon_droplet.png",
		"is_duo": true,
	},
	"duo_aqua_thorn": {
		"name": "双修·甘霖护盾",
		"req": ["aqua", "thorn"],
		"tag": "双修融合 · 灵泉×荆棘",
		"desc": "水泡爆裂范围 +40%，命中敌人有 35% 概率刷新 1 点护盾",
		"icon": "res://assets/smoke/gemini/icons/icon_bellflower.png",
		"is_duo": true,
	},
}


static func get_item(rid: String) -> Dictionary:
	if RELICS.has(rid):
		return RELICS[rid]
	if DUOS.has(rid):
		return DUOS[rid]
	return {}


static func load_icon(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img:
		return ImageTexture.create_from_image(img)
	return null


static func eligible_duos(owned: Array[String], faction_counts: Dictionary) -> Array[String]:
	var res: Array[String] = []
	for key in DUOS.keys():
		if owned.has(key):
			continue
		var req: Array = DUOS[key]["req"]
		if int(faction_counts.get(req[0], 0)) >= 2 and int(faction_counts.get(req[1], 0)) >= 2:
			res.append(str(key))
	return res


static func pick_starter_three(rng: RandomNumberGenerator) -> Array[String]:
	var f_keys: Array[String] = ["gold", "aqua", "thorn", "void"]
	for i in range(f_keys.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: String = f_keys[i]
		f_keys[i] = f_keys[j]
		f_keys[j] = tmp
	var core_by_faction := {
		"gold": "gold_prism",
		"aqua": "aqua_bubble",
		"thorn": "thorn_briar",
		"void": "void_spores",
	}
	var out: Array[String] = []
	for i in 3:
		out.append(core_by_faction[f_keys[i]])
	return out


static func pick_three(owned: Array[String], rng: RandomNumberGenerator, faction_bias := "", duo_candidates: Array[String] = []) -> Array[String]:
	var chosen: Array[String] = []

	# 若满足双修融合条件，高概率塞入 1 个双修融合技
	if not duo_candidates.is_empty() and rng.randf() < 0.75:
		var d_pick: String = duo_candidates[rng.randi() % duo_candidates.size()]
		chosen.append(d_pick)

	# 若有门池派系偏向，优先保底 1~2 个该派系遗物
	if not faction_bias.is_empty():
		var biased_pool: Array[String] = []
		for key in RELICS.keys():
			if not owned.has(key) and RELICS[key]["faction"] == faction_bias:
				biased_pool.append(str(key))
		_shuffle(biased_pool, rng)
		for k in biased_pool:
			if chosen.size() >= 2:
				break
			if not chosen.has(k):
				chosen.append(k)

	var pool: Array[String] = []
	for key in RELICS.keys():
		if not owned.has(key) and not chosen.has(key):
			pool.append(str(key))
	if pool.is_empty() and chosen.is_empty():
		for key in RELICS.keys():
			pool.append(str(key))
	_shuffle(pool, rng)

	for k in pool:
		if chosen.size() >= 3:
			break
		chosen.append(k)

	return chosen.slice(0, mini(3, chosen.size()))


static func _shuffle(arr: Array[String], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
