import SwiftUI

struct SettingsView: View {
    @ObservedObject var persona: PersonaSettings
    @ObservedObject var memory: MemoryStore
    @Environment(\.dismiss) private var dismiss
    @State private var showClearAlert = false
    @State private var newMemory = ""

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - AI 个性
                Section {
                    TextField("AI 名字", text: $persona.name)
                    TextField("性格（如：温柔、幽默、专业）", text: $persona.personality)
                    TextField("说话风格（如：像朋友聊天）", text: $persona.style)
                    if persona.hasCustomPersona {
                        Button("重置为默认", role: .destructive) {
                            persona.reset()
                        }
                    }
                } header: {
                    Label("AI 个性", systemImage: "person.fill")
                } footer: {
                    Text("设定 AI 的名字、性格和说话风格，会在每次对话中生效")
                }

                // MARK: - 持久记忆
                Section {
                    ForEach(Array(memory.memories.enumerated()), id: \.offset) { idx, item in
                        Text(item)
                            .font(.callout)
                    }
                    .onDelete { offsets in
                        memory.remove(at: offsets)
                    }

                    HStack {
                        TextField("添加新记忆…", text: $newMemory)
                            .textFieldStyle(.plain)
                        Button {
                            memory.append(newMemory)
                            newMemory = ""
                        } label: {
                            Image(systemName: "plus.circle.fill")
                        }
                        .disabled(newMemory.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                } header: {
                    Label("持久记忆 (\(memory.memories.count))", systemImage: "brain.head.profile")
                } footer: {
                    Text("这些信息会在每次对话中提供给 AI。你也可以在聊天中说「记住…」来添加")
                }

                if !memory.memories.isEmpty {
                    Section {
                        Button("清空所有记忆", role: .destructive) {
                            showClearAlert = true
                        }
                    }
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .alert("确定要清空所有记忆吗？", isPresented: $showClearAlert) {
                Button("取消", role: .cancel) {}
                Button("清空", role: .destructive) {
                    memory.clearAll()
                }
            } message: {
                Text("此操作不可撤销")
            }
        }
    }
}
