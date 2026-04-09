//
//  LLMService.swift
//  AIWithMobile
//
//  MLX 本地大模型推理服务
//

import Combine
import Foundation
import SwiftUI
import UIKit
import Hub
import MLX
import MLXLLM
import MLXLMCommon
import MLXVLM

/// 模型加载状态
enum ModelState: Equatable {
    case idle
    case downloading(progress: Double)
    case loading
    case ready
    case generating
    case error(String)

    static func == (lhs: ModelState, rhs: ModelState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.loading, .loading), (.ready, .ready), (.generating, .generating):
            return true
        case let (.downloading(a), .downloading(b)):
            return a == b
        case let (.error(a), .error(b)):
            return a == b
        default:
            return false
        }
    }
}

/// 模型类型：VLM（视觉+文本）或 LLM（纯文本）
enum ModelType {
    case vlm
    case llm
}

/// 可用的本地模型配置
struct LocalModel: Identifiable, Hashable {
    let id: String          // HuggingFace model ID
    let displayName: String
    let parameterSize: String
    let description: String
    let recommended: Bool
    /// Bundle 内的文件夹名（如果已内置到 App 中）
    let bundleFolderName: String?
    /// 模型类型
    let modelType: ModelType

    static func == (lhs: LocalModel, rhs: LocalModel) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    static let availableModels: [LocalModel] = [
        LocalModel(
            id: "mlx-community/gemma-3-4b-it-qat-4bit",
            displayName: "Gemma 3 4B",
            parameterSize: "4B (4-bit QAT, ~2.5GB)",
            description: "适合 iPhone 15 Pro / iPad Pro及以上，支持文本+图像",
            recommended: true,
            bundleFolderName: "gemma-3-4b-4bit",
            modelType: .vlm
        ),
        LocalModel(
            id: "mlx-community/Qwen3-4B-4bit",
            displayName: "Qwen3 4B",
            parameterSize: "4B (4-bit, ~2.5GB)",
            description: "中文能力强，支持 Thinking 模式，适合 iPhone 15 Pro+",
            recommended: false,
            bundleFolderName: "Qwen3-4B-4bit",
            modelType: .llm
        ),
        LocalModel(
            id: "mlx-community/gemma-3n-E2B-it-lm-4bit",
            displayName: "Gemma 3n E2B",
            parameterSize: "E2B (4-bit, ~1.2GB)",
            description: "超轻量，内存占用低，适合 6GB 设备稳定运行",
            recommended: false,
            bundleFolderName: "gemma-3n-E2B-it-lm-4bit",
            modelType: .llm
        ),
    ]
}

/// MLX 本地推理服务
@MainActor
final class LLMService: ObservableObject {

    @Published var modelState: ModelState = .idle
    @Published var selectedModel: LocalModel = LocalModel.availableModels[0]

    private var modelContainer: ModelContainer?
    private var chatSession: ChatSession?

    /// 生成参数：根据模型类型决定是否启用 KV Cache 量化
    private var generateParams: GenerateParameters {
        var params = GenerateParameters()
        let isGemma3n = selectedModel.id.contains("gemma-3n")
        if isGemma3n {
            // Gemma 3n 不兼容 KV Cache 量化，用更小的上限补偿
            params.maxKVSize = 512
        } else {
            params.maxKVSize = 1024      // 从 2048 降到 1024，省约 50% KV 内存
            params.kvBits = 4            // KV Cache 量化到 4-bit，内存减 75%
            params.kvGroupSize = 64
            params.quantizedKVStart = 128 // 更早开始量化（原来 256）
        }
        return params
    }

    /// 配置 MLX GPU 内存上限（在模型加载前调用）
    private func configureMemoryLimits() {
        // 限制 Metal 缓存大小为 512MB，超出的会被及时回收
        Memory.cacheLimit = 512 * 1024 * 1024
        // 限制总 GPU 内存为 4.5GB（给系统留 1.5GB 余量）
        Memory.memoryLimit = Int(4.5 * 1024 * 1024 * 1024)
    }

    /// 清理 MLX GPU 缓存（每次生成完成后调用）
    func clearGPUCache() {
        Memory.clearCache()
    }

    /// App 是否在前台（后台时 Metal GPU 不可用）
    private var isInForeground: Bool = true
    /// 后台通知订阅
    private var backgroundObservers: [Any] = []

    /// 是否使用国内镜像（hf-mirror.com）
    var useMirror: Bool = true

    /// 下载进度详情（用于 UI 显示）
    @Published var downloadDetail: String = ""
    /// 下载速度显示
    @Published var downloadSpeed: String = ""

    /// 速度计算用的状态
    private var lastBytes: Int64 = 0
    private var lastSpeedTime: Date = .now
    private var speedSamples: [Double] = []

    // MARK: - 生命周期

