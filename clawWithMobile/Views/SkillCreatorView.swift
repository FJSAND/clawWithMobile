//
//  SkillCreatorView.swift
//  AIWithMobile
//
//  多步骤技能创建 — 参考 claude-code skill-creator 的访谈式流程
//  流程：意图描述 → AI 澄清访谈 → 生成草稿 → 预览编辑 → 保存
//

import SwiftUI

struct SkillCreatorView: View {
    @ObservedObject var skillStore: SkillStore
    let llmService: LLMService
    @Environment(\.dismiss) private var dismiss

    // MARK: - 流程状态

    enum Step: Int, CaseIterable {
        case intent     // 1. 用户描述意图
        case interview  // 2. AI 提问 → 用户回答（多轮）
        case draft      // 3. AI 生成草稿
        case preview    // 4. 预览编辑 → 保存
    }

    @State private var step: Step = .intent
    @State private var userIntent = ""
    @State private var chatMessages: [(role: String, text: String)] = []
    @State private var userReply = ""
    @State private var isGenerating = false
    @State private var errorMessage: String?

    // 草稿
    @State private var draftName = ""
    @State private var draftDescription = ""
    @State private var draftInstructions = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 进度条
                stepIndicator
                    .padding(.horizontal)
                    .padding(.top, 8)

                Divider().padding(.top, 8)

