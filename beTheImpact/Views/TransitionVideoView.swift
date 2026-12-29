//
//  TransitionVideoView.swift
//  View — مقطع الانتقال من البقرة إلى الخلية (TransitionVideo.mp4)
//

import SwiftUI
import AVKit
import Combine
import Foundation

struct TransitionVideoView: View {
    let onFinished: () -> Void
    @State private var player: AVPlayer?

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()

            if let player {
                VideoPlayer(player: player)
                    .accessibilityIgnoresInvertColors()   // "عكس ذكي": الصور والفيديو والـ 3D ما تنعكس
                    .allowsHitTesting(false)        // بدون أزرار تحكم
                    .ignoresSafeArea()
                    .accessibilityLabel("انتقال من البقرة إلى الخلية: الشعر، الجلد، العضل")
            }

            PrimaryButton(title: "تخطّي", action: onFinished)
                .padding(DS.Space.lg)
        }
        .onAppear {
            // لو المقطع لسه ما انضاف، نكمّل على طول
            guard let url = Bundle.main.url(forResource: "TransitionVideo", withExtension: "mp4") else {
                onFinished()
                return
            }
            let newPlayer = AVPlayer(url: url)
            player = newPlayer
            newPlayer.play()
        }
        .onDisappear { player?.pause() }
        .onReceive(NotificationCenter.default.publisher(for: AVPlayerItem.didPlayToEndTimeNotification)) { note in
            guard note.object as? AVPlayerItem === player?.currentItem else { return }
            onFinished()
        }
    }
}
