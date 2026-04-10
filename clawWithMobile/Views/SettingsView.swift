//
//  SettingsView.swift
//  AIWithMobile
//
//  Digital Obsidian — Profile / Persona & Memory

import SwiftUI

struct SettingsView: View {
    @ObservedObject var persona: PersonaSettings
    @ObservedObject var memory: MemoryStore
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    @State private var showClearAlert = false
    @State private var newMemory = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                personaSection
                memorySection
                appSettingsSection
            }
            .padding(.bottom, 80)
        }
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .background(DS.surface)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 8) {
                    Image(systemName: "person.fill")
                        .foregroundStyle(DS.primary)
                    Text(L10n.tabProfile)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(DS.onSurface)
                }
            }
        }
        .toolbarBackground(DS.surface.opacity(0.6), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .alert(L10n.clearConfirmTitle, isPresented: $showClearAlert) {
            Button(L10n.cancel, role: .cancel) {}
            Button(L10n.clear, role: .destructive) { memory.clearAll() }
        } message: {
            Text(L10n.clearConfirmMessage)
        }
    }

    // MARK: - Persona Section
    private var personaSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.configuration)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(DS.secondary)
                    .tracking(2)
                Text(L10n.aiPersona)
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(DS.onSurface)
                Text(L10n.personaSubtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(DS.onSurfaceVariant)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            // Input fields
            VStack(spacing: 12) {
                personaField(icon: "person.fill", label: L10n.aiName, text: $persona.name, placeholder: "Claw")
                personaField(icon: "sparkles", label: L10n.personality, text: $persona.personality, placeholder: L10n.personalityPlaceholder)
                personaField(icon: "text.quote", label: L10n.speakingStyle, text: $persona.style, placeholder: L10n.stylePlaceholder)
            }
            .padding(.horizontal, 16)

            // Reset button
            if persona.hasCustomPersona {
                Button {
                    persona.reset()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 12))
                        Text(L10n.resetToDefault)
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(DS.onSurfaceVariant)
                    .frame(width: lang.current == .en ? 150 : 100)
                    .padding(.vertical, 10)
                    .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func personaField(icon: String, label: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10))
                    .foregroundStyle(DS.onSurfaceVariant)
                Text(label.uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(DS.onSurfaceVariant)
                    .tracking(1)
            }
            TextField(placeholder, text: text)
                .font(.system(size: 15))
                .foregroundStyle(DS.onSurface)
                .padding(14)
                .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusMD))
        }
    }

    // MARK: - Memory Section
    private var memorySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.longTermStorage)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DS.primary)
                        .tracking(2)
                    Text(L10n.userMemory)
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(DS.onSurface)
                }
                Spacer()
                // Count badge
                HStack(spacing: 4) {
                    Circle()
                        .fill(DS.secondary)
                        .frame(width: 5, height: 5)
                    Text(L10n.memoryItems(memory.memories.count))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DS.onSurfaceVariant)
                        .tracking(0.5)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(DS.surfaceContainer, in: Capsule())
            }
            .padding(.horizontal, 20)

            // Memory cards
            if memory.memories.isEmpty {
                emptyMemoryState
            } else {
                memoryCards
            }

            // Input
            memoryInput

            // Clear button
            if !memory.memories.isEmpty {
                Button {
                    showClearAlert = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                        Text(L10n.clearAllMemory)
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(DS.error)
                    .frame(width: lang.current == .en ? 150 : 100)
                    .padding(.vertical, 10)
                    .background(DS.errorContainer.opacity(0.2), in: RoundedRectangle(cornerRadius: DS.radiusMD))
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - Empty Memory State
    private var emptyMemoryState: some View {
        VStack(spacing: 12) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 36))
                .foregroundStyle(DS.onSurfaceVariant.opacity(0.3))
            Text(L10n.noMemories)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DS.onSurfaceVariant)
            Text(L10n.memoryHint)
                .font(.system(size: 12))
                .foregroundStyle(DS.onSurfaceVariant.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    // MARK: - Memory Cards
    private var memoryCards: some View {
        LazyVStack(spacing: 10) {
            ForEach(Array(memory.memories.enumerated()), id: \.offset) { idx, item in
                HStack(alignment: .center, spacing: 12) {
                    // Icon
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(idx % 2 == 0 ? DS.primary.opacity(0.1) : DS.secondary.opacity(0.1))
                        Image(systemName: memoryIcon(for: item))
                            .font(.system(size: 14))
                            .foregroundStyle(idx % 2 == 0 ? DS.primary : DS.secondary)
                    }
                    .frame(width: 36, height: 36)

                    // Content
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(DS.onSurface)
                            .lineSpacing(2)
                    }

                    Spacer()

                    // Delete
                    Button {
                        withAnimation { memory.remove(at: IndexSet(integer: idx)) }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(DS.onSurfaceVariant)
                            .frame(width: 24, height: 24)
                            .background(DS.surfaceVariant, in: Circle())
                    }
                }
                .padding(16)
                .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusLG))
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Memory Input
    private var memoryInput: some View {
        HStack(spacing: 12) {
            Image(systemName: "brain")
                .font(.system(size: 14))
                .foregroundStyle(DS.onSurfaceVariant)

            TextField(L10n.addMemoryPlaceholder, text: $newMemory)
                .font(.system(size: 14))
                .foregroundStyle(DS.onSurface)

            Button {
                memory.append(newMemory)
                newMemory = ""
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(canAddMemory ? DS.onPrimaryFixed : DS.onSurfaceVariant)
                    .frame(width: 28, height: 28)
                    .background(
                        canAddMemory
                            ? AnyShapeStyle(DS.primaryGradient)
                            : AnyShapeStyle(DS.surfaceVariant),
                        in: RoundedRectangle(cornerRadius: 8)
                    )
            }
            .disabled(!canAddMemory)
        }
        .padding(16)
        .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusLG))
        .padding(.horizontal, 16)
    }

    // MARK: - App Settings Section (Language + Theme)
    private var appSettingsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.appSettings)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(DS.secondary)
                    .tracking(2)
                Text(L10n.appSettingsTitle)
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(DS.onSurface)
            }
            .padding(.horizontal, 20)

            // Language row
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.languageLabel)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.onSurfaceVariant)
                    .padding(.horizontal, 20)

                HStack(spacing: 10) {
                    ForEach(AppLanguage.allCases, id: \.rawValue) { language in
                        let isSelected = lang.current == language
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                lang.current = language
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 12))
                                Text(language.displayName)
                                    .font(.system(size: 13, weight: .medium))
                            }
                            .foregroundStyle(isSelected ? DS.primary : DS.onSurfaceVariant)
                            .frame(width: 100)
                            .padding(.vertical, 10)
                            .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
            }

            // Theme row
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.themeLabel)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.onSurfaceVariant)
                    .padding(.horizontal, 20)

                HStack(spacing: 10) {
                    ForEach(AppTheme.allCases, id: \.rawValue) { theme in
                        let isSelected = themeManager.current == theme
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                themeManager.current = theme
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 12))
                                Text(theme.displayName)
                                    .font(.system(size: 13, weight: .medium))
                            }
                            .foregroundStyle(isSelected ? DS.primary : DS.onSurfaceVariant)
                            .frame(width: 100)
                            .padding(.vertical, 10)
                            .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private var canAddMemory: Bool {
        !newMemory.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func memoryIcon(for text: String) -> String {
        let t = text.lowercased()
        if t.contains("code") || t.contains("编程") || t.contains("swift") || t.contains("python") { return "terminal" }
        if t.contains("喜欢") || t.contains("prefer") { return "heart" }
        if t.contains("名") || t.contains("name") || t.contains("叫") { return "person" }
        return "lightbulb"
    }
}
