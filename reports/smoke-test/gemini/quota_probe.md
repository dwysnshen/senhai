# Gemini 图像模型配额探测记录

- 时间：2026-12-11 01:30 左右（北京时间）
- 密钥来源：系统用户级环境变量 `GEMINI_API_KEY`（只在进程内读取，未打印、未落盘、未写入任何文件）
- 结论：**密钥有效，但图像模型在免费档的额度为 0，本地无法生图。**

## 探测过程

1. `GET /v1beta/models` 正常返回 50 个模型，说明密钥可认证、网络可达。
2. 逐个图像模型发一个最小请求 `generateContent`（`responseModalities: ["TEXT","IMAGE"]`，提示词仅 "a tiny blue dot"），全部返回 HTTP 429：

   | 模型 | 结果 |
   |---|---|
   | `gemini-3-pro-image` | 429 |
   | `gemini-3.1-flash-image` | 429 |
   | `gemini-2.5-flash-image` | 429 |
   | `gemini-nano-banana-3` | 429 |
   | `nano-banana-pro-preview` | 429 |
   | `gemini-nano-banana-2.1` | 429 |
   | `gemini-3.1-flash-lite-image` | 429 |

3. 429 的完整错误体（截取关键字段）：

   ```
   "code": 429,
   "status": "RESOURCE_EXHAUSTED",
   "message": "...Quota exceeded for metric:
     generativelanguage.googleapis.com/generate_content_free_tier_input_token_count,
     limit: 0, model: gemini-2.5-flash-preview-image ..."
   ```

   `limit: 0` 表示该模型在 Free Tier 下**没有任何额度**，不是"用完了等明天"，换模型也一样。

4. 为了排除"密钥无效"，用同一个密钥调用纯文本模型：
   - `gemini-2.5-flash`：404，提示该模型已不对新用户开放；
   - `gemini-flash-latest`、`gemini-3.8-flash`：503（"high demand"，属于服务端繁忙），**不是 401/403**。

   说明密钥本身是有效的，只是图像生成需要付费档（Tier 1 及以上）。

## 影响

T1、T2、T3、T4 无法在本地自动生成。已改用"用户在 Gemini 网页版出图、把文件搬进仓库"的方式，提示词见 `reports/smoke-test/gemini/T1-T4提示词汇总.md`，收图命名见 `reports/smoke-test/gemini/inbox/README.md`。

## 复现命令

```powershell
$env:GEMINI_API_KEY = [Environment]::GetEnvironmentVariable('GEMINI_API_KEY','User')
python reports\smoke-test\gemini_gen.py --prompt-file <提示词文件> --out <输出路径>
```
