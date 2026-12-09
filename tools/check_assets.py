#!/usr/bin/env python3
"""素材检查脚本：检查 PNG 素材的透明背景、边缘和对比度，并生成缩小预览。

用法：
    python tools/check_assets.py <目录或文件> [更多目录或文件]
        [--bg 0B1B2B] [--sizes 16 32 48 64] [--preview <输出目录>]

检查项：
    1. 必须带透明通道。
    2. 四周 1 像素的边缘必须完全透明（否则拼图集时会带入背景色）。
    3. 不透明部分与暗色背景的亮度对比（只提示，不判为失败）。

有任何一项失败时，退出码为 1。

依赖：Pillow（pip install Pillow）
"""

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # pragma: no cover
    print("缺少 Pillow，请先执行：pip install Pillow")
    sys.exit(2)

CONTRAST_THRESHOLD = 1.5


def luminance(rgb):
    """计算相对亮度。"""

    def channel(value):
        value = value / 255
        return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4

    r, g, b = rgb
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)


def check_image(path, bg_luminance):
    """检查一张图，返回 (是否通过, 说明列表)。"""
    notes = []
    image = Image.open(path)

    if path.suffix.lower() != ".png":
        return False, [f"不是 PNG 文件（{path.suffix}）"]

    has_alpha = image.mode in ("RGBA", "LA") or (
        image.mode == "P" and "transparency" in image.info
    )
    if not has_alpha:
        return False, [f"没有透明通道（模式 {image.mode}）"]

    rgba = image.convert("RGBA")
    width, height = rgba.size
    alpha = rgba.getchannel("A")
    notes.append(f"尺寸 {width}x{height}")

    # 边缘 1 像素必须完全透明
    border = list(alpha.crop((0, 0, width, 1)).getdata())
    border += list(alpha.crop((0, height - 1, width, height)).getdata())
    border += list(alpha.crop((0, 0, 1, height)).getdata())
    border += list(alpha.crop((width - 1, 0, width, height)).getdata())
    if any(value > 0 for value in border):
        return False, notes + ["边缘 1 像素内有不透明像素"]

    # 不透明部分的平均亮度，与背景对比
    opaque = [(r, g, b) for r, g, b, a in rgba.getdata() if a > 128]
    if not opaque:
        return False, notes + ["整张图都是透明的"]
    foreground = sum(luminance(pixel) for pixel in opaque) / len(opaque)
    ratio = (max(foreground, bg_luminance) + 0.05) / (min(foreground, bg_luminance) + 0.05)
    if ratio < CONTRAST_THRESHOLD:
        notes.append(f"提示：与暗底的亮度对比偏低（{ratio:.2f}）")
    else:
        notes.append(f"亮度对比 {ratio:.2f}")

    return True, notes


def make_previews(path, sizes, preview_dir):
    """按给定尺寸生成缩小预览图。"""
    image = Image.open(path).convert("RGBA")
    preview_dir.mkdir(parents=True, exist_ok=True)
    made = []
    for size in sizes:
        scale = size / max(image.size)
        resized = image.resize(
            (max(1, round(image.width * scale)), max(1, round(image.height * scale))),
            Image.LANCZOS,
        )
        # 铺在暗底上，模拟游戏里的显示效果
        canvas = Image.new("RGBA", resized.size, (0x0B, 0x1B, 0x2B, 255))
        canvas.alpha_composite(resized)
        target = preview_dir / f"{path.stem}_{size}.png"
        canvas.convert("RGB").save(target)
        made.append(target.name)
    return made


def main():
    parser = argparse.ArgumentParser(description="检查 PNG 素材的透明背景与边缘")
    parser.add_argument("inputs", nargs="+", help="目录或文件")
    parser.add_argument("--bg", default="0B1B2B", help="背景色的十六进制值，默认 0B1B2B")
    parser.add_argument("--sizes", nargs="*", type=int, default=[16, 32, 48, 64],
                        help="生成预览的尺寸，默认 16 32 48 64")
    parser.add_argument("--preview", help="预览图的输出目录；不填则不生成")
    args = parser.parse_args()

    try:
        bg_rgb = tuple(int(args.bg[i:i + 2], 16) for i in (0, 2, 4))
    except ValueError:
        parser.error("--bg 必须是 6 位十六进制颜色值，例如 0B1B2B")
    bg_luminance = luminance(bg_rgb)

    files = []
    for item in args.inputs:
        item = Path(item)
        if item.is_dir():
            files.extend(sorted(item.glob("*.png")))
        elif item.exists():
            files.append(item)
        else:
            print(f"找不到：{item}")
    if not files:
        print("没有找到 PNG 文件。")
        sys.exit(1)

    failed = 0
    for path in files:
        try:
            passed, notes = check_image(path, bg_luminance)
        except Exception as error:  # 图片损坏等情况
            passed, notes = False, [f"无法读取：{error}"]
        status = "通过" if passed else "失败"
        print(f"[{status}] {path.name}：" + "；".join(notes))
        if not passed:
            failed += 1

    if args.preview:
        made = sum((make_previews(path, args.sizes, Path(args.preview)) for path in files), [])
        print(f"已生成 {len(made)} 张预览图，位于 {args.preview}")

    print(f"共检查 {len(files)} 个文件，失败 {failed} 个。")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    try:
        sys.stdout.reconfigure(errors="replace")
    except AttributeError:
        pass
    main()
