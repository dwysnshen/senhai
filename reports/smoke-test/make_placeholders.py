#!/usr/bin/env python3
"""冒烟测试用的占位素材生成脚本（不是正式美术素材）。

用途：本轮没有可用的生图渠道，T1/T2 的真实素材无法产出。为了让 T3 的抠图/检查
工具链和 T7 的引擎管线仍然能被验证，这里用 Pillow 按 docs/STYLE.md 的调色板画出
形状简单的占位图。占位图只验证"格式、透明通道、尺寸、缩放、导入"这些工程问题，
不验证画风和角色一致性。

产物：
    reports/smoke-test/icons/source/*.png   纯洋红底，模拟生图接口的兜底输出
    reports/smoke-test/layers/*.png         T4 的三层背景占位
    src/assets/smoke/*.png                  T7 场景实际导入的素材

用法：
    python reports/smoke-test/make_placeholders.py
"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ICON_SRC = ROOT / "reports/smoke-test/icons/source"
LAYERS = ROOT / "reports/smoke-test/layers"
SMOKE = ROOT / "src/assets/smoke"

MAGENTA = (0xFF, 0x00, 0xFF, 255)
NAVY_DARK = (0x0B, 0x1B, 0x2B, 255)   # 深渊蓝
NAVY = (0x1F, 0x3A, 0x5F, 255)        # 藏青
MIST = (0x8F, 0xB3, 0xC9, 255)        # 雾蓝
FROST = (0xEA, 0xF2, 0xF7, 255)       # 霜白
GLOW = (0x7F, 0xE3, 0xE0, 255)        # 荧光青
MOSS = (0x4F, 0x7F, 0x5C, 255)        # 苔绿
AMBER = (0xE8, 0xA2, 0x4B, 255)       # 暖橙
ROSE = (0xC4, 0x58, 0x6E, 255)        # 紫红


def canvas(size, color):
    image = Image.new("RGBA", size, color)
    return image, ImageDraw.Draw(image)


def icon_droplet():
    image, d = canvas((256, 256), MAGENTA)
    d.ellipse((78, 108, 178, 208), fill=GLOW, outline=NAVY, width=8)
    d.polygon([(128, 34), (78, 138), (178, 138)], fill=GLOW, outline=NAVY)
    d.ellipse((104, 150, 128, 174), fill=FROST)
    return image


def icon_leaf():
    image, d = canvas((256, 256), MAGENTA)
    d.polygon([(128, 30), (206, 128), (128, 226), (50, 128)],
              fill=MOSS, outline=NAVY)
    d.line((128, 52, 128, 204), fill=FROST, width=6)
    d.line((64, 128, 192, 128), fill=FROST, width=5)
    return image


def icon_mushroom():
    image, d = canvas((256, 256), MAGENTA)
    d.pieslice((44, 40, 212, 178), 180, 360, fill=ROSE, outline=NAVY, width=8)
    d.rounded_rectangle((104, 130, 152, 216), 16, fill=FROST, outline=NAVY, width=8)
    d.ellipse((86, 80, 116, 106), fill=FROST)
    d.ellipse((146, 72, 178, 100), fill=FROST)
    return image


def icon_beetle():
    image, d = canvas((256, 256), MAGENTA)
    d.ellipse((56, 84, 200, 212), fill=AMBER, outline=NAVY, width=8)
    d.line((128, 92, 128, 206), fill=NAVY, width=8)
    d.ellipse((102, 118, 124, 142), fill=NAVY)
    d.ellipse((136, 118, 158, 142), fill=NAVY)
    d.line((96, 60, 70, 26), fill=NAVY, width=8)
    d.line((160, 60, 186, 26), fill=NAVY, width=8)
    return image


def hero():
    """48x48 实机占位：金发高马尾 + 白裙的小人，带深藏青外轮廓。"""
    image, d = canvas((48, 48), (0, 0, 0, 0))
    outline = NAVY_DARK
    # 裙摆
    d.polygon([(17, 26), (31, 26), (35, 42), (13, 42)], fill=FROST, outline=outline)
    d.line((17, 30, 31, 30), fill=MIST, width=2)
    # 头
    d.ellipse((17, 9, 31, 23), fill=MIST, outline=outline)
    # 头发
    d.pieslice((16, 7, 32, 23), 180, 360, fill=FROST, outline=outline)
    # 高马尾
    d.line((30, 10, 38, 24), fill=FROST, width=5)
    d.line((31, 11, 39, 25), fill=outline, width=1)
    # 眼睛
    d.point((22, 17), fill=NAVY)
    d.point((27, 17), fill=NAVY)
    # 腿与不对称白丝
    d.line((19, 42, 19, 46), fill=FROST, width=3)
    d.line((29, 42, 29, 44), fill=FROST, width=3)
    # 发光叶饰
    d.point((33, 12), fill=GLOW)
    return image


def beetle_enemy():
    image, d = canvas((32, 32), (0, 0, 0, 0))
    d.ellipse((6, 10, 26, 28), fill=AMBER, outline=NAVY_DARK)
    d.line((16, 12, 16, 26), fill=NAVY_DARK)
    d.ellipse((10, 17, 13, 21), fill=ROSE)
    d.line((11, 8, 7, 3), fill=NAVY_DARK)
    d.line((21, 8, 25, 3), fill=NAVY_DARK)
    return image


def mushroom_enemy():
    image, d = canvas((32, 32), (0, 0, 0, 0))
    d.pieslice((4, 5, 28, 25), 180, 360, fill=ROSE, outline=NAVY_DARK)
    d.rounded_rectangle((12, 17, 20, 29), 3, fill=FROST, outline=NAVY_DARK)
    d.ellipse((8, 10, 12, 14), fill=FROST)
    d.ellipse((20, 9, 24, 13), fill=FROST)
    return image


def ground_layer():
    """1280x720 地面层：暗底 + 苔绿斑块 + 淡淡的地面纹路。"""
    image, d = canvas((1280, 720), NAVY_DARK)
    for i in range(40):
        x = (i * 167) % 1240
        y = 90 + (i * 97) % 560
        d.ellipse((x, y, x + 150, y + 70), fill=(0x14, 0x27, 0x33, 255))
    for i in range(18):
        x = 40 + (i * 211) % 1180
        y = 160 + (i * 149) % 500
        d.ellipse((x, y, x + 90, y + 44), fill=(0x1B, 0x33, 0x2A, 255))
        d.ellipse((x + 10, y + 8, x + 60, y + 32), fill=(0x24, 0x42, 0x33, 255))
    d.rectangle((0, 0, 1280, 60), fill=(0x06, 0x12, 0x1C, 255))
    return image


def edge_layer():
    """1280x720 边缘遮挡层：四周的树根与石壁，带透明通道。"""
    image, d = canvas((1280, 720), (0, 0, 0, 0))
    # 上边缘树根
    for i in range(0, 1280, 90):
        d.arc((i - 40, -70, i + 110, 90), 20, 160, fill=NAVY, width=26)
    # 下边缘
    for i in range(0, 1280, 110):
        d.arc((i - 40, 650, i + 130, 810), 200, 340, fill=NAVY, width=30)
    # 左右石壁
    for y in range(0, 720, 120):
        d.arc((-60, y - 40, 100, y + 120), 280, 60, fill=(0x16, 0x2A, 0x47, 255), width=40)
        d.arc((1180, y - 40, 1340, y + 120), 120, 260, fill=(0x16, 0x2A, 0x47, 255), width=40)
    return image


def light_layer():
    """1280x720 氛围层：光柱与孢子，带透明通道。"""
    image, d = canvas((1280, 720), (0, 0, 0, 0))
    for x, width, alpha in ((240, 90, 26), (520, 60, 18), (860, 120, 30), (1120, 70, 20)):
        d.polygon([(x - width // 3, 0), (x + width // 3, 0),
                   (x + width, 720), (x - width, 720)],
                  fill=(0x8F, 0xB3, 0xC9, alpha))
    for i in range(70):
        x = (i * 313) % 1280
        y = (i * 197) % 720
        r = 2 + (i % 3)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(0x7F, 0xE3, 0xE0, 90))
    return image


def main():
    for folder in (ICON_SRC, LAYERS, SMOKE):
        folder.mkdir(parents=True, exist_ok=True)

    for name, builder in (("icon_droplet", icon_droplet), ("icon_leaf", icon_leaf),
                          ("icon_mushroom", icon_mushroom), ("icon_beetle", icon_beetle)):
        builder().save(ICON_SRC / f"{name}_raw.png")

    ground_layer().convert("RGB").save(LAYERS / "layer_ground.png")
    edge_layer().save(LAYERS / "layer_edge.png")
    light_layer().save(LAYERS / "layer_light.png")

    hero().save(SMOKE / "hero_placeholder.png")
    beetle_enemy().save(SMOKE / "enemy_beetle_placeholder.png")
    mushroom_enemy().save(SMOKE / "enemy_mushroom_placeholder.png")
    ground_layer().convert("RGB").save(SMOKE / "layer_ground.png")
    edge_layer().save(SMOKE / "layer_edge.png")
    light_layer().save(SMOKE / "layer_light.png")
    print("占位素材已生成：icons/source、layers、src/assets/smoke")


if __name__ == "__main__":
    main()
