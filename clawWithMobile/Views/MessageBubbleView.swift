//
//  MessageBubbleView.swift
//  AIWithMobile
//

import SwiftUI

struct MessageBubbleView: View {
    let message: ChatMessage
    let isGenerating: Bool
    /// 流式输出时的实时文本（独立于 message.content，避免刷新整个列表）
    var streamingText: String? = nil
    var onDelete: (() -> Void)? = nil
    @State private var showThinking = false

    /// 当前显示用的文本
    private var displayContent: String {
        streamingText ?? message.content
    }

    /// 解析思考过程和正式回答
    private var parsed: (thinking: String?, answer: String) {
        let content = displayContent
        // 匹配 <think>...</think> 标签
        guard let thinkStart = content.range(of: "<think>"),
              let thinkEnd = content.range(of: "</think>") else {
            // 可能还在思考中（有 <think> 但没有 </think>）
            if let thinkStart = content.range(of: "<think>") {
                let thinking = String(content[thinkStart.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                return (thinking.isEmpty ? nil : thinking, "")
            }
            return (nil, content)
        }
        let thinking = String(content[thinkStart.upperBound..<thinkEnd.lowerBound])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let answer = String(content[thinkEnd.upperBound...])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (thinking.isEmpty ? nil : thinking, answer)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if message.role == .assistant {
                Image(systemName: "cpu")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(
                        LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                Text(message.role == .user ? "你" : "Claw")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if isGenerating && displayContent.isEmpty {
                    // 流式输出还没收到第一个 token
                    TypingIndicator()
                } else if message.role == .assistant {
                    assistantBubble
                } else {
                    Text(message.content)
                        .textSelection(.enabled)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.blue.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
            .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)

            if message.role == .user {
                Image(systemName: "person.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(.horizontal)
        .contextMenu {
            Button {
                // 复制纯文本（去掉 think 标签）
                let result = parsed
                let text = result.answer.isEmpty ? (result.thinking ?? message.content) : result.answer
                UIPasteboard.general.string = text
            } label: {
                Label("复制", systemImage: "doc.on.doc")
            }

            if let onDelete {
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("删除", systemImage: "trash")
                }
            }
        }
    }

    /// AI 消息气泡（含思考过程）
    @ViewBuilder
    private var assistantBubble: some View {
        let result = parsed

        VStack(alignment: .leading, spacing: 8) {
            // 思考过程（可折叠）
            if let thinking = result.thinking {
                VStack(alignment: .leading, spacing: 4) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showThinking.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "brain.head.profile")
                                .font(.caption)
                            Text(showThinking ? "收起思考过程" : "查看思考过程")
                                .font(.caption)
                            Image(systemName: showThinking ? "chevron.up" : "chevron.down")
                                .font(.caption2)
                        }
                        .foregroundStyle(.purple)
                    }

                    if showThinking {
                        let thinkView = Text(thinking)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .padding(10)
                            .background(Color.purple.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        if isGenerating {
                            thinkView
                        } else {
                            thinkView.textSelection(.enabled)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, result.answer.isEmpty ? 10 : 0)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            // 正式回答
            if !result.answer.isEmpty {
                let answerView = Text(result.answer)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                if isGenerating {
                    answerView // 流式时不加 textSelection，避免卡顿
                } else {
                    answerView.textSelection(.enabled)
                }
            } else if result.thinking != nil && isGenerating {
                // 正在思考中，还没开始输出回答
                TypingIndicator()
            }
        }
    }
}

/// 打字中动画指示器（用 TimelineView 驱动，不会被父视图刷新打断）
struct TypingIndicator: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate * 5
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.secondary)
                        .frame(width: 8, height: 8)
                        .offset(y: sin(phase + Double(i) * 0.8) * 4)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