    init() {
        // 监听 App 进入后台 → 取消正在进行的 GPU 任务
        let bgObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.isInForeground = false
        }
        let fgObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.isInForeground = true
        }
        backgroundObservers = [bgObserver, fgObserver]
    }

    deinit {
        for observer in backgroundObservers {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    /// 查找本地模型目录（Bundle 或 Documents）
    /// 检查指定模型是否已下载到本地（Bundle 或 Documents）
    func isModelDownloaded(_ model: LocalModel) -> Bool {
        findModelDirectory(for: model) != nil
    }

    private func findLocalModelDirectory() -> URL? {
        findModelDirectory(for: selectedModel)
    }

    private func findModelDirectory(for model: LocalModel) -> URL? {
        // 1. 先查 App Bundle 内
        if let folderName = model.bundleFolderName,
           let bundlePath = Bundle.main.url(forResource: folderName, withExtension: nil) {
            return bundlePath
        }

        // 2. 再查 Documents 目录
        if let folderName = model.bundleFolderName {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let modelDir = docs.appendingPathComponent(folderName)
            if FileManager.default.fileExists(atPath: modelDir.appendingPathComponent("config.json").path) {
                return modelDir
            }
        }

        return nil
    }

    /// 加载模型
    func loadModel() async {
        guard modelState != .loading && modelState != .generating else { return }

        // 先配置 GPU 内存上限
        configureMemoryLimits()

        do {
            let container: ModelContainer

            if let localDir = findLocalModelDirectory() {
                // ✅ 本地加载（无需网络）— 2.x API
                modelState = .loading
                downloadDetail = "正在从本地加载模型..."
                downloadSpeed = ""

                let config = ModelConfiguration(
                    directory: localDir,
                    defaultPrompt: ""
                )
                let factory: ModelFactory = selectedModel.modelType == .vlm
                    ? VLMModelFactory.shared
                    : LLMModelFactory.shared
                container = try await factory.loadContainer(
                    configuration: config
                ) { progress in
                    DispatchQueue.main.async {
                        self.downloadDetail = "加载中... \(Int(progress.fractionCompleted * 100))%"
                    }
                }
            } else {
                // 🌐 网络下载 — 2.x API
                modelState = .downloading(progress: 0)
                downloadDetail = "正在连接..."
                downloadSpeed = ""
                lastBytes = 0
                lastSpeedTime = .now
                speedSamples = []

                // 配置 HubApi（支持国内镜像）
                let hubApi: HubApi
                if useMirror {
                    hubApi = HubApi(endpoint: "https://hf-mirror.com")
                } else {
                    hubApi = HubApi()
                }

                let config = ModelConfiguration(
                    id: selectedModel.id,
                    defaultPrompt: ""
                )
                let factory: ModelFactory = selectedModel.modelType == .vlm
                    ? VLMModelFactory.shared
                    : LLMModelFactory.shared
                container = try await factory.loadContainer(
                    hub: hubApi,
                    configuration: config
                ) { progress in
                    Task { @MainActor in
                        let completed = progress.completedUnitCount
                        let total = progress.totalUnitCount
                        let pct = Double(completed) / max(Double(total), 1)
                        self.modelState = .downloading(progress: pct)

                        let now = Date.now
                        let elapsed = now.timeIntervalSince(self.lastSpeedTime)
                        if elapsed >= 0.5 {
                            let byteDelta = completed - self.lastBytes
                            let bytesPerSec = Double(byteDelta) / elapsed
                            self.lastBytes = completed
                            self.lastSpeedTime = now

                            self.speedSamples.append(bytesPerSec)
                            if self.speedSamples.count > 4 {
                                self.speedSamples.removeFirst()
                            }
                            let avgSpeed = self.speedSamples.reduce(0, +) / Double(self.speedSamples.count)
                            self.downloadSpeed = self.formatSpeed(avgSpeed)

                            let remaining = total - completed
                            if avgSpeed > 0 && remaining > 0 {
                                let etaSec = Double(remaining) / avgSpeed
                                let etaStr = self.formatETA(etaSec)
                                self.downloadDetail = String(
                                    format: "%.0f MB / %.0f MB · 剩余 %@",
                                    Double(completed) / 1_048_576,
                                    Double(total) / 1_048_576,
                                    etaStr
                                )
                            } else {
                                self.downloadDetail = String(
                                    format: "%.0f MB / %.0f MB",
                                    Double(completed) / 1_048_576,
                                    Double(total) / 1_048_576
                                )
                            }
                        }
                    }
                }
            }

            modelState = .loading
            downloadDetail = "正在加载模型到内存..."
            downloadSpeed = ""
            self.modelContainer = container
            self.chatSession = ChatSession(container, instructions: systemInstructions, generateParameters: generateParams)
            downloadDetail = ""
            modelState = .ready
        } catch {
            downloadDetail = ""
            downloadSpeed = ""
            modelState = .error("模型加载失败: \(error.localizedDescription)")
        }
    }

    /// 格式化速度
    private func formatSpeed(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_048_576 {
            return String(format: "%.1f MB/s", bytesPerSec / 1_048_576)
        } else if bytesPerSec >= 1024 {
            return String(format: "%.0f KB/s", bytesPerSec / 1024)
        } else {
            return String(format: "%.0f B/s", bytesPerSec)
        }
    }

    /// 格式化剩余时间
    private func formatETA(_ seconds: Double) -> String {
        if seconds < 60 {
            return String(format: "%.0f 秒", seconds)
        } else if seconds < 3600 {
            return String(format: "%.0f 分钟", seconds / 60)
        } else {
            return String(format: "%.1f 小时", seconds / 3600)
        }
    }

    /// 技能指令（来自激活的 Skills）
    private var skillInstructions: String?

    /// 组装完整的结构化 System Prompt（参考 claude-code 动静分离架构）
    var systemInstructions: String? {
        buildStructuredPrompt()
    }

    /// 静态基础人设（跨会话不变）
    private static let basePersona = """
    你是一个运行在用户设备上的本地 AI 助手，由 Gemma 模型驱动。

    ## 核心准则
    - 回答简洁、准确、有帮助
    - 使用用户的语言回答（中文提问用中文回答）
    - 不确定时明确说明，不要编造事实
    - 涉及代码时，给出可运行的完整示例
    - 支持多轮对话，记住上下文

    ## 格式要求
    - 使用 Markdown 格式组织回答
    - 代码块标注语言类型
    - 重要内容用**粗体**标记
    - 分步骤说明时使用有序列表
    """

    /// 构建分层 System Prompt
    private func buildStructuredPrompt() -> String? {
        var parts: [String] = []

        // 第一层：静态基础人设（或自定义个性）
        if let personaBlock = PersonaSettings.shared.personaPromptBlock {
            // 用户自定义了个性，叠加在基础人设之后
            parts.append(Self.basePersona)
            parts.append(personaBlock)
        } else {
            parts.append(Self.basePersona)
        }

        // 第二层：动态环境信息
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年M月d日 EEEE HH:mm"
        formatter.locale = Locale(identifier: "zh_CN")
        let dateStr = formatter.string(from: Date())

        let deviceInfo = """
        ## 当前环境
        - 日期：\(dateStr)
        - 设备：\(UIDevice.current.model)
        - 系统：\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)
        - 模型：\(selectedModel.displayName)
        """
        parts.append(deviceInfo)

        // 第三层：持久记忆
        if let memoryBlock = MemoryStore.shared.memoryPromptBlock {
            parts.append(memoryBlock)
        }

        // 第四层：技能摘要（仅名称+描述，不含完整指令）
        if let skills = skillInstructions, !skills.isEmpty {
            parts.append("## 已激活技能\n\n\(skills)\n\n（技能的详细指令会在用户提问时按需提供）")
        }

        return parts.joined(separator: "\n\n---\n\n")
    }

    /// 更新技能指令并重建会话
    func updateInstructions(_ instructions: String?) {
        self.skillInstructions = instructions
        // 如果模型已加载，重建 ChatSession 以应用新指令
        if let container = modelContainer {
            chatSession = ChatSession(container, instructions: systemInstructions, generateParameters: generateParams)
        }
    }

    /// 流式生成回复，通过回调逐步返回文本片段
    /// - Parameters:
    ///   - prompt: 用户输入
    ///   - skillContext: 激活技能的完整指令（按需注入，不放 system prompt）
    ///   - onChunk: 流式回调
    func generateStream(prompt: String, skillContext: String? = nil, onChunk: @escaping (String) -> Void) async -> String {
        guard let session = chatSession else {
            return "⚠️ 模型未加载"
        }

        // App 在后台时不允许提交 GPU 任务
        guard isInForeground else {
            return "⚠️ App 在后台，无法生成"
        }

        // 按需拼入技能指令（参考 claude-code：仅在调用时注入完整内容）
        let finalPrompt: String
        if let ctx = skillContext, !ctx.isEmpty {
            finalPrompt = """
            请参考以下技能指令来回答用户的问题：

            \(ctx)

            ---

            用户问题：\(prompt)
            """
        } else {
            finalPrompt = prompt
        }

        modelState = .generating

        do {
            var fullText = ""
            let stream = session.streamResponse(to: finalPrompt)
            for try await chunk in stream {
                // 检查任务是否被取消（后台切换时）
                try Task.checkCancellation()
                fullText += chunk
                onChunk(fullText)
            }
            modelState = .ready
            clearGPUCache()  // 生成完成后释放 Metal 缓存
            return fullText
        } catch is CancellationError {
            modelState = .ready
            clearGPUCache()
            return "⚠️ 生成被中断（App 进入后台）"
        } catch {
            modelState = .ready
            clearGPUCache()
            return "❌ 生成失败: \(error.localizedDescription)"
        }
    }

    /// 生成回复（直接返回完整文本，兼容旧调用）
    func generate(prompt: String) async -> String {
        await generateStream(prompt: prompt, onChunk: { _ in })
    }

    /// 重置对话（保留系统指令）
    func resetChat() {
        guard let container = modelContainer else { return }
        chatSession = ChatSession(container, instructions: systemInstructions, generateParameters: generateParams)
        clearGPUCache()  // 重置时释放旧 KV Cache 的 Metal 缓存
    }
}
