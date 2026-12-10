#!/usr/bin/env python3
"""调用 Gemini 生图接口的本地小工具（T-000 冒烟测试专用）。

密钥只从环境变量 GEMINI_API_KEY 读取：不打印、不写进日志、不写进命令行参数。

用法：
    python reports/smoke-test/gemini_gen.py --prompt-file <文件> --out <图片路径>
        [--model gemini-3-pro-image] [--ref <参考图> ...] [--aspect 16:9]
        [--image-size 2K] [--no-image-config]

日志（提示词、模型、耗时、输出尺寸）追加到 --log 指定的 JSONL，默认
reports/smoke-test/generation_log.jsonl。
"""

import argparse
import base64
import json
import mimetypes
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

API_ROOT = "https://generativelanguage.googleapis.com/v1beta"
DEFAULT_MODEL = "gemini-3-pro-image"
RETRY_LIMIT = 3


def load_key():
    key = os.environ.get("GEMINI_API_KEY")
    if not key:
        sys.exit("缺少环境变量 GEMINI_API_KEY")
    return key


def build_parts(prompt_text, references):
    parts = [{"text": prompt_text}]
    for path in references:
        data = Path(path).read_bytes()
        mime = mimetypes.guess_type(path)[0] or "image/png"
        parts.append({
            "inlineData": {
                "mimeType": mime,
                "data": base64.b64encode(data).decode("ascii"),
            }
        })
    return parts


def request_image(key, model, prompt_text, references, aspect, image_size, use_image_config):
    body = {
        "contents": [{"role": "user", "parts": build_parts(prompt_text, references)}],
        "generationConfig": {"responseModalities": ["TEXT", "IMAGE"]},
    }
    if use_image_config:
        image_config = {}
        if aspect:
            image_config["aspectRatio"] = aspect
        if image_size:
            image_config["imageSize"] = image_size
        if image_config:
            body["generationConfig"]["imageConfig"] = image_config

    url = f"{API_ROOT}/models/{model}:generateContent"
    request = urllib.request.Request(
        url,
        data=json.dumps(body).encode("utf-8"),
        headers={"Content-Type": "application/json", "x-goog-api-key": key},
        method="POST",
    )
    with urllib.request.urlopen(request, timeout=180) as response:
        return json.load(response)


def extract_image(payload):
    for candidate in payload.get("candidates", []):
        for part in candidate.get("content", {}).get("parts", []):
            inline = part.get("inlineData")
            if inline and inline.get("data"):
                return base64.b64decode(inline["data"]), inline.get("mimeType", "image/png")
    return None, None


def main():
    parser = argparse.ArgumentParser(description="调用 Gemini 生图")
    parser.add_argument("--prompt-file", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--model", default=DEFAULT_MODEL)
    parser.add_argument("--ref", action="append", default=[])
    parser.add_argument("--aspect")
    parser.add_argument("--image-size")
    parser.add_argument("--no-image-config", action="store_true")
    parser.add_argument("--log", default="reports/smoke-test/generation_log.jsonl")
    parser.add_argument("--note", default="")
    args = parser.parse_args()

    key = load_key()
    prompt_text = Path(args.prompt_file).read_text(encoding="utf-8").strip()
    output = Path(args.out)
    output.parent.mkdir(parents=True, exist_ok=True)

    started = time.time()
    last_error = None
    payload = None
    for attempt in range(1, RETRY_LIMIT + 1):
        try:
            payload = request_image(
                key, args.model, prompt_text, args.ref,
                args.aspect, args.image_size, not args.no_image_config)
            break
        except urllib.error.HTTPError as error:
            detail = error.read().decode("utf-8", "replace")[:400]
            last_error = f"HTTP {error.code}: {detail}"
            if error.code in (429, 500, 503):
                time.sleep(5 * attempt)
                continue
            break
        except Exception as error:  # 网络问题等
            last_error = str(error)
            time.sleep(3 * attempt)
    elapsed = time.time() - started

    image_bytes, mime = (None, None)
    text_parts = []
    if payload:
        image_bytes, mime = extract_image(payload)
        for candidate in payload.get("candidates", []):
            for part in candidate.get("content", {}).get("parts", []):
                if part.get("text"):
                    text_parts.append(part["text"])
    if not image_bytes:
        print(f"未拿到图片：{last_error or '响应里没有 inlineData'}")
        if text_parts:
            print("模型文字回复：" + " ".join(text_parts)[:400])
        sys.exit(1)

    extension = {"image/png": ".png", "image/jpeg": ".jpg", "image/webp": ".webp"}.get(mime, ".png")
    if output.suffix.lower() not in (".png", ".jpg", ".jpeg", ".webp"):
        output = output.with_suffix(extension)
    output.write_bytes(image_bytes)

    record = {
        "time": time.strftime("%Y-%m-%d %H:%M:%S"),
        "model": args.model,
        "aspect": args.aspect,
        "image_size": args.image_size,
        "refs": [Path(p).name for p in args.ref],
        "output": str(output),
        "bytes": len(image_bytes),
        "mime": mime,
        "seconds": round(elapsed, 1),
        "note": args.note,
        "prompt": prompt_text,
    }
    log_path = Path(args.log)
    log_path.parent.mkdir(parents=True, exist_ok=True)
    with log_path.open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(record, ensure_ascii=False) + "\n")

    print(f"已保存 {output}（{mime}，{len(image_bytes)} 字节，{elapsed:.1f} 秒）")
    if text_parts:
        print("模型附带文字：" + " ".join(text_parts)[:300])


if __name__ == "__main__":
    main()
