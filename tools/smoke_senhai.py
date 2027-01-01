"""在临时项目内用 Godot 4.7.2 验证退出、三层战斗、营地商店与武器灵锻。"""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


def main():
    tools = Path(__file__).resolve().parent
    engine = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("GODOT_EXE", "godot")
    console = Path(engine).with_name(Path(engine).stem + "_console.exe")
    if console.is_file():
        engine = str(console)
    with tempfile.TemporaryDirectory(prefix="senhai-smoke-") as folder:
        project = Path(folder) / "src"  # 编辑器存档位于工程上级的 savedata/
        shutil.copytree(tools.parent / "src", project, ignore=shutil.ignore_patterns(".godot"))
        env = dict(os.environ, APPDATA=folder, XDG_DATA_HOME=folder)

        def run(*args, expected=()):
            result = subprocess.run(
                [engine, "--headless", "--path", str(project), *args],
                env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                encoding="utf-8", errors="replace", timeout=180,
            )
            log = result.stdout
            if result.returncode or "ERROR:" in log or "WARNING:" in log or any(
                marker not in log for marker in expected
            ):
                print(log)
                raise SystemExit(f"Failed: {args}")
            print("PASS", args[-1], flush=True)
            if expected:
                print(log.strip())

        run("--import")
        shutil.copyfile(tools / "smoke_senhai.gd", project / "audit.gd")
        config = project / "project.godot"
        config.write_text(config.read_text(encoding="utf-8").replace(
            "[autoload]", '[autoload]\nAudit="*res://audit.gd"', 1
        ), encoding="utf-8")
        for mode, marker in [("title", "TITLE_OK"), ("close", "HUB_OK"),
                             ("voice", "HUB_OK"), ("full", "DARK_OK"),
                             ("loadout", "LOADOUT_OK"), ("wand", "WAND_OK"),
                             ("bow", "BOW_OK")]:
            run("--max-fps", "60", "--", mode, expected=[marker])


if __name__ == "__main__":
    main()
