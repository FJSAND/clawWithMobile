//
//  ContentView.swift
//  AIWithMobile
//
//  Tab-based navigation following "Digital Obsidian" design system
//

import SwiftUI

/// 底部 Tab 枚举
enum AppTab: Int {
    case chat = 0
    case models = 1
    case skills = 2
    case profile = 3
}

struct ContentView: View {
    @StateObject private var llmService = LLMService()
    @StateObject private var store = ConversationStore()
    @StateObject private var skillStore = SkillStore()
    @ObservedObject private var personaSettings = PersonaSettings.shared
    @ObservedObject private var memoryStore = MemoryStore.shared
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    @State private var selectedTab: AppTab = .models
    @State private var chatVM: ChatViewModel?
    @State private var showChat = false

    var body: some View {
        ZStack(alignment: .bottom) {
            // Tab content
            Group {
                switch selectedTab {
                case .chat:
                    if showChat, let vm = chatVM {
                        NavigationStack {
                            ChatView(viewModel: vm)
                                .navigationBarBackButtonHidden(true)
                                .toolbar {
                                    ToolbarItem(placement: .topBarLeading) {
                                        Button {
                                            showChat = false
                                            chatVM = nil
                                        } label: {
                                            HStack(spacing: 4) {
                                                Image(systemName: "chevron.left")
                                                    .foregroundStyle(DS.onSurfaceVariant)
                                            }
                                        }
                                    }
                                    ToolbarItem(placement: .principal) {
                                        VStack(spacing: 2) {
                                            Text(vm.conversation.title)
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundStyle(DS.onSurface)
                                            if llmService.modelState == .ready {
                                                HStack(spacing: 4) {
                                                    Circle().fill(DS.secondary).frame(width: 5, height: 5)
                                                    Text(llmService.selectedModel.displayName)
                                                        .font(.system(size: 9, weight: .medium))
                                                        .foregroundStyle(DS.secondary)
                                                        .textCase(.uppercase)
                                                        .tracking(1)
                                                }
                                            }
                                        }
                                    }
                                    ToolbarItem(placement: .topBarTrailing) {
                                        Menu {
                                            Button(L10n.clearChat, systemImage: "trash") { vm.clearChat() }
                                            Button(L10n.newChat, systemImage: "square.and.pencil") {
                                                llmService.resetChat()
                                                let conv = store.createConversation()
                                                chatVM = ChatViewModel(llmService: llmService, store: store, skillStore: skillStore, conversation: conv)
                                            }
                                        } label: {
                                            Image(systemName: "ellipsis")
                                                .foregroundStyle(DS.onSurfaceVariant)
                                        }
                                    }
                                }
                                .toolbarBackground(DS.surface.opacity(0.6), for: .navigationBar)
                                .toolbarBackground(.visible, for: .navigationBar)
                        }
                    } else {
                        ConversationListView(store: store, llmService: llmService) { conv in
                            llmService.resetChat()
                            chatVM = ChatViewModel(llmService: llmService, store: store, skillStore: skillStore, conversation: conv)
                            showChat = true
                        }
                    }

                case .models:
                    NavigationStack {
                        ModelPickerView(llmService: llmService) {
                            llmService.updateInstructions(skillStore.skillSummaryForSystemPrompt)
                            selectedTab = .chat
                        }
                    }
                case .skills:
                    NavigationStack {
                        SkillPickerView(skillStore: skillStore, llmService: llmService)
                    }
                case .profile:
                    NavigationStack {
                        SettingsView(persona: personaSettings, memory: memoryStore)
                    }
                }
            }
            .padding(.bottom, showChat ? 0 : 72)

            // Bottom Tab Bar (hidden during chat)
            if !showChat {
                bottomTabBar
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DS.surface)
        .environment(\.horizontalSizeClass, .compact)
        .preferredColorScheme(themeManager.current.colorScheme)
        .onChange(of: skillStore.activeSkillIDs) { _, _ in
            llmService.updateInstructions(skillStore.skillSummaryForSystemPrompt)
        }
    }

    // MARK: - Bottom Tab Bar

    private var bottomTabBar: some View {
        HStack(spacing: 0) {
            tabItem(icon: "cpu", label: L10n.tabModels, tab: .models)
            tabItem(icon: "bubble.left.fill", label: L10n.tabChat, tab: .chat)
            tabItem(icon: "puzzlepiece.extension", label: L10n.tabSkills, tab: .skills)
            tabItem(icon: "gearshape.fill", label: L10n.tabProfile, tab: .profile)
        }
        .padding(.horizontal, 16)
        .padding(.top, 30)
        .padding(.bottom, 14)
    }

    private func tabItem(icon: String, label: String, tab: AppTab) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .tracking(0.5)
            }
            .foregroundStyle(selectedTab == tab ? DS.primary : DS.onSurfaceVariant)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                selectedTab == tab
                    ? RoundedRectangle(cornerRadius: DS.radiusMD)
                        .fill(DS.surfaceContainerHighest)
                    : nil
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ContentView()
}
