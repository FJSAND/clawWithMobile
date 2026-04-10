//
//  ConversationListView.swift
//  AIWithMobile
//
//  Digital Obsidian — Conversation List

import SwiftUI

struct ConversationListView: View {
    @ObservedObject var store: ConversationStore
    @ObservedObject private var lang = LanguageManager.shared
    let llmService: LLMService
    let onSelect: (Conversation) -> Void
    @State private var searchText = ""

    private var filteredConversations: [Conversation] {
        guard !searchText.isEmpty else { return store.conversations }
        let query = searchText.lowercased()
        return store.conversations.filter { conv in
            if conv.title.lowercased().contains(query) { return true }
            return conv.messages.contains { $0.content.lowercased().contains(query) }
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(spacing: 0) {
                    headerSection
                    if store.conversations.isEmpty {
                        emptyState
                    } else {
                        searchSection
                        conversationCards
                    }
                }
                .padding(.bottom, 80)
            }
            .background(DS.surface)

            // FAB — New Conversation
            if llmService.modelState == .ready {
                Button {
                    let conv = store.createConversation()
                    onSelect(conv)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(DS.onPrimaryFixed)
                        .frame(width: 44, height: 44)
                        .background(DS.primaryGradient, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                        .shadow(color: DS.primaryGlow, radius: 10, y: 4)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 16)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 8) {
                    Image(systemName: "bubble.left.fill")
                        .foregroundStyle(DS.primary)
                    Text(L10n.tabChat)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(DS.onSurface)
                        .tracking(-0.3)
                }
            }

        }
        .toolbarBackground(DS.surface.opacity(0.6), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }

    // MARK: - Header
    private var headerSection: some View {
        EmptyView() // header is in toolbar
    }

    // MARK: - Search + Chips
    private var searchSection: some View {
        VStack(spacing: 12) {
            // Search bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(DS.onSurfaceVariant)
                TextField(L10n.searchConversations, text: $searchText)
                    .foregroundStyle(DS.onSurface)
            }
            .padding(.horizontal, 16)
            .frame(height: 50)
            .background(DS.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: DS.radiusLG))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    // MARK: - Conversation Cards
    private var conversationCards: some View {
        LazyVStack(spacing: 3) {
            ForEach(filteredConversations) { conv in
                conversationRow(conv)
            }
        }
        .padding(.horizontal, 16)
    }

    private func conversationRow(_ conv: Conversation) -> some View {
        Button {
            onSelect(conv)
        } label: {
            HStack(spacing: 14) {
                // Avatar
                ZStack {
                    RoundedRectangle(cornerRadius: DS.radiusMD)
                        .fill(DS.surfaceVariant)
                    Image(systemName: "bubble.left.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(DS.primaryDim)
                }
                .frame(width: 44, height: 44)

                // Content
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(conv.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(DS.onSurface)
                            .lineLimit(1)
                        Spacer()
                        Text(Self.formatTimestamp(conv.updatedAt))
                            .font(.system(size: 11))
                            .foregroundStyle(DS.onSurfaceVariant.opacity(0.8))
                            .textCase(.uppercase)
                            .tracking(-0.3)
                    }

                    if let lastMsg = conv.messages.last {
                        Text(lastMsg.content)
                            .font(.system(size: 13))
                            .foregroundStyle(DS.onSurfaceVariant)
                            .lineLimit(1)
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: DS.radiusLG).fill(Color.clear))
            .contentShape(RoundedRectangle(cornerRadius: DS.radiusLG))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                store.delete(conv)
            } label: {
                Label(L10n.delete, systemImage: "trash")
            }
        }
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer().frame(height: 80)
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 48))
                .foregroundStyle(DS.onSurfaceVariant.opacity(0.4))
            Text(L10n.noConversations)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(DS.onSurfaceVariant)
            if llmService.modelState == .ready {
                Button {
                    let conv = store.createConversation()
                    onSelect(conv)
                } label: {
                    Text(L10n.startNewChat)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(DS.onPrimaryFixed)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 12)
                        .background(DS.primaryGradient, in: RoundedRectangle(cornerRadius: DS.radiusMD))
                        .shadow(color: DS.primaryGlow, radius: 12, y: 4)
                }
            } else {
                Text(L10n.loadModelFirst)
                    .font(.system(size: 13))
                    .foregroundStyle(DS.onSurfaceVariant.opacity(0.6))
            }
        }
    }

    // MARK: - Helpers
    private static func formatTimestamp(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let fmt = DateFormatter()
            fmt.dateFormat = "HH:mm"
            return fmt.string(from: date)
        } else if calendar.isDateInYesterday(date) {
            return LanguageManager.shared.current == .en ? "Yesterday" : "昨天"
        } else {
            let fmt = DateFormatter()
            fmt.dateFormat = "M/d"
            return fmt.string(from: date)
        }
    }
}
