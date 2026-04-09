//
//  ChatView.swift
//  AIWithMobile
//
//  主聊天界面，适配 iPhone 和 iPad
//

import SwiftUI

struct ChatView: View {
    @ObservedObject var viewModel: ChatViewModel
    @FocusState private var isInputFocused: Bool
    /// 是否应该自动滚动到底部（用户手动上滑时暂停）
    @State private var autoScrollEnabled = true
    /// 上次流式内容长度，用于节流滚动
    @State private var lastScrolledLength = 0

    var body: some View {
        VStack(spacing: 0) {
            // 消息列表
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(viewModel.messages) { message in
                            let isStreaming = message.id == viewModel.streamingMessageId
                            MessageBubbleView(
                                message: message,
                                isGenerating: isStreaming,
                                streamingText: isStreaming ? viewModel.streamingText : nil,
                                onDelete: {
                                    viewModel.deleteMessage(message)
                                }
                            )
                            .id(message.id)
                        }

                        // 底部锚点（避免滚动到气泡中间）
                        Color.clear
                            .frame(height: 1)
                            .id("bottom_anchor")
                    }
                    .padding(.vertical, 12)
                }
                // 新消息到来时滚到底部
                .onChange(of: viewModel.messages.count) { _, _ in
                    autoScrollEnabled = true
                    lastScrolledLength = 0
                    scrollToBottom(proxy: proxy)
                }
                // 流式输出：节流滚动（每增长 80 字符才滚一次）
                .onChange(of: viewModel.streamingText) { _, newVal in
                    guard autoScrollEnabled else { return }
                    let len = newVal.count
                    if len - lastScrolledLength > 80 {
                        lastScrolledLength = len
                        proxy.scrollTo("bottom_anchor", anchor: .bottom)
                    }
                }
                // 生成结束时确保滚到底部
                .onChange(of: viewModel.isGenerating) { _, isGen in
                    if !isGen {
                        lastScrolledLength = 0
                        scrollToBottom(proxy: proxy)
                    }
                }
                .onAppear {
                    // 进入会话时滚动到底部
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        proxy.scrollTo("bottom_anchor", anchor: .bottom)
                    }
                }
                .onTapGesture {
                    isInputFocused = false
                }
                // 检测用户手动拖动 → 暂停自动滚动
                .simultaneousGesture(
                    DragGesture().onChanged { value in
                        // 用户往上滑（translation.height > 0）→ 暂停自动滚动
                        if value.translation.height > 10 {
                            autoScrollEnabled = false
                        }
                        // 用户往下滑到底 → 恢复
                        if value.translation.height < -10 {
                            autoScrollEnabled = true
                        }
                    }
                )
            }

            // 上下文压缩提示
            if viewModel.isCompacting {
                HStack(spacing: 8) {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("正在压缩上下文...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(.ultraThinMaterial)
            }

            Divider()

            // 输入区域
            inputBar
        }
        .navigationTitle("Claw Mobile")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - 输入栏

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("输入消息...", text: $viewModel.inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...6)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .focused($isInputFocused)

            Button {
                viewModel.sendMessage()
                isInputFocused = false
            } label: {
                Image(systemName: viewModel.isGenerating ? "stop.circle.fill" : "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(canSend ? .blue : .gray)
            }
            .disabled(!canSend)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var canSend: Bool {
        !viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !viewModel.isGenerating
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        // 不加动画，避免和流式更新冲突导致抖动
        proxy.scrollTo("bottom_anchor", anchor: .bottom)
    }
}
