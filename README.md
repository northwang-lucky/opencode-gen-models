# opencode-gen-models

交互式模型配置文件生成脚本，从 [models.dev](https://models.dev/api.json) 获取模型数据，按需筛选并输出干净的 JSON 配置。

## 依赖

- `curl` — 拉取 API 数据
- `jq` — JSON 处理
- `fzf` — 交互式模糊搜索

```bash
# macOS
brew install curl jq fzf

# Ubuntu / Debian
sudo apt install curl jq fzf

# Arch
sudo pacman -S curl jq fzf
```

---

## 安装

### 方式一：curl 管道执行（推荐，零残留）

```bash
curl -fsSL \
  https://raw.githubusercontent.com/northwang-lucky/opencode-gen-models/main/opencode-gen-models.sh \
  | bash
```

脚本通过管道直接进入 bash 执行，不在磁盘残留任何文件。适合一次性使用或 CI 环境。

> **提示**：管道执行前如想审阅脚本内容，去掉 `| bash` 即可只打印到终端。

### 方式二：git clone

```bash
git clone https://github.com/northwang-lucky/opencode-gen-models.git
cd opencode-gen-models
chmod +x opencode-gen-models.sh
```

适合需要跟踪更新或参与贡献的场景。后续升级：

```bash
cd <your-repo>
git pull origin main
```

---

## 用法

```bash
./opencode-gen-models.sh
```

交互流程：

1. **选择供应商** — 弹出 fzf 列表，打字模糊搜索（如 `anthropic`、`openai`、`google`），回车确认
2. **多选模型** — `Tab` 逐个选择，`Ctrl+A` 全选，`Ctrl+D` 取消全选，支持模糊搜索过滤模型
3. **输出文件** — 脚本自动剔除 `structured_output`、`knowledge`、`release_date`、`last_updated`、`open_weights` 字段，以 2 空格缩进写入当前目录

### 输出示例

```
models-20260525_180233789.json
```

内容示例：

```json
{
  "anthropic/claude-3.5-sonnet": {
    "id": "anthropic/claude-3.5-sonnet",
    "name": "Claude 3.5 Sonnet",
    "family": "claude-sonnet",
    "attachment": false,
    "reasoning": false,
    "tool_call": true,
    "temperature": true,
    "modalities": {
      "input": ["text", "image"],
      "output": ["text"]
    },
    "limit": {
      "context": 200000,
      "output": 8192
    },
    "cost": {
      "input": 3,
      "output": 15
    }
  }
}
```

---

## 供应商 ID 速查

常见供应商 ID 供搜索时参考（运行时脚本会从 API 拉取完整列表）：

| 供应商 | ID |
|--------|-----|
| OpenRouter | `openrouter` |
| Anthropic | `anthropic` |
| OpenAI | `openai` |
| Google | `google` |
| Mistral | `mistral` |
| Meta | `meta` |
| xAI | `xai` |
| DeepSeek | `deepseek` |
| Cohere | `cohere` |
| Alibaba | `alibaba` |
| Amazon Bedrock | `amazon-bedrock` |
| Azure | `azure` |

---

## License

MIT
