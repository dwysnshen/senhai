#!/usr/bin/env python3
"""抠图脚本：去掉纯色背景，输出带透明通道的 PNG。

用在生图接口给不出干净透明背景的时候：生成时用纯色背景（推荐纯洋红 FF00FF），
再用本脚本去掉背景并清理边缘，最后交给 check_assets.py 检查。

用法：
    python tools/remove_bg.py <目录或文件> [更多目录或文件]
        [--color FF00FF] [--tolerance 40] [--erode 1] [--out <输出目录>]

参数：
    --color      背景色的十六进制值。不填时取四个角的平均颜色。
    --tolerance   判断"属于背景"的容差，0 到 255，默认 40。背景有杂色时调大，
                 主体里有接近背景的颜色时调小。
    --erode      向内收缩的像素数，默认 1。用来去掉主体边缘染上背景色的一圈。
                 边缘仍有杂色时改为 2。
    --out        输出目录。不填时输出到输入文件旁边，文件名加 _cut。

做法：
    1. 与背景色的差异不超过容差的像素算作背景，但只去掉与画布边缘相连的那部分，
       主体内部与背景同色的地方（例如衣服上的粉色装饰）会保留。
    2. 主体向内收缩后再轻微羽化，去掉边缘的杂色。
    3. 输出 RGBA 的 PNG。

不指定 --out 时不会覆盖输入文件。主体碰到画布边缘时会给出提示，
这样的素材过不了 check_assets.py，需要重新生成并在四周留白。

依赖：Pillow（pip install Pillow）
"""

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image, ImageChops, ImageDraw, ImageFilter
except ImportError:  # pragma: no cover
    print("缺少 Pillow，请先执行：pip install Pillow")
    sys.exit(2)

INPUT_SUFFIXES = (".png", ".jpg", ".jpeg", ".webp")
FILL_VALUE = 128  # 临时标记"与边缘相连的背景"用的数值
SEED_STEP = 4  # 沿画布边缘取种子的间隔（像素）


def parse_color(text):
    """把 6 位十六进制颜色转成 (r, g, b)，格式不对时返回 None。"""

    if len(text) != 6:
        return None
    try:
        return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))
    except ValueError:
        return None


