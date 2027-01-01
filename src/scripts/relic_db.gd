extends RefCounted
class_name RelicDB
## 法器、4 大派系遗物、同色共鸣与双修融合技定义（A+B 融合 BD 系统 v0.1）。

const WEAPONS := {
	"dew_wand": {
		"name": "晨露长杖",
		"role": "轻法走A",
		"desc": "左键：轻快光弹连射（攻击移速 75%）\n右键：扇形 5 枚光羽瞬发爆发（CD 3.0s）",
		"damage": 8,
		"fire_rate": 4.4,
		"speed": 550.0,
		"pierce": 0,
		"homing": 0.0,
		"knockback": 1.0,
		"skill_cd": 3.0,
		"color": Color(0.50, 0.90, 0.88),
		"radius": 5.6,
	},
	"forest_blade": {
		"name": "森海太刀",
		"role": "太刀居合",
		"desc": "左键：沉稳三段连斩（可边走位边劈消弹幕）\n右键：居合预备式 + 左键残影瞬斩（CD 3.2s）",
		"damage": 16,
		"fire_rate": 1.65,
		"speed": 600.0,
		"pierce": 2,
		"homing": 0.0,
		"knockback": 2.35,
		"skill_cd": 3.2,
		"color": Color(0.38, 0.96, 0.72),
		"radius": 10.0,
		"is_melee": true,
	},
	"forest_bow": {
		"name": "森林长弓",
		"role": "灵鹰契约",
		"desc": "左键射箭，与常驻灵鹰并肩作战。右键指挥灵鹰攻击指定区域。",
		"damage": 14,
		"fire_rate": 2.3,
		"speed": 780.0,
		"pierce": 3,
		"homing": 0.0,
		"knockback": 1.6,
		"skill_cd": 3.6,
		"color": Color(0.45, 0.92, 0.78),
		"radius": 6.4,
		"is_bow": true,
	},
}

const ORBIT_CONTACT_BONUS := 4
const WAND_STANCES := {
	"default": {"name": "晨露", "role": "走射", "desc": "左键光弹连射 · 右键扇形释放 5 枚光羽"},
	"rain": {"name": "星雨", "role": "散射", "desc": "左键三发散射，单弹伤害 45%，攻速降低 15% · 右键扇形释放 7 枚光羽"},
	"orbit": {"name": "灵环", "role": "控环", "desc": "灵球自动旋转，接触造成伤害。按住左键扩环，松开收环。右键在脚下展开固定星界，持续 3 秒。"},
}

const BOW_STANCES := {
	"falcon": {"name": "猎鹰", "role": "协战", "skill": "灵鹰旋舞", "cd": 5.0, "action": "按住连射", "desc": "按住左键连射，命中猎心印增伤并加快灵鹰追击。右键灵鹰旋舞，持续攻击指定区域。"},
	"tamer": {"name": "驭灵", "role": "召唤", "skill": "群星之令", "action": "按住引导集火", "desc": "灵鹰自主主攻。按住左键发射灵羽箭，指挥集火并提升鹰速。右键群星之令，连续俯冲三次。"},
	"default": {"name": "逐星", "role": "狙击", "skill": "鹰眼锁定", "action": "蓄满金光时松弦", "desc": "左键蓄力，金光时松弦触发完美射击。满蓄箭重创灵鹰标出的弱点。右键鹰眼锁定，标记区域并加快蓄力。"},
}

const BLADE_STANCES := {
	"default": {
		"name": "苍月",
		"role": "均衡",
		"desc": "原版森海太刀手感，攻守均衡",
	},
	"iai_sheath": {
		"name": "影鞘",
		"role": "居合核心",
		"desc": "居合斩每命中 1 名敌人返还 12% 右键冷却（单次上限 36%）",
	},
	"crescent_edge": {
		"name": "裂月",
		"role": "剑气核心",
		"desc": "太刀月牙剑气穿透 +1、速度/距离 +20%",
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
		2: "辉光2件共鸣：暴击率 +20%（1.75倍伤害）",
		4: "辉光4件共鸣：主弹道可弹射 1 次，太刀强化斩击，灵环追加追踪弹",
	},
	"aqua": {
		2: "灵泉2件共鸣：专属技冷却 -22%，水泡带减速",
		4: "灵泉4件共鸣：冲刺额外生成 2 个连锁水泡",
	},
	"thorn": {
		2: "荆棘2件共鸣：满血清房额外 +3 孢子",
		4: "荆棘4件共鸣：进入战斗房时若无护盾则获得 1 层护盾",
	},
	"void": {
		2: "秘影2件共鸣：蚀影爆裂伤害 +50% 并波及周围",
		4: "秘影4件共鸣：蚀影爆裂使敌人额外易伤 25%",
	},
}

