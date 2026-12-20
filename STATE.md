# 项目状态快照

> 所有 agent 开工前必读。每轮工作结束时更新本文件。
> 最近更新：2026-12-18 22:52

本文件记录项目当前的现状。凡是改变了项目状态的操作，都要在这里留下一笔，包括：改动设计文档、做出或修改决定、完成一项任务、发现新的风险、待用户决定的事项。写法是一句话加上指向详细文件的路径；过程的细节写在 `reports/` 的交接日志里，不写进本文件。本文件要保持在一刻钟能读完的长度。

## 最近变更

每一行是一项操作，格式为"日期 时间（北京时间）谁：改了什么，为什么，详见哪个文件"。最新的写在最上面。

- 2026-12-18 22:52 Gemini（网页版）：完成第 178 次更新（追忆漫画字幕跟随语音时长同步＋3 角色 33 条配音音量均衡）：① 在 `src/scripts/hub.gd` 读取 `vstream.get_length()`，将字幕 `visible_ratio` 揭示时长从固定 `1.15s` 改为同步语音时长（`clampf(voice_len * 0.88, 1.15, 22.0)`）；② 对 `src/assets/audio/voice/` 全部 33 条 WAV 执行 `-15.5 dBFS` 有效响度均衡＋柔和限幅，消除奥林（原均 `-17.78 dB`）/ 旁白（原均 `-16.05 dB`）/ 希露（原均 `-12.41 dB`）之间的音量落差。
- 2026-12-18 19:50 Gemini（网页版）：完成第 175 次更新（4 套原生透明手绘 VFX 特效入库并全面实装，暂存未打包）：生成并裁切 4 张原生 RGBA 透明贴图至 `src/assets/smoke/vfx/`（`vfx_crescent_wave.png`、`vfx_iai_slash.png`、`vfx_water_bubble.png`、`vfx_void_burst.png`），分别接入 `projectile.gd`（月牙剑气）、`hero.gd`（居合瞬斩闪痕 / 灵泉水泡）及 `enemy.gd`（蚀影 3 层爆裂冲击波，保留程序化兜底）。
- 2026-12-18 19:46 Gemini（网页版）：完成第 174 次更新（太刀灵锻池扩容 3 → 6，深度联动影鞘/裂月形态，暂存未打包）：在 `src/scripts/relic_db.gd` 与 `src/scripts/hero.gd` 新增 3 个太刀专属灵锻改造：**瞬影破绽**（`blade_iai_mark`：居合命中后 3s 内下记普攻伤害 `+45%` 且必暴击）、**十字裂月**（`blade_cross_wave`：第 3 段尾斩额外向 `±28°` 劈出 2 道月牙剑气，`65%` 伤害）、**疾刃流云**（`blade_swift_edge`：攻速 `+20%`、挥砍范围 `+18%`、每次出刀缩短右键 CD `0.15s`）。
- 2026-12-18 19:44 Gemini（网页版）：完成第 173 次更新（森海太刀出发前三形态切换系统实装，暂存未打包）：按「开局核心基石不超模、搭配局内灵锻爆发」原则，在 `save_state.gd` / `run_state.gd` / `relic_db.gd` / `hero.gd` / `hub.gd` 新增太刀 3 种出发前形态：**苍月**（均衡）、**影鞘**（居合每命中 1 敌返还 `12%` 右键冷却，单次上限 `36%`）、**裂月**（月牙剑气穿透 `+1`、速度/距离 `+20%`），营地顶栏配备切换按钮并写入存档。
- 2026-12-18 19:18 Gemini（网页版）：完成第 172 次更新（数值平衡校准：局内商店按稀有度分层定价＋第 3 层小怪血量对齐图鉴，暂存未打包）：① 在 `src/scripts/stage_c_test.gd` 将局内商店遗物定价调整为按稀有度分层（普通 `22` / 稀有 `32` / 史诗 `45` / 双修 `50`，并显示稀有度标签；精炼晶石 `18` / 晨露补给 `12` / 生命果 `16`，仍受 `shop_discount` 影响）；② 在 `src/scripts/enemy.gd` 校准第 3 层圣殿 5 种小怪血量与孢子（`125~180 HP`、`5~7` 孢子），彻底修复此前低于第 2 层且与图鉴不一致的问题；暴击率按用户要求保持无上限。
- 2026-12-18 19:06 Gemini（网页版）：完成第 171 次更新（遗物四档稀有度分级＋按层加权抽取，暂存未打包）：在 `src/scripts/relic_db.gd` 新增 `RARITIES` 四档稀有度（普通 8 / 稀有 8 / 史诗 4 / 双修 6），将 `pick_three` 改为按稀有度权重＋层数成长抽取（2/3 层提升稀有/史诗概率），并在 `src/scripts/stage_c_test.gd` 三选一卡牌与 `src/scripts/hub.gd` 图鉴中显示稀有度角标与边框色温。
- 2026-12-18 19:04 Gemini（网页版）：完成第 170 次更新（遗物与双修池扩容 16 → 26，补齐全部 6 组双修组合，暂存未打包）：在 `src/scripts/relic_db.gd` 与 `src/scripts/core/run_state.gd` 新增 8 件基础遗物（每派系各 +2，12 → 20：`sun_ember`、`amber_lens`、`spring_feather`、`tide_hourglass`、`moss_buckle`、`thorn_crown`、`night_lantern`、`shadow_quill`）及 2 件新双修融合（`duo_gold_thorn` 辉光×荆棘、`duo_aqua_void` 灵泉×秘影，4 → 6），全数实装数值与清房触发效果。
- 2026-12-18 19:00 Gemini（网页版）：完成第 169 次更新（全 5 幕追忆漫画 33 句日语配音实装，暂存未打包）：使用 `ja-JP` 内置音色（奥林 `Charon` / 旁白 `Kore` / 希露 `Leda`）生成全部 33 条剧情语音 WAV 并入库 `src/assets/audio/voice/act1_p1.wav`～`act5_p6.wav`；在 `src/scripts/hub.gd` 补齐第 2～5 幕共 27 条 `voice` 播放钩子，与原有中文字幕同步播放。
- 2026-12-18 18:48 Gemini（网页版）：完成第 168 次更新（补全第 17 只怪物图鉴「蚀心暗核」＋结算页直达第 4/5 幕漫画快捷按钮，暂存未打包）：① 在 `src/scripts/hub.gd` 怪物图鉴新增 `dark_core`（真结局 · 蚀心暗核，3400 HP）并将图鉴总计数 `+16` 改为 `+17`；② 新增临时跨场景标记 `SaveState.pending_comic_act`（不落盘），在 `src/scripts/stage_c_test.gd` 结算弹窗新增「观看结局漫画 · 第 4 幕 / 真结局漫画 · 第 5 幕」快捷按钮，点击直达营地自动播映对应章节。
- 2026-12-18 18:43 Gemini（网页版）：完成第 167 次更新（补齐 7 张奇遇专属插画＋扩充 4 段新奇遇，总计 8 段奇遇全独立配图，暂存未打包）：生成并缩放保存 7 张 800×600 奇遇插画至 `src/assets/smoke/events/`（`event_faded_watch.png`、`event_stone_stele.png`、`event_deep_rift.png`、`event_firefly_jar.png`、`event_broken_organ.png`、`event_mist_cat.png`、`event_burnt_notes.png`），并在 `src/scripts/stage_c_test.gd` 补全全部 8 段奇遇的独立配图引用与 4 段新奇遇（萤火标本罐 / 断弦的旧风琴 / 雾中流浪猫妖 / 烧焦的旧笔记本）剧情与选项逻辑。
- 2026-12-18 16:54 Gemini（网页版）：完成第 160 次更新（营火旅人·陆川多阶段主线伏笔对话，暂存未打包）：在 `src/scripts/hub.gd` 为营火旅人新增 5 段随出征/通关进度解锁的世界观伏笔对话（`TRAVELER_LINES`）及弹窗「换个话题」切换按钮，自然衔接『平行旅伴』、森海石龛与初火吊坠线索。
- 2026-12-18 16:53 Gemini（网页版）：完成第 159 次更新（森海回响石龛 · 挑战誓约系统实装，暂存未打包）：在 `save_state.gd` / `run_state.gd` / `enemy.gd` / `stage_c_test.gd` / `hub.gd` 实装 5 项可自由组合的局前挑战誓约（`荆棘之潮` 1~2 阶、`疾影追猎` 1~2 阶、`孤影无露`、`枯竭商路`、`深渊低语`；最高回响等级 7，最高 `2.40x` 孢子收益倍率），并记录历史最高通关回响等级（`max_oath_clear`）；按约定暂存仓库等待用户回家后统一打包。
- 2026-12-18 16:29 Gemini（网页版）：完成第 158 次更新（营地 3 位 NPC 原生透明立绘入驻 ＋ 孢子商人完整系统实装）：① 使用原生 RGBA 透明通道生成并裁切 3 位营地 NPC（`src/assets/smoke/portraits/npc_spore_merchant.png`、`npc_camp_traveler.png`、`npc_echo_shrine.png`），同步替换 `hub.gd` 世界内占位菱形与对话弹窗立绘；② 完整实装**孢子商人三栏出征前整备系统**（`save_state.gd` / `run_state.gd` / `relic_db.gd` / `stage_c_test.gd` / `hub.gd`）：左栏自选 1 件已解锁基础遗物（`140` 孢子、`15` 刷新）、中栏 4 选最多 2 项实用补给（`40~55` 孢子）、右栏方案 A「旧货情报」（`300` 孢子，提升下局第 1 层未收录遗物权重），全支持**出发前原价退回**与「契 · 寻幽 4 阶」**85 折联动**。
- 2026-12-16 23:44 Gemini（网页版）：完成第 157 次热修复（修复主界面开局序言浮层鼠标点击/触屏无反应）：将 `src/scripts/title.gd` 序言浮层输入监听由 `_unhandled_input` 改为 `_input` 并补充 `InputEventScreenTouch` 支持，解决全屏 `ColorRect` 吞掉左键点击事件导致只能按空格的问题。
- 2026-12-16 23:41 Gemini（网页版）：完成第 156 次热修复（第 1 层怪物贴图迁出旧缓存目录）：将第 1 层 4 张怪物贴图迁入全新路径 `src/assets/smoke/layer1_forest/monsters/`（`enemy_forest_sprout.png`、`enemy_forest_beetle.png`、`enemy_forest_mushroom.png`、`boss_forest_guard.png`），彻底绕开本地旧 `gemini_rgba/` 残留 `.import` 缓存失效导致的青色占位块问题。
- 2026-12-16 23:39 Gemini（网页版）：完成第 155 次热修复（移除 `enemy.gd` 硬性 `preload` 并补全第 1 层 4 张怪物原图）：移除 `src/scripts/enemy.gd` 中会触发 Parse Error 的 `PRELOADED_TEX` `preload` 块（保留 `ResourceLoader.load` 优先 + 外部文件回退 + 空贴图兜底），并在增量包中一并补齐 `src/assets/smoke/gemini_rgba/` 全部 4 张完整 RGBA 怪物贴图。
- 2026-12-16 23:37 Gemini（网页版）：完成第 154 次更新（修复导出 exe/apk 怪物贴图丢失问题）：① 在 `src/scripts/enemy.gd` 为全部 16 种怪物显式声明 `PRELOADED_TEX`（`preload` 静态依赖，确保无论导出过滤模式如何都会打入 `.pck`），并增加空贴图兜底；② 将 `enemy.gd`、`hero.gd`、`hub.gd`、`relic_db.gd`、`stage_c_test.gd` 的 `_load_tex` 统一改为优先走 `ResourceLoader.load(res_path)`（导出包标准路径），再回退外部文件。
- 2026-12-16 23:33 Gemini（网页版）：完成第 153 次更新（修复 Android APK 导出缺少项目图标报错）：基于「初火之萼」徽章生成 512×512 应用图标 `src/icon.png`，并在 `src/project.godot` 补充 `config/icon="res://icon.png"` 及 `src/export_presets.cfg` 补充 `launcher_icons/main_192x192="res://icon.png"`。
- 2026-12-16 23:24 Gemini（网页版）：完成第 152 次更新（序章第 4 格平坦林间空地背景重绘）：重绘 `src/assets/smoke/comics/act1_s2_p1_bg.png`（左侧苔藓木屋、右侧平坦宽阔的林间泥地空地与枯萎小白花，彻底去除前景凸起树根），并校准 `src/scripts/hub.gd` 第 4 格希露站位至平坦空地中央。
- 2026-12-16 23:22 Gemini（网页版）：完成第 151 次更新（序章第 4 格移出树根站位 + 第 6 格动态迈步出发立绘）：① 使用原生透明通道重绘 `src/assets/smoke/comics/act1_p3_sylva.png` 为“侧身向右迈步、左手护胸、右手反持森海太刀、马尾与裙摆随风后扬”的动态出发姿态，替换原站桩待机立绘；② 在 `src/scripts/hub.gd` 中将第 4 格希露左移至木屋前平坦泥地小路（脱离右侧树根），第 6 格希露前移至木廊阶沿迈向森海小径。
- 2026-12-16 23:17 Gemini（网页版）：完成第 150 次更新（序章全格统一柔和脚底接触阴影）：针对第 1/2 格多光源自然光及第 6 格木廊屋檐漫反射场景，移除生硬的轮廓倒影投射，统一改为紧贴鞋底/膝盖的柔和脚底接触阴影（`alpha 0.74`），观感更自然统一。
- 2026-12-16 23:15 Gemini（网页版）：完成第 149 次更新（序章漫画按光源方向实时投射轮廓阴影）：在 `src/scripts/hub.gd` 新增 `CastShadow` 绘制节点，按各格实际光源传播方向实时斜向投射人物轮廓倒影（第 1 格奥林/小希露背向风灯分别向左/右后方投射，第 2 格背向左侧窗灯向右投射，第 3 格背向林间晨曦向前右方投射，第 6 格背向右侧晨光与廊灯向左方投射；无明显点光源的第 4 格保留柔和脚底圆点接触影）。
- 2026-12-16 23:12 Gemini（网页版）：完成第 148 次更新（序章地面阴影强化与冷色调柔和化）：在 `src/scripts/hub.gd` 加宽加深脚底接触阴影椭圆（`pow(a, 1.35)`、`alpha 0.84`、上移贴紧鞋底/膝盖），并将第 2/3/4/5/6 格人物冷色环境光叠色回调至 90%~95% 明度，保留金发与肤色通透感。
- 2026-12-16 23:10 Gemini（网页版）：完成第 147 次更新（序章全 6 格光影融合、接触阴影与透视比例校准）：① 在 `src/scripts/hub.gd` 新增程序化径向接触阴影（`shadow`）、灯火/共振光晕（`glow`）与环境光色温叠色（`tint`），彻底消除透明立绘“贴纸感”；② 校准第 1 格小希露/奥林透视缩放（匹配木屋工作台与门框远近比例，暖灯色温融合）、第 2 格风灯摆正于木桌中央并加暖光晕、第 6 格风灯移至檐梁柱旁并给木廊希露补齐地面阴影与林荫冷调融合。
- 2026-12-16 23:06 Gemini（网页版）：完成第 146 次更新（序章第 1 格与第 6 格专属适配背景重绘与站位对齐）：① 重绘 `src/assets/smoke/comics/act1_p1_bg.png`（21:9 宽幅木屋，将工作台后移至窗下、前景全木地板留白，奥林与小希露双双稳站地面）；② 重绘并按 1120:250 比例精确裁切 `src/assets/smoke/comics/act1_p3_bg.png`（左侧敞开平视木廊衔接右侧荧光森海小径），同步校准 `src/scripts/hub.gd` 第 1、6 格人物坐标。
- 2026-12-16 22:59 Gemini（网页版）：完成第 145 次更新（序章分镜微调与吊坠一致性修正）：① 移除 `src/scripts/hub.gd` 中 `_show_comic_page` 背景底图 4.2 秒缓慢缩放/位移（导致背景轻微抽动），改为静止清晰底图仅做亮暗渐显；② 校准第 1 格小希露/奥林站位（避开木桌边缘、提灯完整落于地面）与第 6 格长大希露站位（双脚稳稳落在木廊地板内）；③ 按主角胸口青金翼晶胸针同款配色重绘原生透明版「初火之萼」吊坠（`src/assets/smoke/comics/act1_s2_p2_calyx.png`，青绿晶石+金丝翼萼+内嵌暖金火芯）。
- 2026-12-16 22:53 Gemini（网页版）：完成第 144 次更新（序章漫画 11 张角色与物件立绘全透明通道重绘）：全部 11 张序章动态漫画人物与关键物件（`act1_p1_orin.png`、`act1_p1_sylva.png`、`act1_p1_lantern.png`、`act1_s1_p2_sylva.png`、`act1_s1_p3_letter.png`、`act1_p2_orin.png`、`act1_s2_p1_sylva.png`、`act1_s2_p2_sylva.png`、`act1_s2_p2_calyx.png`、`act1_p3_sylva.png`、`act1_p3_lantern.png`）已全部使用原生 RGBA 透明通道重新生成并紧贴透明边界裁切缩放至 `src/assets/smoke/comics/`，彻底消除白底与白边问题；同步清理 `src/scripts/hub.gd` 第 1 格多余的独立风灯图层（改由奥林手中提灯直接承担）。
- 2026-12-15 20:13 Gemini（网页版）：完成第 96 次更新（全部 16 件遗物原生透明手绘图标补齐入库）：产出并切分 4 大派系 12 件基础遗物 + 4 件双修融合遗物共 16 枚 256×256 原生透明二次元手绘图标（`src/assets/smoke/gemini/icons/relic_*.png`），替换此前占位文本并全部接入 `src/scripts/relic_db.gd`。
- 2026-12-15 20:12 Gemini（网页版）：完成第 95 次更新（全遗物效果排查与三武器全适配修复）：① 修复 `src/scripts/hero.gd` 两处严重漏洞：`forest_bow` 误调 `RunState.fire_rate_mult()`（应为属性）、全武器专属技未调用 `RunState.skill_cooldown()` 导致 `void_siphon` 与灵泉 2 件减 CD 失效；② 补齐 `forest_blade`（森海太刀）全遗物与共鸣联动：`twin_leaf` 附带剑气波、`gold_prism` 近战命中分裂光刺、辉光 2 件暴击与 4 件加挥砍距离/尾段剑气、`void_siphon` 居合斩命中回盾、太刀挥砍可引爆 `aqua_bubble` 水泡；③ 实装 `dewdrop` +12% 弹速/挥砍距离并同步更新 `src/scripts/relic_db.gd` 描述。
- 2026-12-15 17:25 Gemini（网页版）：完成第 94 次更新（契合《精灵森海》画风的「银木灵藤 + 晨露晶石」二次元手绘 UI 套件替换）：移除偏西幻厚重金属风的旧套件，替换为贴合本作手绘描边与森海世界观的银白圣树枝/青苔灵藤/发光晨露晶石 UI 框与 6 枚手绘二次元图标（`src/assets/smoke/ui/ui_hud_bar_frame.png`、`ui_relic_card_frame.png`、`ui_slot_ring.png`、`ui_icon_*.png`），并精确对齐 `src/scripts/stage_c_test.gd` 内圈坐标。
- 2026-12-15 17:19 Gemini（网页版）：完成第 93 次更新（生产级手绘雕花 UI 套件与图标实装）：① 产出并切分 9 套原生透明手绘奇幻 UI 贴图入库 `src/assets/smoke/ui/`（`ui_hud_bar_frame.png` 八角武器徽章+锥形金属血条框、`ui_relic_card_frame.png` 塔罗金银叶脉雕花卡牌框、`ui_slot_ring.png` 技能/药瓶圆环底座，以及手绘晨露瓶/孢子晶簇/护盾徽章/日冕/潮汐书/初火朝露图标）；② 全面接入 `src/scripts/stage_c_test.gd` 战斗左上角 HUD 与遗物三选一卡牌。
- 2026-12-15 17:07 Gemini（网页版）：完成第 92 次更新（全 UI 工艺质感与雕花边框升级）：① 在 `src/scripts/core/ui_theme.gd` 新增 `UiTheme.OrnamentFrame`（顶部玻璃高光倒角、四角叶脉折角雕花+菱形铆钉、居中翼饰分割线）；② 升级 `src/scripts/stage_c_test.gd`：左上角状态卡/武器框/右上角进度卡/Boss 血条/共鸣横幅/双栏结算面板全面接入雕花边框；新增 `HpBarVisual`（左侧发光心形棱晶徽章 + 分段刻度血条）与 `AltarRingVisual`（遗物卡牌图标背后的派系虚线符文光环 + 顶部色带），奇遇/休整/商人按钮同步接入角花；③ `src/scripts/hub.gd`（灯下/NPC/图鉴弹窗）与 `src/scripts/core/pause_menu.gd` 同步接入 `OrnamentFrame` 统一质感。
- 2026-12-15 16:58 Gemini（网页版）：完成第 91 次更新（战斗局内 HUD、竖版遗物三选一卡牌与双栏结算面板升级）：更新 `src/scripts/stage_c_test.gd`：① 左上角升级为「武器图标框 + 直观血条/护盾徽标 + 孢子/药瓶/技能冷却」紧凑状态卡及圆角派系共鸣胶囊；② 遗物三选一升级为带快捷键角标、派系光色标、图标底座与双修金色流光框的竖版卡牌；③ 休整/商人/奇遇与双栏结算面板全面接入 `UiTheme`。
- 2026-12-15 16:56 Gemini（网页版）：完成第 90 次更新（世界观自洽修正：主界面去怀表+初火之萼命名）：① 修正一周目时间线漏洞：将 `src/assets/smoke/ui/title_bg.jpg` 木桌上的怀表替换为奥林临行前留下的折叠旧信笺与干叶书签；② `src/scripts/title.gd` 改为仅二周目通关后（`clears >= 1`）在木桌位置浮现走动怀表彩蛋，同步修正序章引语；③ 正式命名大营地圣树光核为**「初火之萼」**并归档至 `docs/GDD.md` 与 `src/scripts/hub.gd`。
- 2026-12-15 16:21 Gemini（网页版）：完成第 89 次更新（奇幻圣树光核版「森海之灯」）：将 `src/assets/smoke/ui/hub_camp_bg.jpg` 中央灯柱重绘为银白圣树双枝托举的悬浮金色晨露光核+青金星盘符文环（彻底脱离现实路灯造型），同步校准 `hub.gd` 光晕中心坐标。
- 2026-12-15 16:19 Gemini（网页版）：完成第 88 次更新（重绘世界观版「森海之灯」）：将 `src/assets/smoke/ui/hub_camp_bg.jpg` 中央普通木路灯重绘为缠绕青色精灵灵藤、底座刻有怀表星盘符文的雕花青铜棱晶「森海之灯」，并微调底座光环高度。
- 2026-12-15 16:15 Gemini（网页版）：完成第 87 次更新（据点「灯下」扩大为 2048×1152 可漫游互动大营地）：① 接入宽阔大营地底图 `src/assets/smoke/ui/hub_camp_bg.jpg`（2048×1152）与 `Camera2D` 平滑跟随，去除常驻侧边表单，只留极简顶角 HUD；② 中心「森海之灯」改为按 `E` 互动打开「灯下共鸣」居中弹窗（收拢光/步/根成长与希露档案）；③ 左侧武器石台改为《失落城堡 2》式地上 3 把实体武器拾取换装；④ 右侧/东北预留 3 处探索解锁 NPC 席位（营火旅人/孢子商人/森海石龛）。
- 2026-12-15 15:52 Gemini（网页版）：完成第 86 次更新（据点「灯下」营地实景与整备 UI 重构）：① 新增 16:9 2.5D 营地实景底图 `src/assets/smoke/ui/hub_camp_bg.jpg`（林间石台、森海之灯、营火与青色符文传送阵），对齐动态光晕与传送触发区；② 重构 `src/scripts/hub.gd`：新增 `BranchIconVisual`（光/步/根矢量徽章）与菱形等级槽、希露立绘名牌+3枚数值胶囊芯片、武器独立底座图标卡+装备角标，并将图鉴与启程按钮统一对齐右侧。
- 2026-12-15 15:38 Gemini（网页版）：完成第 85 次更新（全局 UI 皮肤统一）：① 新增统一 UI 样式工厂 `src/scripts/core/ui_theme.gd`（`UiTheme`：深海磨砂蓝面板、暖金/青细框、圆角投影与定制滑块）；② 升级 `src/scripts/core/pause_menu.gd`（系统设置弹窗、音量滑块、操作内嵌框与按钮皮肤）；③ 升级 `src/scripts/hub.gd`（顶部状态条、记忆升级卡、希露立绘卡、三武器高亮选择卡、森海图鉴弹窗与出发按钮皮肤）。
- 2026-12-15 14:55 Gemini（网页版）：完成第 84 次更新（开始游戏主界面实装）：① 接入主界面背景图 `src/assets/smoke/ui/title_bg.jpg`（左侧森海留白、右侧「灯下」屋檐与希露）；② 新建 `src/scenes/title.tscn` 与 `src/scripts/title.gd`，包含程序化叶脉怀表徽章 `TitleCrest`、漂浮荧光孢子、灯笼暖光脉冲、通关怀表彩蛋、定制磨砂深海蓝按钮与初次游玩 3 行序章浮层；③ 将 `src/project.godot` 的 `run/main_scene` 切至 `res://scenes/title.tscn`，并适配 `pause_menu.gd` 在主界面禁用重开/回灯下按钮。
- 2026-12-15 14:13 Gemini（网页版）：完成第 83 次更新（第 2 层【荧光幽沼】专属分层美术接入）：产出并入库第 2 层专属地面（`ground_swamp_path.png`）、远景荧光菌林（`bg_swamp_horizon.png`）与原生透明荧光水洼（`prop_swamp_puddle.png`）至 `src/assets/smoke/layer2_swamp/`，并更新 `src/scripts/stage_c_test.gd` 在 `_floor_num >= 2` 时自动切换第 2 层专属贴图。
- 2026-12-15 12:41 Gemini（网页版）：完成第 82 次更新（三武器 8 帧序列帧入库与战斗机制实装）：① 将新版对称白丝+单腿环的**晨露长杖、森海太刀、森林长弓**三套 8 帧动作全部切分入库 `src/assets/smoke/hero_poses/`（`360×320` RGBA）；② 更新 `relic_db.gd`、`hub.gd` 与 `hero.gd`，移除 `tree_cannon` 与 `azure_bell`，实装按武器区分移速站桩（太刀出刀定身、长弓蓄力 35% 移速、长杖走 A 75% 移速）、**森海太刀站桩挥砍（`slash`）/移动前扑斩（`move_slash`）/8 帧居合序列（`iaijutsu_0..7`：纳刀→瞬斩→斩过→残心）**及**森林长弓蓄力贯穿+右键 7 箭齐射**。
- 2026-12-15 12:36 Gemini（网页版）：定稿希露新版高清三视图母图 `assets/concepts/master_hero_turnaround_v2.jpg`（保留原版暗夜轻小说高精绘质感、露肩轻纱长袖短裙与金色腰带蝴蝶结，双腿统一为对称透肤提花蕾丝过膝白丝并保留左腿单只藏青腿环），同步更新 `docs/STYLE.md` 与 `prompts/图像提示词.md`。
- 2026-12-15 12:16 Gemini（网页版）：完成第 81 次更新（2.5D 与武器定版归档）：① 结合 `2026-12-14_3D可行性评估.md` 正式签署 `docs/decisions/ADR-009-维持2.5D手绘路线与三武器定版.md` 并同步至 `docs/GDD.md`；② 确立三大首发武器（晨露长杖走 A / 森海太刀出刀站桩+右键居合 / 森林长弓蓄力半站桩；移除重炮、铃铛留作后续召唤系）；③ 产出并入库 3 把同套精灵制式 256×256 原生透明新图标（`src/assets/smoke/weapons/weapon_dew_wand.png`、`weapon_forest_blade.png`、`weapon_forest_bow.png`）。
- 2026-12-14 23:04 Gemini（网页版）：完成第 80 次热修复：① 修复 `src/scripts/hub.gd` 中 Godot 不支持 `%.2g` 导致立绘属性栏报错的问题（改为 `%s`）；② 修复 `src/scripts/stage_c_test.gd` 中误写 `_ambient_fx` 导致进图解析失败的问题（修正为 `_atmo_layer`）。
- 2026-12-14 23:01 Gemini（网页版）：完成第 79 次更新：① 将已定稿的完整故事设定归档至 `README.md`（无剧透外部简介）与 `docs/GDD.md`（希露/奥林、1:5 寿命差、母树因果、灯下/怀表机制、平行联机与双周目流程）；② 优化 `play_v01.bat` 与 `play_stage_c.bat` 的 Godot 路径自动探测与未解压提示，避免直接报 `系统找不到指定的路径`。
- 2026-12-14 22:45 Gemini（网页版）：完成第 78 次更新：在据点「灯下」（`src/scripts/hub.gd`）左下角新增主角**希露（Sylva）**高清半身立绘与法器联动面板（`src/assets/smoke/portraits/hero_sylva_hd.png`），切换 4 种出发法器时实时更新手持法器名称、数值与角色专属台词。
- 2026-12-14 01:05 Gemini（网页版）：完成《失落城堡 2》风格 2.5D 横版舞台与战斗/内容大迭代（至第 76 次包）：① 实装 `forest_blade` 8 帧集成动作与三段近战连击、全怪物独立程序化动作及 6 种战斗音效；② 新增盾甲精英（`shield_beetle`）、召唤图腾（`totem`）、营火二选一（`rest`）、孢子商人（`shop`）与世界观奇遇房（`event`）；③ 升级顶部 Boss 大血条、半血狂暴二阶段演出、据点「森海图鉴」（25 项），并打通第 2 层【荧光幽沼】生态、新怪（`spore_mage`/`abyss_stalker`）与第 2 层守卫 Boss（`boss_abyss`）。
- 2026-12-13 19:23 Gemini（网页版）：对标用户提供的《失落城堡 2》实机视频，完成 3 项还原升级（`stage_c_test.gd`、`ground_forest_path.png`）：① 房间扩大至 **`2800×1160`** 且 `Camera2D.zoom = 0.92`，恢复**X+Y 双向平滑跟随**与接近实机的角色占屏比例；② 地面替换为手绘无缝**森海泥土苔藓贴图**（去除了规则石砖网格感）并加入曲折林间小径；③ 掩体改为**成组错综聚落分布**，打破平铺矩形感。
- 2026-12-13 19:18 Gemini（网页版）：将第 1 层底部生硬石壁替换为原生透明手绘前景蕨类与木栅栏剪影（`src/assets/smoke/layer1_forest/fg_forest_undergrowth.png`），并将地面延展至全底边自然衔接，消除上下分割感。
- 2026-12-13 19:13 Gemini（网页版）：用 3 张手绘分层美术素材替换第 1 层粗糙代码色块（`src/assets/smoke/layer1_forest/`：`bg_forest_horizon.png` 远景森林护栏、`fg_cliff_edge.png` 原生透明平台石崖厚边、`prop_puddle.png` 原生透明自然浅水洼），并把障碍物阴影压扁为贴地低视角椭圆。
- 2026-12-13 19:10 Gemini（网页版）：按《失落城堡 2》实机对比将第 1 层升级为**低机位 2.5D 透视横版舞台（`2800×920`，`zoom=0.80`）**（`src/scripts/stage_c_test.gd`、`specs/地牢与分层设计_v0.2.md`）：地面砖块按 `scale.y = 0.56` 透视压扁还原低机位俯角，保留 `y=255..795` 宽敞可走战区，上方露远景古树护栏、下方露平台厚石壁与荧光水泽深渊。
- 2026-12-13 19:05 Gemini（网页版）：按正面左右两向角色朝向特性，将第 1 层地牢正式调整为 **《失落城堡》式 2.5D 横向长廊（`2800×840`，`Camera2D.zoom = 0.85`）**（`src/scripts/stage_c_test.gd`、`specs/地牢与分层设计_v0.2.md`）：上方预留森林遗迹远景墙带（`y=0..290`），中间为横向宽阔可走战区（`y=305..775`），右侧并排/错落刷出 2~3 扇分支拱门，镜头纯左右横移，兼顾单人与 1~3 人联机同屏体验。
- 2026-12-13 18:58 Gemini（网页版）：修复 `src/scripts/stage_c_test.gd` 内部类误重复插入 `_on_boss_summon` 导致的重复函数定义报错。
- 2026-12-13 18:55 Gemini（网页版）：修复第 37 次包两处 GDScript 4 类型推断报错（`relic_db.gd:249` `f_keys`/`tmp` 补齐 `String` 显式类型，`hub.gd:186` `active` 补齐 `bool` 与 `str(wid)`）。
- 2026-12-13 13:44 Gemini（网页版）：定稿并实装 **A+B 融合 BD 与战斗系统 v0.1**（`specs/BD与战斗系统设计_v0.1.md`）：① 据点「灯下」新增**3 种森海法器三选一**（晨露短杖/古树重炮/幽蓝铃铛），分离**右键/Q 专属技**与**空格/Shift 冲刺**（同步新增移动端触屏专属技按钮）；② 第 1 关起手弹出**核心祝福三选一**，遗物扩充至 **4 大派系 12 遗物 + 2/4 件共鸣 + 4 个双修融合技（Duo）**，分支遗物门附带派系偏向标签；③ 实装擦弹完美冲刺、荧甲虫红线冲锋预警与第 1 层守卫 Boss 2 阶段狂暴招式。
- 2026-12-13 13:36 Gemini（网页版）：用户实测第 36 次包（第 1 层双池轮换 + 门后分支 + 立体占位地图）跑通无报错；明确当前 `stage_c_test.gd` 的平铺石砖/水洼/孤立障碍物仅为**纯机制验证 Demo 占位**，后续正式美术阶段将升级为**类《哈迪斯》2.5D 精绘房间底图/悬崖高台 + 深渊视差 + 水面 Shader + 地面融合投影**。
- 2026-12-13 13:26 Gemini（网页版）：定稿《地牢与分层设计 v0.2》（`specs/地牢与分层设计_v0.2.md`）并完成第 1 层立体地图与双池轮换实装：① 确定**同层双生态轮换池**机制（每层 2 套同级生态池，互不绑架后续层，各自带专属地形与门池倾向：第 1 层为 `【遗忘林道】` 均衡门池 vs `【迷雾浅滩】` 偏 `● 孢子+`/`★ 精英`）；② 在 `src/scripts/stage_c_test.gd` 实装 4 套随机地形拓扑（林间残道/双桥浅滩/古树圆坛/错位林荫）、浅水洼踩踏波纹、斜射光束与孢子光尘；③ 新增第 1 层 4 件原生透明立体素材（`src/assets/smoke/layer1_forest/`：苔藓断墙、空心倒木、发光引路灯、古树石拱门框），实体障碍可挡人并拦截部分弹幕。
- 2026-12-13 13:06 Gemini（网页版）：按《哈迪斯》视距比例将 `stage_c_test.gd` 的 `Camera2D.zoom` 调为 `0.70`（视野约 `1828×1028`，主角与怪物比例更协调、提前看清弹幕）。
- 2026-12-13 13:03 Gemini（网页版）：按 1~3 人联机与单人手感平衡将第 1 层房间正式升级为 **`2560×1280`《哈迪斯》式可移动长房**（`stage_c_test.gd`）：① 接入 `Camera2D` 平滑跟随与 `CanvasLayer` 固定 HUD/弹窗；② 新增 3 套随机苔藓石柱掩体布局与角色/怪物碰撞推挤；③ 右侧刷出 2~3 扇带奖励标签分支光门 + 屏幕右侧门方位指引箭头；④ 扩展 `enemy.gd` 与 `enemy_bullet.gd` 支持可配置大房间边界 `move_bounds`。
- 2026-12-13 12:55 Gemini（网页版）：**地图路线正式定稿为《哈迪斯 1 / 失落城堡》式「层内门后随机分支 + 层末守卫 Boss + 分层生态风格」**，并已将 `src/scripts/stage_c_test.gd` 升级为第 1 层 8 关门后分支流（每清一房随机刷出 2~3 扇带奖励标签光门：◆遗物 / ●孢子+ / ✚休整 / ★精英，第 8 关固定守卫 Boss，右上角改为 8 节点层进度条）。
- 2026-12-13 12:46 Gemini（网页版）：修复导出包（APK/EXE）背景音乐缺失问题：在 `Sfx` 新增 `load_bgm()` 优先从 `res://assets/audio/bgm/` 加载（兼容 `reports/smoke-test/` 兜底），更新 `hub.gd` / `stage_b_test.gd` / `stage_c_test.gd` / `stage_open_test.gd`，并新增 `sync_bgm_to_src.bat` 自动拷贝并导入本地 `.ogg` 文件。
- 2026-12-13 04:38 Gemini（网页版）：新增移动端触屏双摇杆适配与 Android APK 导出配置：① 新增 Autoload `TouchControls`（`src/scripts/core/touch_controls.gd`，仅移动端/触屏时显示，含左移动摇杆、右瞄准射击摇杆、冲刺/喝药/菜单按钮）并接入 `InputRouter`；② 修复 `SaveState.save_dir()` 在 Android/iOS 上改用 `OS.get_user_data_dir()`；③ 新增 `src/export_presets.cfg` 与一键导出脚本 `build_apk.bat`。
- 2026-12-13 04:36 Gemini（网页版）：① 调整 `src/scripts/hero.gd` 光弹发射起点至主角手部附近（`hand_offset + direction * 16.0`），提升射击直观度；② 记录地图模式 3 个候选方向待下次讨论决定：A) 《哈迪斯2：悲恸原野》/《黑夜君临》式大地图据点节点（已有 `stage_open_test` 原型）、B) 《杀戮尖塔》式可视路线图（可看图提前规划路线）、C) 《哈迪斯1》式纯随机分支门（每次清房给若干随机出口）。
- 2026-12-13 04:22 Gemini（网页版）：按用户拍板**取消主角背面切换，正式定稿为正面左右两向水平镜像**（`src/scripts/hero.gd` 移除全部背面贴图/骨骼切换逻辑，保留 7 部件正面步态）。
- 2026-12-13 04:06 GPT 6.3 Astra（本地）：按用户要求打开 Hub 并保存四向移动截图，确认背面躯干静态手臂与活动手臂重叠、裙色偏蓝且叶饰不合预期；整理 Gemini 重绘清单，详见 `reports/2026-12-13_主角背面表现优化.md` 与 `reports/hero_visual/`。
- 2026-12-13 03:46 GPT 6.3 Astra（本地）：优化主角背面裙摆冷色与封闭式叶饰后背，并在 `hero.gd` 加入正背面滞后阈值及换向收缩缓冲；Hub 自动化断言通过，详见 `reports/2026-12-13_主角背面表现优化.md`。
- 2026-12-13 03:28 Gemini（网页版）：更新 `docs/COLLABORATION.md` 与 `STATE.md`——登记 **GPT 6.3 Astra**（原版 Astra 上位最新模型，高能力且低档位比 DS 更便宜），并记录当前待跟进的背面微调项（已解决白边；待优化背面裙色微差、背面略似正面的版型感、正背面切换生硬问题）供推送 GitHub 后交由 GPT 6.3 Astra 接手。
- 2026-12-13 03:22 Gemini（网页版）：按原生透明通道 PNG 规范重制并切分 3/4 斜后方 6 部位（`src/assets/smoke/rig_hero/*_back.png`），同步更新 `src/scripts/hero.gd` 背面独立枢纽与双侧 3/4 镜像，彻底消除白边。
- 2026-12-13 02:48 Gemini（网页版）：微调 `hero.gd` 背面头部偏移（`HEAD_OFFSET.y + 52`）与马尾挂点（`(-12, -205)`），消除脖子断层。
- 2026-12-13 02:41 Gemini（网页版）：按实机视频反馈重做背面走路动画——废除静态 `hero_back_34.png` 拼接，生成与 7 部件画风完全一致的 Q 版背面头部 `src/assets/smoke/rig_hero/head_back.png`；向上瞄准（`aim.y < -0.35`）时直接复用同一套 7 部件骨骼切换后脑勺与前置马尾，实现与正面完全一致的双腿迈步、摆臂与马尾飘动。
- 2026-12-13 02:38 Gemini（网页版）：完成 3 项体验升级：① 新增 Autoload `PauseMenu`（`src/scripts/core/pause_menu.gd`，按 `ESC` 暂停并支持背景音乐/游戏音效音量滑块持久化至 `savedata/save.json`、全屏切换、按键提示、重开、回灯下、退出）；② `hero.gd` 背面升级为 `_back_rig` 真双腿迈步+摆臂骨骼动画（裁剪 `hero_back_34.png` 上半身接 `rig_hero` 四肢）；③ 所有 `play_*.bat` 加入 `Unblock-File` 自动解除 Windows 下载安全锁定。
- 2026-12-13 02:27 Gemini（网页版）：完成 4 项全面打磨：① 新增脚底冲刺 CD 进度条（`DashBar`）；② 新增程序化短音效 Autoload `Sfx`（`src/scripts/core/sfx.gd`，覆盖射击/命中/受击/冲刺/孢子/回血/遗物）；③ 补齐 4 个遗物专属 256×256 原生透明图标（蒲公英/风铃草/树皮/萤石）并在 `RelicDB` 加磁盘兜底加载；④ 优化 `hero.gd` 背面步态（随鼠标向上瞄准 `aim.y < -0.35` 切换 `hero_back_34.png` 并带步态起伏与左右摆动）。
- 2026-12-13 02:18 Gemini（网页版）：完成手感与视觉打磨：① 将传送门 `_door_visual.z_index` 降至 `-1` 并内移至石砖地面内侧，彻底解决角色被传送点遮挡的问题；② 柔化 `hero.gd` 受击微光核心（去硬圈改双层呼吸柔光）、收紧左右墙体碰撞并加冲刺青色粒子；③ 为 `projectile.gd` 增加命中光点火花，为 `stage_c_test.gd` 增加拾取遗物浮动提示。
- 2026-12-13 02:11 Gemini（网页版）：按用户验收优化两项：① `SaveState` 存档改存游戏目录下 `savedata/save.json`，新增 `clean_old_c_save.bat` 清理 C 盘旧目录；② 新增 Autoload `CheatMenu`（`src/scripts/core/cheat_menu.gd`），按 `=` 键唤出/关闭，支持移速+10%、攻击+10%、孢子+100 及各自重置。
- 2026-12-13 02:04 Gemini（网页版）：完成 **v0.1 垂直切片阶段 D（据点「灯下」与局外存档）**：① 新增 Autoload `SaveState`（`src/scripts/core/save_state.gd`，持久化 `user://save.json`）；② 新增据点 `src/scenes/hub.tscn` 与 `src/scripts/hub.gd`（光/步/根 10/16 孢子升级、森海之灯、`bgm_hub_test.ogg`、进入第 1 层光门）；③ `RunState.reset_run()` 开局自动应用永久升级，`stage_c_test.gd` 胜负自动结算孢子并支持回到「灯下」；④ 新增 `play_v01.bat` 并设 `hub.tscn` 为主场景。
- 2026-12-13 01:46 Gemini（网页版）：完成 **v0.1 垂直切片阶段 C（8 房间地牢与遗物/消耗品）**：① 新增 `dungeon_gen.gd`（`RunRNG` 种子生成 1 起点+5 战斗+1 宝箱+1 守卫 8 房间，起点与守卫不相邻，前两战斗房仅刷小怪）；② 新增 `relic_db.gd`（6 个遗物全接入 `RunState`）与 `potion_pickup.gd`（`晨露瓶` 按 `E` 回 2 血）；③ 新增 `stage_c.tscn`、`stage_c_test.gd`（清房开门切换、右上角小地图、宝箱房遗物三选一弹窗）及 `play_stage_c.bat`。
- 2026-12-13 01:44 Gemini（网页版）：完成阶段 B 战斗修复（`hero.gd` 补齐 `"hero"` 分组、受击红白闪+火花+震屏、统一 `y=-28` 10px 受击核心与 `Image.load_from_file` 贴图兜底）。用户实测通过，并记录待后续打磨项：**受击核心微光锚点方向正确，但目前视觉上略显出戏显眼，后续弱化透明度或改为更柔和的光晕**。开始推进阶段 C。
- 2026-12-13 01:38 Gemini（网页版）：完成 **v0.1 垂直切片阶段 B（战斗循环与敌人）** 全部代码与原生透明底新怪物素材：① 生成并裁剪 `enemy_beetle_34.png`、`enemy_sprout_34.png`、`enemy_mushroom_34.png`、`boss_guard_34.png`（`src/assets/smoke/gemini_rgba/`）；② 编写 `enemy.gd`（0.5s 出生提示、受击白闪/击退、死亡爆散、4 种 AI）、`enemy_bullet.gd`、`spore_pickup.gd`、`death_burst.gd` 及可玩战斗场景 `src/scenes/stage_b.tscn`（3 波战斗 + 第 1 层守卫 Boss + 血条/孢子 HUD + BGM）；③ 新增 Windows 一键试玩脚本 `play_stage_b.bat`。
- 2026-12-13 01:30 Gemini（网页版）：为节省本地 API 开销，本周改为 **Gemini 云端直接写代码打包 + 用户本地双击试玩** 模式；顺手修复阶段 A 两处 bug：① `src/scripts/hero.gd` 瞄准朝向正负号写反（`aim.x > 0` 时翻转）；② `src/scripts/projectile.gd` 命中时改用 `set_deferred("monitoring", false)` 消除 Godot 信号期报错；新增 Windows 一键试玩脚本 `play_stage_a.bat`。
- 2026-12-13 01:35 DeepSeek（本地执行者）：完成垂直切片 v0.1 **阶段 A（核心骨架与可操控主角）**。新建 `RunRNG` / `RunState` / `InputRouter` 三个 Autoload（ARCH-008 三条约定）；把 `smoke_test_iso.gd` 的主角抽成可复用 `src/scenes/hero.tscn`（7 部件骨骼、融色、接触影全部沿用校准值）；实现 WASD 移动、鼠标瞄准、左键 4 发/秒光弹（480 px/s、10 伤害）、空格/右键冲刺（实测位移 122.9px / 120 目标）。验证场景 `src/scenes/stage_a.tscn`，seed 20261213，截图在 `reports/stage-a/`，详见 `reports/2026-12-13_垂直切片阶段A.md`。
- 2026-12-13 01:10 Gemini（网页版）：① 已在 `src/scripts/smoke_test_iso.gd` 完成上轮留下的 2 项打磨（将 `Ponytail` 挂到 `Head` 下并收紧至后脑勺 `Vector2(85, -245)`、为实体加上 `ENTITY_TINT` 冷调环境融色）；② 已编写纯代码执行版《v0.1 垂直切片任务说明书》（`specs/垂直切片_v0.1.md`），含 ADR-008 三条代码约定、完整数值与分阶段里程碑，本周由 Gemini 包办美术/文档/坐标，DS 仅负责按说明书写 GDScript 与跑 Godot 验证。
- 2026-12-11 02:47 Gemini（网页版）：用户实测去耸肩前后摆臂版（`83c02b2`）确认**《失落城堡》式 7 部件动作方向已对**，今日收工。记录 2 项下轮打磨问题：① **马尾未紧跟头部**（需将 `Ponytail` 挂到 `Head` 节点下并调低/贴合后脑勺）；② **人物与地面光照略显分层**（薇尔偏日光亮白，暗蓝石砖地面偏冷暗，后续在引擎侧给实机角色加微弱冷调环境 `modulate` 或轻微地面边缘光融色）。
- 2026-12-11 02:44 DeepSeek（本地执行者）：采用 Gemini 网页版"去耸肩 + 真前后摆臂"版本（远侧臂放躯干后层、近侧臂在前层，手臂先收拢到体侧再做 ±0.35 rad 前后摆），重跑并覆盖 `engine/rig_01..08`；核对目录 `engine/verify_024320/`。
- 2026-12-11 02:39 DeepSeek（本地执行者）：采用 Gemini 网页版更新的摆臂与背面步态（手臂改为前伸拉长下沉 / 后收缩短上抬的 3/4 透视摆法，背面加呼吸起伏与左右轻摆），重跑骨骼场景并覆盖 `engine/rig_01..08`。截图输出到 `engine/verify_023828/` 核对，手臂已能前后交替。
- 2026-12-11 02:37 DeepSeek（本地执行者）：按用户要求撤回侧面临时图方案，横向移动改回整条骨架 `scale.x` 镜像（左移翻转、右移正常），保持 Q 版画风一致；马尾贴合修正保留。重拍左移 4 帧、右移与步态条。
- 2026-12-11 02:31 DeepSeek（本地执行者）：按用户反馈修两处：马尾枢轴改到发髻 `(160,−800)` 并水平翻转，长发贴在头右侧；横向移动改为切侧面图（临时 `tmp3/t2_side`，左移翻转），不再镜像正面骨架"横着走"。新增 `rig_03_walk_right.png`，重拍左移 4 帧与步态条。遗留：侧面临时图是高清立绘，与 Q 版骨架画风不一致，需 Gemini 出侧面 7 部件或 140px 侧面 Q 版。
- 2026-12-11 02:24 DeepSeek（本地执行者）：按 Gemini 网页版重校的 7 部件挂点（总高 855）重跑骨骼场景。原样渲染发现马尾被放到左侧盖脸、双臂被躯干挡住，遂把马尾改挂右侧、叠放顺序改为"马尾→腿→躯干→臂→头"，其余保留 Gemini 校准值。截图 `reports/smoke-test/engine/rig_01..08` 已覆盖，站姿、步态、Y-Sort、140/96 比例正常。
- 2026-12-11 02:20 DeepSeek（本地执行者）：用 `rig_hero/` 七个原生透明部件搭出 2D 骨骼版：主角 140px、小怪 96px，髋/肩/马尾三处枢轴由代码驱动（双腿交替 ±0.42 rad、手臂反摆 ±0.32 rad、马尾滞后摆动、呼吸 ±1.2%、步态起伏 2.2px），侧移整条骨架水平翻转；接触影改为 `#0B1B2B` 扁平羽化椭圆（中心 alpha 0.45，高约宽的 0.25）。截图 `reports/smoke-test/engine/rig_01..08`（含 4 帧步态条）。原生透明素材干净、步态成立；仍待调髋距、手臂枢轴、背面步态与马尾分段。详见 `reports/smoke-test/报告.md` 02:17 追加节、交接日志第四轮。
- 2026-12-11 02:13 Gemini（网页版）：结合用户实测 `smoke_test_iso` 反馈（100/70 仍偏小、阴影粗糙、弹跳太简陋、抠图边缘差），正式升级为 **《失落城堡》级真·2D 部件动画 + 原生透明底 PNG** 方案：① 实测验证 Nano Banana 3 支持原生 4 通道透明 PNG，正式废除洋红/灰底抠图；② 主角/敌人尺寸定标为 **140px / 96px**，脚底阴影改为 `#0B1B2B` 扁平羽化椭圆（alpha 0.45）；③ 已用原生透明 PNG 产出并切分好**薇尔 7 部件拆层素材**（`src/assets/smoke/rig_hero/`：头、高马尾、躯干裙、左右臂、左右腿）以及 3/4 俯视正背面与新透明底森林蛾（`src/assets/smoke/gemini_rgba/`），打包交 DS 在 Godot 搭建真正双腿迈步、摆臂、马尾飘动的 `AnimationPlayer` 动画。
- 2026-12-11 02:05 DeepSeek（本地执行者）：按新路线跑完一版立体感验证。新场景 `src/scenes/smoke_test_iso.tscn`：新小石砖地面 + 主角 100px / 小怪 70px + 运行时生成的脚底接触影 + Y-Sort 前后遮挡 + `t2_front/back/side` 三向切换（左移水平翻转）+ 迈步弹跳 5px、换向压扁 0.16s。截 7 张 `reports/smoke-test/engine/iso_01..07`，空间比例与遮挡成立；临时三向图是平视立绘，与 3/4 地面透视对不上，需按新视角重出。详见 `reports/smoke-test/报告.md` 追加节、`reports/2026-12-11_T-000_冒烟测试.md` 第三轮。
- 2026-12-11 01:58 Gemini（网页版）：用户实测 T-000 Demo 后反馈纯 2D 单张卡片感过重，经讨论确认采用**《失落城堡》式扎实 2D 路线**（不转 3D 建模）：① 实机角色与敌人改为 **3/4 斜俯视角 + 正/背/侧三向 + 2D 骨骼/部件分层动效**；② 所有落地实体强制加**脚底接触影（Contact Shadow）与 Y-Sort 遮挡**；③ 经用户实测 220/110 对比后最终定标为**主角 100px（96–110）、小型敌人 70px（64–80）**，并已重出**横向 14–16 块小石砖的地面层**（`layer_ground.png`）。已同步更新 `docs/STYLE.md`、`docs/decisions/ADR-007-动画以代码动效为主.md`，打包交由用户转交 DS 先跑一版引擎侧立体感与动效验证。
- 2026-12-11 01:50 DeepSeek（本地执行者）：补测完成 Gemini 网页版渠道的 T1–T4，**全部通过**。用户按本地 19 条提示词在网页版出图，我做了软边抠图（项目自带的 `remove_bg.py` 会削掉手指、裙摆，改用软边 alpha + 反色解算）、图标缩放与检查（4/4 通过）、三层背景叠合与光柱去偏色，并用真实素材重跑 1280 × 720 引擎场景。**T1–T7 在 Gemini 渠道全部有结果且通过**；GPT Image 2.5 仍无密钥，双渠道对比未做，主力渠道暂定 Gemini。另发现主角 40 像素偏小（建议 56）和地面纹理尺度偏大两处观感问题，待用户拍板。详见 `reports/smoke-test/报告.md`、`reports/2026-12-11_T-000_冒烟测试.md`。
- 2026-12-11 01:40 DeepSeek（本地执行者）：尝试用用户配置的 `GEMINI_API_KEY` 补测 T1–T4。密钥可认证，但 7 个图像模型在免费档全部返回 429（`limit: 0`），本地无法生图；用户决定暂停 API 路线，改在 Gemini 网页版出图后搬运。已备好 19 条可粘贴提示词与收图命名（`reports/smoke-test/gemini/`），探测记录见 `reports/smoke-test/gemini/quota_probe.md`。T1–T4 仍未有结果。
- 2026-12-11 01:10 DeepSeek（本地执行者）：执行 T-000 冒烟测试。环境自检与音乐/引擎两段管线通过：3 首 `.ogg` 验收（60 秒、响度一致、Godot 4.7.2 可加载播放），1280 × 720 测试场景跑通分层背景、方向键移动、代码光点与白闪、32/64 像素图标与最近邻过滤（`src/scenes/smoke_test.tscn`、`reports/smoke-test/`）。**生图两段未执行**：本地没有 Gemini 生图，也没有 GPT Image 2.5 中转站密钥，T1、T2 未做，T3/T4 只验证了工具链与引擎侧机制。结论为部分通过，详见 `reports/smoke-test/报告.md` 与 `reports/2026-12-11_T-000_冒烟测试.md`。
- 2026-12-11 00:40 Gemini（网页版）：与用户敲定时间循环双结局世界观（寻找垂暮人类男主人、表层假结局+隐藏层真结局+沿途伏笔）、首版敌人/遗物/升级完整数值（`docs/GDD.md`）；完成 T6 三首 60 秒 `.ogg` 音乐小样（`reports/smoke-test/`）；定稿新版主角外貌（金发高马尾+精灵叶领短裙+同材质不对称白丝）与日系轻小说精绘风，产出三视图母图与 Q 版实机参考图（`docs/STYLE.md`、`prompts/`、`assets/concepts/`）。
- 2026-12-10 20:10 GLM：按用户的决定修改音乐渠道：先用 Gemini 生成（暂定），本地的 ACE-Step 作为备选（`docs/decisions/ADR-005-生成管线.md`）；冒烟测试单的 T6 和准备事项同步修改，其中音乐由用户在 Gemini 网页版里生成后交给本地执行者（`specs/冒烟测试_2026-12-12.md`，`START_HERE.md`）。
- 2026-12-10 19:56 GLM：按用户的决定删除 `GEMINI_START.md`。Gemini 在固定的一个对话里参与，不需要单独的开工指南；对话丢失时的恢复做法改写在 `README.md` 和 `docs/COLLABORATION.md` 第六节。同时定下更新包的格式：保留顶层文件夹（`docs/COLLABORATION.md` 第十四节）。
- 2026-12-10 19:55 GLM：按用户的更正，联机人数由固定的双人改为 1 到 3 人，上限暂定 3 人（`docs/decisions/ADR-008-联机方向.md`，`docs/GDD.md` 第 11 节）。
- 2026-12-10 19:50 GLM：按用户的要求，"最近变更"改为记录到分钟，并在本文件开头补充用法说明。
- 2026-12-10 19:05 GLM：按用户的说明修改了协作规则，公司的电脑也是个人电脑，可以下载和推送（`docs/COLLABORATION.md` 第五节，`docs/decisions/ADR-006-仓库公开.md`）。
- 2026-12-10 19:00 GLM：按用户的决定新增联机方向：双人合作，通过虚拟局域网软件直连，排在首版之后（`docs/decisions/ADR-008-联机方向.md`，`docs/GDD.md` 第 11 节）。
- 2026-12-10 18:55 GLM：评审 Gemini 的整体评估，补充视角与朝向规则（`docs/STYLE.md` 第 4 节）、抠图脚本 `tools/remove_bg.py`、决策 ADR-007，并修正本文件的日期和"下一步"。详见 `reports/2026-12-10_GLM对Gemini评估的回应.md`。
- 2026-12-10 01:30 Gemini（网页版）：提交项目整体评估（`reports/2026-12-09_项目整体评估_Gemini.md`）；数值颗粒度放大十倍（`docs/GDD.md`）；冒烟测试单的 T3 到 T7 调整；背景改为分开生成、不做滚动。

