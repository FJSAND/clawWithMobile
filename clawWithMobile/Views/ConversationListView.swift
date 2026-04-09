//
//  ConversationListView.swift
//  AIWithMobile
//
//  会话列表界面

import SwiftUI

struct ConversationListView: View {
    @ObservedObject var store: ConversationStore
    let llmService: LLMService
    let onSelect: (Conversation) -> Void
    @State private var searchText = ""

    /// 搜索过滤后的对话列表
    private var filteredConversations: [Conversation] {
        guard !searchText.isEmpty else { return store.conversations }
        let query = searchText.lowercased()
        return store.conversations.filter { conv in
            // 搜索标题
            if conv.title.lowercased().contains(query) { return true }
            // 搜索消息内容
            return conv.messages.contains { msg in
                msg.content.lowercased().contains(query)
            }
        }
    }

    var body: some View {
        Group {
            if store.conversations.isEmpty {
                emptyState
            } else {
                conversationList
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    let conv = store.createConversation()
                    onSelect(conv)
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .disabled(llmService.modelState != .ready)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("暂无对话")
                .font(.title3)
                .foregroundStyle(.secondary)
            Button("开始新对话") {
                let conv = store.createConversation()
                onSelect(conv)
            }
            .buttonStyle(.borderedProminent)
            .disabled(llmService.modelState != .ready)
        }
    }

    private var conversationList: some View {
        List {
            // 搜索结果提示
            if !searchText.isEmpty {
                Section {
                    if filteredConversations.isEmpty {
                        HStack {
                            Spacer()
                            VStack(spacing: 8) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(.secondary)
                                Text("未找到 \"\(searchText)\" 相关对话")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 20)
                    }
                } header: {
                    Text("找到 \(filteredConversations.count) 个结果")
                }
            }

            ForEach(filteredConversations) { conv in
                Button {
                    onSelect(conv)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(conv.title)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        // 搜索时显示匹配的消息片段
                        if !searchText.isEmpty,
                           let matchMsg = conv.messages.first(where: {
                               $0.content.lowercased().contains(searchText.lowercased())
                           }) {
                            Text(matchMsg.content)
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .lineLimit(2)
                        }
                        HStack {
                            Text("\(conv.messages.count) 条消息")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(Self.formatTimestamp(conv.updatedAt))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .onDelete { offsets in
                // 映射回原始索引
                let toDelete = offsets.map { filteredConversations[$0] }
                for conv in toDelete {
                    store.delete(conv)
                }
            }
        }
        .listStyle(.plain)
        .searchable(text: $searchText, prompt: "搜索对话内容...")
    }

    /// 格式化时间戳：今天显示时分，昨天显示"昨天"，更早显示日期
    private static func formatTimestamp(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let fmt = DateFormatter()
            fmt.dateFormat = "HH:mm"
            return fmt.string(from: date)
        } else if calendar.isDateInYesterday(date) {
            return "昨天"
        } else {
            let fmt = DateFormatter()
            fmt.dateFormat = "M/d"
            return fmt.string(from: date)
        }
    }
}
