extends RefCounted
class_name RelicDB
## 6 个核心遗物定义与抽取（v0.1 垂直切片）。

const RELICS := {
	"dewdrop": {
		"name": "露珠",
		"tag": "光",
		"desc": "光弹伤害 +2",
		"icon": "res://assets/smoke/gemini/icons/icon_droplet.png",
	},
	"twin_leaf": {
		"name": "双叶",
		"tag": "光",
		"desc": "每次多射 1 发光弹，单发伤害 -2",
		"icon": "res://assets/smoke/gemini/icons/icon_leaf.png",
	},
	"dandelion": {
		"name": "蒲公英",
		"tag": "步",
		"desc": "冲刺冷却 -30%",
		"icon": "res://assets/smoke/gemini/icons/icon_dandelion.png",
	},
	"bellflower": {
		"name": "风铃草",
		"tag": "步",
		"desc": "移速 +15%，冲刺无敌 +0.1s",
		"icon": "res://assets/smoke/gemini/icons/icon_bellflower.png",
	},
	"bark": {
		"name": "树皮",
		"tag": "根",
		"desc": "最大生命 +2，清第3个战斗房回1血",
		"icon": "res://assets/smoke/gemini/icons/icon_bark.png",
	},
	"fluorite": {
		"name": "萤石",
		"tag": "根",
		"desc": "孢子吸附范围翻倍，护盾 +1",
		"icon": "res://assets/smoke/gemini/icons/icon_fluorite.png",
	},
}


static func load_icon(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res:
			return res
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img:
		return ImageTexture.create_from_image(img)
	return null


static func pick_three(owned: Array[String], rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array[String] = []
	for key in RELICS.keys():
		if not owned.has(key):
			pool.append(key)
	if pool.is_empty():
		for key in RELICS.keys():
			pool.append(str(key))
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, mini(3, pool.size()))
