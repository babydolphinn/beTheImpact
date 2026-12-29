//
//  CellWorldView.swift
//  View — 04a صفحة الدرس (البيئة) — حسب تصميم Sketch (صفحة ghadeer)
//

import SwiftUI
import RealityKit
import UIKit

struct CellWorldView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: CellWorldViewModel

    init(lesson: Lesson) {
        _viewModel = State(initialValue: CellWorldViewModel(lesson: lesson))
    }

    var body: some View {
        ZStack(alignment: .top) {
            DS.Color.skySoft.ignoresSafeArea()

            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    scene
                        .accessibilityIgnoresInvertColors()   // "عكس ذكي": الصور والفيديو والـ 3D ما تنعكس
                    if viewModel.state == .ready && !viewModel.hasExplored {
                        CellWorldSwipeHint()
                            .padding(.bottom, DS.Space.lg)
                            .transition(.opacity)
                    }
                }
                DiscoverSheet(viewModel: viewModel) { viewModel.continueLesson(router: router) }
            }
            .ignoresSafeArea(edges: .top)

            topBar
                .padding(.horizontal, DS.Space.lg)

            if viewModel.isShowingVideo {
                TransitionVideoView { viewModel.finishTransition(router: router) }
                    .transition(.opacity)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.easeIn(duration: 0.4), value: viewModel.isShowingVideo)
        .onAppear {
            viewModel.resetZoom()
            LessonProgress.shared.setLastScreen(.world, of: viewModel.lesson)
        }
        .onDisappear { viewModel.resetZoom() }
        .animation(.easeOut(duration: 0.5), value: viewModel.state)
        .animation(.snappy(duration: 0.3), value: viewModel.hasExplored)
        .animation(.snappy(duration: 0.3), value: viewModel.discovered)
        .sensoryFeedback(.success, trigger: viewModel.discovered)
        .task { await viewModel.load() }
    }

    // MARK: 3D scene

    @ViewBuilder
    private var scene: some View {
        switch viewModel.state {
        case .loading:
            // صورة السماء تظهر فورًا بدل شاشة فاضية، والمشهد يطلع فوقها أول ما يجهز
            ZStack {
                if let sky = Self.skyPlaceholder {
                    Image(uiImage: sky)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()
                        .accessibilityIgnoresInvertColors()   // "عكس ذكي": الصور والفيديو والـ 3D ما تنعكس
                }
                ProgressView("نجهّز عالم الخلايا…")
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textPrimary)
                    .padding(.horizontal, DS.Space.lg)
                    .padding(.vertical, DS.Space.sm)
                    .background(.ultraThinMaterial, in: Capsule())
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity)

        case .failed(let message):
            ContentUnavailableView("ما قدرنا نفتح المشهد", systemImage: "exclamationmark.triangle",
                                   description: Text(message))

        case .ready:
            RealityView { content in
                content.camera = .virtual
                // نفس المشهد يُعاد استخدامه — نفصله عن أي شاشة سابقة قبل ما نضيفه
                if let world = viewModel.world { world.removeFromParent(); content.add(world) }
                if let sky = viewModel.skyDome { sky.removeFromParent(); content.add(sky) }
                content.add(viewModel.camera)
                viewModel.sceneDidAppear()              // الحركة تبدأ هنا (المشهد صار على الشاشة)
            } update: { content in
                // السماء توصل بعد المشهد — نضيفها أول ما تجهز
                if let sky = viewModel.skyDome, sky.parent == nil { content.add(sky) }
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
            .accessibilityLabel("مرج جبلي أخضر فيه بركة وورد وأشجار وأبقار، وحدة منها تلمع")
            .accessibilityHint("اسحب للف حول المشهد، وقرّب بإصبعين")
            .accessibilityAction(named: "اكتشف البقرة اللي تلمع") { viewModel.zoom(toCowNamed: CellWorldViewModel.questCowName) }
        }
    }

    /// صورة السماء (خفيفة) — تنقرى مرة وحدة بس
    private static let skyPlaceholder: UIImage? = {
        guard let url = Bundle.main.url(forResource: "Sky", withExtension: "jpg") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }()

    // MARK: Top bar — رجوع + العنوان

    private var topBar: some View {
        HStack(spacing: DS.Space.sm) {
            Button { router.pop() } label: {
                Image(systemName: "chevron.backward")            // ينعكس تلقائيًا في RTL
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(DS.Color.textPrimary)
                    .frame(width: 36, height: 36)
                    .background(DS.Color.bgPrimary, in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("رجوع")

            Text(viewModel.title)
                .font(DS.Font.label)
                .foregroundStyle(DS.Color.textPrimary)
                .padding(.horizontal, DS.Space.xl)
                .frame(minHeight: 36)
                .background(DS.Color.bgPrimary, in: Capsule())
                .accessibilityAddTraits(.isHeader)

            Spacer()
        }
        .padding(.top, DS.Space.sm)
    }
}

// MARK: - تلميح السحب  ←  ✋  →

private struct CellWorldSwipeHint: View {
    @State private var nudge = false

    var body: some View {
        HStack(spacing: DS.Space.xs) {
            Image(systemName: "arrow.left")
            Image(systemName: "hand.point.up.left.fill")
                .offset(x: nudge ? 4 : -4)
            Image(systemName: "arrow.right")
        }
        .font(.system(size: 14, weight: .semibold))
        .foregroundStyle(DS.Color.textPrimary)
        .padding(.horizontal, DS.Space.md)
        .frame(minHeight: 32)
        .background(DS.Color.bgPrimary, in: Capsule())
        .environment(\.layoutDirection, .leftToRight)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { nudge = true }
        }
        .accessibilityLabel("اسحب للف حول المشهد")
    }
}