## 当前阶段

v0.1 双层流程已贯通（据点「灯下」+ 森海图鉴 → 第 1 层森林 8 关 + 守卫 Boss → 第 2 层「荧光幽沼」8 关 + 幽沼主宰 Boss → 结算回灯下），待双端（PC + Android APK）联机/试玩验收与 2D/3D 美术路线定版。

## 已完成

- 八条决策已固定，见 `docs/decisions/`：
  - ADR-001 引擎选 Godot 4
  - ADR-002 核心玩法：以撒式俯视角肉鸽地牢 + 增量式局外成长
  - ADR-003 主题：精灵森海
  - ADR-004 美术分两层：实机卡通，剧情高清
  - ADR-005 生成管线：生图走接口；音乐先用 Gemini 生成（暂定），本地的 ACE-Step 作为备选
  - ADR-006 仓库公开
  - ADR-007 动画以代码动效与 2D 骨骼/三向拆件为主
  - ADR-008 联机方向：1 到 3 人的合作模式，通过虚拟局域网软件直连，排在首版之后
- `docs/GDD.md` 草案 v0.1：伤害和敌人生命已放大十倍，便于后续微调
- `docs/STYLE.md` 草案 v0.1：已加入视角与朝向规则、单屏不滚屏、抠图兜底做法
- `specs/冒烟测试_2026-12-12.md`：管线冒烟测试单，T1 到 T7
- `prompts/图像提示词.md`：实机层和剧情层的提示词模板
- `tools/check_assets.py`：素材尺寸与透明边缘检查脚本
- `tools/remove_bg.py`：纯色背景抠图脚本
- `docs/COLLABORATION.md`：AI 分工与协作规则
- `START_HERE.md`：本地执行者（反重力、DeepSeek）的开工指南
- 仓库已推送到 GitHub：<https://github.com/dwysnshen/senhai>
- 方向草图三张，仅作参考：`assets/concepts/`
- `reports/2026-12-09_项目整体评估_Gemini.md`：Gemini 的项目整体评估
- `reports/2026-12-10_GLM对Gemini评估的回应.md`：GLM 的评审与回应
- T-000 冒烟测试（Gemini 渠道全部通过）：报告 `reports/smoke-test/报告.md`，交接日志 `reports/2026-12-11_T-000_冒烟测试.md`
  - 生图：T1 风格一致、T2 主角五视图一致、T3 四个图标 256×256（`check_assets.py` 4/4）、T4 三层背景叠合；原图与提示词在 `reports/smoke-test/gemini/`
  - 音乐：T6 三首 60 秒 `.ogg`，Godot 可播放
  - 引擎：T7 1280 × 720、分层背景、移动、代码动效、32/64 像素图标与最近邻过滤
  - 遗留：GPT Image 2.5 未测；主角 40 像素偏小（建议 56）；地面纹理尺度偏大
  - 新增：`src/scenes/smoke_test.tscn`、`src/scripts/smoke_test.gd`、`reports/smoke-test/gemini/process_images.py`；占位素材仍在 `src/assets/smoke/`，真实素材在 `src/assets/smoke/gemini/`