const RARITIES := {
	"common": {"name": "普通", "color": Color(0.78, 0.84, 0.88), "weight": 100},
	"rare":   {"name": "稀有", "color": Color(0.43, 0.78, 1.00), "weight": 55},
	"epic":   {"name": "史诗", "color": Color(0.78, 0.57, 1.00), "weight": 28},
	"duo":    {"name": "双修", "color": Color(0.96, 0.77, 0.33), "weight": 0},
}

const RELICS := {
	# ---- 辉光（金）：弹幕/暴击/分裂 ----
	"dewdrop": {
		"name": "辉光露珠",
		"faction": "gold",
		"tag": "辉光·金",
		"desc": "全武器伤害 +18%，弹速/太刀挥砍距离 +12%",
		"icon": "res://assets/smoke/gemini/icons/relic_dewdrop.png",
		"rarity": "common",
		"is_duo": false,
	},
	"twin_leaf": {
		"name": "双生金叶",
		"faction": "gold",
		"tag": "辉光·金",
		"desc": "普攻额外 1 弹（太刀剑气、灵环球、灵鹰羽刃），伤害 -12%",
		"icon": "res://assets/smoke/gemini/icons/relic_twin_leaf.png",
		"rarity": "epic",
		"is_duo": false,
	},
	"gold_prism": {
		"name": "折光棱晶",
		"faction": "gold",
		"tag": "辉光·金",
		"desc": "命中敌人后向两侧分裂 2 枚小光刺（45%伤害）",
		"icon": "res://assets/smoke/gemini/icons/relic_gold_prism.png",
		"rarity": "rare",
		"is_duo": false,
	},
	"sun_ember": {
		"name": "晨曦火种",
		"faction": "gold",
		"tag": "辉光·金",
		"desc": "普攻伤害 +4，暴击率 +12%",
		"icon": "res://assets/smoke/gemini/icons/relic_dewdrop.png",
		"rarity": "common",
		"is_duo": false,
	},
	"amber_lens": {
		"name": "琥珀目镜",
		"faction": "gold",
		"tag": "辉光·金",
		"desc": "攻击速度 +16%，全武器伤害 +10%",
		"icon": "res://assets/smoke/gemini/icons/relic_twin_leaf.png",
		"rarity": "rare",
		"is_duo": false,
	},
	# ---- 灵泉（青）：机动/水泡/冷却 ----
	"dandelion": {
		"name": "灵泉蒲公英",
		"faction": "aqua",
		"tag": "灵泉·青",
		"desc": "冲刺冷却 -28%，冲刺后短时移速更快",
		"icon": "res://assets/smoke/gemini/icons/relic_dandelion.png",
		"rarity": "common",
		"is_duo": false,
	},
	"bellflower": {
		"name": "风铃水泽",
		"faction": "aqua",
		"tag": "灵泉·青",
		"desc": "移速 +15%，冲刺无敌帧 +0.12s",
		"icon": "res://assets/smoke/gemini/icons/relic_bellflower.png",
		"rarity": "rare",
		"is_duo": false,
	},
	"aqua_bubble": {
		"name": "浮光水泡",
		"faction": "aqua",
		"tag": "灵泉·青",
		"desc": "冲刺留下水泡（1秒后或被光弹穿过时爆裂）",
		"icon": "res://assets/smoke/gemini/icons/relic_aqua_bubble.png",
		"rarity": "epic",
		"is_duo": false,
	},
	"spring_feather": {
		"name": "溪羽疾靴",
		"faction": "aqua",
		"tag": "灵泉·青",
		"desc": "移速 +12%，冲刺冷却 -15%，拾取范围 +35%",
		"icon": "res://assets/smoke/gemini/icons/relic_dandelion.png",
		"rarity": "common",
		"is_duo": false,
	},
	"tide_hourglass": {
		"name": "潮汐沙漏",
		"faction": "aqua",
		"tag": "灵泉·青",
		"desc": "专属技冷却 -22%，攻击速度 +10%",
		"icon": "res://assets/smoke/gemini/icons/relic_bellflower.png",
		"rarity": "rare",
		"is_duo": false,
	},
	# ---- 荆棘（绿）：生存/护盾/反击 ----
	"bark": {
		"name": "森海古皮",
		"faction": "thorn",
		"tag": "荆棘·绿",
		"desc": "最大生命 +2，每清 3 个战斗房回 1 血",
		"icon": "res://assets/smoke/gemini/icons/relic_bark.png",
		"rarity": "common",
		"is_duo": false,
	},
	"fluorite": {
		"name": "萤石护心",
		"faction": "thorn",
		"tag": "荆棘·绿",
		"desc": "战斗获取孢子 +25%，获取时立即 +2 护盾",
		"icon": "res://assets/smoke/gemini/icons/relic_fluorite.png",
		"rarity": "rare",
		"is_duo": false,
	},
	"thorn_briar": {
		"name": "反击荆棘",
		"faction": "thorn",
		"tag": "荆棘·绿",
		"desc": "受击（含护盾抵挡）或擦弹冲刺时，向四周射出 8 枚荆棘刺",
		"icon": "res://assets/smoke/gemini/icons/relic_thorn_briar.png",
		"rarity": "rare",
		"is_duo": false,
	},
	"moss_buckle": {
		"name": "苔纹圆扣",
		"faction": "thorn",
		"tag": "荆棘·绿",
		"desc": "最大生命 +1，获得时 +2 护盾，每清 2 房 +1 护盾",
		"icon": "res://assets/smoke/gemini/icons/relic_fluorite.png",
		"rarity": "common",
		"is_duo": false,
	},
	"thorn_crown": {
		"name": "荣枯木冠",
		"faction": "thorn",
		"tag": "荆棘·绿",
		"desc": "最大生命 +2，全武器伤害 +15%",
		"icon": "res://assets/smoke/gemini/icons/relic_bark.png",
		"rarity": "epic",
		"is_duo": false,
	},
	# ---- 秘影（紫）：蚀影/连爆/汲取 ----
	"void_spores": {
		"name": "蚀影孢子",
		"faction": "void",
		"tag": "秘影·紫",
		"desc": "命中叠加蚀影标记，满 3 层触发成长型暗影爆裂",
		"icon": "res://assets/smoke/gemini/icons/relic_void_spores.png",
		"rarity": "common",
		"is_duo": false,
	},
	"void_echo": {
		"name": "幽影回响",
		"faction": "void",
		"tag": "秘影·紫",
		"desc": "击败敌人时在原地产生成长型暗影冲击波",
		"icon": "res://assets/smoke/gemini/icons/relic_void_echo.png",
		"rarity": "rare",
		"is_duo": false,
	},
	"void_siphon": {
		"name": "夜露汲取",
		"faction": "void",
		"tag": "秘影·紫",
		"desc": "专属技冷却 -25%，每个战斗房首次造成伤害回 1 护盾",
		"icon": "res://assets/smoke/gemini/icons/relic_void_siphon.png",
		"rarity": "epic",
		"is_duo": false,
	},
	"night_lantern": {
		"name": "残夜提灯",
		"faction": "void",
		"tag": "秘影·紫",
		"desc": "暴击率 +15%，战斗获取孢子 +30%",
		"icon": "res://assets/smoke/gemini/icons/relic_void_echo.png",
		"rarity": "rare",
		"is_duo": false,
	},
	"shadow_quill": {
		"name": "鸦羽墨锋",
		"faction": "void",
		"tag": "秘影·紫",
		"desc": "普攻伤害 +3，专属技冷却 -18%，移速 +8%",
		"icon": "res://assets/smoke/gemini/icons/relic_void_spores.png",
		"rarity": "common",
		"is_duo": false,
	},
}

