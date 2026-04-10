//
//  MessageBubbleView.swift
//  AIWithMobile
//
//  Digital Obsidian — Chat Bubbles

import SwiftUI

struct MessageBubbleView: View {
    let message: ChatMessage
    let isGenerating: Bool
    var streamingText: String? = nil
    var onDelete: (() -> Void)? = nil
    @State private var showThinking = false

    private var displayContent: String {
        streamingText ?? message.content
    }

    private var parsed: (thinking: String?, answer: String) {
        let content = displayContent
        guard let thinkStart = content.range(of: "<think>"),
              let thinkEnd = content.range(of: "</think>") else {
            if let thinkStart = content.range(of: "<think>") {
                let thinking = String(content[thinkStart.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                return (thinking.isEmpty ? nil : thinking, "")
            }
            return (nil, content)
        }
        let thinking = String(content[thinkStart.upperBound..<thinkEnd.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        let answer = String(content[thinkEnd.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        return (thinking.isEmpty ? nil : thinking, answer)
    }

    var body: some View {
        Group {
            if message.role == .assistant {
                aiMessage
            } else {
                userMessage
            }
        }
        .padding(.horizontal, 16)
        .contextMenu {
            Button {
                let result = parsed
                let text = result.answer.isEmpty ? (result.thinking ?? message.content) : result.answer
                UIPasteboard.general.string = text
            } label: {
                Label(L10n.copy, systemImage: "doc.on.doc")
            }
            if let onDelete {
                Button(role: .destructive) { onDelete() } label: {
                    Label(L10n.delete, systemImage: "trash")
                }
            }
        }
    }

    // MARK: - AI Message
    private var aiMessage: some View {
        VStack(alignment: .leading, spacing: 6) {
            // AI label with gradient avatar
            HStack(spacing: 6) {
                // Mini gradient avatar
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(DS.aiAvatarGradient)
                        .frame(width: 22, height: 22)
                    Image(systemName: "sparkle")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DS.onPrimaryFixed)
                }
                Text(L10n.intelligence)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(DS.primary)
                    .tracking(0.8)
            }
            .padding(.leading, 2)

            if isGenerating && displayContent.isEmpty {
                TypingIndicator()
            } else {
                assistantBubble
            }
        }
        .frame(maxWidth: UIScreen.main.bounds.width * 0.85, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - User Message
    private var userMessage: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(message.content)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(DS.onSurface)
                .textSelection(.enabled)
                .padding(16)
                .background(
                    UnevenRoundedRectangle(
                        topLeadingRadius: DS.radiusLG,
                        bottomLeadingRadius: DS.radiusLG,
                        bottomTrailingRadius: DS.radiusLG,
                        topTrailingRadius: 4
                    )
                    .fill(DS.surfaceContainerHighest)
                    .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
                )
        }
        .frame(maxWidth: UIScreen.main.bounds.width * 0.85, alignment: .trailing)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    // MARK: - Assistant Bubble
    @ViewBuilder
    private var assistantBubble: some View {
        let result = parsed

        VStack(alignment: .leading, spacing: 8) {
            // Thinking section
            if let thinking = result.thinking {
                VStack(alignment: .leading, spacing: 4) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { showThinking.toggle() }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "brain.head.profile").font(.caption)
                            Text(showThinking ? L10n.thinkingCollapse : L10n.thinkingExpand).font(.caption)
                            Image(systemName: showThinking ? "chevron.up" : "chevron.down").font(.caption2)
                        }
                        .foregroundStyle(DS.primary)
                    }

                    if showThinking {
                        let tv = Text(thinking)
                            .font(.system(size: 13))
                            .foregroundStyle(DS.onSurfaceVariant)
                            .padding(10)
                            .background(DS.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                        if isGenerating { tv } else { tv.textSelection(.enabled) }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, result.answer.isEmpty ? 10 : 0)
                .background(DS.surfaceContainerLow, in: RoundedRectangle(cornerRadius: DS.radiusLG))
            }

            // Answer
            if !result.answer.isEmpty {
                let av = Text(result.answer)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(DS.onSurface)
                    .lineSpacing(4)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        UnevenRoundedRectangle(
                            topLeadingRadius: 4,
                            bottomLeadingRadius: DS.radiusLG,
                            bottomTrailingRadius: DS.radiusLG,
                            topTrailingRadius: DS.radiusLG
                        )
                        .fill(DS.surfaceContainerLow)
                    )
                    .overlay(alignment: .leading) {
                        // Left accent border
                        UnevenRoundedRectangle(
                            topLeadingRadius: 4,
                            bottomLeadingRadius: DS.radiusLG,
                            bottomTrailingRadius: 0,
                            topTrailingRadius: 0
                        )
                        .fill(DS.primary.opacity(0.2))
                        .frame(width: 2)
                    }
                if isGenerating { av } else { av.textSelection(.enabled) }
            } else if result.thinking != nil && isGenerating {
                TypingIndicator()
            }
        }
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate * 5
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(DS.primary.opacity(0.6))
                        .frame(width: 7, height: 7)
                        .offset(y: sin(phase + Double(i) * 0.8) * 4)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(DS.surfaceContainerLow, in: RoundedRectangle(cornerRadius: DS.radiusLG))
    }
}
