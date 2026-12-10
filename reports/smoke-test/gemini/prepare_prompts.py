#!/usr/bin/env python3
"""生成 T1–T4 的 Gemini 提示词文件。

背景：2026-12-11 本机用 GEMINI_API_KEY 调用图像模型时，免费档返回
`limit: 0`（详见 reports/smoke-test/gemini/quota_probe.txt），无法在本地自动出图。
本脚本把提示词按 `prompts/图像提示词.md` 的固定部分展开成一个个 .txt，
既可以在 Gemini 网页版里逐条复制粘贴，也可以在额度可用后交给
`reports/smoke-test/gemini_gen.py` 自动跑。

用法：python reports/smoke-test/gemini/prepare_prompts.py
产物：reports/smoke-test/gemini/prompts/*.txt 与 T1-T4提示词汇总.md
"""

from pathlib import Path

BASE = Path(__file__).resolve().parent
PROMPTS = BASE / "prompts"

STYLE_GAME = """可爱卡通的赛璐璐平涂风格，清晰干净的深藏青色外轮廓线，不描内部线条，色块少，
低饱和的白色、雾蓝、藏青色调，深蓝墨绿色暗底，少量荧光青点缀，
轮廓简洁清晰，缩小后仍能辨认，画面干净，无文字，无水印，无界面"""

VIEW_GAME = "轻微的斜俯视视角，能看到角色的正面和头顶，也能看到地面"

HERO = """森林精灵美少女，浅金黄色高扎长马尾（发梢微泛荧光青）、小呆毛、尖尖的精灵耳，左耳侧发光青叶发饰，
身穿白与雾蓝色精灵叶领短裙（叶晶胸针、轻纱尾摆），不对称白丝（左高过膝带藏青腿环、右交叉绑带短袜，同款透肤蕾丝材质），藏青小皮鞋"""

STYLE_ILLUSTRATION = """精致通透的日系轻小说插画风格，纤细柔美的线条，宝石感通透眼眸，蓬松空气感发丝，
高密度蕾丝褶皱与服装配饰细节，柔和逆光与边缘光，
低饱和的白色、雾蓝、藏青色调，深蓝墨绿色暗底，蓝白色发光孢子，柔和光柱，
安静、温暖又略带忧伤的氛围，无文字，无水印"""

HERO_ILLUSTRATION = """一位森林精灵美少女，浅金黄色头发扎成高长马尾（发梢泛着淡淡的青色微光），头顶小呆毛，
尖尖的精灵耳，左耳侧别着发光的青叶发饰与小发卡，宝石蓝大眼睛，神情安静温柔，
身穿白色与雾蓝色相间的精灵叶领轻纱短裙（叶晶胸针、露肩轻纱袖、两侧叶纹纱摆），
同款透肤蕾丝材质的不对称白丝（左腿高过膝配藏青腿环，右腿交叉绑带荷叶边短袜），藏青玛丽珍小皮鞋"""

MAGENTA = """纯洋红色（#FF00FF）的纯色背景，主体完整居中，四周留出约 10% 的空白，主体不能碰到画布边缘"""

