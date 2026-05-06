//
//  ImportGuidePopup.swift
//  clawWithMobile
//
//  Custom in-app popup explaining the three model-import methods.
//

import SwiftUI

struct ImportGuidePopup: View {
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            if isPresented {
                // Dim backdrop — fade only, no scale
                Color.black.opacity(0.12)
                    .ignoresSafeArea()
                    .onTapGesture { close() }
                    .transition(.opacity)

                // Card — fade + scale
                cardBody
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .animation(.easeOut(duration: 0.22), value: isPresented)
    }

    private var cardBody: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 12) {
                    methodCard(index: 1,
                               icon: "arrow.down.app.fill",
                               tint: DS.primary,
                               title: L10n.importMethod1Title,
                               body: L10n.importMethod1Body)
                    methodCard(index: 2,
                               icon: "externaldrive.connected.to.line.below.fill",
                               tint: DS.primaryDim,
                               title: L10n.importMethod3Title,
                               body: L10n.importMethod3Body,
                               linkLabel: L10n.importMethod3LinkLabel,
                               linkURLs: [
                                   URL(string: "https://huggingface.co/mlx-community/gemma-4-e2b-4bit")!,
                                   URL(string: "https://huggingface.co/mlx-community/Qwen3-4B-4bit")!
                               ])
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
            .frame(maxHeight: 420)

            doneButton
        }
        .background(DS.surfaceBright, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(DS.primary.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 32, y: 12)
        .padding(.horizontal, 20)
        .frame(maxWidth: 520)
    }

    // MARK: - Header
    private var header: some View {
        VStack(spacing: 6) {
            HStack {
                HStack(spacing: 8) {
                    Image("logo")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 28, height: 28)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    Text(L10n.importGuideTitle)
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundStyle(DS.onSurface)
                }
                Spacer()
                Button { close() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(DS.onSurfaceVariant)
                        .frame(width: 30, height: 30)
                        .background(DS.surfaceContainerHigh, in: Circle())
                }
                .buttonStyle(.plain)
            }
            HStack {
                Text(L10n.importGuideSubtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(DS.onSurfaceVariant)
                    .lineSpacing(2)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 12)
    }

    // MARK: - Method Card
    private func methodCard(index: Int,
                            icon: String,
                            tint: Color,
                            title: String,
                            body: String,
                            linkLabel: String? = nil,
                            linkURLs: [URL] = []) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(0.14))
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text("\(index)")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 16, height: 16)
                        .background(tint, in: Circle())
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(DS.onSurface)
                }
                Text(body)
                    .font(.system(size: 12))
                    .foregroundStyle(DS.onSurfaceVariant)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                if !linkURLs.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        if let label = linkLabel {
                            Text(label)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(DS.onSurfaceVariant)
                        }
                        ForEach(linkURLs, id: \.self) { url in
                            Link(destination: url) {
                                HStack(spacing: 6) {
                                    Image(systemName: "link")
                                        .font(.system(size: 10, weight: .bold))
                                    Text(url.lastPathComponent)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(tint)
                                        .underline()
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    Spacer(minLength: 0)
                                    Image(systemName: "arrow.up.right.square")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(tint)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DS.surfaceContainer, in: RoundedRectangle(cornerRadius: DS.radiusLG))
    }

    // MARK: - Done Button
    private var doneButton: some View {
        Button { close() } label: {
            Text(L10n.importDoneButton)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(DS.onPrimaryFixed)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(DS.primaryGradient, in: RoundedRectangle(cornerRadius: DS.radiusLG))
                .shadow(color: DS.primaryGlow, radius: 10, y: 4)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func close() {
        withAnimation(.easeOut(duration: 0.18)) { isPresented = false }
    }
}
