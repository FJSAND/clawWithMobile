//
//  ContentView.swift
//  AIWithMobile
//
//  Created by zhyt on 2026/4/7.
//

import SwiftUI

/// 页面状态
enum AppPage {
    case modelPicker
    case conversationList
    case chat
}

struct ContentView: View {
    @StateObject private var llmService = LLMService()
    @StateObject private var store = ConversationStore()
    @StateObject private var skillStore = SkillStore()
    @ObservedObject private var personaSettings = PersonaSettings.shared
    @ObservedObject private var memoryStore = MemoryStore.shared
    @State private var page: AppPage = .modelPicker
    @State private var chatVM: ChatViewModel?
    @State private var showSkillPicker = false
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            switch page {
            case .modelPicker:
                ModelPickerView(llmService: llmService) {
                    // 应用已激活的技能摘要（仅 name+description，不含完整指令）
                    llmService.updateInstructions(skillStore.skillSummaryForSystemPrompt)
                    page = .conversationList
                }

            case .conversationList:
                ConversationListView(store: store, llmService: llmService) { conv in
                    llmService.resetChat()
                    chatVM = ChatViewModel(llmService: llmService, store: store, skillStore: skillStore, conversation: conv)
                    page = .chat
                }
                .navigationTitle("对话列表")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        HStack(spacing: 12) {
                            Button {
                                page = .modelPicker
                            } label: {
                                Image(systemName: "cpu")
                            }
                            Button {
                                showSettings = true
                            } label: {
                                Image(systemName: "gearshape")
                            }
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showSkillPicker = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "sparkles")
                                if !skillStore.activeSkillIDs.isEmpty {
                                    Text("\(skillStore.activeSkillIDs.count)")
                                        .font(.caption2)
                                        .fontWeight(.bold)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(.blue)
                                        .foregroundStyle(.white)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }
                }

            case .chat:
                if let vm = chatVM {
                    ChatView(viewModel: vm)
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button {
                                    page = .conversationList
                                    chatVM = nil
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "chevron.left")
                                        Text("对话列表")
                                            .font(.body)
                                    }
                                }
                            }
                            ToolbarItem(placement: .topBarTrailing) {
                                Menu {
                                    Button("技能管理", systemImage: "sparkles") {
                                        showSkillPicker = true
                                    }
                                    Button("设置", systemImage: "gearshape") {
                                        showSettings = true
                                    }
                                    Divider()
                                    Button("清空当前对话", systemImage: "trash") {
                                        vm.clearChat()
                                    }
                                    Button("新建对话", systemImage: "square.and.pencil") {
                                        llmService.resetChat()
                                        let conv = store.createConversation()
                                        chatVM = ChatViewModel(llmService: llmService, store: store, skillStore: skillStore, conversation: conv)
                                    }
                                } label: {
                                    Image(systemName: "ellipsis.circle")
                                }
                            }
                        }
                }
            }
        }
        .sheet(isPresented: $showSkillPicker) {
            SkillPickerView(skillStore: skillStore, llmService: llmService)
        }
        .sheet(isPresented: $showSettings, onDismiss: {
            // 设置关闭后重建 system prompt（persona/memory 可能变了）
            llmService.updateInstructions(skillStore.skillSummaryForSystemPrompt)
        }) {
            SettingsView(persona: personaSettings, memory: memoryStore)
        }
        .onChange(of: skillStore.activeSkillIDs) { _, _ in
            // 技能变更时，更新摘要到 system prompt（不含完整指令）
            llmService.updateInstructions(skillStore.skillSummaryForSystemPrompt)
        }
    }
}

#Preview {
    ContentView()
}