- 立体感验证（2026-12-11 02:05）：`src/scenes/smoke_test_iso.tscn` + `src/scripts/smoke_test_iso.gd`，新小石砖地面 + 主角 100px / 敌人 70px + 运行时脚底接触影 + Y-Sort + 三向切换 + 迈步弹跳/换向压扁；截图 `reports/smoke-test/engine/iso_01..07`。临时三向素材在 `src/assets/smoke/tmp3/`（浅灰底抠图，非正式素材）
- 部件骨骼版（2026-12-11 02:20）：同一场景改为 `rig_hero/` 七部件骨骼，主角 140px / 小怪 96px；髋/肩/马尾枢轴 + 代码骨骼动画（腿交替、手臂反摆、马尾滞后、呼吸）；接触影改为 `#0B1B2B` 扁平羽化椭圆（alpha 0.45）；敌人换 `gemini_rgba/enemy_moth_34.png` 原生透明。截图 `engine/rig_01..08`（含 4 帧步态条）

## 下一步

1. 后续内容扩展：第 2 层房间与敌人、守卫/小怪动画打磨、更多遗物与主线伏笔事件。

## 风险

| 风险 | 等级 | 应对 |
|---|---|---|
| 主角在多张高清图与卡通版之间不一致 | 高 | 高清设定图作母版，卡通由它简化；冒烟测试 T2 专门验证 |
| 生图接口不直接输出干净的透明背景 | 高 | 网页版出图不带 alpha，只能洋红底兜底。洋红抠图改用软边 alpha + 反色解算（`reports/smoke-test/gemini/process_images.py`），T3 四个图标 4/4 通过检查 |
| 本地没有生图渠道，素材制作会卡住 | 中 | 已确认走通网页版出图 + 本地搬运处理；API 免费档图像额度为 0，需付费档才能自动化 |
| 主角与背景比例失衡 | 低 | 已按用户拍板改为 140px 主角 / 96px 小怪 + 小石砖地面，骨骼版比例成立 |
| 部件骨骼挂点需要反复校准 | 中 | 髋距、手臂枢轴、马尾根都是估算值，摆动时手会轻微穿裙、大腿在裙下重叠；下一步微调 |
| 背面手部重影与裙色不一致 | 中 | `torso_back.png` 含静态手臂/手掌，与活动臂重复；背面裙摆偏蓝。已由 Hub 窗口截图确认，交 Gemini 重绘分层素材，详见主角背面交接报告 |
| `remove_bg.py` 对 AI 洋红底会削掉细部 | 低 | 已改为原生透明直出（STYLE 2026-12-11 修订），抠图工具只作兜底 |
| Godot 在仓库目录内无法写导入缓存 | 中 | 本轮把 Godot 放在 `D:\Temp\godotbin` 运行、工程仍留 `src/`；是否在其他电脑复现待确认 |
| 生成的音乐情绪不足 | 中 | 冒烟测试 T6 验证：先用 Gemini，不满意改用本地 ACE-Step；都不达标则降低对音乐情绪的要求 |
| 手感无法由 agent 判断 | 中 | 数值写进 GDD，由用户试玩反馈调整 |
| Git LFS 免费额度有限（1GB） | 低 | 仓库只放定稿素材；音频转成 `.ogg` 后再提交 |

