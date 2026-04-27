# clawWithMobile

**在 iPhone 上运行本地大语言模型的 iOS App**，基于 [MLX Swift](https://github.com/ml-explore/mlx-swift-lm) 框架，无需联网即可进行 AI 对话。

[English](./README_EN.md)

## ✨ 功能特性

- 🧠 **本地推理** — 模型完全运行在设备端，数据不离开手机
- 💬 **流式输出** — 逐字生成回复，实时显示
- 📝 **多轮对话** — 支持上下文记忆，自动压缩超长对话
- 🔧 **技能系统** — 类似 Claude Code 的 Skills，可自定义 AI 行为
- 🧩 **AI 个性** — 自定义 AI 的名字、性格、说话风格
- 💾 **持久记忆** — 跨会话记住用户偏好（聊天中说"记住…"即可）
- 📱 **多模型支持** — Gemma 4 / Qwen3，一键切换
- 🪞 **国内镜像** — 默认使用 hf-mirror.com 下载，无需翻墙

## 📋 系统要求

| 要求 | 最低配置 |
|------|---------|
| 设备 | iPhone 15 Pro / iPhone 16 系列（8GB RAM） |
| 系统 | iOS 17.0+ |
| Xcode | 16.0+ |
| 存储 | 至少 3GB 可用空间（模型文件） |

> ⚠️ **8GB 以下内存的设备**（如 iPhone 15、iPhone 14 等）无法稳定运行 4B 模型，可能频繁闪退。

## 🚀 快速开始

### 1. 克隆项目

```bash
git clone https://github.com/FJSAND/clawWithMobile.git
cd clawWithMobile
```

### 2. 用 Xcode 打开

双击 `clawWithMobile.xcodeproj`，等待 SPM 自动拉取依赖包（首次约 2-5 分钟）。

### 3. 配置签名

Xcode → Target `clawWithMobile` → **Signing & Capabilities**：
- 选择你的 Apple Developer Team
- 修改 Bundle Identifier 为你自己的（如 `com.yourname.clawWithMobile`）

### 4. 开启 Increased Memory Limit

**Signing & Capabilities** → 点击 **+ Capability** → 搜索 **Increased Memory Limit** → 添加。

然后还需要添加 **Increased Debugging Memory Limit**：

**Signing & Capabilities** → 点击 **+ Capability** → 搜索 **Increased Debugging Memory Limit** → 添加。

> **Increased Memory Limit** 让 App 运行时可以使用更多内存（~6GB），多轮对话更稳定。
>
> **Increased Debugging Memory Limit** 提高 Xcode 调试时的内存上限，防止连接调试器时因内存不足而闪退。

### 5. 编译运行

选择你的 iPhone 真机 → ⌘B 编译 → ⌘R 运行。

## 📦 模型导入

App 内置 **Gemma 4 E2B** 和 **Qwen3 4B** 两个模型，可任选一种方式导入：

### 方式一：App 内直接下载（推荐）

1. 打开 App → 选择一个模型（默认 **Gemma 4 E2B**）
2. 点击下载按钮，App 会自动从 hf-mirror.com 下载到设备
3. 下载完成后自动加载

> Gemma 4 E2B 约 1.5GB，Qwen3 4B 约 2.5GB，建议在 Wi-Fi 环境下进行。

### 方式二：预置到 App Bundle（离线使用）

适合不想等下载的场景。把模型文件夹放入 Xcode 项目：

1. 从 HuggingFace 下载模型文件（以 Gemma 4 E2B 为例）：


```bash
# 安装 huggingface-cli（如果没有）
pip install huggingface_hub

# 下载 Gemma 4 E2B 4-bit 量化版
huggingface-cli download mlx-community/gemma-4-e2b-it-4bit \
  --local-dir gemma-4-e2b-4bit

# 或使用国内镜像
HF_ENDPOINT=https://hf-mirror.com huggingface-cli download \
  mlx-community/gemma-4-e2b-it-4bit \
  --local-dir gemma-4-e2b-4bit
```

2. 将下载的文件夹（如 `gemma-4-e2b-4bit`）拖入 Xcode 项目的根目录
3. 确保 **Copy items if needed** 勾选，**Create folder references** 选中
4. 重新编译运行，App 启动时会自动检测到本地模型

### 方式三：通过 Finder 传输到 App Documents

1. 下载模型文件到电脑（同方式二的步骤 1）
2. iPhone 连接 Mac → 打开 **Finder**（或 Windows 的 iTunes）
3. 选择设备 → **文件** 标签页 → 找到 **clawWithMobile**
4. 将模型文件夹拖入 App 的 Documents 目录
5. 重启 App，模型会被自动识别

## 🎯 支持的模型

当前项目已升级到 **mlx-swift-lm 3.31.3**，原生支持 Gemma 4 系列。为了在 8GB iPhone 上稳定运行，仅保留两个 4-bit 量化模型：

| 模型 | HuggingFace ID | 大小 | 说明 |
|------|----------------|------|------|
| **Gemma 4 E2B** ⭐ | `mlx-community/gemma-4-e2b-it-4bit` | ~1.5GB | 推荐，最新一代，支持 MoE，效果好 |
| **Qwen3 4B** | `mlx-community/Qwen3-4B-4bit` | ~2.5GB | 中文优秀，支持思维链 |

> 预置到 Bundle 时，模型文件夹名必须与代码中 `bundleFolderName` 对应（如 `gemma-4-e2b-4bit`）。

### 关于 KV Cache 量化

`mlx-swift-lm 3.31.3` 中 **Gemma 4** 的 attention 实现尚未支持 `QuantizedKVCache.updateQuantized`，因此 App 对 Gemma 4 关闭了 4-bit KV 量化（用更小的 `maxKVSize=512` 补偿）；**Qwen3** 仍走 4-bit KV 量化路径。这部分逻辑在 `LLMService.generateParams` 中按模型自动切换，无需手动配置。

## 🔧 功能使用

### 技能系统
- 在对话列表页面点击 ✨ 按钮管理技能
- 内置技能首次启动时自动安装到 `Documents/skills/`
- 每个技能是一个 `SKILL.md` 文件（YAML 前置元数据 + Markdown 指令）
- 支持在 App 内用 AI 生成自定义技能

### 持久记忆
- 聊天中说 **"记住我喜欢 Python"** → 自动保存到记忆
- 说 **"忘记 Python"** → 自动删除相关记忆
- 在设置页面（⚙️）可查看、手动添加或清空
- 记忆跨会话保留，存储在 `Documents/memory.md`

### AI 个性
- 在设置页面自定义 AI 的名字、性格和说话风格
- 例如：名字="小助手"，性格="温柔幽默"，风格="像朋友一样聊天"

## 🏗 项目结构

```
clawWithMobile/
├── Models/           # 数据模型（ChatMessage, Conversation, Skill）
├── Services/         # 核心服务
│   ├── LLMService.swift       # MLX 推理引擎 + System Prompt
│   ├── ConversationStore.swift # 对话持久化（JSON）
│   ├── SkillStore.swift        # 技能管理
│   ├── MemoryStore.swift       # 持久记忆（memory.md）
│   └── PersonaSettings.swift   # AI 个性（UserDefaults）
├── ViewModels/
│   └── ChatViewModel.swift     # 聊天逻辑 + 流式输出 + 记忆检测
├── Views/            # SwiftUI 界面
│   ├── ChatView.swift          # 聊天主界面
│   ├── MessageBubbleView.swift # 消息气泡
│   ├── SettingsView.swift      # 设置页面
│   └── ...
├── skills_default/   # 内置技能模板
└── README.md
```

## ⚡ 性能优化（针对 8GB iPhone）

- **4-bit KV Cache 量化** — 减少 75% KV Cache 内存占用
- **上下文自动压缩** — 对话过长时自动摘要历史
- **MLX 内存管理** — `cacheLimit`=512MB, `memoryLimit`=4.5GB
- **流式渲染优化** — 独立 `streamingText` 避免全列表重绘
- **按需注入技能** — 完整指令仅在提问时注入，不占 KV Cache

## 📄 License

MIT

## 🙏 致谢

- [MLX Swift](https://github.com/ml-explore/mlx-swift) — Apple 高性能机器学习框架
- [mlx-swift-lm](https://github.com/ml-explore/mlx-swift-lm) — MLX 语言模型推理库
- [MLX Community](https://huggingface.co/mlx-community) — 量化模型仓库