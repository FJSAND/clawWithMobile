//
//  ModelPickerView.swift
//  AIWithMobile
//
//  Digital Obsidian — Model Library
//

import SwiftUI

struct ModelPickerView: View {
    @ObservedObject var llmService: LLMService
    @ObservedObject private var lang = LanguageManager.shared
    let onModelReady: () -> Void
    @State private var showImportGuide = false
    @AppStorage("has_shown_import_guide") private var hasShownImportGuide = false

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 0) {
                    heroSection
                    modelGrid
                }
                .padding(.bottom, 80)
            }
            .background(DS.surface)

            ImportGuidePopup(isPresented: $showImportGuide)
                .zIndex(10)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(L10n.tabModels)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(DS.onSurface)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showImportGuide = true
                } label: {
                    Image(systemName: "questionmark")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(DS.primary)
                }
                .accessibilityLabel(L10n.importGuideHelp)
            }
        }
        .toolbarBackground(DS.surface.opacity(0.6), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .onAppear {
            if !hasShownImportGuide {
                // Slight delay so the popup animates in after the view settles
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    showImportGuide = true
                    hasShownImportGuide = true
                }
            }
        }
        .onChange(of: llmService.modelState) { oldVal, newVal in
            if oldVal != .ready && newVal == .ready {
                onModelReady()
            }
        }
    }

    // MARK: - Hero
    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Status chip
            HStack(spacing: 6) {
                Circle()
                    .fill(llmService.modelState == .ready ? DS.secondary : DS.onSurfaceVariant)
                    .frame(width: 6, height: 6)
                Text(llmService.modelState == .ready ? L10n.modelActive : L10n.systemReady)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(llmService.modelState == .ready ? DS.secondary : DS.onSurfaceVariant)
                    .tracking(1.5)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(DS.surfaceContainerHigh, in: Capsule())

            // Title
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.chooseYour)
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundStyle(DS.onSurface)
                Text(L10n.localLLM)
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [DS.primary, DS.secondary],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }
            .tracking(-0.5)

            Text(L10n.modelsSubtitle)
                .font(.system(size: 15))
                .foregroundStyle(DS.onSurfaceVariant)
                .lineSpacing(3)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 24)
    }

    // MARK: - Model Grid
    private var modelGrid: some View {
        VStack(spacing: 14) {
            ForEach(LocalModel.availableModels) { model in
                modelCard(model)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Model Card
    private func modelCard(_ model: LocalModel) -> some View {
        let isSelected = llmService.selectedModel.id == model.id
        let downloaded = llmService.isModelDownloaded(model)
        let isActive = isSelected && llmService.modelState == .ready

        return Button {
            llmService.selectedModel = model
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                // Header row
                HStack(alignment: .top) {
                    // Icon
                    ZStack {
                        RoundedRectangle(cornerRadius: DS.radiusMD)
                            .fill(isActive ? DS.aiAvatarGradient : LinearGradient(colors: [DS.surfaceVariant, DS.surfaceContainerHigh], startPoint: .topLeading, endPoint: .bottomTrailing))
                        Image(systemName: model.recommended ? "sparkle" : "cpu")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(isActive ? DS.onPrimaryFixed : DS.onSurfaceVariant)
                    }
                    .frame(width: 52, height: 52)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.displayName)
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(DS.onSurface)
                        Text(model.parameterSize)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(isActive ? DS.secondary : DS.onSurfaceVariant)
                            .tracking(-0.3)
                    }

                    Spacer()

                    // Tags
                    VStack(alignment: .trailing, spacing: 4) {
                        if isActive {
                            Text(L10n.active)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(DS.primary)
                                .tracking(1.5)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(DS.primary.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))
                        }
                        if model.recommended {
                            Text(L10n.recommended)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(DS.secondary)
                                .tracking(0.5)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(DS.secondary.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))
                        }
                    }
                }

                // Description
                Text(model.description)
                    .font(.system(size: 13))
                    .foregroundStyle(DS.onSurfaceVariant)
                    .lineSpacing(2)
                    .lineLimit(2)

                // Stats grid
                HStack(spacing: 10) {
                    statPill(label: "DISK", value: downloaded ? L10n.downloaded : L10n.needDownload)
                    statPill(label: "STATUS", value: isActive ? L10n.active : (downloaded ? L10n.ready : "—"))
                }

                // Action button (includes all states inline)
                actionButton(model: model, downloaded: downloaded, isActive: isActive, isSelected: isSelected)
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: DS.radiusXL)
                    .fill(DS.surfaceContainerLow.opacity(0.6))
                    .background(
                        RoundedRectangle(cornerRadius: DS.radiusXL)
                            .fill(.ultraThinMaterial)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.radiusXL)
                    .stroke(isActive ? DS.primary.opacity(0.2) : DS.outlineVariant.opacity(0.1), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Stat Pill
    private func statPill(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(DS.onSurfaceVariant)
                .tracking(1)
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DS.onSurface)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(DS.surfaceContainer.opacity(0.5), in: RoundedRectangle(cornerRadius: DS.radiusMD))
    }

    // MARK: - Action Button (all states inline)
    @ViewBuilder
    private func actionButton(model: LocalModel, downloaded: Bool, isActive: Bool, isSelected: Bool) -> some View {
        if isActive {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(DS.secondary)
                Text(L10n.modelRunning)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(DS.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(DS.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: DS.radiusLG))
        } else if isSelected, case .downloading(let progress) = llmService.modelState {
            VStack(spacing: 6) {
                // Progress bar inside button
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(DS.onPrimaryFixed.opacity(0.2))
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.8))
                            .frame(width: geo.size.width * progress)
                    }
                }
                .frame(height: 4)

                HStack(spacing: 6) {
                    Text(L10n.downloading(Int(progress * 100)))
                        .font(.system(size: 13, weight: .bold))
                    if !llmService.downloadSpeed.isEmpty {
                        Text("· \(llmService.downloadSpeed)")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                    }
                }
            }
            .foregroundStyle(DS.onPrimaryFixed)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(DS.primaryGradient, in: RoundedRectangle(cornerRadius: DS.radiusLG))
        } else if isSelected, llmService.modelState == .loading {
            HStack(spacing: 8) {
                ProgressView().tint(DS.onPrimaryFixed).scaleEffect(0.7)
                Text(L10n.loadingToMemory)
                    .font(.system(size: 14, weight: .bold))
            }
            .foregroundStyle(DS.onPrimaryFixed)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(DS.primaryGradient, in: RoundedRectangle(cornerRadius: DS.radiusLG))
        } else if isSelected, case .error(let msg) = llmService.modelState {
            Button {
                llmService.selectedModel = model
                Task { await llmService.loadModel() }
            } label: {
                VStack(spacing: 4) {
                    Text(msg)
                        .font(.system(size: 11))
                        .lineLimit(1)
                    Text(L10n.tapToRetry)
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(DS.error, in: RoundedRectangle(cornerRadius: DS.radiusLG))
            }
        } else {
            Button {
                llmService.selectedModel = model
                Task { await llmService.loadModel() }
            } label: {
                HStack(spacing: 8) {
                    if !downloaded {
                        Image(systemName: "arrow.down.circle")
                            .font(.system(size: 16))
                    }
                    Text(downloaded ? L10n.loadModel : L10n.downloadAndLoad)
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(DS.onPrimaryFixed)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(DS.primaryGradient, in: RoundedRectangle(cornerRadius: DS.radiusLG))
                .shadow(color: DS.primaryGlow, radius: 12, y: 4)
            }
        }
    }
}
