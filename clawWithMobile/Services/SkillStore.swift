//
//  SkillStore.swift
//  AIWithMobile
//
//  技能管理器 — 对齐 claude-code Skills 模式
//  内置技能从 Bundle 中的 skills_default/ 目录读取
//  首次启动时复制到 Documents/skills/，后续统一从 Documents/skills/ 加载
//

import Combine
import Foundation
import SwiftUI

@MainActor
final class SkillStore: ObservableObject {

    /// 所有可用技能（统一从文件系统加载）
    @Published var skills: [Skill] = []
    /// 当前激活的技能 ID 集合
    @Published var activeSkillIDs: Set<String> = []

    let skillsDir: URL
    private let activeSkillsKey = "activeSkillIDs"
    /// 内置技能 ID 集合（从 Bundle 扫描得到）
    private let builtinIDs: Set<String>

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        skillsDir = docs.appendingPathComponent("skills")
        try? FileManager.default.createDirectory(at: skillsDir, withIntermediateDirectories: true)

        // 扫描 Bundle 中的 skills_default 目录，得到内置技能 ID 列表
        builtinIDs = Self.scanBundleSkillIDs()
        installBuiltinFromBundle()
        scanSkills()
        loadActiveSkillIDs()
    }

    // MARK: - 公开方法

    var activeSkills: [Skill] {
        skills.filter { activeSkillIDs.contains($0.id) }
    }

    /// 技能摘要（仅 name + description），注入 system prompt，不含完整指令
    var skillSummaryForSystemPrompt: String? {
        let active = activeSkills
        guard !active.isEmpty else { return nil }
        return active.map { "- **\($0.name)**：\($0.description)" }
            .joined(separator: "\n")
    }

    /// 完整技能指令（按需调用，拼入用户 prompt 而非 system prompt）
    var fullInstructionsForPrompt: String? {
        let active = activeSkills
        guard !active.isEmpty else { return nil }
        return active.map { "## 技能: \($0.name)\n\n\($0.instructions)" }
            .joined(separator: "\n\n---\n\n")
    }

    func toggle(_ skill: Skill) {
        if activeSkillIDs.contains(skill.id) {
            activeSkillIDs.remove(skill.id)
        } else {
            activeSkillIDs.insert(skill.id)
        }
        saveActiveSkillIDs()
    }

    func addSkill(_ skill: Skill) {
        writeSkillFile(skill)
        scanSkills()
    }

    func deleteSkill(_ skill: Skill) {
        guard !skill.isBuiltin else { return }
        let dir = skillsDir.appendingPathComponent(skill.id)
        try? FileManager.default.removeItem(at: dir)
        activeSkillIDs.remove(skill.id)
        saveActiveSkillIDs()
        scanSkills()
    }

    func refresh() {
        scanSkills()
    }

    // MARK: - Bundle → Documents 复制

    /// 扫描 Bundle 中 skills_default 的子目录名作为内置 ID
    private static func scanBundleSkillIDs() -> Set<String> {
        guard let bundleDir = Bundle.main.resourceURL?
                .appendingPathComponent("skills_default") else { return [] }
        guard let items = try? FileManager.default.contentsOfDirectory(
            at: bundleDir, includingPropertiesForKeys: [.isDirectoryKey]
        ) else { return [] }
        var ids = Set<String>()
        for item in items {
            var isDir: ObjCBool = false
            FileManager.default.fileExists(atPath: item.path, isDirectory: &isDir)
            if isDir.boolValue {
                ids.insert(item.lastPathComponent)
            }
        }
        return ids
    }

    /// 首次启动：将 Bundle 中 skills_default/ 的每个技能目录复制到 Documents/skills/
    private func installBuiltinFromBundle() {
        guard let bundleDir = Bundle.main.resourceURL?
                .appendingPathComponent("skills_default") else { return }
        guard let items = try? FileManager.default.contentsOfDirectory(
            at: bundleDir, includingPropertiesForKeys: [.isDirectoryKey]
        ) else { return }

        let fm = FileManager.default
        for item in items {
            var isDir: ObjCBool = false
            fm.fileExists(atPath: item.path, isDirectory: &isDir)
            guard isDir.boolValue else { continue }

            let destDir = skillsDir.appendingPathComponent(item.lastPathComponent)
            // 已存在则跳过（用户可能已修改）
            guard !fm.fileExists(atPath: destDir.path) else { continue }
            try? fm.copyItem(at: item, to: destDir)
        }
    }

    // MARK: - 文件系统操作

    private func writeSkillFile(_ skill: Skill) {
        let dir = skillsDir.appendingPathComponent(skill.id)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let content = """
        ---
        name: \(skill.name)
        description: \(skill.description)
        ---

        \(skill.instructions)
        """
        let file = dir.appendingPathComponent("SKILL.md")
        try? content.write(to: file, atomically: true, encoding: .utf8)
    }

    /// 统一扫描 Documents/skills/ 加载所有技能
    private func scanSkills() {
        var result: [Skill] = []
        guard let items = try? FileManager.default.contentsOfDirectory(
            at: skillsDir, includingPropertiesForKeys: [.isDirectoryKey]
        ) else { return }

        for item in items {
            var isDir: ObjCBool = false
            FileManager.default.fileExists(atPath: item.path, isDirectory: &isDir)
            guard isDir.boolValue else { continue }
            let dirName = item.lastPathComponent
            let skillFile = item.appendingPathComponent("SKILL.md")
            guard let content = try? String(contentsOf: skillFile, encoding: .utf8),
                  let parsed = Skill.parse(from: content, sourcePath: skillFile.path) else { continue }
            let skill = Skill(
                id: dirName,
                name: parsed.name,
                description: parsed.description,
                instructions: parsed.instructions,
                sourcePath: parsed.sourcePath,
                isBuiltin: builtinIDs.contains(dirName)
            )
            result.append(skill)
        }

        skills = result.sorted { $0.name < $1.name }
    }

    private func loadActiveSkillIDs() {
        if let saved = UserDefaults.standard.stringArray(forKey: activeSkillsKey) {
            activeSkillIDs = Set(saved)
        }
    }

    private func saveActiveSkillIDs() {
        UserDefaults.standard.set(Array(activeSkillIDs), forKey: activeSkillsKey)
    }
}