const DUOS := {
	"duo_prism_bubble": {
		"name": "双修·折射棱镜泡",
		"req": ["gold", "aqua"],
		"tag": "双修融合 · 辉光×灵泉",
		"desc": "光弹穿过水泡直接引爆，并向四周溅射 4 枚追踪水针",
		"icon": "res://assets/smoke/gemini/icons/relic_duo_prism_bubble.png",
		"rarity": "duo",
		"is_duo": true,
	},
	"duo_thorn_void": {
		"name": "双修·穿刺毒蔓",
		"req": ["thorn", "void"],
		"tag": "双修融合 · 荆棘×秘影",
		"desc": "反击荆棘刺附带 2 层蚀影，蚀影爆裂范围扩大 50%",
		"icon": "res://assets/smoke/gemini/icons/relic_duo_thorn_void.png",
		"rarity": "duo",
		"is_duo": true,
	},
	"duo_gold_void": {
		"name": "双修·星蚀射线",
		"req": ["gold", "void"],
		"tag": "双修融合 · 辉光×秘影",
		"desc": "触发蚀影爆裂时额外向附近敌人射出 3 枚追踪光弹",
		"icon": "res://assets/smoke/gemini/icons/relic_duo_gold_void.png",
		"rarity": "duo",
		"is_duo": true,
	},
	"duo_aqua_thorn": {
		"name": "双修·甘霖护盾",
		"req": ["aqua", "thorn"],
		"tag": "双修融合 · 灵泉×荆棘",
		"desc": "水泡爆裂范围 +40%，命中敌人有 35% 概率刷新 1 点护盾",
		"icon": "res://assets/smoke/gemini/icons/relic_duo_aqua_thorn.png",
		"rarity": "duo",
		"is_duo": true,
	},
	"duo_gold_thorn": {
		"name": "双修·炽棘圣盾",
		"req": ["gold", "thorn"],
		"tag": "双修融合 · 辉光×荆棘",
		"desc": "全武器伤害 +22%，暴击率 +15%，每清 2 房回 1 血并 +1 护盾",
		"icon": "res://assets/smoke/gemini/icons/relic_duo_gold_void.png",
		"rarity": "duo",
		"is_duo": true,
	},
	"duo_aqua_void": {
		"name": "双修·幽潮幻步",
		"req": ["aqua", "void"],
		"tag": "双修融合 · 灵泉×秘影",
		"desc": "冲刺冷却 -25%，专属技冷却 -20%，移速 +12%，无敌帧 +0.10s",
		"icon": "res://assets/smoke/gemini/icons/relic_duo_prism_bubble.png",
		"rarity": "duo",
		"is_duo": true,
	},
}