## 待用户决定

- 主角暂定名"薇尔"（已确认暂定沿用，后续最终拍板）。
- 实机画面里苔藓的绿色是否比现在更明快。
- 生图渠道：现走 Gemini 网页版人工出图搬运；是否给 API 项目开通结算、是否再找 GPT Image 2.5 中转站密钥，待定。
- 部件骨骼版观感：140px 主角、步态幅度、马尾摆动、接触影浓度是否合适。
- 背面是否要拆件做步态（还是先静态图顶着）。
- 主角显示高度已最终拍板为 **140 像素**（小型敌人 96 像素），小石砖地面层已重出。
- 冒烟测试用的占位素材（`src/assets/smoke/`、`reports/smoke-test/layers/`）是否留在仓库。
- 19 张 Gemini 原图（约 20 MB）是否保留在仓库。

- **#58 (`12.13-21.37`)**: 为方案 B 一体成帧主角补全 4 把武器专属跑步迈步帧 (`hero_*_walk.png`，均统一至 `360x320` 原生透明 RGBA、脚底锚定 `y=290`)；`hero.gd` 实现 `idle <-> walk` 双帧交替迈步、Q 版起跳/落地挤压拉伸、随跳跃缩放的地面影子、以及踏步/冲刺尘土粒子 (`WalkDustFX`)。

