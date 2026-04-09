import Foundation
import Combine

/// AI 个性设置 — 持久化到 UserDefaults
class PersonaSettings: ObservableObject {
    static let shared = PersonaSettings()

    private let defaults = UserDefaults.standard
    private enum Keys {
        static let name = "persona_name"
        static let personality = "persona_personality"
        static let style = "persona_style"
    }

    /// AI 名字（空 = 不设定）
    @Published var name: String {
        didSet { defaults.set(name, forKey: Keys.name) }
    }

    /// 性格描述（如 "温柔体贴""幽默风趣""专业严谨"）
    @Published var personality: String {
        didSet { defaults.set(personality, forKey: Keys.personality) }
    }

    /// 说话风格（如 "像朋友一样聊天""正式学术风格""简短干练"）
    @Published var style: String {
        didSet { defaults.set(style, forKey: Keys.style) }
    }

    init() {
        self.name = defaults.string(forKey: Keys.name) ?? ""
        self.personality = defaults.string(forKey: Keys.personality) ?? ""
        self.style = defaults.string(forKey: Keys.style) ?? ""
    }

    /// 是否有自定义个性
    var hasCustomPersona: Bool {
        !name.isEmpty || !personality.isEmpty || !style.isEmpty
    }

    /// 生成 prompt 片段
    var personaPromptBlock: String? {
        guard hasCustomPersona else { return nil }
        var lines: [String] = ["## AI 个性设定"]
        if !name.isEmpty {
            lines.append("- 你的名字叫「\(name)」")
        }
        if !personality.isEmpty {
            lines.append("- 性格特征：\(personality)")
        }
        if !style.isEmpty {
            lines.append("- 说话风格：\(style)")
        }
        lines.append("- 请始终保持上述个性特征来回答")
        return lines.joined(separator: "\n")
    }

    /// 重置为默认
    func reset() {
        name = ""
        personality = ""
        style = ""
    }
}