const WEAPON_ASPECTS := {
	"blade_double_iai": {
		"name": "残心二连居合",
		"weapon": "forest_blade",
		"tag": "灵锻机制 · 森海太刀",
		"desc": "居合斩落地后 1.2s 内再按右键可零冷却追加二段折返居合（75% 伤害）",
		"icon": "res://assets/smoke/weapons/weapon_forest_blade.png",
		"is_aspect": true,
	},
	"blade_all_crescent": {
		"name": "全段剑气化",
		"weapon": "forest_blade",
		"tag": "灵锻机制 · 森海太刀",
		"desc": "普攻三段每一刀都必发一道穿透月牙剑气，可联动多重投射与暴击",
		"icon": "res://assets/smoke/weapons/weapon_forest_blade.png",
		"is_aspect": true,
	},
	"blade_parry_iai": {
		"name": "见切流光",
		"weapon": "forest_blade",
		"tag": "灵锻机制 · 森海太刀",
		"desc": "右键居合架势期间格挡弹幕会震碎弹幕、返还 80% 冷却并使下记居合必暴击",
		"icon": "res://assets/smoke/weapons/weapon_forest_blade.png",
		"is_aspect": true,
	},
	"blade_iai_mark": {
		"name": "瞬影破绽",
		"weapon": "forest_blade",
		"tag": "灵锻机制 · 森海太刀",
		"desc": "居合斩命中后，3s 内下一记普攻伤害 +45% 且必定暴击（联动影鞘/二连）",
		"icon": "res://assets/smoke/weapons/weapon_forest_blade.png",
		"is_aspect": true,
	},
	"blade_cross_wave": {
		"name": "十字裂月",
		"weapon": "forest_blade",
		"tag": "灵锻机制 · 森海太刀",
		"desc": "普攻第 3 段额外向左右 ±28° 射出 2 道月牙剑气（65% 伤害，联动裂月）",
		"icon": "res://assets/smoke/weapons/weapon_forest_blade.png",
		"is_aspect": true,
	},
	"blade_swift_edge": {
		"name": "疾刃流云",
		"weapon": "forest_blade",
		"tag": "灵锻机制 · 森海太刀",
		"desc": "太刀攻速 +20%、挥砍范围 +18%，每次出刀微调缩短右键冷却 0.15s",
		"icon": "res://assets/smoke/weapons/weapon_forest_blade.png",
		"is_aspect": true,
	},
	"wand_split_homing": {
		"name": "露珠分裂追踪",
		"weapon": "dew_wand",
		"tag": "灵锻机制 · 晨露长杖",
		"desc": "光弹命中后分裂为 2 枚自动追踪附近敌人的小露珠（55% 伤害）",
		"icon": "res://assets/smoke/weapons/weapon_dew_wand.png",
		"is_aspect": true,
	},
	"wand_overdrive": {
		"name": "连射蓄压",
		"weapon": "dew_wand",
		"tag": "灵锻机制 · 晨露长杖",
		"desc": "普攻光弹每次命中敌人攻速 +7%，最多 10 层。连续 1.2 秒未命中清空层数。",
		"icon": "res://assets/smoke/weapons/weapon_dew_wand.png",
		"is_aspect": true,
	},
	"wand_orbit_feathers": {
		"name": "光羽护体",
		"weapon": "dew_wand",
		"tag": "灵锻机制 · 晨露长杖",
		"desc": "右键技能冷却 -25%，并额外召唤 3 枚环绕光球自动消弹与撞伤敌人",
		"icon": "res://assets/smoke/weapons/weapon_dew_wand.png",
		"is_aspect": true,
	},
	"wand_echo": {
		"name": "星辉回响", "weapon": "dew_wand", "is_aspect": true,
		"tag": "灵锻机制 · 晨露长杖",
		"desc": "每普攻 8 次，向瞄准方向额外释放 5 枚光羽，造成技能光羽 60% 的伤害。",
		"icon": "res://assets/smoke/weapons/weapon_dew_wand.png",
	},
	"wand_return": {
		"name": "潮汐回流", "weapon": "dew_wand", "is_aspect": true,
		"tag": "灵锻机制 · 晨露长杖",
		"desc": "普攻光弹命中或飞至尽头后返回希露，回程穿过敌人造成 65% 伤害，不再分裂。",
		"icon": "res://assets/smoke/weapons/weapon_dew_wand.png",
	},
	"wand_tracks": {
		"name": "万象星轨", "weapon": "dew_wand", "is_aspect": true,
		"tag": "灵锻机制 · 晨露长杖",
		"desc": "右键光羽先环绕自身 1.5 秒，撞伤敌人，随后自动追踪附近敌人。",
		"icon": "res://assets/smoke/weapons/weapon_dew_wand.png",
	},
	"bow_rapid_volley": {
		"name": "疾风连珠", "weapon": "forest_bow", "is_aspect": true,
		"tag": "灵锻机制 · 森林长弓",
		"desc": "按住左键自动散射三箭。逐星每四轮完美射击，猎鹰与驭灵加快灵鹰追击。",
		"icon": "res://assets/smoke/weapons/weapon_forest_bow.png",
	},
	"bow_star_pierce": {
		"name": "贯星重矢", "weapon": "forest_bow", "is_aspect": true,
		"tag": "灵锻机制 · 森林长弓",
		"desc": "蓄力缩短 20%，贯星箭伤害 +45%、无限贯穿，命中印记引发冲击。连珠每轮强化一箭。",
		"icon": "res://assets/smoke/weapons/weapon_forest_bow.png",
	},
	"bow_hunt": {
		"name": "狩猎共鸣", "weapon": "forest_bow", "is_aspect": true,
		"tag": "灵锻机制 · 森林长弓",
		"desc": "人鹰交替命中同一敌人，集满三片羽毛，自动发动追踪穿心箭与灵鹰俯冲。",
		"icon": "res://assets/smoke/weapons/weapon_forest_bow.png",
	},
	"bow_rain": {
		"name": "苍羽风暴", "weapon": "forest_bow", "is_aspect": true,
		"tag": "灵锻机制 · 森林长弓",
		"desc": "人鹰命中召唤持续 1.5 秒的羽刃风暴，每 0.3 秒造成范围伤害。冷却 2.5 秒。",
		"icon": "res://assets/smoke/weapons/weapon_forest_bow.png",
	},
	"bow_twin": {
		"name": "双生灵契", "weapon": "forest_bow", "is_aspect": true,
		"tag": "灵锻机制 · 森林长弓",
		"desc": "召唤月白灵鹰，远程发射追踪羽刃，优先分攻并响应指挥。伤害为主鹰的 60%。",
		"icon": "res://assets/smoke/weapons/weapon_forest_bow.png",
	},
	"bow_awaken": {
		"name": "翠羽觉醒", "weapon": "forest_bow", "is_aspect": true,
		"tag": "灵锻机制 · 森林长弓",
		"desc": "命中与击杀积累共鸣。满槽觉醒 6 秒，灵鹰攻速 +60%，追加两枚追踪羽刃，移速 +10%。",
		"icon": "res://assets/smoke/weapons/weapon_forest_bow.png",
	},
}

