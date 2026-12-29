//
//  CellExploreView.swift
//  View — الدرس ١: استكشاف أجزاء الخلية الحيوانية (05)
//  نفس شكل ومشهد درس "وظائف الخلايا": الخلية + مربعات الأجزاء تحت،
//  والضغط على جزء يقرّب له داخل الخلية وتطلع ورقة فيها مقطع لغة الإشارة.
//

import SwiftUI
import RealityKit
import AVFoundation
import Combine

struct CellExploreView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: CellExploreViewModel

    init(lesson: Lesson) {
        _viewModel = State(initialValue: CellExploreViewModel(lesson: lesson))
    }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(title: viewModel.title) { viewModel.back(router: router) }
                .padding(.horizontal, DS.Space.lg)
                .padding(.bottom, DS.Space.md)

            stage

            // المشهد يبقى نفسه، والورقة السفلية بس تتبدّل
            Group {
                if let part = viewModel.selected {
                    PartSignSheet(part: part, onBack: viewModel.closePart)
                } else {
                    DiscoverySheet(viewModel: viewModel) { viewModel.finish(router: router) }
                }
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.snappy(duration: 0.35), value: viewModel.selected)
        .sensoryFeedback(.selection, trigger: viewModel.selected)
        .task { await viewModel.load() }
        .onAppear { LessonProgress.shared.setLastScreen(.explore, of: viewModel.lesson) }
        .onDisappear { viewModel.stop() }
    }

    // MARK: 3D

    private var stage: some View {
        ZStack {
            DS.Color.stage

            switch viewModel.state {
            case .loading:
                ProgressView("نجهّز الخلية…")
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textSecondary)

            case .failed(let message):
                ContentUnavailableView("ما قدرنا نفتح الخلية", systemImage: "exclamationmark.triangle",
                                       description: Text(message))

            case .ready:
                RealityView { content in
                    content.camera = .virtual
                    if let dome = await CellEnvironment.makeDome() { content.add(dome) }
                    if let root = viewModel.model?.root { content.add(root) }
                    content.add(viewModel.camera)
                }
                .gesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { viewModel.drag(by: $0.translation) }
                        .onEnded { _ in viewModel.endDrag() }
                        .simultaneously(with:
                            MagnifyGesture()
                                .onChanged { viewModel.pinch(by: $0.magnification) }
                                .onEnded { _ in viewModel.endPinch() })
                )
                .simultaneousGesture(
                    SpatialTapGesture().targetedToAnyEntity()
                        .onEnded { viewModel.tapped($0.entity) }
                )
                .accessibilityElement()
                .accessibilityLabel(viewModel.selected.map { "\($0.title) داخل الخلية" } ?? "خلية حيوانية ثلاثية الأبعاد")
                .accessibilityHint("اسحب للف حول الخلية، وقرّب بإصبعين، واضغط على الأجزاء اللي تضوي")

                if viewModel.isComplete && viewModel.selected == nil {
                    ExploreCompleteBadge()
                        .padding(.top, DS.Space.lg)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .allowsHitTesting(false)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .accessibilityIgnoresInvertColors()   // "عكس ذكي": الصور والفيديو والـ 3D ما تنعكس
    }
}

// MARK: - ✓ اكتشفت كل الأجزاء

private struct ExploreCompleteBadge: View {
    var body: some View {
        Label("اكتشفت كل الأجزاء!", systemImage: "checkmark")
            .font(DS.Font.caption)
            .foregroundStyle(DS.Color.textPrimary)
            .padding(.horizontal, DS.Space.xl)
            .frame(minHeight: 40)
            .background(DS.Color.skySoft, in: Capsule())
            .overlay(Capsule().strokeBorder(DS.Color.actionPrimary, lineWidth: 2))
    }
}

// MARK: - الورقة السفلية: الأجزاء المكتشفة (05)

