//
//  ModelPickerView.swift
//  AIWithMobile
//
//  模型选择与加载界面
//

import SwiftUI

struct ModelPickerView: View {
    @ObservedObject var llmService: LLMService
    let onModelReady: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // Logo
            Image(systemName: "cpu.fill")
                .font(.system(size: 56))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.purple, .blue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text("Claw Mobile")
                .font(.largeTitle.bold())

            Text("本地 AI 编程助手")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            // 模型选择
            VStack(alignment: .leading, spacing: 12) {
                Text("选择模型")
                    .font(.headline)

                ForEach(LocalModel.availableModels) { model in
                    modelRow(model)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal)

            // 状态与加载按钮
            statusSection

            Spacer()
        }
    }

    // MARK: - 模型行

    private func modelRow(_ model: LocalModel) -> some View {
        let downloaded = llmService.isModelDownloaded(model)
        return Button {
            llmService.selectedModel = model
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(model.displayName).font(.body.bold())
                        if model.recommended {
                            Text("推荐")
                                .font(.caption2.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.2))
                                .foregroundStyle(.green)
                                .clipShape(Capsule())
                        }
                        Text(downloaded ? "已下载" : "未下载")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(downloaded ? Color.blue.opacity(0.15) : Color.gray.opacity(0.15))
                            .foregroundStyle(downloaded ? .blue : .gray)
                            .clipShape(Capsule())
                    }
                    Text(model.parameterSize)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(model.description)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Spacer()
                Image(systemName: llmService.selectedModel.id == model.id
                      ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(llmService.selectedModel.id == model.id ? .blue : .gray)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 状态区域

    @ViewBuilder
    private var statusSection: some View {
        switch llmService.modelState {
        case .idle:
            loadButton
        case .downloading(let progress):
            VStack(spacing: 8) {
                ProgressView(value: progress)
                    .padding(.horizontal, 40)
                HStack(spacing: 12) {
                    Text("正在下载... \(Int(progress * 100))%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !llmService.downloadSpeed.isEmpty {
                        Text(llmService.downloadSpeed)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.blue)
                    }
                }
                if !llmService.downloadDetail.isEmpty {
                    Text(llmService.downloadDetail)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.tertiary)
                }
                Text("已下载的文件会自动缓存，中断后可继续")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        case .loading:
            VStack(spacing: 8) {
                ProgressView()
                Text("正在加载模型到内存...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .ready:
            VStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title)
                    .foregroundStyle(.green)
                Text("模型加载成功")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .onAppear { onModelReady() }
        case .generating:
            EmptyView()
        case .error(let msg):
            VStack(spacing: 8) {
                Text(msg)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                loadButton
            }
        }
    }

    private var loadButton: some View {
        Button("加载模型") {
            Task { await llmService.loadModel() }
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }
}