# 架势改变攻击方式时，在选卡现场说明本局实际效果。
const BOW_DESCRIPTIONS := {
	"twin_leaf": "每轮多射一箭，灵鹰普攻追加一枚 40% 羽刃。伤害 -12%。",
	"gold_prism": "箭矢、主鹰俯冲和月白鹰普攻命中后分裂两枚 45% 光刺。",
	"aqua_bubble": "冲刺留下水泡。箭矢、羽刃和右键指挥的灵鹰可提前引爆。",
	"amber_lens": "人鹰攻速 +16%，全武器伤害 +10%。",
	"tide_hourglass": "指挥技能冷却 -22%，人鹰攻速 +10%。",
}
const BOW_ASPECT_TIPS := {
	"default": {
		"bow_star_pierce": "蓄力缩短 20%，贯星箭伤害 +45%、无限贯穿。命中弱点引发冲击，完美射击扩大范围。",
		"bow_rapid_volley": "取消蓄力，按住连射三箭，每四轮完美射击。搭配贯星时每轮强化一箭。",
		"bow_hunt": "人鹰交替命中集满三羽，穿心箭与俯冲合击。完美射击多积一羽。",
		"bow_rain": "人鹰命中召唤 1.5 秒羽刃风暴，冷却 2.5 秒。贯穿多个目标扩大范围。",
	},
	"falcon": {
		"bow_star_pierce": "贯星箭伤害 +45%、无限贯穿，命中印记引发冲击。每轮命中追加一次直线俯冲。",
		"bow_rapid_volley": "按住高速连射三箭，每轮命中加快灵鹰追击。搭配贯星时每轮强化一箭。",
		"bow_hunt": "人鹰交替命中集满三羽，穿心箭与俯冲合击，刷新主鹰普攻。",
		"bow_rain": "人鹰命中召唤 1.5 秒羽刃风暴，冷却 2.5 秒。灵鹰旋舞可延长 0.6 秒。",
	},
	"tamer": {
		"bow_star_pierce": "每四轮射出贯星箭，伤害 +45%、无限贯穿，并召唤贯穿强袭。搭配连珠每轮强化一箭。",
		"bow_rapid_volley": "按住连射三箭，持续集火大幅提升灵鹰攻速。搭配贯星时每轮强化一箭。",
		"bow_hunt": "人鹰交替命中集满三羽，穿心箭与俯冲合击，灵鹰短暂提速。",
		"bow_rain": "人鹰命中召唤持续 1.5 秒的羽刃风暴，缓慢追踪敌人。冷却 2.5 秒。",
	},
}

