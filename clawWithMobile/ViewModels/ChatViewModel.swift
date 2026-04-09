//
//  ChatViewModel.swift
//  AIWithMobile
//
//  管理聊天逻辑和消息状态
//

import Combine
import SwiftUI

@MainActor
final class ChatViewModel: ObservableObject {

    @Published var messages: [ChatMessage] = []
    @Published var inputText: String = ""
    @Published var isGenerating: Bool = false
    /// 是否正在压缩上下文
    @Published var isCompacting: Bool = false
    /// 流式输出文本（独立于 messages，避免每 token 刷新整个列表）
    @Published var streamingText: String = ""
    /// 当前正在生成的助手消息 ID
    var streamingMessageId: UUID?

    let llmService: LLMService
    private let store: ConversationStore
    private let skillStore: SkillStore
    private(set) var conversation: Conversation
    /// 当前生成任务引用（用于后台取消）
    private var generationTask: Task<Void, Never>?

    // MARK: - Auto Compact 配置

    /// 触发压缩的消息数阈值（iPhone 内存有限，尽早压缩）
    private var compactThreshold: Int {
        // Gemma 3n 无法量化 KV Cache，需要更早压缩
        llmService.selectedModel.id.contains("gemma-3n") ? 4 : 6
    }
    /// 压缩后保留最近几条消息
    private let keepRecentCount = 2

    /// 后台通知观察者
    private var backgroundObserver: Any?

    init(llmService: LLMService, store: ConversationStore, skillStore: SkillStore, conversation: Conversation) {
        self.llmService = llmService
        self.store = store
        self.skillStore = skillStore
        self.conversation = conversation
        self.messages = conversation.messages

        // App 进入后台时取消生成任务，防止 Metal GPU 崩溃
        backgroundObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            self?.generationTask?.cancel()
        }
    }

    deinit {
        if let observer = backgroundObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    /// 发送消息并获取 AI 流式回复
    func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        guard !isGenerating else { return }

        // 添加用户消息
        let userMessage = ChatMessage(role: .user, content: text)
        messages.append(userMessage)
        inputText = ""
        saveToStore()

        // 检测"记住/忘记"指令，自动管理持久记忆
        handleMemoryCommand(text)

        isGenerating = true

        generationTask = Task {
            // 发送前检查是否需要压缩上下文
            await compactIfNeeded()

            // 压缩完成后再创建占位 AI 消息（避免 index 越界）
            let assistantMessage = ChatMessage(role: .assistant, content: "")
            messages.append(assistantMessage)
            let assistantIndex = messages.count - 1
            streamingMessageId = assistantMessage.id
            streamingText = ""

            // 按需注入激活技能的完整指令
            let skillContext = skillStore.fullInstructionsForPrompt
            let finalText = await llmService.generateStream(prompt: text, skillContext: skillContext) { text in
                Task { @MainActor in
                    guard !Task.isCancelled else { return }
                    // 只更新 streamingText，不触发 messages 数组 diff
                    self.streamingText = text
                }
            }
            // 生成结束，写入 messages 数组
            streamingMessageId = nil
            if Task.isCancelled {
                isGenerating = false
                let result = streamingText.isEmpty ? "⚠️ 生成被中断" : streamingText
                if assistantIndex < messages.count {
                    messages[assistantIndex].content = result
                }
                streamingText = ""
                saveToStore()
                return
            }
            if assistantIndex < messages.count {
                messages[assistantIndex].content = finalText
            }
            streamingText = ""
            isGenerating = false
            saveToStore()
        }
    }

    // MARK: - Auto Compact（参考 claude-code 上下文压缩策略）

    /// 检查并执行上下文压缩
    private func compactIfNeeded() async {
        // 消息数未达阈值，不需要压缩
        guard messages.count > compactThreshold else { return }

        isCompacting = true

        // 将需要压缩的旧消息拼成文本，让模型总结
        let oldMessages = Array(messages.prefix(messages.count - keepRecentCount))
        let summaryPrompt = buildCompactPrompt(from: oldMessages)

        // 用模型生成摘要（不影响当前 ChatSession）
        let summary = await llmService.generate(prompt: summaryPrompt)

        // 构建压缩后的消息列表
        let compactMessage = ChatMessage(
            role: .assistant,
            content: "📋 **上下文摘要**\n\n\(summary)"
        )

        // 替换：摘要 + 最近几条消息
        let recentMessages = Array(messages.suffix(keepRecentCount))
        messages = [compactMessage] + recentMessages

        // 重建 ChatSession（清除旧的 KV Cache）
        llmService.resetChat()

        isCompacting = false
        saveToStore()
    }

    /// 构建压缩提示词（参考 claude-code compact/prompt.ts）
    private func buildCompactPrompt(from oldMessages: [ChatMessage]) -> String {
        var transcript = ""
        for msg in oldMessages {
            let role = msg.role == .user ? "用户" : "助手"
            // 截断过长的单条消息
            let content = msg.content.count > 500
                ? String(msg.content.prefix(500)) + "...(已截断)"
                : msg.content
            transcript += "[\(role)]: \(content)\n\n"
        }

        return """
        请将以下对话历史压缩为简洁的摘要。必须保留：
        1. 用户的原始需求和意图
        2. 关键技术概念和决策
        3. 重要的结论和结果
        4. 遇到的错误和解决方案

        直接输出摘要内容，不要添加额外说明。

        --- 对话历史 ---
        \(transcript)
        --- 结束 ---
        """
    }

    /// 删除单条消息
    func deleteMessage(_ message: ChatMessage) {
        messages.removeAll { $0.id == message.id }
        saveToStore()
    }

    /// 清空对话
    func clearChat() {
        messages.removeAll()
        llmService.resetChat()
        saveToStore()
    }

    /// 同步到持久化
    private func saveToStore() {
        conversation.messages = messages
        if conversation.title == "新对话" {
            conversation.autoTitle()
        }
        store.update(conversation)
    }

    // MARK: - 记忆指令检测

    /// 匹配"记住/记下/remember"和"忘记/忘掉/forget"指令
    private static let rememberPatterns: [String] = [
        "记住", "记下", "请记住", "帮我记住", "你要记住",
        "remember", "请记下", "帮我记下"
    ]
    private static let forgetPatterns: [String] = [
        "忘记", "忘掉", "请忘记", "不用记", "删除记忆",
        "forget", "请忘掉"
    ]

    private func handleMemoryCommand(_ text: String) {
        let lower = text.lowercased()
        let memory = MemoryStore.shared

        // 检测"记住XXX"
        for pattern in Self.rememberPatterns {
            if lower.hasPrefix(pattern) || lower.contains(pattern) {
                // 提取"记住"之后的内容
                if let range = lower.range(of: pattern) {
                    let content = String(text[range.upperBound...])
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .trimmingCharacters(in: CharacterSet(charactersIn: "：:，,。.！!"))
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    if !content.isEmpty {
                        memory.append(content)
                    }
                }
                return
            }
        }

        // 检测"忘记XXX"
        for pattern in Self.forgetPatterns {
            if lower.hasPrefix(pattern) || lower.contains(pattern) {
                if let range = lower.range(of: pattern) {
                    let content = String(text[range.upperBound...])
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .trimmingCharacters(in: CharacterSet(charactersIn: "：:，,。.！!"))
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .lowercased()
                    if !content.isEmpty {
                        // 模糊匹配删除
                        if let idx = memory.memories.firstIndex(where: {
                            $0.lowercased().contains(content) || content.contains($0.lowercased())
                        }) {
                            memory.remove(at: IndexSet(integer: idx))
                        }
                    }
                }
                return
            }
        }
    }
}
