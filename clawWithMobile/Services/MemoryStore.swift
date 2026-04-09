import Foundation
import Combine
import SwiftUI

/// 持久记忆管理 — 把用户偏好/事实写入 Documents/memory.md，跨会话保留
class MemoryStore: ObservableObject {
    static let shared = MemoryStore()

    @Published private(set) var memories: [String] = []

    private let fileURL: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("memory.md")
    }()

    init() {
        load()
    }

    // MARK: - Public API

    /// 加载所有记忆条目
    func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            memories = []
            return
        }
        do {
            let content = try String(contentsOf: fileURL, encoding: .utf8)
            memories = content
                .components(separatedBy: "\n")
                .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                .filter { $0.hasPrefix("- ") }
                .map { String($0.dropFirst(2)) }
        } catch {
            memories = []
        }
    }

    /// 添加一条记忆
    func append(_ entry: String) {
        let trimmed = entry.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        // 去重
        if memories.contains(where: { $0.lowercased() == trimmed.lowercased() }) { return }
        memories.append(trimmed)
        save()
    }

    /// 删除指定记忆
    func remove(at offsets: IndexSet) {
        memories.remove(atOffsets: offsets)
        save()
    }

    /// 清空所有记忆
    func clearAll() {
        memories = []
        try? FileManager.default.removeItem(at: fileURL)
    }

    /// 返回记忆文本，注入到 system prompt
    var memoryPromptBlock: String? {
        guard !memories.isEmpty else { return nil }
        let items = memories.map { "- \($0)" }.joined(separator: "\n")
        return """
        ## 用户记忆
        以下是用户要求你记住的信息，请在回答时参考：
        \(items)
        """
    }

    // MARK: - Private

    private func save() {
        let content = memories.map { "- \($0)" }.joined(separator: "\n")
        let header = "# 持久记忆\n\n"
        try? (header + content + "\n").write(to: fileURL, atomically: true, encoding: .utf8)
    }
}