const ORBIT_DESCRIPTIONS := {
	"dewdrop": "全武器伤害 +18%，灵环最大半径 +12%。",
	"twin_leaf": "主环增加 1 枚灵球，伤害 -12%。",
	"gold_prism": "攻击灵球命中后分裂 2 枚光刺，单枚伤害 45%。",
	"amber_lens": "灵环转速 +16%，全武器伤害 +10%。",
	"tide_hourglass": "专属技冷却 -22%，灵环转速 +10%。",
	"aqua_bubble": "冲刺留下水泡，1 秒后或被灵球、光弹扫过时爆裂。",
	"wand_split_homing": "攻击灵球命中溅射 2 枚追踪露珠，单枚伤害 55%。每球冷却 0.5 秒。",
	"wand_overdrive": "攻击灵球命中后转速 +7%，最多 10 层。连续 1.2 秒未命中清空。",
	"wand_orbit_feathers": "星界冷却 -25%，施放时额外召唤 3 枚逆转护体球，消弹并撞伤敌人，持续 3.5 秒。",
	"wand_echo": "主环每旋转 2 圈，若期间命中过敌人，向四周发射 8 枚光羽，单枚伤害 60%。",
	"wand_return": "扩至最大半径的 75% 后松开，收环伤害 +65%，完全收回时引发近身爆炸。",
	"wand_tracks": "新增 2 枚反向旋转的攻击灵球，轨道半径为主环的 60%，伤害为主球的 70%。",
}