- **#59 (`12.13-23.11`)**: 先针对单把武器 **`forest_blade`（森海光刃）** 制作了 **6 帧真·左右脚交替跑步序列帧** (`hero_forest_blade_run_0.png` ~ `run_5.png`，头身坐标全锁死在 `y=66..290`)；`hero.gd` 检测到 `run_0..5` 后以 11 FPS 丝滑循环播放，取消橡皮球弹跳感，改为自然 2.2px 微幅起伏 + 落地帧 (`run_1`/`run_4`) 踏步尘土。

- **#60 (`12.13-23.15`)**: 重绘并替换 `hero_forest_blade_run_2.png` 与 `hero_forest_blade_run_3.png`，将森海光刃统一固定在右手前方、尺寸与倾角完全一致，彻底消除跑动时武器左右手跳变与忽大忽小。

- **#61 (`12.13-23.26`)**: 完成森海光刃全 8 帧（`idle`、`slash`、`run_0`~`run_5`）的角色视觉升级：在腰间与刘海加入高对比**暖金琥珀蝴蝶结/发卡**视觉锚点提升混战辨识度，并将森海光刃整体放大约 30% 增强打击张力。

- **#62 (`12.13-23.30`)**: 修复 `hero.gd` 未找到其他武器 `run_0.png` 时每帧触发 `Image.load_from_file Error 7` 报错（增加 `FileAccess.file_exists` 检查并缓存空结果）；同时对 `hero_forest_blade_run_1..5.png` 像素级锁定 `run_0` 的头部、暖金发卡与光刃，彻底消除跑动时的发卡/剑身抽动。

