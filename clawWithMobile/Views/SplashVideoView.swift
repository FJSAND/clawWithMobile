//
//  SplashVideoView.swift
//  clawWithMobile
//
//  Plays Video/Lynto_Splash.mp4 as the launch animation.
//

import SwiftUI
import AVFoundation
import AVKit

/// Full-screen splash that plays the bundled MP4 once and signals completion.
struct SplashVideoView: View {
    /// Resource name without extension (matches Video/Lynto_Splash.mp4)
    let resourceName: String
    let resourceExtension: String
    /// Called when the video finishes, fails to load, or the user taps to skip.
    let onFinish: () -> Void

    init(resourceName: String = "Lynto_Splash",
         resourceExtension: String = "mp4",
         onFinish: @escaping () -> Void) {
        self.resourceName = resourceName
        self.resourceExtension = resourceExtension
        self.onFinish = onFinish
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            SplashPlayerLayerView(resourceName: resourceName,
                                  resourceExtension: resourceExtension,
                                  onFinish: onFinish)
                .ignoresSafeArea()
        }
        // Tap anywhere to skip
        .contentShape(Rectangle())
        .onTapGesture { onFinish() }
    }
}

// MARK: - UIKit bridge using AVPlayerLayer (no native controls)

private struct SplashPlayerLayerView: UIViewRepresentable {
    let resourceName: String
    let resourceExtension: String
    let onFinish: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIView(context: Context) -> PlayerContainerView {
        let view = PlayerContainerView()
        view.backgroundColor = .black

        guard let url = Bundle.main.url(forResource: resourceName, withExtension: resourceExtension) else {
            // Fall through immediately so the app can still launch
            DispatchQueue.main.async { onFinish() }
            return view
        }

        let item = AVPlayerItem(url: url)
        let player = AVQueuePlayer(playerItem: item)
        player.actionAtItemEnd = .pause
        player.isMuted = false

        // Allow playback even when device is in silent mode
        try? AVAudioSession.sharedInstance().setCategory(.playback,
                                                         mode: .moviePlayback,
                                                         options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        let layer = AVPlayerLayer(player: player)
        layer.videoGravity = .resizeAspectFill
        view.playerLayer = layer

        context.coordinator.player = player
        context.coordinator.observe(item: item)

        player.play()
        return view
    }

    func updateUIView(_ uiView: PlayerContainerView, context: Context) {}

    static func dismantleUIView(_ uiView: PlayerContainerView, coordinator: Coordinator) {
        coordinator.invalidate()
        uiView.playerLayer?.player?.pause()
        uiView.playerLayer?.removeFromSuperlayer()
    }

    final class Coordinator: NSObject {
        weak var player: AVQueuePlayer?
        private var endObserver: NSObjectProtocol?
        private let onFinish: () -> Void

        init(onFinish: @escaping () -> Void) {
            self.onFinish = onFinish
        }

        func observe(item: AVPlayerItem) {
            endObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: item,
                queue: .main
            ) { [weak self] _ in
                self?.onFinish()
            }
        }

        func invalidate() {
            if let token = endObserver {
                NotificationCenter.default.removeObserver(token)
                endObserver = nil
            }
        }

        deinit { invalidate() }
    }
}

/// UIView subclass whose root layer is an AVPlayerLayer so it auto-resizes.
final class PlayerContainerView: UIView {
    var playerLayer: AVPlayerLayer? {
        didSet {
            if let old = oldValue { old.removeFromSuperlayer() }
            if let new = playerLayer {
                new.frame = bounds
                layer.addSublayer(new)
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer?.frame = bounds
    }
}