// MARK: - الورقة السفلية "اكتشف"

private struct DiscoverSheet: View {
    let viewModel: CellWorldViewModel
    let onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            Capsule()
                .fill(DS.Color.borderSubtle)
                .frame(width: 40, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.top, DS.Space.sm)

            Text("اكتشف")
                .font(DS.Font.title3)
                .foregroundStyle(DS.Color.textPrimary)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: DS.Space.md) {
                ForEach([CellWorldViewModel.Discovery.animalCell], id: \.self) { item in   // الخلية الحيوانية بس
                    let isFound = viewModel.discovered.contains(item)
                    if item == .animalCell && isFound {
                        Button(action: onContinue) { DiscoverCard(item: item, isFound: true) }
                            .buttonStyle(.plain)
                            .accessibilityHint("يفتح الخلية الحيوانية ثلاثية الأبعاد")
                    } else {
                        DiscoverCard(item: item, isFound: isFound)
                    }
                }
            }

            if viewModel.canContinue {
                PrimaryButton(title: "التالي", action: onContinue)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                RestartButton { viewModel.restart() }
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, DS.Space.lg)
        .padding(.bottom, DS.Space.lg)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(DS.Color.bgPrimary)
                .ignoresSafeArea(edges: .bottom)      // يكمل أبيض لين طرف الشاشة
        }
        .shadow(color: .black.opacity(0.06), radius: 12, y: -4)
    }
}

private struct DiscoverCard: View {
    let item: CellWorldViewModel.Discovery
    let isFound: Bool

    var body: some View {
        VStack(spacing: DS.Space.sm) {
            Image(systemName: isFound ? item.icon : "questionmark")
                .font(.system(size: isFound ? 22 : 16, weight: .bold))
                .foregroundStyle(isFound ? DS.Color.amber : DS.Color.textSecondary)
                .contentTransition(.symbolEffect(.replace))
            Text(item.title)
                .font(DS.Font.caption)
                .foregroundStyle(DS.Color.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 92)
        .background(isFound ? DS.Color.amberSoft : DS.Color.bgPrimary,
                    in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(isFound ? DS.Color.amber : DS.Color.dotInactive,
                        style: StrokeStyle(lineWidth: 1.5, dash: isFound ? [] : [6, 4]))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(isFound ? "\(item.title)، تم اكتشافها" : "\(item.title)، لم تُكتشف بعد")
    }
}

#Preview {
    CellWorldView(lesson: Lesson(id: 1, title: "عالم الخلايا", status: .current))
        .environment(AppRouter())
}
