#!/usr/bin/env python3
"""把 Gemini 网页版出的图处理成可进引擎的素材，并生成 T1–T4 的对比证据。

输入：reports/smoke-test/gemini/inbox/ 下按 README 命名的 PNG。
输出：
    reports/smoke-test/gemini/t1/  T1 抠图与「五张一组」对比图
    reports/smoke-test/gemini/t2/  T2 六视图拼图与 64 像素对照
    reports/smoke-test/gemini/t3/  T3 四个图标（256 × 256）、预览、32 像素对照
    reports/smoke-test/gemini/t4/  T4 三层与叠合预览
    src/assets/smoke/gemini/       Godot 场景用的成品

抠图：AI 图的洋红常被发丝、光柱围成封闭色块，项目里的 tools/remove_bg.py 用的是
"从画布边缘连通"的策略，会把这些封闭洋红误当成主体保留下来（实测主角发缝、孢子
外圈都出现了洋红残留）。所以这里改为按颜色键整幅抠除，再向内收缩去掉混色边。

用法：python reports/smoke-test/gemini/process_images.py
"""

import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[3]
BASE = ROOT / "reports/smoke-test/gemini"
INBOX = BASE / "inbox"
T1, T2, T3, T4 = BASE / "t1", BASE / "t2", BASE / "t3", BASE / "t4"
GODOT = ROOT / "src/assets/smoke/gemini"
BG = (0x0B, 0x1B, 0x2B, 255)


def log(text):
    print(text, flush=True)


def require(name):
    path = INBOX / name
    if not path.exists():
        sys.exit(f"缺少输入文件：{path}")
    return path


def matte_magenta(image, low=70, high=190, erode=1, blur=0.6):
    """软边抠掉洋红，并反解掉洋红反光。

    remove_bg.py 用"从画布边缘连通"的策略：AI 图里洋红常被发丝、光柱围成封闭
    色块，会被误当成主体保留（发缝、孢子外圈都出现过）。但简单硬阈值 + 腐蚀 2 像素
    又会削掉手指、薄纱裙摆这类细部。

    这里按"与洋红的距离"给出 0 到 1 的软 alpha，再按 C = a·F + (1-a)·洋红 反解
    前景色 F，最后腐蚀 1 像素切掉最外圈混色。既保留细部，也不留紫边。
    """
    import numpy as np

    rgb = np.array(image.convert("RGB")).astype(np.float32)
    magenta = np.array([255.0, 0.0, 255.0])
    distance = np.sqrt(((rgb - magenta) ** 2).sum(axis=2))
    alpha = np.clip((distance - low) / (high - low), 0.0, 1.0)

    safe = np.maximum(alpha, 1e-3)[..., None]
    foreground = np.clip((rgb - (1 - safe) * magenta) / safe, 0, 255)

    alpha_image = Image.fromarray((alpha * 255).astype("uint8"))
    if erode > 0:
        alpha_image = alpha_image.filter(ImageFilter.MinFilter(2 * erode + 1))
    if blur > 0:
        alpha_image = alpha_image.filter(ImageFilter.GaussianBlur(blur))

    stacked = np.dstack([foreground, np.array(alpha_image)]).astype("uint8")
    return Image.fromarray(stacked, "RGBA")


def fit_cover(image, size):
    """等比缩放到能盖住 size，再居中裁切。"""
    target_w, target_h = size
    scale = max(target_w / image.width, target_h / image.height)
    resized = image.resize((max(1, round(image.width * scale)),
                            max(1, round(image.height * scale))), Image.LANCZOS)
    left = (resized.width - target_w) // 2
    top = (resized.height - target_h) // 2
    return resized.crop((left, top, left + target_w, top + target_h))


def paste_center(canvas, sprite, center, height):
    scale = height / sprite.height
    resized = sprite.resize((max(1, round(sprite.width * scale)), height), Image.LANCZOS)
    x = round(center[0] - resized.width / 2)
    y = round(center[1] - height / 2)
    canvas.alpha_composite(resized, (x, y))