                // 内容区
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            switch step {
                            case .intent:    intentView
                            case .interview: interviewView
                            case .draft:     draftingView
                            case .preview:   previewView
                            }
                        }
                        .padding()
                        .id("bottom")
                    }
                    .onChange(of: chatMessages.count) { _ in
                        withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
                    }
                }
            }
            .navigationTitle("创建技能")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }

    // MARK: - 进度指示器

    private var stepIndicator: some View {
        HStack(spacing: 4) {
            ForEach(Step.allCases, id: \.rawValue) { s in
                VStack(spacing: 4) {
                    Circle()
                        .fill(s.rawValue <= step.rawValue ? Color.blue : Color(.systemGray4))
                        .frame(width: 8, height: 8)
                    Text(s.label)
                        .font(.caption2)
                        .foregroundStyle(s.rawValue <= step.rawValue ? .primary : .secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Step 1: 意图描述

    private var intentView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("描述你想要的技能", systemImage: "sparkles")
                .font(.headline)
            Text("告诉 AI 你想让它扮演什么角色、擅长什么。AI 会通过几个问题帮你完善技能定义。")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextField("例如：一个擅长 Swift/iOS 开发的助手，遵循 Apple HIG...", text: $userIntent, axis: .vertical)
                .lineLimit(3...8)
                .textFieldStyle(.plain)
                .padding(12)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            Button {
                Task { await startInterview() }
            } label: {
                HStack {
                    if isGenerating {
                        ProgressView().scaleEffect(0.8)
                        Text("分析中...")
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                        Text("下一步：AI 访谈")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .disabled(userIntent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isGenerating)
        }
    }

    // MARK: - Step 2: AI 访谈

    private var interviewView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("澄清访谈", systemImage: "bubble.left.and.bubble.right")
                .font(.headline)
            Text("回答 AI 的问题，帮助完善技能。可以跳过直接生成。")
                .font(.caption)
                .foregroundStyle(.secondary)

            // 对话历史
            ForEach(Array(chatMessages.enumerated()), id: \.offset) { idx, msg in
                chatBubble(role: msg.role, text: msg.text)
            }

            if let error = errorMessage {
                Text(error).font(.caption).foregroundStyle(.red)
            }

            // 回复输入
            HStack(spacing: 8) {
                TextField("回答问题...", text: $userReply, axis: .vertical)
                    .lineLimit(1...4)
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                Button {
                    Task { await sendReply() }
                } label: {
                    Image(systemName: isGenerating ? "hourglass" : "arrow.up.circle.fill")
                        .font(.title2)
                }
                .disabled(userReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isGenerating)
            }

            // 跳过 → 直接生成
            Button {
                Task { await generateDraft() }
            } label: {
                HStack {
                    Image(systemName: "forward.fill")
                    Text("跳过，直接生成技能")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .disabled(isGenerating)
        }
    }

    // MARK: - Step 3: 生成中

    private var draftingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            Text("正在生成技能草稿...")
                .font(.headline)
            Text("AI 正在根据访谈内容创建技能定义")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 60)
    }

    // MARK: - Step 4: 预览编辑

    private var previewView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("预览和编辑", systemImage: "doc.text.magnifyingglass")
                .font(.headline)

            VStack(alignment: .leading, spacing: 12) {
                Text("名称").font(.subheadline).fontWeight(.medium)
                TextField("技能名称", text: $draftName)
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                Text("描述").font(.subheadline).fontWeight(.medium)
                TextField("一句话描述", text: $draftDescription, axis: .vertical)
                    .lineLimit(1...3)
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                Text("指令内容").font(.subheadline).fontWeight(.medium)
                TextEditor(text: $draftInstructions)
                    .font(.caption)
                    .frame(minHeight: 200)
                    .padding(6)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            if let error = errorMessage {
                Text(error).font(.caption).foregroundStyle(.red)
            }

            HStack(spacing: 12) {
                // 重新生成
                Button {
                    Task { await generateDraft() }
                } label: {
                    HStack {
                        Image(systemName: "arrow.counterclockwise")
                        Text("重新生成")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.bordered)

                // 保存
                Button {
                    saveSkill()
                } label: {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("保存技能")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    // MARK: - 聊天气泡

    private func chatBubble(role: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            if role == "user" { Spacer(minLength: 40) }
            VStack(alignment: role == "user" ? .trailing : .leading, spacing: 4) {
                Text(role == "user" ? "你" : "AI")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(text)
                    .font(.subheadline)
                    .padding(10)
                    .background(role == "user" ? Color.blue.opacity(0.12) : Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            if role == "assistant" { Spacer(minLength: 40) }
        }
    }

    // MARK: - 逻辑

    /// Step 1 → 2: 开始访谈
    private func startInterview() async {
        isGenerating = true
        errorMessage = nil

        let prompt = """
        你是一个技能创建助手。用户想创建一个 AI 技能，描述如下：
        「\(userIntent)」

        请针对这个描述提出 3-5 个澄清问题，帮助更好地定义这个技能。
        问题应该涵盖：目标用户、使用场景、回答风格、边界限制等。
        直接列出问题，每个问题一行，用数字编号。
        """

        let result = await llmService.generate(prompt: prompt)
        isGenerating = false

        chatMessages.append((role: "assistant", text: result))
        withAnimation { step = .interview }
    }

    /// Step 2: 用户回复 → AI 追问或建议生成
    private func sendReply() async {
        let reply = userReply.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !reply.isEmpty else { return }
        chatMessages.append((role: "user", text: reply))
        userReply = ""

        isGenerating = true
        errorMessage = nil

        // 构建对话上下文
        let context = chatMessages.map { "\($0.role == "user" ? "用户" : "AI"): \($0.text)" }.joined(separator: "\n")

        let prompt = """
        你是技能创建助手。用户正在创建一个技能，初始描述：「\(userIntent)」

        以下是之前的对话：
        \(context)

        如果你已经收集到足够信息，回复"[READY]"然后总结你理解的技能需求。
        否则继续提出 1-2 个补充问题。
        """

        let result = await llmService.generate(prompt: prompt)
        isGenerating = false

        if result.contains("[READY]") {
            let summary = result.replacingOccurrences(of: "[READY]", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            chatMessages.append((role: "assistant", text: "✅ 信息已足够！\n\n\(summary)\n\n正在生成技能草稿..."))
            Task { await generateDraft() }
        } else {
            chatMessages.append((role: "assistant", text: result))
        }
    }

    /// Step 2/3 → 4: 生成草稿
    private func generateDraft() async {
        withAnimation { step = .draft }
        isGenerating = true
        errorMessage = nil

        let context = chatMessages.map { "\($0.role == "user" ? "用户" : "AI"): \($0.text)" }.joined(separator: "\n")

        let prompt = """
        你是一个技能创建器。根据以下信息生成一个 AI 助手技能。

        用户意图：「\(userIntent)」

        访谈记录：
        \(context.isEmpty ? "（无）" : context)

        严格按以下格式输出（不要加任何其他内容）：

        [NAME]
        技能名称（2-6个字）
        [DESCRIPTION]
        一句话描述技能功能（20字以内）
        [INSTRUCTIONS]
        详细的系统指令（包含角色定位、核心能力、回答风格、边界限制等，用 Markdown 格式，至少 150 字）
        """

        let result = await llmService.generate(prompt: prompt)
        isGenerating = false

        if let parsed = parseResult(result) {
            draftName = parsed.0
            draftDescription = parsed.1
            draftInstructions = parsed.2
            withAnimation { step = .preview }
        } else {
            errorMessage = "生成失败，请重试"
            withAnimation { step = .interview }
        }
    }

    /// 解析 [NAME]/[DESCRIPTION]/[INSTRUCTIONS] 格式
    private func parseResult(_ text: String) -> (String, String, String)? {
        let content = text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let nameRange = content.range(of: "[NAME]"),
              let descRange = content.range(of: "[DESCRIPTION]"),
              let instrRange = content.range(of: "[INSTRUCTIONS]") else {
            // 回退：整个输出作为 instructions
            let name = String(userIntent.prefix(10)).trimmingCharacters(in: .whitespacesAndNewlines)
            return (name.isEmpty ? "自定义技能" : name, "用户自定义", content)
        }

        let name = String(content[nameRange.upperBound..<descRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        let desc = String(content[descRange.upperBound..<instrRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        let instr = String(content[instrRange.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)

        guard !name.isEmpty, !instr.isEmpty else { return nil }
        return (name, desc, instr)
    }

    /// 保存技能
    private func saveSkill() {
        let id = draftName
            .lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .filter { $0.isLetter || $0.isNumber || $0 == "-" }
        let safeID = id.isEmpty ? String(UUID().uuidString.prefix(8).lowercased()) : id

        let skill = Skill(
            id: safeID,
            name: draftName.trimmingCharacters(in: .whitespacesAndNewlines),
            description: draftDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            instructions: draftInstructions.trimmingCharacters(in: .whitespacesAndNewlines),
            sourcePath: nil,
            isBuiltin: false
        )

        skillStore.addSkill(skill)
        if !skillStore.activeSkillIDs.contains(skill.id) {
            skillStore.toggle(skill)
        }
        dismiss()
    }
}

// MARK: - Step labels

extension SkillCreatorView.Step {
    var label: String {
        switch self {
        case .intent:    return "描述"
        case .interview: return "访谈"
        case .draft:     return "生成"
        case .preview:   return "保存"
        }
    }
}