static func get_item(rid: String) -> Dictionary:
	if RELICS.has(rid):
		return RELICS[rid]
	if DUOS.has(rid):
		return DUOS[rid]
	if WEAPON_ASPECTS.has(rid):
		return WEAPON_ASPECTS[rid]
	return {}


static func load_icon(res_path: String) -> Texture2D:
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


# 每项额外条件满足任一来源即可。两系各两件由 DUOS.req 统一生成。
const DUO_SOURCES := {
	"duo_prism_bubble": ["aqua_bubble", "aqua"],
	"duo_aqua_thorn": ["aqua_bubble", "aqua"],
	"duo_thorn_void": ["thorn_briar"],
	"duo_gold_void": ["void_spores", "duo_thorn_void"],
}


static func duo_progress(id: String, owned: Array[String], counts: Dictionary) -> Dictionary:
	var requirements: Array[Dictionary] = []
	var ready := true
	for fac in DUOS[id].req:
		var n := mini(2, int(counts.get(fac, 0)))
		ready = ready and n == 2
		requirements.append({"name": FACTIONS[fac].name + " 2 件", "text": "%s %d/2" % [FACTIONS[fac].name, n], "met": n == 2, "value": n})
	if DUO_SOURCES.has(id):
		var names := PackedStringArray()
		var progress := PackedStringArray()
		var met := false
		var value := 0
		for source in DUO_SOURCES[id]:
			if FACTIONS.has(source):
				var n := mini(4, int(counts.get(source, 0)))
				names.append(FACTIONS[source].name + " 4 件")
				progress.append("%s %d/4" % [FACTIONS[source].name, n])
				met = met or n == 4
				# 第三件灵泉也能推进四件共鸣路线。
				value = n
			else:
				var title: String = get_item(source).name
				names.append(title)
				progress.append(title)
				met = met or owned.has(source)
		requirements.append({"name": " 或 ".join(names), "text": " 或 ".join(progress), "met": met, "value": value})
		ready = ready and met
	return {"conditions": requirements, "owned": owned.has(id), "ready": ready}


static func eligible_duos(owned: Array[String], faction_counts: Dictionary) -> Array[String]:
	var res: Array[String] = []
	for id in DUOS:
		var state := duo_progress(id, owned, faction_counts)
		if state.ready and not state.owned:
			res.append(id)
	return res


static func duo_preview(rid: String, owned: Array[String], counts: Dictionary) -> String:
	if owned.has(rid) or not (RELICS.has(rid) or DUOS.has(rid)):
		return ""
	var next := owned.duplicate()
	next.append(rid)
	var after := counts.duplicate()
	if RELICS.has(rid):
		var fac: String = RELICS[rid].faction
		after[fac] = int(after.get(fac, 0)) + 1
	var ready := PackedStringArray()
	var closer := PackedStringArray()
	for id in DUOS:
		if id == rid or owned.has(id):
			continue
		var before := duo_progress(id, owned, counts)
		if before.ready:
			continue
		var result := duo_progress(id, next, after)
		var title: String = DUOS[id].name.trim_prefix("双修·")
		if result.ready:
			ready.append(title)
			continue
		for i in before.conditions.size():
			var old: Dictionary = before.conditions[i]
			var updated: Dictionary = result.conditions[i]
			if not old.met and (updated.met or updated.value > old.value):
				closer.append(title)
				break
	var lines := PackedStringArray()
	if not ready.is_empty():
		lines.append("进入候选池  " + "、".join(ready))
	if not closer.is_empty():
		lines.append("推进  " + "、".join(closer))
	return "\n".join(lines)