- **#63 (`12.13-23.36`)**: 打磨森海光刃近战力量感（纯战斗数值与逻辑，与后续 2D/3D 无关）：攻速从 `3.0` 降至 `1.95`、单刀伤害 `16→24`、击退 `1.65→2.35`，出刀带 `16px` 踏步前冲、两段蓄力后仰→猛劈拉伸节奏、左右交替动态挥砍刀光 (`MeleeSlashFX`)、命中迸发火花与 `0.08s` 轻微震屏。

- **#64 (`12.13-23.44`)**: 实装森海光刃「低成本近战折中方案」：新增 `MeleeWeaponSweep` 让实体光刃贴图带残影真正在弧线上扫掠并逐角度触发命中（不再全屏瞬间扣血）；新增 3 段连招（斜劈 → 反手撩斩 → 1.55 倍金色大横扫强击飞）；`enemy.gd` 新增 `apply_hit_stun` 受击硬直（打断移动、攻击预警与碰撞伤害并抖动闪白）。

- **#65 (`12.13-23.53`)**: 推进「第2项：怪物、Boss 与打击反馈细节」：1) `sfx.gd` 新增 6 种战斗差异化音效（`slash_light`、`slash_heavy`、`melee_hit`、`parry` 劈消弹幕、`enemy_warn` 冲锋预警、`enemy_die` 击杀爆裂）并加随机音高微调；2) `enemy.gd` 新增受伤小怪头顶血条、孢子菌发弹前紫光蓄力圈、甲虫/幼苗虫跑动小跳与冲锋拉伸、以及击杀与预警音效。

- **#66 (`12.13-23.59`)**: 彻底解决小怪“贴图平移”廉价感（`enemy.gd`）：为每种怪定制差异化动态体态——幼苗虫改为「蹲伏蓄力→扑跳腾空（16px）→落地压扁+扬尘」爆发式跳步；荧甲虫为高频左右摇摆疾走 + 冲锋前回拉震颤 + 冲刺拉伸残尘；孢子菌为弹力菇步 + 吐弹前膨胀蓄力；Boss 沉重踏步落尘；所有跳跃同步缩放地面阴影。

- **#67 (`12.14-00.06`)**: 完成「第1+4项：局内遗物共鸣 HUD 与通关/阵亡结算面板」：1) `run_state.gd` 新增本局耗时 `run_elapsed` 与击杀数 `enemies_killed` 统计；2) `stage_c_test.gd` 顶部新增 4 派系共鸣亮灯胶囊条（`●/○` 进度 + 2/4 件高亮）、彩色遗物芯片条（带悬浮说明）、以及激活共鸣/双修融合技的顶部横幅提示；3) 升级通关/阵亡结算面板，完整展示法器、关卡深度、耗时、击杀数、孢子收益、激活共鸣与遗物清单。

- **#68 (`12.14-00.12`)**: 完成「第2+3项：新机制怪与非战斗事件房」：1) `enemy.gd` 新增正面持盾减伤 50% 的**盾甲精英 (`shield_beetle`)**（绕背或第3刀重斩/专属技可破防）与周期召唤幼苗的**藤蔓图腾 (`totem`)**；2) `stage_c_test.gd` 将休整房升级为**晨露营火二选一祝福**（回血+药瓶 vs 永久+2攻+减CD），并新增**林间孢子商人房 (`shop`)** 可消费孢子购买遗物、护盾与生命上限。

## 后续打磨待办

- **动画帧数待优化项（2026-12-15 记录）**：待实机验证完当前 8 帧基线后，后续将跑步循环由 6 帧扩充至 **8～10 帧**、攻击与居合序列扩充至 **8～12 帧**（前摇蓄势+快帧爆发+收招），并配合 Godot 代码层残影拖尾、刀光与受击顿帧提升 60fps 级丝滑反馈。

- **#97 (`12.15-20.17`)**: 完成第一次战斗数值平衡打磨（`run_state.gd` / `relic_db.gd` / `hero.gd` / `projectile.gd` / `enemy.gd` / `stage_c_test.gd`）：1) **三把武器 DPS 与手感对齐**：晨露长杖 `11×4.4=48.4 DPS`、森海太刀 `22×2.0×连招≈53.5 DPS`（下调居合三段重复倍率避免 6 倍秒杀）、森林长弓 `18×2.3` 并缩短满蓄时间至 `0.48s`、蓄力移速 `35%→45%`、满蓄倍率 `2.50x` 且 `3` 穿透；修复 `dew_wand`/`forest_blade` 漏乘 `RunState.fire_rate_mult` 的问题；2) **百分比与成长型遗物改版**：`RunState` 新增 `damage_mult`，`dewdrop` 改为全武器 `+18%` 伤害、`twin_leaf` 改为单发 `-12%`（不再固定加减伤害导致武器收益失衡）；补齐 `dandelion` 冲刺后移速爆发；`void_spores`/`void_echo` 改为随攻击力成长的暗影爆裂；辉光 2 件暴击 `20% / 1.75x`，灵泉 2 件冷却 `-22%`，荆棘 2 件满血清房 `+3` 孢子；修复秘影 4 件易伤覆盖盾甲减伤的 bug（改为 `+25%` 乘算）；3) **Boss 与第 2 层强度校准**：1 层守卫 `360→460 HP`、2 层主宰 `520→680 HP`，强化 `abyss_stalker`/`spore_mage` 血量与第 2 层通用小怪 `+20% HP`（同步 `+1` 孢子掉落）。

- **#98 (`12.15-20.19`)**: 新增第 2 层【荧光幽沼】专属障碍物与门拱（`src/assets/smoke/layer2_swamp/` + `stage_c_test.gd`）：生成并去背 6 张 2D 手绘幽沼生态透明素材（`prop_swamp_pillar.png` 发光菌晶石柱、`prop_swamp_lantern.png` 孢子灯笼、`prop_swamp_wall.png` 青苔沼石断墙、`prop_swamp_log.png` 盘根荧光枯木、`prop_swamp_crystal.png` 荧光晶簇、`door_swamp_arch.png` 菌藤石拱门），第 2 层房间自动切换专属障碍与门拱，不再借用第 1 层森林道具。

- **#99 (`12.15-22.12`)**: 修复解压直跑时 `UiTheme` 未声明报错（`hub.gd` / `pause_menu.gd` / `stage_c_test.gd`）：因工程包不含 `.godot/` 缓存，命令行直跑未触发 `class_name` 扫描；为 3 个脚本补齐 `const UiTheme := preload("res://scripts/core/ui_theme.gd")`，确保不经编辑器扫描也可直接运行。

- **#100 (`12.15-22.18`)**: 修复森海太刀实机挥砍重影与剑气表现（`hero.gd` / `projectile.gd`）：1) `MeleeWeaponSweep` 不再额外叠加绘制 `weapon_forest_blade.png`（避免与角色成帧动画手中的太刀重叠出现“双刀”）；2) `projectile.gd` 新增 `is_crescent` 月牙剑气绘制，太刀居合波与双生金叶剑气改为方向性发光月牙弧光（不再是圆球）；3) 同步 `MeleeWeaponSweep` 暴击倍率为 `1.75x`。

- **#101 (`12.15-22.25`)**: 彻底解决覆盖解压后读取 `.godot/imported/` 旧图缓存的问题（`hero.gd` / `hub.gd` / `stage_c_test.gd` / `relic_db.gd` / `enemy.gd` / `stage_open_test.gd`）：将 `_load_tex` 与 `RelicDB.load_icon` 改为本地解包运行时优先用 `Image.load_from_file(globalize_path)` 直读最新 PNG（导出包自动回退 `ResourceLoader`），确保地上武器底座、静态待机图、UI 与怪物贴图不再被旧缓存遮盖。

- **#102 (`12.15-22.30`)**: 升级森海太刀居合机制并修复居合帧裁剪（`hero_poses/hero_forest_blade_iaijutsu_0..7.png` + `input_router.gd` + `hero.gd`）：1) 手术级修复居合 8 帧图集切片串帧与刀尖截断问题（清除 #1/#2/#3/#4/#5/#6 边缘残留并补全刀尖与马尾刀鞘）；2) 新增「右键起手纳刀预备式」机制——右键按住维持居合架势（`iaijutsu_0 → iaijutsu_1`），松开恢复常态并设 `0.28s` 最低保底帧数防止秒按闪断；3) 在居合状态中按左键正式触发「居合拔刀瞬斩 + 月牙剑气」（播放 `iaijutsu_2..7` 收招序列）。

- **#103 (`12.15-22.37`)**: 校准居合比例并重做居合突进打击感（`hero_forest_blade_iaijutsu_0..7.png` + `hero.gd`）：1) 将居合 8 帧角色比例统一缩放至 `0.88x`（脚底对齐 `y=304`），消除居合状态人物头身比偏大问题；2) 将居合瞬移改为 `0.15s` 高速残影突进（`IaiGhostFX` 残影 + `IaiFlashLineFX` 闪光剑迹 + `0.24s` 无敌帧），突进终点触发爆发横斩、月牙剑气与 `0.18s` 震屏，整套动作拉长至 `0.72s`（含残心停顿与收刀），清晰且有力量感。

- **#104 (`12.15-22.44`)**: 修复居合后脚残缺、移除居合弹跳并锁定太刀出刀与收招硬直（`hero_forest_blade_iaijutsu_1.png` + `hero.gd`）：1) 从 `iaijutsu_0` 完整补回 `iaijutsu_1` 被误裁的右脚鞋尖；2) 居合预备式、居合突进与残心收招期间禁用跑步起伏/呼吸弹跳及普通挥砍挤压拉伸，架势稳如磐石；3) 居合落点后新增收招硬直锁控（`0.72s` 不可移动），强化收刀顿挫感；4) 太刀普攻连按期间全程锁定移动并取消步进位移，彻底消除持续按住移动+攻击时的鬼畜缓慢滑步。

- **#105 (`12.15-22.52`)**: 修复居合收尾卡跑步帧并优化太刀连斩移动手感（`relic_db.gd` / `hero.gd`）：1) 同步居合总时长（`0.80s`）与收招锁控（`0.65s`），收招锁控期间稳定显示 `iaijutsu_5 → 6 → 7` 三帧收刀归鞘动画，彻底消除结尾卡 `run_0` 的问题；2) 太刀基础攻速调为 `1.65`、单刀伤害提至 `26`（保持 ~52.3 DPS），普攻连斩不再硬锁 `spd = 0`，改为 `42%` 移速配合 `move_slash` 滑步走砍，兼顾沉稳打击感与流畅身法。

- **#106 (`12.15-22.55`)**: 补齐居合 4 帧真实收刀入鞘动画（`hero_forest_blade_iaijutsu_4..7.png` + `hero.gd`）：全新绘制并去背「持刀回拉 → 剑尖对准鞘口 → 半截刃身滑入刀鞘 → 完全归鞘并迸发星芒锁光」4 帧连贯收刀序列，同步校准站姿/蹲姿头身比例与 `0.84s` 居合节拍。

- **#107 (`12.15-22.56`)**: 修复居合左键触发后下一帧被普攻打断导致收刀动画消失的 Bug（`hero.gd`）：在居合突进与收招硬直期间禁止 `_try_shoot` 抢占动画状态（并同步锁定 `_shoot_cd = 0.84s`），保证 `iaijutsu_2 → 3 → 4 → 5 → 6 → 7` 完整播放 4 帧真实入鞘归鞘动画。

- **#108 (`12.15-23.02`)**: 清除收刀帧内部封闭黑影并修正入鞘刀身方向连贯性（`hero_forest_blade_iaijutsu_4..7.png` + `hero.gd`）：1) 清理马尾内侧与腋下封闭区域的 `#000000` 残留黑影；2) 跳过刀身反向的 `iaijutsu_4`，改为 `iaijutsu_2（突进）→ 3（前斩）→ 5（由前向鞘口收回）→ 6（半入鞘）→ 7（锁鞘星芒）`，刀身朝向完全连贯。

- **#109 (`12.15-23.05`)**: 清理居合边缘残点、锁定收刀转向并重做太刀「踏步斩 + 间隙奔跑」移动攻击方案（`hero_forest_blade_iaijutsu_3..4.png` + `hero.gd`）：1) 彻底清除 `iaijutsu_3` 剑气弧外侧的蓝灰色点状残留岛与 `iaijutsu_4` 杂点；2) 居合突进、重斩与整个收刀入鞘硬直期间锁定朝向，不再随鼠标移动乱转身；3) 彻底解决太刀移动攻击“静态滑冰/站立滑步”问题——改为「0.24s 紧凑踏步挥砍（带自然衰减踏步冲量与 16% 微调）→ 挥刀结束立即解除锁定恢复 90% 移速与 6 帧奔跑循环（`run_0..5`）」，实现流畅的「奔跑 → 踏步斩 → 奔跑」走砍节奏。

