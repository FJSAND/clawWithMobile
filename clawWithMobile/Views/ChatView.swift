//
//  ChatView.swift
//  AIWithMobile
//
//  Digital Obsidian — Chat Interface

import SwiftUI

struct ChatView: View {
    @ObservedObject var viewModel: ChatViewModel
    @FocusState private var isInputFocused: Bool
    @State private var autoScrollEnabled = true
    @State private var lastScrolledLength = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            // Chat messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 20) {
                        ForEach(viewModel.messages) { message in
                            let isStreaming = message.id == viewModel.streamingMessageId
                            MessageBubbleView(
                                message: message,
                                isGenerating: isStreaming,
                                streamingText: isStreaming ? viewModel.streamingText : nil,
                                onDelete: { viewModel.deleteMessage(message) }
                            )
                            .id(message.id)
                        }
                        Color.clear.frame(height: 1).id("bottom_anchor")
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 120) // space for floating input
                }
                .background(DS.surface)
                .onChange(of: viewModel.messages.count) { _, _ in
                    autoScrollEnabled = true
                    lastScrolledLength = 0
                    scrollToBottom(proxy: proxy)
                }
                .onChange(of: viewModel.streamingText) { _, newVal in
                    guard autoScrollEnabled else { return }
                    let len = newVal.count
                    if len - lastScrolledLength > 80 {
                        lastScrolledLength = len
                        proxy.scrollTo("bottom_anchor", anchor: .bottom)
                    }
                }
                .onChange(of: viewModel.isGenerating) { _, isGen in
                    if !isGen {
                        lastScrolledLength = 0
                        scrollToBottom(proxy: proxy)
                    }
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        proxy.scrollTo("bottom_anchor", anchor: .bottom)
                    }
                }
                .onTapGesture { isInputFocused = false }
                .simultaneousGesture(
                    DragGesture().onChanged { value in
                        if value.translation.height > 10 { autoScrollEnabled = false }
                        if value.translation.height < -10 { autoScrollEnabled = true }
                    }
                )
            }

            // Compacting indicator
            if viewModel.isCompacting {
                compactingBanner
            }

            // Floating input bar
            floatingInputBar
        }
        .background(DS.surface)
    }

    // MARK: - Compacting Banner
    private var compactingBanner: some View {
        HStack(spacing: 8) {
            ProgressView().tint(DS.primary).scaleEffect(0.8)
            Text(L10n.compacting)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(DS.onSurfaceVariant)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
        .background(DS.surfaceContainerHigh.opacity(0.9), in: Capsule())
        .padding(.bottom, 110)
    }

    // MARK: - Floating Input Bar
    private var floatingInputBar: some View {
        VStack(spacing: 0) {
            // Gradient fade
            DS.surface.opacity(0).frame(height: 20)

            VStack(spacing: 8) {
                HStack(alignment: .center, spacing: 8) {
                    // Text input
                    TextField(L10n.inputPlaceholder, text: $viewModel.inputText, axis: .vertical)
                        .textFieldStyle(.plain)
                        .lineLimit(1...6)
                        .font(.system(size: 15))
                        .foregroundStyle(DS.onSurface)
                        .focused($isInputFocused)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 20)

                    // Send button
                    Button {
                        viewModel.sendMessage()
                        isInputFocused = false
                    } label: {
                        Image(systemName: viewModel.isGenerating ? "stop.fill" : "arrow.up")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(DS.onPrimaryFixed)
                            .frame(width: 36, height: 36)
                            .background(
                                canSend
                                    ? AnyShapeStyle(DS.primaryGradient)
                                    : AnyShapeStyle(DS.surfaceContainerHighest),
                                in: Circle()
                            )
                            .shadow(color: canSend ? DS.primaryGlow : .clear, radius: 8)
                    }
                    .disabled(!canSend)
                    .padding(.trailing, 10)
                }
                .background(
                    RoundedRectangle(cornerRadius: DS.radiusXL)
                        .fill(DS.surfaceContainerLow.opacity(0.6))
                        .background(
                            RoundedRectangle(cornerRadius: DS.radiusXL)
                                .fill(.ultraThinMaterial)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: DS.radiusXL)
                                .stroke(DS.outlineVariant.opacity(0.2), lineWidth: 1)
                        )
                )
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .background(
                LinearGradient(
                    colors: [DS.surface.opacity(0), DS.surface.opacity(0.95), DS.surface],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }

    private var canSend: Bool {
        !viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !viewModel.isGenerating
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        proxy.scrollTo("bottom_anchor", anchor: .bottom)
    }
}
