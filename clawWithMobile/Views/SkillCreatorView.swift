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
    @ObservedObject private var lang = LanguageManager.shared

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
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 16)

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
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                        .id("bottom")
                    }
                    .onTapGesture {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                    .onChange(of: chatMessages.count) { _ in
                        withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
                    }
                }
            }
            .background(DS.surface)
            .navigationTitle(L10n.createSkill)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DS.surfaceContainer, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(ThemeManager.shared.current.colorScheme, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L10n.cancel) { dismiss() }
                        .foregroundStyle(DS.onSurfaceVariant)
                }
            }
        }
    }

    // MARK: - 进度指示器

    private var stepIndicator: some View {
        HStack(spacing: 4) {
            ForEach(Step.allCases, id: \.rawValue) { s in
                let isActive = s.rawValue <= step.rawValue
                VStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(isActive ? DS.primary : DS.surfaceContainerHigh)
                        .frame(height: 4)
                    Text(s.localizedLabel)
                        .font(.system(size: 10, weight: isActive ? .bold : .medium))
                        .foregroundStyle(isActive ? DS.primary : DS.onSurfaceVariant)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Step 1: 意图描述

    private var intentView: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 20))
                    .foregroundStyle(DS.primary)
                Text(L10n.describeSkill)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(DS.onSurface)
            }

            Text(L10n.skillIntentHint)
                .font(.system(size: 14))
                .foregroundStyle(DS.onSurfaceVariant)
                .lineSpacing(3)

            TextField(L10n.skillIntentPlaceholder, text: $userIntent, axis: .vertical)
                .lineLimit(3...8)
                .textFieldStyle(.plain)
                .font(.system(size: 15))
                .foregroundStyle(DS.onSurface)
                .padding(16)
                .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusLG))

            Button {
                Task { await startInterview() }
            } label: {
                HStack(spacing: 8) {
                    if isGenerating {
                        ProgressView().tint(DS.onPrimaryFixed).scaleEffect(0.8)
                        Text(L10n.analyzing)
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                        Text(L10n.nextStepInterview)
                    }
                }
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(DS.onPrimaryFixed)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(DS.primaryGradient, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                .shadow(color: DS.primaryGlow, radius: 12, y: 4)
                .opacity(userIntent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isGenerating ? 0.5 : 1)
            }
            .disabled(userIntent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isGenerating)
        }
        .padding(.top, 8)
    }

    // MARK: - Step 2: AI 访谈

    private var interviewView: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack(spacing: 10) {
                Image(systemName: "bubble.left.and.bubble.right")
                    .font(.system(size: 20))
                    .foregroundStyle(DS.secondary)
                Text(L10n.clarifyInterview)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(DS.onSurface)
            }

            Text(L10n.interviewHint)
                .font(.system(size: 13))
                .foregroundStyle(DS.onSurfaceVariant)

            // 对话历史
            ForEach(Array(chatMessages.enumerated()), id: \.offset) { idx, msg in
                chatBubble(role: msg.role, text: msg.text)
            }

            if let error = errorMessage {
                Text(error).font(.system(size: 13)).foregroundStyle(DS.error)
            }

            // 回复输入
            HStack(spacing: 10) {
                TextField(L10n.replyPlaceholder, text: $userReply, axis: .vertical)
                    .lineLimit(1...4)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .foregroundStyle(DS.onSurface)
                    .padding(12)
                    .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusLG))

                Button {
                    Task { await sendReply() }
                } label: {
                    Image(systemName: isGenerating ? "hourglass" : "arrow.up.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(DS.primary)
                }
                .disabled(userReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isGenerating)
            }

            // 跳过 → 直接生成
            Button {
                Task { await generateDraft() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "forward.fill")
                    Text(L10n.skipAndGenerate)
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(DS.onSurfaceVariant)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(DS.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                .ghostBorder(cornerRadius: DS.radiusMD)
            }
            .disabled(isGenerating)
            .opacity(isGenerating ? 0.5 : 1)
        }
        .padding(.top, 8)
    }

    // MARK: - Step 3: 生成中

    private var draftingView: some View {
        VStack(spacing: 24) {
            ProgressView()
                .tint(DS.primary)
                .scaleEffect(1.5)
            Text(L10n.generatingDraft)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(DS.onSurface)
            Text(L10n.generatingDraftHint)
                .font(.system(size: 14))
                .foregroundStyle(DS.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 60)
    }

    // MARK: - Step 4: 预览编辑

    private var previewView: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack(spacing: 10) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 20))
                    .foregroundStyle(DS.tertiary)
                Text(L10n.previewAndEdit)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(DS.onSurface)
            }

            VStack(alignment: .leading, spacing: 16) {
                // Name
                Text(L10n.skillName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.onSurfaceVariant)
                TextField(L10n.skillNamePlaceholder, text: $draftName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .foregroundStyle(DS.onSurface)
                    .padding(12)
                    .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusLG))

                // Description
                Text(L10n.skillDescription)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.onSurfaceVariant)
                TextField(L10n.skillDescPlaceholder, text: $draftDescription, axis: .vertical)
                    .lineLimit(1...3)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .foregroundStyle(DS.onSurface)
                    .padding(12)
                    .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusLG))

                // Instructions
                Text(L10n.skillInstructions)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.onSurfaceVariant)
                TextEditor(text: $draftInstructions)
                    .font(.system(size: 14))
                    .foregroundStyle(DS.onSurface)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 200)
                    .padding(12)
                    .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusLG))
            }

            if let error = errorMessage {
                Text(error).font(.system(size: 13)).foregroundStyle(DS.error)
            }

            HStack(spacing: 12) {
                // 重新生成
                Button {
                    Task { await generateDraft() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.counterclockwise")
                        Text(L10n.regenerate)
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DS.onSurfaceVariant)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(DS.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                    .ghostBorder(cornerRadius: DS.radiusMD)
                }

                // 保存
                Button {
                    saveSkill()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                        Text(L10n.saveSkill)
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(DS.onPrimaryFixed)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(DS.primaryGradient, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                    .shadow(color: DS.primaryGlow, radius: 12, y: 4)
                }
                .disabled(draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
            }
        }
        .padding(.top, 8)
    }

    // MARK: - 聊天气泡

    private func chatBubble(role: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            if role == "user" { Spacer(minLength: 40) }
            VStack(alignment: role == "user" ? .trailing : .leading, spacing: 4) {
                Text(role == "user" ? L10n.you : "AI")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(DS.onSurfaceVariant)
                Text(text)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(DS.onSurface)
                    .padding(12)
                    .background(
                        role == "user" ? DS.primary.opacity(0.12) : DS.surfaceContainerHigh,
                        in: RoundedRectangle(cornerRadius: DS.radiusLG)
                    )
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
            errorMessage = L10n.generateFailed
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

    var localizedLabel: String {
        switch self {
        case .intent:    return L10n.stepDescribe
        case .interview: return L10n.stepInterview
        case .draft:     return L10n.stepGenerate
        case .preview:   return L10n.stepSave
        }
    }
}