def build_t1():
    log("== T1：抠图与五张一组对比 ==")
    names = ["t1_hero", "t1_enemy_beetle", "t1_enemy_moth", "t1_item_icon"]
    cut_dir = T1 / "cut"
    cut_dir.mkdir(parents=True, exist_ok=True)
    cut = {}
    for name in names:
        cut[name] = matte_magenta(Image.open(require(f"{name}.png")))
        cut[name].save(cut_dir / f"{name}.png")
        log(f"[完成] {name}.png：软边抠图（去洋红反光）")

    hero = cut["t1_hero"]
    beetle = cut["t1_enemy_beetle"]
    moth = cut["t1_enemy_moth"]
    icon = cut["t1_item_icon"]

    room = fit_cover(Image.open(require("t1_room_bg.png")).convert("RGB"), (1280, 720))
    sheet = room.convert("RGBA")
    paste_center(sheet, hero, (470, 360), 220)
    paste_center(sheet, beetle, (800, 300), 96)
    paste_center(sheet, moth, (980, 470), 110)
    paste_center(sheet, icon, (250, 560), 96)
    sheet.convert("RGB").save(T1 / "t1_sheet.png")
    log(f"已生成 {T1 / 't1_sheet.png'}")

    for source, target in ((hero, "hero"), (beetle, "enemy_beetle"),
                           (moth, "enemy_moth"), (icon, "item_icon")):
        source.save(T1 / f"{target}.png")
    return hero, beetle, moth, icon


def build_t2():
    log("== T2：六视图与 64 像素对照 ==")
    order = ["t2_master", "t2_front", "t2_side", "t2_back", "t2_lookback", "t2_topdown"]
    images = [Image.open(require(f"{name}.png")).convert("RGB") for name in order]

    cell_w, cell_h, gap = 280, 373, 16
    sheet = Image.new("RGB", (3 * cell_w + 4 * gap, 2 * cell_h + 3 * gap), BG[:3])
    for index, image in enumerate(images):
        column, row = index % 3, index // 3
        sheet.paste(image.resize((cell_w, cell_h), Image.LANCZOS),
                    (gap + column * (cell_w + gap), gap + row * (cell_h + gap)))
    sheet.save(T2 / "t2_sheet.png")
    log(f"已生成 {T2 / 't2_sheet.png'}")

    cartoon = matte_magenta(Image.open(require("t2_cartoon.png")))
    cartoon.save(T2 / "t2_cartoon_cut.png")

    items = [image.convert("RGBA") for image in images] + [cartoon]
    smalls = []
    for image in items:
        height = 64
        width = max(1, round(image.width * height / image.height))
        smalls.append(image.resize((width, height), Image.LANCZOS))

    padding = 20
    row1 = sum(item.width for item in smalls) + padding * (len(smalls) + 1)
    zoom = [item.resize((item.width * 4, item.height * 4), Image.NEAREST) for item in smalls]
    row2 = sum(item.width for item in zoom) + padding * (len(zoom) + 1)
    width = max(row1, row2)
    height = 64 + 256 + padding * 3
    sheet64 = Image.new("RGBA", (width, height), BG)
    x = padding
    for item in smalls:
        sheet64.alpha_composite(item, (x, padding))
        x += item.width + padding
    x = padding
    for item in zoom:
        sheet64.alpha_composite(item, (x, padding * 2 + 64))
        x += item.width + padding
    sheet64.convert("RGB").save(T2 / "t2_64px.png")
    log(f"已生成 {T2 / 't2_64px.png'}")
    cartoon.save(GODOT / "hero_cartoon.png")
    return cartoon