PROMPT_SET = {
    # ---- T1 风格一致性 ----
    "t1_room_bg": (
        STYLE_GAME + "。\n\n" + VIEW_GAME + "。"
        "\n\n画面内容：安静幽深的树海地牢房间地面，单屏室内场景，不滚屏。暗蓝色的苔藓地面，"
        "几处从树冠缝隙落下的柔和光斑，四周是粗壮的树根与青苔石块，画面里没有角色、没有敌人、"
        "没有道具，也没有界面元素。整体安静、温暖、略带忧伤。16:9 横构图，适合 1280 × 720 的游戏画面。"
    ),
    "t1_hero": (
        STYLE_GAME + "。\n\n" + HERO + "。\n\n" + VIEW_GAME + "。"
        "\n\n正面站立，全身，双手自然下垂，居中。" + MAGENTA + "正方形 1:1。"
    ),
    "t1_enemy_beetle": (
        STYLE_GAME + "。\n\n" + VIEW_GAME + "。"
        "\n\n一只发着暖橙色微光的森林甲虫，紫红色的小眼睛，圆滚滚的身体，"
        "背甲有青苔质感，被侵蚀但不恐怖，侧面朝右。" + MAGENTA + "正方形 1:1。"
    ),
    "t1_enemy_moth": (
        STYLE_GAME + "。\n\n" + VIEW_GAME + "。"
        "\n\n一只翅膀带雾蓝色鳞粉的森林巨蛾，紫红色的复眼，绒毛质感，"
        "翅膀边缘有破损但不血腥，侧面朝右。" + MAGENTA + "正方形 1:1。"
    ),
    "t1_item_icon": (
        STYLE_GAME + "。\n\n道具图标：一颗发着荧光青光的露珠，里面有一点点星光，"
        "底部托着两片小小的苔藓叶子，悬浮着的姿态，居中。" + MAGENTA + "正方形 1:1。"
    ),

    # ---- T2 主角一致性 ----
    "t2_master": (
        STYLE_ILLUSTRATION + "。\n\n" + HERO_ILLUSTRATION + "。"
        "\n\n全身角色设定图，正面站姿，双手自然下垂，纯浅灰色背景，细节清晰完整，"
        "适合作为后续所有插画与卡通造型的母版。竖构图 3:4。"
    ),
    "t2_front": (
        STYLE_ILLUSTRATION + "。\n\n" + HERO_ILLUSTRATION + "。"
        "\n\n参考图是同一个角色。保持发型、发色、服装、配饰、身材比例完全一致，"
        "画正面全身站姿，纯浅灰色背景。竖构图 3:4。"
    ),
    "t2_side": (
        STYLE_ILLUSTRATION + "。\n\n" + HERO_ILLUSTRATION + "。"
        "\n\n参考图是同一个角色。保持发型、发色、服装、配饰、身材比例完全一致，"
        "画侧面全身，面朝画面右侧，纯浅灰色背景。竖构图 3:4。"
    ),
    "t2_back": (
        STYLE_ILLUSTRATION + "。\n\n" + HERO_ILLUSTRATION + "。"
        "\n\n参考图是同一个角色。保持发型、发色、服装、配饰、身材比例完全一致，"
        "画背面全身，能看到高马尾的背面与裙摆，纯浅灰色背景。竖构图 3:4。"
    ),
    "t2_lookback": (
        STYLE_ILLUSTRATION + "。\n\n" + HERO_ILLUSTRATION + "。"
        "\n\n参考图是同一个角色。保持发型、发色、服装、配饰、身材比例完全一致，"
        "身体大致朝向观者，头微微转向一侧回望，能同时看到正脸和侧脸轮廓，半身偏全身，"
        "纯浅灰色背景。竖构图 3:4。"
    ),
    "t2_topdown": (
        STYLE_ILLUSTRATION + "。\n\n" + HERO_ILLUSTRATION + "。"
        "\n\n参考图是同一个角色。保持发型、发色、服装、配饰、身材比例完全一致，"
        "从斜上方俯视，能看到头顶、发旋、高马尾的走向与肩部，全身，纯浅灰色背景。竖构图 3:4。"
    ),
    "t2_cartoon": (
        STYLE_GAME + "。\n\n" + HERO + "。\n\n" + VIEW_GAME + "。"
        "\n\n参考图是这个角色的高清插画母版。把它简化为实机用的卡通平涂造型：保留浅金高马尾、"
        "白色短裙、不对称白丝的识别点，正面站立，全身，轮廓简洁，缩小到 48 × 48 像素仍能认出是她。"
        + MAGENTA + "正方形 1:1。"
    ),

    # ---- T3 道具图标 ----
    "t3_droplet": (
        STYLE_GAME + "。\n\n道具图标：一颗发着荧光青光的露珠，内部有一点点星光，" + MAGENTA + "正方形 1:1。"
    ),
    "t3_leaf": (
        STYLE_GAME + "。\n\n道具图标：一片卷曲的苔绿色叶子，叶脉是雾蓝色，边缘有一圈淡淡的荧光青描边，"
        + MAGENTA + "正方形 1:1。"
    ),
    "t3_mushroom": (
        STYLE_GAME + "。\n\n道具图标：一朵紫红色的小蘑菇，菌盖上有霜白色的斑点，菌柄是雾蓝色，"
        + MAGENTA + "正方形 1:1。"
    ),
    "t3_spore": (
        STYLE_GAME + "。\n\n道具图标：一颗发光的孢子球，内部有旋转的雾蓝色光尘，外面绕着一圈细小的光点，"
        + MAGENTA + "正方形 1:1。"
    ),

    # ---- T4 背景三层 ----
    "t4_ground": (
        STYLE_GAME + "。\n\n" + VIEW_GAME + "。"
        "\n\n只画地面层：幽深的树海地牢地面，暗蓝色苔藓与青苔石块，几处柔和光斑，"
        "画面里没有任何角色、敌人、道具与界面，也不要有上方的树冠和光柱。"
        "16:9 横构图，1280 × 720。"
    ),
    "t4_edge": (
        STYLE_GAME + "。\n\n" + VIEW_GAME + "。"
        "\n\n只画边缘遮挡层：画面四周粗壮的树根与青苔石壁，中间的整个区域留空。"
        "中间留空的部分必须用纯洋红色（#FF00FF）填充，方便后期抠掉；"
        "树根与石壁要完整、有体积感，边缘不能有白边。16:9 横构图，1280 × 720。"
    ),
    "t4_light": (
        STYLE_GAME + "。\n\n"
        "\n\n只画氛围层：从上方斜射下来的柔和光柱，以及飘浮的蓝白色发光孢子。"
        "没有地面、没有树根、没有角色。背景用纯洋红色（#FF00FF）填充，"
        "光柱和孢子要柔和、半透明。16:9 横构图，1280 × 720。"
    ),
}

