//
//  Conversation.swift
//  AIWithMobile
//
//  会话模型

import Foundation

/// 会话模型
struct Conversation: Identifiable, Codable {
    let id: UUID
    var title: String
    var messages: [ChatMessage]
    let createdAt: Date
    var updatedAt: Date

    init(id: UUID = UUID(), title: String = "新对话", messages: [ChatMessage] = [], createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.messages = messages
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// 根据第一条用户消息自动生成标题
    mutating func autoTitle() {
        if let first = messages.first(where: { $0.role == .user }) {
            let text = first.content.trimmingCharacters(in: .whitespacesAndNewlines)
            title = String(text.prefix(30)) + (text.count > 30 ? "..." : "")
        }
    }
}