- **#110 (`12.15-23.09`)**: 修复营地「灯下」主角可走范围被卡在左上角矩形的问题（`hub.gd`）：`hub.gd` 生成主角时未覆盖 `hero.gd` 默认的战斗场地 `move_bounds`（`Rect2(95, 215, 1090, 433)`），导致每帧被锁死在 `x <= 1185, y <= 648` 区域内、无法前往右侧商摊/石龛与下方传送阵；已同步设置 `_hero.move_bounds = Rect2(190.0, 220.0, 1670.0, 845.0)`，完整覆盖 `2048×1152` 营地全区域。

- **#111 (`12.15-23.14`)**: 修复营地弹窗 `velocity` 报错与进入传送阵加载 `stage_c_test.gd` 解析报错（`hub.gd` / `stage_c_test.gd`）：1) `hub.gd:658` 原误对 `Node2D` 主角赋值 `_hero.velocity = Vector2.ZERO`，改为 `_hero.input_locked = _modal_open` 统一锁控弹窗期间输入；2) `stage_c_test.gd:2151` 将 `var p := c + d`（`d` 来自无类型数组字面量）改为显式类型 `var p: Vector2 = c + (d as Vector2)`，消除 Godot 4.7.2 类型推断 Parse Error。

- **#112 (`12.15-23.25`)**: 补齐仓库内 43 个 Git LFS 指针占位 PNG 为真实二进制贴图（含 `enemy_sprout_34.png`、`enemy_beetle_34.png`、`enemy_moth_34.png`、`enemy_mushroom_34.png`、`boss_guard_34.png` 等全套战斗怪物与骨架资源）：之前容器环境未安装 `git-lfs`，导致这 43 个文件以 131 字节 LFS 指针文本打包进工程，进而触发 `enemy.gd:153` `Not a PNG file / Error 16` 与 `get_height on null` 闪退；现已通过 GitHub LFS 批量拉取并全量通过 `PIL.Image.verify()` 校验（0 损坏）。

- **#113 (`12.15-23.35`)**: 第二轮战斗数值平衡，解决玩家伤害过高“见怪秒杀”问题（`relic_db.gd` / `enemy.gd` / `hero.gd` / `stage_c_test.gd`）：1) 将三把武器基础 DPS 统一下调至 ~31–35 区间（`dew_wand` `11→8`，`forest_blade` `26→16`，`forest_bow` `18→14`），并微调太刀终结技（`1.55x→1.40x`）、长弓满蓄（`2.50x→2.30x`）与居合/右键技能总倍率（居合总倍率 `4.20x→3.15x`）；2) 全面拉升怪物血量至合理击杀节奏：幼苗虫 `18→44`（约 3 刀一套）、甲虫 `24→62`、孢子菌 `48→96`、第 1 层守卫 `460→920`、第 2 层四类怪物 `52~64→115~135`、深渊 Boss `680→1450`，第 2 层共享怪加成从 `1.20x` 提至 `1.35x`。

- **#114 (`12.15-23.48`)**: 实装「三层表层关底 + 局内武器灵锻机制（9 种）+ 哈迪斯式非线性难度曲线」第一版（`relic_db.gd` / `run_state.gd` / `enemy.gd` / `projectile.gd` / `hero.gd` / `stage_c_test.gd`）：1) 单局扩展为 3 层 × 10 关（共 30 房，目标 20–30 分钟通关），新增第 3 层【枯荣圣殿】与表层关底 Boss「枯荣圣殿巨像」（2650 HP）；2) 第 2/3 层引入「二波次增援」与非线性血量曲线（第 1 层 1.0x → 第 2 层 1.65x → 第 3 层 2.45x），实现“前期微牢 → 中期成型 → 后期胡烂割草”；3) 新增局内随机房「★ 武器灵锻屋（`forge`）」（第 1/2 层第 4–5 关保底出现），为太刀（残心二连居合/全段剑气化/见切流光）、长杖（露珠分裂追踪/连射蓄压/光羽护体）、长弓（疾风连珠/贯星重矢/后跳散射）各实装 3 种三选一机制改造。

- **#115 (`12.16-00.00`)**: 为第 3 层表层关底【枯荣圣殿】全新绘制并接入全套 8 张专属美术资源（`src/assets/smoke/layer3_sanctum/` + `stage_c_test.gd`）：1) 远景 `bg_sanctum_horizon.png`（古树巨根灵脉 + 残破圣殿拱廊 + 暖金光柱）与无缝地砖 `ground_sanctum_path.png`（刻纹古石砖 + 翠苔 + 琥珀灵脉缝）；2) 6 件 360×380 透明去背道具与传送拱门（圣殿石柱、灵火石灯、残破圣殿墙、金苔古根木、琥珀灵晶簇、符文圣殿拱门），与第 1 层【遗忘林道】、第 2 层【荧光幽沼】形成鲜明的三层视觉递进。

- **#116 (`12.16-00.08`)**: 为第 2 层【荧光幽沼】与第 3 层【枯荣圣殿】全新绘制并接入全套 12 种专属怪物与 Boss 贴图（`layer2_swamp/monsters/` + `layer3_sanctum/monsters/` + `enemy.gd` + `stage_c_test.gd`）：1) 第 2 层替换并新增 6 种荧光幽沼怪物（晶甲盾虫、菌纹图腾、幽沼孢子法师、深渊螳螂潜伏者、幽沼鬼火、荧光幽沼主宰 Boss）；2) 第 3 层新增 6 种枯荣圣殿怪物（金苔石卫、琥珀祭司、棘藤猎手、圣殿灵晶炮塔、金根幼苗、表层关底 Boss 枯荣圣殿巨像），彻底告别跨层复用第 1 层怪物贴图。后续默认按用户要求仅输出增量更新包。

- **#117 (`12.16-00.27`)**: 修复 `stage_c_test.gd:1791` `Identifier "newly" not declared in the current scope` 解析报错（`stage_c_test.gd`）：在 `_pick_relic` 中补回 `var newly: Array[String] = []` 声明，并在非灵锻分支正常接收 `RunState.add_relic(rid)` 返回的新激活共鸣列表。

- **#118 (`12.16-00.30`)**: 修复分裂弹幕 `_hit_ids` 类型赋值报错并严格隔离三层怪物池（`projectile.gd` / `stage_c_test.gd`）：1) 将 `projectile.gd` 中 `_spawn_split_needles` 与 `_spawn_homing_dewdrops` 的 `= [ignore_id]` 改为 `.assign([ignore_id])`，消除 `Array` 赋值给 `Array[int]` 的运行时报错；2) 移除第 1 层【遗忘林道】刷怪池中属于第 2 层【荧光幽沼】的 `shield_beetle` 与 `totem`，确保第 1 层只刷森系原生怪（`sprout`/`beetle`/`mushroom`/`guard`），第 2、3 层各有独立怪物阵容。

- **#119 (`12.16-00.46`)**: 默认武器改为森海太刀、清图全吸孢子、重做萤石罗盘遗物、并修复孢子卡顿与物理回调报错（`run_state.gd` / `relic_db.gd` / `spore_pickup.gd` / `enemy.gd` / `projectile.gd` / `stage_c_test.gd`）：1) 默认武器 `selected_weapon` 改为 `forest_blade`；2) 清图（含 Boss）后自动触发全图 `spore_pickup` 飞吸；3) 萤石罗盘（`fluorite`）重做为“战斗获取孢子 +25%，获取时立即 +2 护盾”；4) 孢子优化：大额掉落合并为 5/10 积分大孢子、拾取音效 `45ms` 节流、`RunState.add_spores` 同帧 `call_deferred` 合并刷新 HUD、缓存 hero 引用；5) 修复 `enemy.gd:638` 与 `projectile.gd:175` 在物理回调内直接 `add_child` 导致的 `flushing queries` 刷屏报错。

- **#120 (`12.16-01.12`)**: 缩短无怪安全房间长度，并实装有规律的随机房间地形与战术掩体生成（`stage_c_test.gd`）：1) 动态房间宽度 `_room_w`：无怪安全房（出生房/二三层入口/休整/商人/奇遇/灵锻）统一缩短为 `1480px`（原 `2800px` 近半），普通战斗房在 `2280 / 2520 / 2760px` 之间随机抽取，精英与 Boss 房保持 `2800px` 宽阔战场；2) 出口传送门坐标 `_door_pos(dir)`、相机右边界、迷雾/水波/地砖长度及角色可走区域全面适配动态 `_room_w`；3) 实装 `_gen_walk_band` 有规律随机地形引擎，每局每关基于 `RunRNG` 在「束腰双滩 / 宽阔古坛 / S型错位林道 / 波浪起伏古道」4 种骨架间变换并叠加入口与通道宽度微调，水洼与战术掩体也按 `_room_w` 比例自适应生成。

- **#121 (`12.16-01.39`)**: 清理废弃原型脚本、场景与未引用冗余素材，准备推送 GitHub 里程碑版本：1) 删除早期 Stage A/B、2.5D/3D 冒烟测试及开放世界原型（`play_open_test.bat`、`play_stage_a.bat`、`play_stage_b.bat`、`main/smoke_test/smoke_test_iso/stage_a/stage_a_dummy/stage_b/stage_open_test` 场景与脚本、`dungeon_gen.gd`）；2) 删除废弃占位图、早期纸片骨骼 `rig_hero/`、旧三视图 `tmp3/`、旧遗物图标 `icons/` 与 `gemini/icons/icon_*.png`、以及已废弃的第 4/5 把武器贴图（`azure_bell` / `tree_cannon`）等冗余资产；3) 全量校验剩余所有 `.gd` / `.tscn` 的 `res://` 路径引用，确保零断链（保留第 1 层正在使用的 `open_world/poi_monolith.png`）。

- **#122 (`12.16-11.04`)**: 重绘第 2/3 层 6 只撞脸怪物与两位 Boss，并实装全套差异化 AI 与机制（`enemy.gd` / `layer2_swamp/monsters/` / `layer3_sanctum/monsters/`）：1) **美术重绘去背（360×380 透明 PNG）**：L2 Boss 重做为「深渊荧光水母」、L3 Boss 重做为「四臂日轮树神」、L2 法师重做为「毒囊沼泽巨蛙」、L2 盾甲重做为「晶壳沼泽巨龟」、L3 石卫重做为「浮空双盾方尖碑」、L3 祭司重做为「浮空金羽祭灵」，彻底告别石傀儡/兜帽法师撞脸；2) **第 2 层机制**：鬼火瞬移换位、图腾改招鬼火+释放毒波、巨蛙抛射延迟毒沼陷阱圈、螳螂隐身二连斩、深渊水母 Boss 实装双/四向螺旋涡流弹幕 + 连环毒爆点名；3) **第 3 层机制**：金根幼苗高速连跳+亡语四向自爆弹、双盾石卫 65% 正面减伤+震地波、灵晶炮塔改为红线锁敌 3 连穿甲狙击塔、金羽祭灵治疗残血队友、棘藤猎手侧翼滑步+轨迹棘刺雷，以及全新表层关底 Boss「枯荣圣殿巨像」专属 AI（圣殿光柱矩阵 / 二连震地冲锋 / 旋转十字激光 / 半血召唤炮塔+祭灵护卫）。

- **#123 (`12.16-11.10`)**: 全面同步「森海图鉴」并实装 1→2 层、2→3 层转场小动画（`hub.gd` / `stage_c_test.gd`）：1) 更新 `hub.gd` 怪物图鉴至完整 16 只三层怪物（补齐第 3 层全部 6 只新怪与表层关底 Boss，修正第 2 层重绘后的名称、机制与 115~2650 HP 数值，图鉴总计数同步为 `16`）；2) 新增 `_play_floor_transition(to_floor)` 过场演出：第 1→2 层呈现「林冠合拢 · 沉入荧光幽沼」幽蓝光柱过渡，第 2→3 层呈现「走出窒息幽沼 · 琥珀天光自坍塌穹顶倾泻而下」的暗底→暖金光束渐变与诗意标题卡，让第 3 层的光明圣殿氛围切换更自然。

- **#124 (`12.16-11.15`)**: 扩容营地「灯下」局外天赋至 4 阶，并在作弊菜单新增直达测试按钮（`save_state.gd` / `run_state.gd` / `hub.gd` / `cheat_menu.gd` / `stage_c_test.gd`）：1) 「光 · 破晓 / 步 · 轻风 / 根 · 守望」由 2 级扩展为 4 级（消耗 `10 / 16 / 35 / 65` 孢子），新增基础伤害再+3、开局自带 40 孢子、二段移速与冲刺冷却、初始药水+1 及生命/护盾各+1，提供更持久的局外孢子消耗目标；2) 按 `=` 打开测试作弊菜单新增 `跳第2层 / 跳第3层 / 灵锻屋 / 本层Boss` 四个快捷直达按钮（`debug_jump_to`），方便快速专项实测各层新怪、新 Boss 与武器灵锻。

