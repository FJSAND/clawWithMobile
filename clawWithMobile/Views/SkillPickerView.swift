//
//  SkillPickerView.swift
//  AIWithMobile
//
//  Digital Obsidian — Neural Capabilities
//

import SwiftUI

struct SkillPickerView: View {
    @ObservedObject var skillStore: SkillStore
    @ObservedObject private var lang = LanguageManager.shared
    let llmService: LLMService
    @State private var showCreator = false

    private var builtinSkills: [Skill] {
        skillStore.skills.filter(\.isBuiltin)
    }

    private var customSkills: [Skill] {
        skillStore.skills.filter { !$0.isBuiltin }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                heroSection
                skillsList
            }
            .padding(.bottom, 80)
        }
        .background(DS.surface)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 8) {
                    Image(systemName: "puzzlepiece.extension")
                        .foregroundStyle(DS.primary)
                    Text(L10n.tabSkills)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(DS.onSurface)
                }
            }
        }
        .toolbarBackground(DS.surface.opacity(0.6), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .sheet(isPresented: $showCreator) {
            SkillCreatorView(skillStore: skillStore, llmService: llmService)
        }
    }

    // MARK: - Hero
    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(L10n.neuralCapabilities)
                .font(.system(size: 30, weight: .heavy))
                .foregroundStyle(
                    LinearGradient(
                        colors: [DS.primary, DS.secondary],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .tracking(-0.5)

            Text(L10n.skillsSubtitle)
                .font(.system(size: 15))
                .foregroundStyle(DS.onSurfaceVariant)
                .lineSpacing(3)

            // Create button
            Button {
                showCreator = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16))
                    Text(L10n.createCustomSkill)
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(DS.onPrimaryFixed)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(DS.primaryGradient, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                .shadow(color: DS.primaryGlow, radius: 12, y: 4)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 24)
    }

    // MARK: - Skills List
    private var skillsList: some View {
        VStack(spacing: 20) {
            // Built-in
            if !builtinSkills.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(L10n.builtinModules)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(DS.onSurfaceVariant)
                            .tracking(1.5)
                        Spacer()
                        Text(L10n.activeCount(skillStore.activeSkillIDs.count))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(DS.primary)
                    }
                    .padding(.horizontal, 16)

                    ForEach(builtinSkills) { skill in
                        skillCard(skill)
                    }
                }
            }

            // Custom
            if !customSkills.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.customSkills)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DS.onSurfaceVariant)
                        .tracking(1.5)
                        .padding(.horizontal, 16)

                    ForEach(customSkills) { skill in
                        skillCard(skill)
                    }
                }
            }
        }
    }

    // MARK: - Skill Card
    private func skillCard(_ skill: Skill) -> some View {
        let isActive = skillStore.activeSkillIDs.contains(skill.id)

        return HStack(spacing: 14) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: DS.radiusMD)
                    .fill(isActive ? DS.primary.opacity(0.1) : DS.surfaceVariant)
                Image(systemName: skillIcon(for: skill))
                    .font(.system(size: 18))
                    .foregroundStyle(isActive ? DS.primary : DS.onSurfaceVariant)
            }
            .frame(width: 48, height: 48)

            // Info
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(skill.name)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(DS.onSurface)
                    if skill.isBuiltin {
                        Text(L10n.system)
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(DS.secondary)
                            .tracking(1)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(DS.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 4))
                    }
                }
                if !skill.description.isEmpty {
                    Text(skill.description)
                        .font(.system(size: 12))
                        .foregroundStyle(DS.onSurfaceVariant)
                        .lineLimit(1)
                }
            }

            Spacer()

            // Toggle
            Toggle("", isOn: Binding(
                get: { isActive },
                set: { _ in skillStore.toggle(skill) }
            ))
            .labelsHidden()
            .tint(DS.primary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: DS.radiusMD)
                .fill(isActive ? DS.surfaceContainerHigh : DS.surfaceContainerLow)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.radiusMD)
                .stroke(isActive ? DS.primary.opacity(0.2) : DS.outlineVariant.opacity(0.1), lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .contextMenu {
            if !skill.isBuiltin {
                Button(role: .destructive) {
                    skillStore.deleteSkill(skill)
                } label: {
                    Label(L10n.delete, systemImage: "trash")
                }
            }
        }
    }

    // MARK: - Icon Mapping
    private func skillIcon(for skill: Skill) -> String {
        let name = skill.name.lowercased()
        if name.contains("web") || name.contains("search") { return "globe" }
        if name.contains("code") || name.contains("编程") { return "chevron.left.forwardslash.chevron.right" }
        if name.contains("math") || name.contains("计算") { return "function" }
        if name.contains("翻译") || name.contains("translat") { return "textformat.abc" }
        if name.contains("写作") || name.contains("writ") { return "pencil.line" }
        return "puzzlepiece.extension"
    }
}
