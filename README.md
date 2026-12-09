# 精灵森海（Senhai）

一款以撒式俯视角肉鸽地牢游戏，带增量式的局外成长。你操控一位森林精灵，深入层层下降的树海，用光弹击退被侵蚀的生灵；每一局带回的孢子，都会成为让她走得更远的力量。

- 引擎：Godot 4
- 平台：PC（Windows）优先
- 性质：个人娱乐项目，不商用，自己玩或给朋友玩

## 从这里开始

| 你是谁 | 先读什么 |
|---|---|
| 新加入的 AI agent | `STATE.md` → `docs/COLLABORATION.md` → 最近一份 `reports/` 交接日志 |
| 想了解游戏设计 | `docs/GDD.md` |
| 要生成美术或音乐 | `docs/STYLE.md` → `prompts/` |
| 想知道某个决定为什么这么定 | `docs/decisions/` |

## 目录

```
senhai/
├── README.md              本文件
├── STATE.md               项目状态快照，所有 agent 开工必读
├── docs/
│   ├── GDD.md             设计文档
│   ├── STYLE.md           风格圣经
│   ├── COLLABORATION.md   协作架构
│   └── decisions/         决策记录（ADR）
├── specs/                 任务说明书
├── prompts/               母图与提示词
├── reports/               执行交接日志
├── research/              调研资料
├── tools/                 辅助脚本
├── assets/                美术与音乐（只放定稿素材）
└── src/                   Godot 4 工程
```

## 如何运行

1. 安装 Godot 4 稳定版。
2. 用 Godot 打开 `src/project.godot`。
3. 按 F5 运行，应看到一个深蓝色背景和标题文字。

## 注意

- 仓库里只放定稿素材，反复生成的废稿不要提交。
- 大文件（图片、音频）走 Git LFS，推送前请确认已执行 `git lfs install`。