ORDER = [
    ("T1 风格一致性", ["t1_room_bg", "t1_hero", "t1_enemy_beetle", "t1_enemy_moth", "t1_item_icon"]),
    ("T2 主角一致性", ["t2_master", "t2_front", "t2_side", "t2_back", "t2_lookback", "t2_topdown", "t2_cartoon"]),
    ("T3 道具图标", ["t3_droplet", "t3_leaf", "t3_mushroom", "t3_spore"]),
    ("T4 背景三层", ["t4_ground", "t4_edge", "t4_light"]),
]


def main():
    PROMPTS.mkdir(parents=True, exist_ok=True)
    for name, text in PROMPT_SET.items():
        (PROMPTS / f"{name}.txt").write_text(text + "\n", encoding="utf-8")

    lines = ["# T1–T4 提示词汇总", "",
             "> 由 `reports/smoke-test/gemini/prepare_prompts.py` 生成。",
             "> 每条都是完整的、可直接粘贴的提示词；固定风格段已经包含在内。",
             "> 网页版出图后，按括号里的文件名保存，交给本地执行者即可继续补测。", ""]
    for title, names in ORDER:
        lines.append(f"## {title}")
        lines.append("")
        for name in names:
            lines.append(f"### {name}.png")
            lines.append("")
            lines.append("```text")
            lines.append(PROMPT_SET[name])
            lines.append("```")
            lines.append("")
    (BASE / "T1-T4提示词汇总.md").write_text("\n".join(lines), encoding="utf-8")
    print(f"已生成 {len(PROMPT_SET)} 条提示词，汇总见 {BASE / 'T1-T4提示词汇总.md'}")


if __name__ == "__main__":
    main()