def estimate_background(rgb):
    """取四个角的平均颜色作为背景色，返回 (背景色, 四角是否一致)。"""

    width, height = rgb.size
    corners = [rgb.getpixel((0, 0)), rgb.getpixel((width - 1, 0)),
               rgb.getpixel((0, height - 1)), rgb.getpixel((width - 1, height - 1))]
    average = tuple(sum(pixel[i] for pixel in corners) // 4 for i in range(3))
    spread = max(max(pixel[i] for pixel in corners) - min(pixel[i] for pixel in corners)
                 for i in range(3))
    return average, spread <= 24


def remove_background(image, bg_rgb, tolerance, erode):
    """去掉背景，返回 (RGBA 图像, 去掉的像素占比, 主体是否碰到画布边缘)。"""

    rgb = image.convert("RGB")
    width, height = rgb.size

    # 与背景色的差异：0 表示完全相同，越大越不像背景
    diff = ImageChops.difference(rgb, Image.new("RGB", rgb.size, bg_rgb)).convert("L")
    is_subject = diff.point(lambda value: 255 if value > tolerance else 0)

    # 只把与画布边缘相连的背景标记出来，主体内部的同色区域保留
    marks = is_subject.point(lambda value: 0 if value == 255 else 255)
    seeds = [(x, y) for x in range(0, width, SEED_STEP) for y in (0, height - 1)]
    seeds += [(x, y) for y in range(0, height, SEED_STEP) for x in (0, width - 1)]
    for seed in seeds:
        if marks.getpixel(seed) == 255:
            ImageDraw.floodfill(marks, seed, FILL_VALUE, thresh=0)
    is_edge_background = marks.point(lambda value: 255 if value == FILL_VALUE else 0)

    alpha = is_edge_background.point(lambda value: 0 if value == 255 else 255)

    # 主体向内收缩，去掉染上背景色的一圈，再轻微羽化
    if erode > 0:
        alpha = alpha.filter(ImageFilter.MinFilter(2 * erode + 1))
    alpha = alpha.filter(ImageFilter.GaussianBlur(0.5))

    # 四周 1 像素不允许残留，否则拼图集时会带入背景色
    border = Image.new("L", (width, height), 255)
    inner = ImageDraw.Draw(border)
    inner.rectangle((1, 1, width - 2, height - 2), fill=0)
    touches_edge = any(alpha_point > 0 and border_point > 0
                       for alpha_point, border_point in zip(alpha.getdata(), border.getdata()))
    alpha = Image.composite(Image.new("L", (width, height), 0), alpha, border)

    removed = sum(1 for value in alpha.getdata() if value == 0) / (width * height)
    result = rgb.convert("RGBA")
    result.putalpha(alpha)
    return result, removed, touches_edge


def output_path_for(source, out_dir):
    """决定输出文件的路径。"""

    if out_dir:
        return Path(out_dir) / f"{source.stem}.png"
    return source.with_name(f"{source.stem}_cut.png")


def main():
    parser = argparse.ArgumentParser(description="去掉纯色背景，输出带透明通道的 PNG")
    parser.add_argument("inputs", nargs="+", help="目录或文件")
    parser.add_argument("--color", help="背景色的十六进制值，例如 FF00FF；不填则取四角的平均颜色")
    parser.add_argument("--tolerance", type=int, default=40, help="判断背景的容差，默认 40")
    parser.add_argument("--erode", type=int, default=1, help="向内收缩的像素数，默认 1")
    parser.add_argument("--out", help="输出目录；不填则输出到输入文件旁边，文件名加 _cut")
    args = parser.parse_args()

    if not 0 <= args.tolerance <= 255:
        parser.error("--tolerance 必须在 0 到 255 之间")
    if args.erode < 0:
        parser.error("--erode 不能为负数")
    fixed_color = parse_color(args.color) if args.color else None
    if args.color and fixed_color is None:
        parser.error("--color 必须是 6 位十六进制颜色值，例如 FF00FF")

    files = []
    for item in args.inputs:
        item = Path(item)
        if item.is_dir():
            files.extend(sorted(path for path in item.iterdir()
                                if path.suffix.lower() in INPUT_SUFFIXES))
        elif item.exists():
            files.append(item)
        else:
            print(f"找不到：{item}")
    if not files:
        print("没有找到图片文件。")
        sys.exit(1)

    if args.out:
        Path(args.out).mkdir(parents=True, exist_ok=True)

    failed = 0
    for source in files:
        try:
            image = Image.open(source)
            if fixed_color:
                bg_rgb, corners_match = fixed_color, True
            else:
                bg_rgb, corners_match = estimate_background(image.convert("RGB"))
                if not corners_match:
                    print(f"[提示] {source.name}：四个角的颜色不一致，可能不是纯色背景，"
                          f"建议用 --color 指定背景色")
            result, removed, touches_edge = remove_background(
                image, bg_rgb, args.tolerance, args.erode)
            target = output_path_for(source, args.out)
            result.save(target)
        except Exception as error:  # 图片损坏等情况
            failed += 1
            print(f"[失败] {source.name}：无法处理（{error}）")
            continue

        notes = [f"背景色 {''.join(f'{value:02X}' for value in bg_rgb)}",
                 f"去掉 {removed:.0%} 的面积"]
        if removed < 0.05:
            notes.append("提示：几乎没去掉东西，背景色可能不对")
            failed += 1
        elif removed > 0.95:
            notes.append("提示：几乎整张图都被去掉了，容差可能太大")
            failed += 1
        if touches_edge:
            notes.append("提示：主体碰到了画布边缘，需要在四周留白后重新生成")
        print(f"[完成] {source.name} → {target.name}：" + "；".join(notes))

    print(f"共处理 {len(files)} 个文件，需要检查 {failed} 个。")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    try:
        sys.stdout.reconfigure(errors="replace")
    except AttributeError:
        pass
    main()
