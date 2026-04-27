# clawWithMobile

**Run local LLMs on iPhone** — an iOS app powered by [MLX Swift](https://github.com/ml-explore/mlx-swift-lm) for fully offline AI conversations.

[中文文档](./README.md)

## ✨ Features

- 🧠 **On-device inference** — Models run entirely on your iPhone, no data leaves the device
- 💬 **Streaming output** — Token-by-token generation with real-time display
- 📝 **Multi-turn chat** — Context-aware conversations with automatic history compaction
- 🔧 **Skills system** — Claude Code-style Skills to customize AI behavior
- 🧩 **AI persona** — Set custom name, personality, and speaking style
- 💾 **Persistent memory** — Remembers user preferences across sessions (say "remember..." in chat)
- 📱 **Multi-model support** — Gemma 4 / Qwen3, switch with one tap
- 🪞 **China mirror** — Downloads via hf-mirror.com by default (no VPN needed)

## 📋 Requirements

| Requirement | Minimum |
|-------------|---------|
| Device | iPhone 15 Pro / iPhone 16 series (8GB RAM) |
| OS | iOS 17.0+ |
| Xcode | 16.0+ |
| Storage | At least 3GB free space (for model files) |

> ⚠️ Devices with **less than 8GB RAM** (e.g. iPhone 15, iPhone 14) cannot run 4B models stably and may crash frequently.

## 🚀 Getting Started

### 1. Clone the project

```bash
git clone https://github.com/FJSAND/clawWithMobile.git
cd clawWithMobile
```

### 2. Open in Xcode

Double-click `clawWithMobile.xcodeproj`. Wait for SPM to resolve dependencies (~2-5 min on first build).

### 3. Configure signing

Xcode → Target `clawWithMobile` → **Signing & Capabilities**:
- Select your Apple Developer Team
- Change Bundle Identifier to your own (e.g. `com.yourname.clawWithMobile`)

### 4. Enable Increased Memory Limit

**Signing & Capabilities** → **+ Capability** → search **Increased Memory Limit** → add it.

Then also add **Increased Debugging Memory Limit**:

**Signing & Capabilities** → **+ Capability** → search **Increased Debugging Memory Limit** → add it.

> **Increased Memory Limit** allows the app to use more memory (~6GB) at runtime, making multi-turn conversations much more stable.
>
> **Increased Debugging Memory Limit** raises the memory ceiling during Xcode debugging sessions, preventing crashes that only happen when attached to the debugger.

### 5. Build & Run

Select your physical iPhone → ⌘B to build → ⌘R to run.

## 📦 Loading Models

### Option 1: Download in-app (Recommended)

1. Open the app → Select a model (default **Gemma 4 E2B**)
2. Tap download — the app will fetch it from HuggingFace (or hf-mirror.com)
3. Model loads automatically after download

> Gemma 4 E2B is ~1.5GB, Qwen3 4B is ~2.5GB. Wi-Fi recommended.

### Option 2: Pre-bundle in Xcode (Offline use)

1. Download model files (Gemma 4 E2B as example):

```bash
pip install huggingface_hub

huggingface-cli download mlx-community/gemma-4-e2b-it-4bit \
  --local-dir gemma-4-e2b-4bit
```

2. Drag the folder (e.g. `gemma-4-e2b-4bit`) into the Xcode project root
3. Check **Copy items if needed** and select **Create folder references**
4. Rebuild — the app will detect the bundled model on launch

### Option 3: Transfer via Finder

1. Download model files to your Mac (same as Option 2, step 1)
2. Connect iPhone → open **Finder** (or iTunes on Windows)
3. Select device → **Files** tab → find **clawWithMobile**
4. Drag model folder into the app's Documents directory
5. Restart the app — the model will be auto-detected

## 🎯 Supported Models

The project has been upgraded to **mlx-swift-lm 3.31.3**, which natively supports the Gemma 4 family. Only two 4-bit quantized models are kept to ensure stable operation on 8GB iPhones:

| Model | HuggingFace ID | Size | Notes |
|-------|----------------|------|-------|
| **Gemma 4 E2B** ⭐ | `mlx-community/gemma-4-e2b-it-4bit` | ~1.5GB | Recommended, latest generation, MoE, strong quality |
| **Qwen3 4B** | `mlx-community/Qwen3-4B-4bit` | ~2.5GB | Great for Chinese, supports CoT |

> When pre-bundling, the folder name must match the `bundleFolderName` in code (e.g. `gemma-4-e2b-4bit`).

### About KV Cache Quantization

In `mlx-swift-lm 3.31.3`, **Gemma 4**'s attention implementation does not yet support `QuantizedKVCache.updateQuantized`, so the app disables 4-bit KV quantization for Gemma 4 (compensated by a smaller `maxKVSize=512`). **Qwen3** still uses the 4-bit KV quantization path. This switch is handled automatically per model in `LLMService.generateParams` — no manual configuration required.

## 🔧 Usage

### Skills System
- Tap the ✨ button on the conversation list to manage skills
- Built-in skills are auto-installed to `Documents/skills/` on first launch
- Each skill is a `SKILL.md` file (YAML frontmatter + Markdown instructions)
- Create custom skills in-app using AI generation

### Persistent Memory
- Say **"remember I prefer Python"** in chat → auto-saved to memory
- Say **"forget Python"** → auto-removes matching memory
- View, add, or clear memories in Settings (⚙️)
- Stored in `Documents/memory.md`, persists across sessions

### AI Persona
- Customize AI name, personality, and speaking style in Settings
- Example: name = "Buddy", personality = "friendly & witty", style = "casual chat"

## ⚡ Performance Optimizations (for 8GB iPhones)

- **4-bit KV Cache quantization** — 75% reduction in KV Cache memory
- **Auto context compaction** — Summarizes history when conversations get long
- **MLX memory management** — `cacheLimit`=512MB, `memoryLimit`=4.5GB
- **Streaming render optimization** — Separate `streamingText` avoids full list re-renders
- **On-demand skill injection** — Full skill instructions injected into user prompt only when needed

## 📄 License

MIT

## 🙏 Acknowledgements

- [MLX Swift](https://github.com/ml-explore/mlx-swift) — Apple's high-performance ML framework
- [mlx-swift-lm](https://github.com/ml-explore/mlx-swift-lm) — MLX language model inference
- [MLX Community](https://huggingface.co/mlx-community) — Quantized model repository