const STARTER_CORES: Array[String] = ["gold_prism", "aqua_bubble", "thorn_briar", "void_spores"]


static func available_starters(owned: Array[String]) -> Array[String]:
	var pool: Array[String] = []
	for id in STARTER_CORES:
		if not owned.has(id):
			pool.append(id)
	return pool


static func pick_starter_three(rng: RandomNumberGenerator, owned: Array[String] = [], previous: Array[String] = []) -> Array[String]:
	return _draw_three(available_starters(owned), rng, previous)


static func get_rarity_info(item: Dictionary) -> Dictionary:
	var r := str(item.get("rarity", "duo" if bool(item.get("is_duo", false)) else "common"))
	return RARITIES.get(r, RARITIES["common"])


static func _rarity_weight(key: String, floor_num: int) -> int:
	var item: Dictionary = RELICS.get(key, {})
	var r := str(item.get("rarity", "common"))
	var base := int(RARITIES.get(r, RARITIES["common"]).get("weight", 100))
	if floor_num >= 3:
		if r == "epic":
			return base + 24
		elif r == "rare":
			return base + 20
	elif floor_num == 2:
		if r == "epic":
			return base + 12
		elif r == "rare":
			return base + 12
	return base


static func _weighted_pop(pool: Array[String], rng: RandomNumberGenerator, floor_num: int) -> String:
	var total := 0
	for k in pool:
		total += _rarity_weight(k, floor_num)
	if total <= 0:
		return pool.pop_at(rng.randi() % pool.size())
	var roll := rng.randi() % total
	var acc := 0
	for i in pool.size():
		acc += _rarity_weight(pool[i], floor_num)
		if roll < acc:
			return pool.pop_at(i)
	return pool.pop_back()


static func pick_three(owned: Array[String], rng: RandomNumberGenerator, faction_bias := "", duo_candidates: Array[String] = [], preferred_uncollected: Array[String] = [], floor_num := 1) -> Array[String]:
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

	# 旧货情报生效时，提高未收录遗物的出现权重
	if not preferred_uncollected.is_empty():
		var pref_pool: Array[String] = []
		for key in preferred_uncollected:
			if RELICS.has(key) and not owned.has(key) and not chosen.has(key):
				pref_pool.append(str(key))
		_shuffle(pref_pool, rng)
		for k in pref_pool:
			if chosen.size() >= 3:
				break
			if rng.randf() < 0.72:
				chosen.append(k)

	var pool: Array[String] = []
	for key in RELICS.keys():
		if not owned.has(key) and not chosen.has(key):
			pool.append(str(key))
	if pool.is_empty() and chosen.is_empty():
		for key in RELICS.keys():
			pool.append(str(key))
	while chosen.size() < 3 and not pool.is_empty():
		chosen.append(_weighted_pop(pool, rng, floor_num))

	return chosen.slice(0, mini(3, chosen.size()))


static func _shuffle(arr: Array[String], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func available_weapon_aspects(wid: String, owned_aspects: Array[String]) -> Array[String]:
	var pool: Array[String] = []
	for key in WEAPON_ASPECTS.keys():
		if owned_aspects.has(key):
			continue
		if str(WEAPON_ASPECTS[key].get("weapon", "")) == wid:
			pool.append(str(key))
	return pool


static func pick_weapon_aspects(wid: String, owned_aspects: Array[String], rng: RandomNumberGenerator, previous: Array[String] = []) -> Array[String]:
	return _draw_three(available_weapon_aspects(wid, owned_aspects), rng, previous)


static func _draw_three(pool: Array[String], rng: RandomNumberGenerator, previous: Array[String]) -> Array[String]:
	_shuffle(pool, rng)
	if pool.size() > 3:
		# 重骰至少展示一项新选择，避免只改变原来三张卡的顺序。
		if previous.has(pool[0]) and previous.has(pool[1]) and previous.has(pool[2]):
			pool[rng.randi_range(0, 2)] = pool[3]
		pool.resize(3)
	return pool
