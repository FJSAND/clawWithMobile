//
//  Skill.swift
//  AIWithMobile
//
//  技能模型 — 参考 claude-code Skills 模式
//  每个 Skill 对应一个 SKILL.md 文件（YAML 前置元数据 + Markdown 指令）
//

import Foundation

struct Skill: Identifiable, Codable, Hashable {
    /// 唯一标识（来自 YAML name 字段）
    let id: String
    /// 技能名称（用于显示，来自 name）
    let name: String
    /// 技能描述
    let description: String
    /// 系统指令（Markdown 正文，注入到 ChatSession.instructions）
    let instructions: String
    /// 技能文件来源路径
    let sourcePath: String?
    /// 是否为内置技能（内置技能不可删除）
    var isBuiltin: Bool = false

    /// 从 SKILL.md 内容解析
    static func parse(from content: String, sourcePath: String? = nil) -> Skill? {
        // 解析 YAML frontmatter: --- ... ---
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("---") else {
            // 没有 frontmatter，当作纯指令
            return Skill(
                id: UUID().uuidString,
                name: "自定义技能",
                description: "",
                instructions: content,
                sourcePath: sourcePath
            )
        }

        // 找第二个 ---
        let lines = trimmed.components(separatedBy: "\n")
        var frontmatterEnd: Int?
        for i in 1..<lines.count {
            if lines[i].trimmingCharacters(in: .whitespaces) == "---" {
                frontmatterEnd = i
                break
            }
        }

        guard let endIdx = frontmatterEnd else {
            return nil
        }

        // 解析 YAML（简单 key: value 解析）
        let yamlLines = lines[1..<endIdx]
        var yaml: [String: String] = [:]
        for line in yamlLines {
            if let colonIdx = line.firstIndex(of: ":") {
                let key = String(line[line.startIndex..<colonIdx]).trimmingCharacters(in: .whitespaces)
                let value = String(line[line.index(after: colonIdx)...]).trimmingCharacters(in: .whitespaces)
                yaml[key] = value
            }
        }

        let name = yaml["name"] ?? "未命名技能"
        let description = yaml["description"] ?? ""

        // Markdown 正文
        let instructionLines = lines[(endIdx + 1)...]
        let instructions = instructionLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)

        return Skill(
            id: name,
            name: name,
            description: description,
            instructions: instructions,
            sourcePath: sourcePath
        )
    }
}
