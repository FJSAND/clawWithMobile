//
//  ConversationStore.swift
//  AIWithMobile
//
//  会话持久化存储

import Combine
import Foundation
import SwiftUI

@MainActor
final class ConversationStore: ObservableObject {

    @Published var conversations: [Conversation] = []

    private let fileURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = docs.appendingPathComponent("conversations.json")
        load()
    }

    // MARK: - CRUD

    /// 创建新会话
    func createConversation() -> Conversation {
        let conv = Conversation()
        conversations.insert(conv, at: 0)
        save()
        return conv
    }

    /// 更新会话（自动保存）
    func update(_ conversation: Conversation) {
        if let idx = conversations.firstIndex(where: { $0.id == conversation.id }) {
            conversations[idx] = conversation
            conversations[idx].updatedAt = Date()
            save()
        }
    }

    /// 删除会话
    func delete(_ conversation: Conversation) {
        conversations.removeAll { $0.id == conversation.id }
        save()
    }

    /// 按索引删除
    func delete(at offsets: IndexSet) {
        conversations.remove(atOffsets: offsets)
        save()
    }

    // MARK: - 持久化

    private func save() {
        do {
            let data = try JSONEncoder().encode(conversations)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("⚠️ 保存会话失败: \(error)")
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            conversations = try JSONDecoder().decode([Conversation].self, from: data)
            // 按更新时间倒序
            conversations.sort { $0.updatedAt > $1.updatedAt }
        } catch {
            print("⚠️ 读取会话失败: \(error)")
        }
    }
}
