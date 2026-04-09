//
//  SkillPickerView.swift
//  AIWithMobile
//
//  技能管理界面 — 内置技能 + 自定义技能 + 创建技能
//

import SwiftUI

struct SkillPickerView: View {
    @ObservedObject var skillStore: SkillStore
    let llmService: LLMService
    @Environment(\.dismiss) private var dismiss
    @State private var showCreator = false

    private var builtinSkills: [Skill] {
        skillStore.skills.filter(\.isBuiltin)
    }

    private var customSkills: [Skill] {
        skillStore.skills.filter { !$0.isBuiltin }
    }

    var body: some View {
        NavigationStack {
            List {
                // 内置技能
                Section {
                    ForEach(builtinSkills) { skill in
                        skillRow(skill)
                    }
                } header: {
                    HStack {
                        Text("内置技能")
                        Spacer()
                        Text("已激活 \(skillStore.activeSkillIDs.count) 个")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                // 自定义技能
                Section {
                    ForEach(customSkills) { skill in
                        skillRow(skill)
                    }
                    .onDelete { offsets in
                        let toDelete = offsets.map { customSkills[$0] }
                        for skill in toDelete {
                            skillStore.deleteSkill(skill)
                        }
                    }

                    // 创建新技能按钮
                    Button {
                        showCreator = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(.blue)
                            Text("创建新技能")
                                .foregroundStyle(.blue)
                        }
                    }
                } header: {
                    Text("自定义技能")
                } footer: {
                    if !customSkills.isEmpty {
                        Text("左滑删除自定义技能")
                    }
                }
            }
            .navigationTitle("技能管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showCreator) {
                SkillCreatorView(skillStore: skillStore, llmService: llmService)
            }
        }
    }

    private func skillRow(_ skill: Skill) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(skill.name)
                        .font(.body)
                        .fontWeight(.medium)
                    if skill.isBuiltin {
                        Text("内置")
                            .font(.caption2)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.blue.opacity(0.12))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }
                }
                if !skill.description.isEmpty {
                    Text(skill.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { skillStore.activeSkillIDs.contains(skill.id) },
                set: { _ in skillStore.toggle(skill) }
            ))
            .labelsHidden()
        }
        .padding(.vertical, 2)
    }
}