private struct DiscoverySheet: View {
    let viewModel: CellExploreViewModel
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: DS.Space.md) {
            ExploreSheetHandle()

            HStack(spacing: DS.Space.sm) {
                Text("الأجزاء المكتشفة")
                    .foregroundStyle(DS.Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if viewModel.isComplete {
                    Text("أحسنت! 🎉")
                        .foregroundStyle(DS.Color.amber)
                        .transition(.scale.combined(with: .opacity))
                }
                Spacer()
                Text(viewModel.counter)
                    .foregroundStyle(DS.Color.amber)
                    .contentTransition(.numericText())
                    .accessibilityLabel("\(viewModel.discovered.count) من \(viewModel.parts.count)")
            }
            .font(DS.Font.label)

            HStack(spacing: 0) {
                ForEach(viewModel.parts) { part in
                    DiscoveryTile(part: part, isFound: viewModel.discovered.contains(part)) {
                        viewModel.openFromTile(part)
                    }
                    if part != viewModel.parts.last { Spacer(minLength: DS.Space.xs) }
                }
            }
            .disabled(viewModel.state != .ready)

            Group {
                if viewModel.isComplete {
                    ChallengeButton(title: "متابعة", action: onFinish)
                } else {
                    Label("اضغط على الأجزاء اللي تضوي لتكتشفها", systemImage: "hand.tap")
                        .font(DS.Font.caption)
                        .foregroundStyle(DS.Color.textSecondary)
                }
            }
            .padding(.top, DS.Space.md)

            if !viewModel.discovered.isEmpty {
                RestartButton { viewModel.restart() }
            }
        }
        .exploreSheetStyle()
    }
}

/// مربع الجزء: فاضي ومنقّط لين يكتشفه الطالب في الخلية، وبعدها يطلع شكله ✓
private struct DiscoveryTile: View {
    let part: CellPart
    let isFound: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isFound {
                    CellPartArt(part: part).frame(width: 32, height: 32)
                } else {
                    Image(systemName: "questionmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(DS.Color.dotInactive)
                }
            }
            .frame(width: 52, height: 52)
            .background(isFound ? DS.Color.skySoft : DS.Color.bgPrimary, in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(isFound ? DS.Color.textPrimary : DS.Color.dotInactive,
                                  style: StrokeStyle(lineWidth: isFound ? 2 : 1.5, dash: isFound ? [] : [6, 4]))
            }
            .overlay(alignment: .topTrailing) {
                if isFound {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 18, height: 18)
                        .background(DS.Color.textPrimary, in: Circle())
                        .offset(x: 5, y: -5)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isFound ? part.title : "جزء لم يُكتشف")
        .accessibilityValue(isFound ? "تم اكتشافه" : "")
    }
}

// MARK: - الورقة السفلية: مقطع لغة الإشارة للجزء (06)

private struct PartSignSheet: View {
    let part: CellPart
    let onBack: () -> Void

    // ارتفاع المقطع — يتغير لما الطالب يسحب الخط فوق
    @State private var videoHeight: CGFloat = 230
    @State private var dragStartHeight: CGFloat?
    private let minHeight: CGFloat = 150
    private let maxHeight: CGFloat = 330

    var body: some View {
        VStack(spacing: DS.Space.lg) {
            // الخط اللي فوق — يتسحب فوق (يكبر المقطع) وتحت (يصغر)
            ExploreSheetHandle()
                .frame(maxWidth: .infinity, minHeight: 24)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 1)
                        .onChanged { value in
                            let start = dragStartHeight ?? videoHeight
                            dragStartHeight = start
                            videoHeight = min(max(start - value.translation.height, minHeight), maxHeight)
                        }
                        .onEnded { _ in dragStartHeight = nil }
                )
                .accessibilityLabel("مقبض تغيير حجم المقطع")

            // اسم الجزء فوق مقطع المترجم
            HStack(spacing: DS.Space.sm) {
                CellPartArt(part: part)
                    .frame(width: 28, height: 28)
                    .accessibilityHidden(true)
                Text(part.title)
                    .font(DS.Font.title3)
                    .foregroundStyle(DS.Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity)

            PartSignVideo(part: part)
                .frame(height: videoHeight)
                .id(part)

            ChallengeButton(title: "العودة إلى الخلية", action: onBack)
        }
        .exploreSheetStyle(topPadding: 2)
    }
}

// MARK: - Sheet style

private struct ExploreSheetHandle: View {
    var body: some View {
        Capsule()
            .fill(DS.Color.dotInactive)
            .frame(width: 48, height: 5)
            .accessibilityHidden(true)
    }
}

private extension View {
    func exploreSheetStyle(topPadding: CGFloat = 10) -> some View {
        self
            .padding(.horizontal, DS.Space.lg)
            .padding(.top, topPadding)
            .padding(.bottom, DS.Space.lg)
            .frame(maxWidth: .infinity)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24)
                    .fill(DS.Color.bgPrimary)
                    .stroke(DS.Color.borderSubtle, lineWidth: 1)
                    .ignoresSafeArea(edges: .bottom)
            }
    }
}

