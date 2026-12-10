# 精灵森海（Senhai）

一款以撒式俯视角肉鸽地牢游戏，带增量式的局外成长。你操控一位森林精灵，深入层层下降的树海，用光弹击退被侵蚀的生灵；每一局带回的孢子，都会成为让她走得更远的力量。

- 引擎：Godot 4
- 平台：PC（Windows）优先
- 性质：个人娱乐项目，不商用，自己玩或给朋友玩

## AI 分工

本项目由用户做决定，由几个 AI 平级协作完成。GLM 和 Gemini 都是共同设计者，都通盘了解项目并互相评审，分工按各自在哪台电脑上运行、擅长什么来定。完整说明见 `docs/COLLABORATION.md`。

| AI | 在哪里运行 | 负责什么 |
|---|---|---|
| **GLM** | 远程，不能操作用户的电脑 | **共同负责架构**：写设计文档和任务说明书，评审，远程诊断，维护 `STATE.md` |
| **Gemini**（网页版） | 远程 | **共同负责架构**：调研参考、提示词、概念图、音乐小样、设计与评审 |
| **Gemini 反重力** | 家里的电脑 | **本地执行者**：按任务说明书做日常开发、测试、素材入库，不负责设计 |
| **DeepSeek**（DSH） | 两台电脑 | 反重力额度用完后接手；在公司值班应急 |
| **GPT Astra** | 公司的电脑，能力最强 | 只做架构定盘、攻克难题、每月终审，每月一到两次 |

一项工作交给谁，取决于它需要在哪台电脑上做、谁更适合、花多少额度。GLM 和 Gemini 互相评审对方的工作，意见不一致时由用户裁决。

## 从这里开始

| 你是谁 | 先读什么 |
|---|---|
| 本地执行者（反重力、DeepSeek）第一次开工 | `START_HERE.md`（本地执行者的开工指南）→ `STATE.md` → `specs/` 里的当前任务 |
| 远程的共同设计者（Gemini 网页版）在对话丢失后需要重新了解项目 | `STATE.md` → `docs/GDD.md` → `docs/STYLE.md` → `docs/COLLABORATION.md` → `docs/decisions/` |
| 新加入的其他 AI agent | `STATE.md` → `docs/COLLABORATION.md`（AI 分工与交接规则）→ 最近一份 `reports/` 交接日志 |
| 想了解游戏设计 | `docs/GDD.md` |
| 要生成美术或音乐 | `docs/STYLE.md` → `prompts/` |
| 想知道某个决定为什么这么定 | `docs/decisions/` |

## 目录

```
senhai/
├── README.md              本文件
├── START_HERE.md          本地执行者（反重力、DeepSeek）的开工指南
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
