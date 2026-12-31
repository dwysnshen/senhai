# 精灵森海 · 共享记忆

2026-12-31 建立。这里保存跨设备长期上下文，具体进度见 [STATE.md](STATE.md) 顶部。两台电脑各有本地工作区，文档随 Git 或交接包传递，不假定另一台能看到本机聊天。

## 人与设备

- 用户称 Codex 为「龙龙」或「小白」，设定为白毛龙娘。此前协作者为 Gemini。用户负责最终设计取舍，助手可一起推敲设计、审查资源、写代码和验证。
- 两台 Windows 电脑，笔记本与台式机。笔记本首次接手目录为 `E:\gemini-data\senhai`。台式机路径待实际核对，不照搬旧文档的盘符。远端为 `https://github.com/dwysnshen/senhai.git`，主分支 `main`，图片等素材使用 Git LFS。
- 用户熟悉 HTML、JavaScript、Python，能阅读 GDScript。通常白天规划、审美术和写文档，晚上用 Godot 实测。偏好直接说明结果、风险和下一步。

## 项目脉络

《精灵森海》是 Godot 4.7 系列的 2.5D 俯视角 Roguelite，交接记录使用 4.7.2。希露从营地「灯下」出发寻找养父。以武器架势、灵锻、遗物和双系共鸣形成局内构筑，孢子用于局外成长。三层主题依次为遗忘林道、荧光幽沼、枯荣圣殿。叙事包含双周目、追忆漫画、日语配音及隐藏 Boss「蚀心暗核」。

| 查什么 | 从哪里开始 |
| --- | --- |
| 角色战斗与武器表现 | `src/scripts/hero.gd`、`projectile.gd`、`src/assets/smoke/vfx/` |
| 营地、漫画、图鉴、行商、神龛 | `src/scripts/hub.gd` 和 `src/scripts/hub/` |
| 构筑与持久化 | `src/scripts/relic_db.gd`、`src/scripts/core/run_state.gd`、`save_state.gd` |
| 设计与历史依据 | `specs/`、`docs/`、`reports/`、`STATE.md` 最近变更 |

## 从交接资料沿用的偏好

- 暴击率不加上限。开局架势决定流派方向，明显质变留给局内灵锻组合。
- 立绘、抠图、图标和特效使用原生透明 RGBA PNG。成年希露参考 `assets/concepts/master_hero_turnaround_v2.jpeg`，太刀姿态另参考 `src/assets/smoke/hero_poses/hero_forest_blade_idle.png`。特效为翠青绿（#38F5B8）配暖浅金高光，手绘水彩幻想风。
- 本地小工具偏好可拖入文件夹的 Windows 独立 EXE，配套批处理用 ASCII 和 CRLF。

## 首次交接时发现的差异

营地素材同时用于世界场景与对话弹窗。参考 `prompts/图像提示词.md` 和 `docs/STYLE.md`，对照希露待机图与森林石灯，在实际显示尺寸和弹窗中检查。#181 旅人持茶杯和手杖，商人为菌帽小精怪，石龛为苔石叶纹拱门与青色悬晶。旧状态正文已归档到 `reports/STATE-through-179.md`。

旧版状态正文仍有双层流程描述，历史交接资料也曾写暂无音乐。接手时仓库已有三首测试 OGG。涉及关卡、音乐或联机完成度时先查当前代码与实测记录。法杖和长弓架势、遗物图标、成就及音乐完善均为候选方向，尚未确定优先级。