/// فيديو شرح الجزء بلغة الإشارة — يشتغل مرة وحدة بدون صوت،
/// ولما يخلص يطلع زر إعادة، والضغط على المقطع يعيده.
private struct PartSignVideo: View {
    let part: CellPart
    @State private var player: AVPlayer?
    @State private var finished = false

    private static let aspect: CGFloat = 940.0 / 806.0     // نسبة مقطع الرجال بعد القص

    var body: some View {
        if let url = part.signVideoURL {
            ZStack {
                if let player {
                    PlayerLayerView(player: player)
                        .accessibilityIgnoresInvertColors()   // "عكس ذكي": الصور والفيديو والـ 3D ما تنعكس
                }
                if finished {
                    Color.black.opacity(0.25)
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(DS.Color.textPrimary)
                        .frame(width: 72, height: 72)
                        .background(.white, in: Circle())
                        .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
                }
            }
            .aspectRatio(Self.aspect, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(DS.Color.borderSubtle, lineWidth: 1))
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { if finished { replay() } }   // الإعادة بس بعد ما يخلص
            .onAppear {
                guard player == nil else { return }          // يشتغل أول مرة بس
                let p = AVPlayer(url: url)
                p.isMuted = true
                p.actionAtItemEnd = .pause
                player = p
                finished = false
                p.play()
            }
            .onDisappear { player?.pause() }
            .onReceive(NotificationCenter.default.publisher(for: AVPlayerItem.didPlayToEndTimeNotification).receive(on: RunLoop.main)) { note in
                guard let item = note.object as? AVPlayerItem, item === player?.currentItem else { return }
                withAnimation(.easeOut(duration: 0.2)) { finished = true }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("فيديو شرح \(part.title) بلغة الإشارة")
            .accessibilityHint("اضغط لإعادة المقطع")
            .accessibilityAddTraits(.isButton)
        } else {
            SignVideoPlaceholder()
        }
    }

    private func replay() {
        guard let player else { return }
        withAnimation(.easeOut(duration: 0.2)) { finished = false }
        player.seek(to: .zero)
        player.play()
    }
}

/// طبقة عرض الفيديو بدون أي أزرار تحكم — يظهر الرجال كامل داخل الإطار
private struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: PlayerView, context: Context) {
        uiView.playerLayer.player = player
    }

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}

extension CellPart {
    /// اسم مقطع لغة الإشارة في Resources/SignVideos (أضيفي الباقي هنا لما تجهز)
    var signVideoName: String? {
        switch self {
        case .nucleus:      "nucleus_sign"
        case .mitochondria: "mitochondria_sign"
        case .cytoplasm:    "cytoplasm_sign"
        case .vacuole:      "vacuole_sign"
        case .chromosomes:    "chromosomes_sign"
        case .plasmaMembrane: "plasma_membrane_sign"
        }
    }

    var signVideoURL: URL? {
        signVideoName.flatMap { Bundle.main.url(forResource: $0, withExtension: "mp4") }
    }
}

/// مكان فيديو لغة الإشارة (للأجزاء اللي لسا ما لها مقطع)
private struct SignVideoPlaceholder: View {
    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: DS.Space.md) {
                Circle().fill(DS.Color.skyLight).frame(width: 52, height: 52)
                Capsule().fill(DS.Color.skyLight).frame(width: 114, height: 46)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Text("فيديو لغة الإشارة")
                .font(DS.Font.caption)
                .foregroundStyle(DS.Color.textPrimary)
                .padding(.horizontal, DS.Space.md)
                .frame(minHeight: 26)
                .background(DS.Color.bgPrimary, in: Capsule())
                .overlay(Capsule().stroke(DS.Color.borderSubtle))
                .padding(DS.Space.md)
        }
        .frame(height: 170)
        .background(DS.Color.skySoft, in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(DS.Color.actionPrimary, style: StrokeStyle(lineWidth: 1.5, dash: [8, 6]))
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("فيديو لغة الإشارة")
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    CellExploreView(lesson: Lesson(id: 1, title: "عالم الخلايا", status: .current))
        .environment(AppRouter())
}