def build_t3():
    log("== T3：图标抠图、缩放与检查 ==")
    names = ["t3_droplet", "t3_leaf", "t3_mushroom", "t3_spore"]
    cut_dir = T3 / "cut"
    cut_dir.mkdir(parents=True, exist_ok=True)
    for name in names:
        image = matte_magenta(Image.open(require(f"{name}.png")))
        image.save(cut_dir / f"{name}.png")
        log(f"[完成] {name}.png：软边抠图（去洋红反光）")

    icons_dir = T3 / "icons"
    icons_dir.mkdir(parents=True, exist_ok=True)
    for name in names:
        image = Image.open(cut_dir / f"{name}.png").convert("RGBA")
        image.resize((256, 256), Image.LANCZOS).save(icons_dir / f"{name}.png")

    check = subprocess.run(
        [sys.executable, str(ROOT / "tools/check_assets.py"), str(icons_dir),
         "--sizes", "16", "32", "64", "--preview", str(T3 / "preview")],
        capture_output=True, text=True, encoding="utf-8", errors="replace")
    (T3 / "tooling.log").write_text(check.stdout + check.stderr, encoding="utf-8")
    log(check.stdout.strip())

    # 32 像素实尺寸 + 4 倍放大对照
    previews = [Image.open(icons_dir / f"{name}.png").convert("RGBA") for name in names]
    smalls = [image.resize((32, 32), Image.LANCZOS) for image in previews]
    sheet = Image.new("RGBA", (4 * 140 + 40, 260), BG)
    for index, small in enumerate(smalls):
        x = 40 + index * 140
        sheet.alpha_composite(small, (x, 40))
        sheet.alpha_composite(small.resize((128, 128), Image.NEAREST), (x - 16, 110))
    sheet.convert("RGB").save(T3 / "contact_32px.png")
    log(f"已生成 {T3 / 'contact_32px.png'}")
    return [Image.open(icons_dir / f"{name}.png").convert("RGBA") for name in names]


def build_t4():
    log("== T4：三层背景 ==")
    layers = T4 / "layers"
    layers.mkdir(parents=True, exist_ok=True)

    ground = fit_cover(Image.open(require("t4_ground.png")).convert("RGB"), (1280, 720))
    ground.save(layers / "layer_ground.png")

    light = matte_magenta(Image.open(require("t4_light.png")), low=50, high=160, erode=0, blur=1.0)
    # 白色光柱压在洋红上会带上紫色反光：按亮度重新染成调色板的雾蓝，去掉偏色
    luminance = light.convert("L")
    mist = Image.new("RGBA", light.size, (0xBF, 0xD8, 0xE8, 255))
    alpha = ImageChops.multiply(luminance, light.getchannel("A"))
    alpha = alpha.point(lambda value: int(value * 0.5))
    alpha = alpha.filter(ImageFilter.GaussianBlur(1.5))
    mist.putalpha(alpha)
    light = fit_cover(mist, (1280, 720))
    light.save(layers / "layer_light.png")

    edge = matte_magenta(Image.open(require("t4_edge.png")), low=70, high=190, erode=1)
    edge = fit_cover(edge, (1280, 720))
    edge.save(layers / "layer_edge.png")

    composite = ground.convert("RGBA")
    composite.alpha_composite(edge)
    composite.alpha_composite(light)
    composite.convert("RGB").save(T4 / "t4_composite.png")
    log(f"已生成 {T4 / 't4_composite.png'}")

    for name in ("layer_ground", "layer_edge", "layer_light"):
        Image.open(layers / f"{name}.png").save(GODOT / f"{name}.png")
    return ground, edge, light


def main():
    for folder in (T1, T2, T3, T4, GODOT, GODOT / "icons"):
        folder.mkdir(parents=True, exist_ok=True)

    hero, beetle, moth, icon = build_t1()
    hero.save(GODOT / "hero.png")
    beetle.save(GODOT / "enemy_beetle.png")
    moth.save(GODOT / "enemy_moth.png")
    build_t2()
    icons = build_t3()
    for name, image in zip(["icon_droplet", "icon_leaf", "icon_mushroom", "icon_spore"], icons):
        image.save(GODOT / "icons" / f"{name}.png")
    build_t4()
    log("== 全部处理完成 ==")
    log(f"Godot 素材目录：{GODOT}")


if __name__ == "__main__":
    main()