- **#125 (`12.16-11.19`)**: 按《失落城堡 1/2》思路重构「灯下」局外天赋，仅保留 1 列基础数值，其余 2 列全改为机制与便利性强化（`run_state.gd` / `hub.gd` / `stage_c_test.gd`）：1) **根 · 体魄（唯一数值列）**：最大生命+1 → 开局护盾+1 → 基础伤害+2 → 移速+8%；2) **炼 · 灵露（补给便利列）**：初始药水+1 → 饮药额外+1护盾 → 休整房多回1血 → 跨层自动补1瓶药水；3) **契 · 寻幽（经济与机制列）**：开局自带30孢子 → 三选一弹窗免费重骰刷新1次（含灵锻/遗物/祝福） → 商店全场85折 → 每局1次「萤火余烬」致命伤免死（保底半血+1盾+2.2秒无敌）。

- **#126 (`12.16-11.25`)**: 调整「灯下」天赋为《失落城堡 1》式横向三线交错排布——三行均将第 2 阶固定为 `[数值]` 格，第 1/3/4 阶均为机制与便利性强化（`run_state.gd` / `hub.gd`）：1) **根 · 守望**：开局护盾+1 → `[数值] 最大生命+1` → 休整多回1血 → 每局1次萤火免死；2) **炼 · 灵露**：初始药水+1 → `[数值] 基础伤害+2` → 饮药额外+1盾 → 跨层自动补1瓶药水；3) **契 · 寻幽**：开局自带30孢子 → `[数值] 移动速度+8%` → 三选一可重骰1次 → 商店全场85折。

- **#127 (`12.16-11.40`)**: 为森海长弓独立实装手绘矢量箭矢弹幕，告别光球表现（`projectile.gd` / `hero.gd`）：1) `projectile.gd` 新增 `is_arrow` 与 `is_star_arrow` 渲染分支，按飞行方向绘制锐利箭头、高光箭杆、双侧箭尾羽与速度尾迹；2) 长弓普攻蓄力、疾风连珠与扇形七箭齐射全部启用独立箭矢；灵锻「贯星重矢」满蓄时触发加长发光「星芒穿甲重箭」表现。

- **#128 (`12.16-14.15`)**: 将局内奇遇弹窗升级为二游风「方案 A · 左右分栏」图文界面，并实装示范记忆奇遇「苔痕下的旧茶壶」（`stage_c_test.gd` / `src/assets/smoke/events/event_cabin_teapot.png`）：1) 新增 `800×600` 手绘事件插画 `event_cabin_teapot.png`；2) `_event_modal` 在 `event` 模式下切换为左侧 `440×468` 全幅插画+标题条、右侧 80~110 字小故事+3 枚双行抉择按钮，商店与休整房保持原布局不受影响；3) 奇遇池扩展至 4 个事件（含新记忆残响「苔痕下的旧茶壶」：+1 护盾 / +28 孢子 / 回复 2 生命）。

- **#129 (`12.16-14.35`)**: 在主城「灯下」实装动态漫画播放器，并完成第 1 幕《风灯下的约定》三格分镜原型（`hub.gd` / `save_state.gd` / `src/assets/smoke/comics/act1_p1..3.png`）：1) 绘制 3 张连续分镜插画（黄昏木屋教点风灯 → 清晨留下怀表独自走入森海 → 希露持太刀望向迷雾深处）；2) 播放器支持每格独立 Ken Burns 镜头慢推拉、画面渐入、台词逐字显现、空格/点击推进、以及 `ESC` 跳过；3) `SaveState.seen_comics` 记录已读章节，主城右上角新增「追忆漫画 · 1幕」入口（首次解锁自动亮起 `★ 追忆 · 新章节` 提示，也可随时回看）。

- **#130 (`12.16-17.35`)**: 按主角希露高清人设（金发薄荷渐层高马尾+叶领白绿裙+琥珀发卡）重绘第一幕《风灯下的约定》三格分镜，并将播放器升级为「DNF 式单页逐格浮现 + 语音接口」（`hub.gd` / `src/assets/smoke/comics/act1_p1..3.png`）：1) 重绘三格为统一日系赛璐璐明朗画风，角色发色、眼瞳、发卡与裙装细节与 `hero_sylva_hd.png` 完全一致；2) 改为单页 3 格不规则漫画排版，按顺序逐格弹入（前格压暗保留、当前格缩放浮现 + Ken Burns 镜头微动）；3) 预留分格语音播放器 `_comic_voice`（自动读取 `res://assets/audio/voice/act1_p1..3.wav`）。

- **#131（本地已改未打包）**：按工位预览反馈完成主城动态漫画分层重构：`act1_p1_orin.png` 重绘为年轻时期深棕发青年先生，`act1_p1..3` 全面拆分为暗场背景（`act1_p*_bg.png`）+ 透明角色/物件层（`orin/sylva/lantern/watch`），`hub.gd` 实装未播暗场等待、当前格背景亮起+角色物件错峰飞入/缩放动画，已播格柔暗保留。
- **#132（本地已改未打包）**：新增奥林先生双时期官方人设图 `src/assets/smoke/portraits/npc_orin_hd.png`（青年/中年双形态 + 怀表/旧信/初火之萼设定）。
- **#133（本地已改未打包）**：按 `hero_sylva_hd.png` 日系二次元细线厚涂立绘画风重绘 `npc_orin_hd.png`，并将 `hub.gd` 动态漫画播放器升级为支持每篇 2–4 页、每页 3–4 格动态排版翻页引擎（`3_top2_bot1`、`3_top1_bot2`、`4_grid`、`4_top1_mid2_bot1`）。
- **#134（本地已改未打包）**：主线 5 幕分镜脚本定稿并写入 `docs/STORY_SCRIPT.md`（修正 1:5 时间比例为五十年、怀表移出序章作为二周目真结局道具、先生求火改为求而不得后强夺、真结局改为击败令树心发狂衰败的终极黑暗物）。
- **#135（本地已改未打包）**：完成序章·第一幕《熄灭前夜的约定》完整 2 页 6 格分层美术与脚本实装（新增 `act1_s1_p2/p3`、`act1_s2_p1/p2` 背景与角色/旧信/初火之萼透明立绘，移除第一幕怀表，改为五十年后暴雨清晨强悬念开局，并在 `hub.gd` 实装首次进入主城自动播放序章）。
- **#136（本地已改未打包）**：序章第 6 格 `act1_p3_sylva.png` 及脚本中的废弃武器已统一替换为现役「森海太刀」。
- **#137（本地已改未打包）**：严格对照官方三视图 `assets/concepts/master_hero_turnaround_v2.jpg` 与 `hero_forest_blade_idle.png` 重绘序章全部 4 张成年希露立绘（呆毛+青羽发卡+露肩轻纱长袖+胸前青翼宝石+双腿对称蕾丝白丝+左腿藏青腿环+玛丽珍鞋+现役森海太刀）。
- **#138（已打包增量）**：修复 `hub.gd` `_build_comic_sheet` 中 `OrnamentFrame.corner_size` 误写报错（改为 `corner_len`），并消除 `tr` 变量遮蔽警告。
- **#139（已打包增量）**：修复 `hub.gd` 第 1131 行 `holder.add_child(tr)` 遗漏改名为 `bg_tex` 的问题。
- **#140（已打包增量）**：修复 `stage_c_test.gd` 奇遇分栏弹窗“离开前往下一关”按钮遮挡插图（移至弹窗正下方 `y=626`）并收窄左下角黑边标题条（`72px -> 42px`）；将序章首次触发存档标记升级为 `act1_prologue`，确保已有旧存档也能自动播放一次新版 2 页序章。
- **#141（已打包增量）**：将 `hub.gd` 主城初火之萼天赋重构为失落城堡风 3×4 可查看可点击天赋树矩阵：右侧 12 格节点全部常驻可见并带连线，点击任意阶位可在左下详情面板预览效果与前置状态，并支持点击激活或双击当前可解锁节点。
- **#142（已打包增量）**：修复 `hub.gd` 动态漫画层 `TextureRect` 先赋值 `texture` 再设 `EXPAND_IGNORE_SIZE` 导致立绘与物件以原图尺寸放大错位的问题，并清理风灯/吊坠/信封透明边缘白边。
- **#143（已打包增量）**：修复 `hub.gd` 空格推进漫画误触发焦点按钮重播问题（`FOCUS_NONE` + `gui_release_focus`）；调整第 1/2/3/6 格人物与风灯/信封落地位置；深度清理风灯白光圈及吊坠花丝内部白底。
- **#161（本地已改未打包）**：完成主线第二幕动态漫画《窃火者的足迹》（2 页 6 格，`hub.gd` / `src/assets/smoke/comics/act2_*`）：1) 全套 6 张 21:9 背景按分镜尺寸精确裁切（`1240×500` / `972×500` / `1344×300` / `1104×500`），6 张角色与物件立绘均为原生 RGBA 透明通道（清理微弱噪点并紧裁）；2) `hub.gd` `_build_comic_modal` 新增顶部章节切换按钮（第一幕 · 序章 / 第二幕 · 窃火，击败第 1 层守卫或通关 1 次解锁），右上角「追忆漫画」按钮自动提示新章节 `★ 追忆 · 第2幕`；3) 延续柔和接地阴影、90–95% 环境压光与静态背景不抖动风格。
- **#162（本地已改未打包）**：完成主线第三幕动态漫画《求而不得，唯有强夺》（3 页 9 格，`hub.gd` / `src/assets/smoke/comics/act3_*`）：1) 全套 9 张 21:9 背景图按分镜框比例精确裁切，新增 6 张原生 RGBA 透明通道立绘（青年奥林抱婴儿、决裂姿态、强夺初火之萼、流泪希露、擦泪握刀希露、踏入圣殿背影希露），第 2 页温馨木屋与清晨离去自然复用序章立绘呼应伏笔；2) `hub.gd` 顶部新增「第三幕 · 强夺」切换按钮（击败第 2 层深渊水母 `boss_abyss` 或通关 1 次解锁），主城按钮同步支持 `★ 追忆 · 第3幕` 新章节提示。
- **#163（本地已改未打包）**：完成主线第四幕 · 一周目结局动态漫画《停滞的归途》（2 页 6 格，`hub.gd` / `src/assets/smoke/comics/act4_*`）：1) 全套 6 张 21:9 背景图按分镜框比例精确裁切，新增 5 张原生 RGBA 透明通道立绘（金根缠绕回头微笑的奥林、扑向封印光幕的希露、停走的黄铜怀表、跪地怀抱怀表的希露、腰挂怀表重返林道的希露）；2) `hub.gd` 顶部章节按钮精简为紧凑 4 栏（第一幕～第四幕，预留第五幕位置），击破第 3 层 `boss_sanctum` 或通关 1 次解锁第四幕并亮起 `★ 追忆 · 第4幕`。
- **#164（本地已改未打包）**：完成主线第五幕 · 真结局动态漫画《弑暗归灯》（2 页 6 格，`hub.gd` / `src/assets/smoke/comics/act5_*`），**全部 5 幕主线动态漫画收官**：1) 全套 6 张 21:9 背景图按分镜框比例精确裁切，新增 4 张原生 RGBA 透明通道立绘（蚀心暗核、希露翠金斩击、重获新生拥抱、并肩晨光归途），第 2 页窗台复用 `act4_watch.png` 呼应重新走动的怀表；2) `hub.gd` 顶部章节栏扩齐全部 5 幕按钮（第一幕～第五幕），二周目通关 `clears >= 2` 或击败 `dark_core` 解锁第五幕并亮起 `★ 真结局 · 第5幕`。
- **#165（本地已改未打包）**：严格锚定官方三视图 `assets/concepts/master_hero_turnaround_v2.jpg` 重新生成第 3～5 幕出现服设漂移的 6 张希露立绘（`act3_s3_p2_sylva_resolve.png`、`act4_s2_p1_sylva_kneel_watch.png`、`act4_s2_p3_sylva_stand.png`、`act5_s1_p2_sylva_slash.png`、`act5_s1_p3_catch.png`、`act5_s2_p1_walk_home.png`），统一白金叶领颈饰、青翼宝石胸针、露肩轻纱袖、金色腰结、青羽发卡+藏青蝴蝶结、对称蕾丝白丝+左腿藏青腿环+玛丽珍鞋。
- **#166（本地已改未打包）**：实装真结局隐藏 Boss **「蚀心暗核」(`dark_core`)** 形象、四套战斗机制与二周目【停走的黄铜怀表】触发链路（`enemy.gd` / `stage_c_test.gd` / `src/assets/smoke/layer3_sanctum/monsters/boss_dark_core.png`）：1) 独立 Boss 贴图迁入 `layer3_sanctum/monsters/` 确保导出不丢图，基础 HP `3400`、掉落 `140` 孢子、紫金双环悬浮光环；2) 实装 4 套招式循环与 50% 血量二阶段狂暴（蚀心裂隙级联轰炸、逆时瞬闪+12/16发环形新星、暗渊螺旋 6/8 线旋转弹幕、噬光唤影召唤护卫/高速暗影扇幕）；3) 一周目击败圣殿巨像正常结算并提示获得【停走的黄铜怀表】，二周目（`SaveState.clears >= 1`）击败 `boss_sanctum` 后怀表倒转、回 2 血 1 盾并当场破封召唤「蚀心暗核」，击破后自动记录图鉴 `dark_core` 并解锁第五幕真结局漫画。
