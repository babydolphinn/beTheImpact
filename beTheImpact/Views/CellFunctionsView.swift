//
//  CellFunctionsView.swift
//  View — الدرس ٢: وظائف الخلايا
//  نفس تصميم الدرس ١ في Sketch: الخلية + مربعات الأجزاء (05)، وبعدها تفاصيل الجزء (06)
//

import SwiftUI
import RealityKit

struct CellFunctionsView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: CellFunctionsViewModel

    init(lesson: Lesson) {
        _viewModel = State(initialValue: CellFunctionsViewModel(lesson: lesson))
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
                    if let video = part.functionVideoName {
                        FunctionVideoSheet(part: part, video: video, onBack: viewModel.closePart)
                    } else {
                        PartFunctionSheet(part: part, onBack: viewModel.closePart)
                    }
                } else {
                    PartsSheet(viewModel: viewModel) { viewModel.finish(router: router) }
                }
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.snappy(duration: 0.35), value: viewModel.selected)
        .sensoryFeedback(.selection, trigger: viewModel.selected)
        .task { await viewModel.load() }
        .onAppear { LessonProgress.shared.setLastScreen(.functions, of: viewModel.lesson) }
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
                    viewModel.camera.camera.far = 1500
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
                .accessibilityHint("اسحب للف حول الخلية، وقرّب بإصبعين")

                if viewModel.isComplete && viewModel.selected == nil {
                    CompleteBadge()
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

// MARK: - ✓ عرفت وظائف كل الأجزاء

private struct CompleteBadge: View {
    var body: some View {
        Label("عرفت وظائف كل الأجزاء!", systemImage: "checkmark")
            .font(DS.Font.caption)
            .foregroundStyle(DS.Color.textPrimary)
            .padding(.horizontal, DS.Space.xl)
            .frame(minHeight: 40)
            .background(DS.Color.skySoft, in: Capsule())
            .overlay(Capsule().strokeBorder(DS.Color.actionPrimary, lineWidth: 2))
    }
}

// MARK: - الورقة السفلية: مربعات الأجزاء (05)

private struct PartsSheet: View {
    let viewModel: CellFunctionsViewModel
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: DS.Space.md) {
            SheetHandle()

            HStack(spacing: DS.Space.sm) {
                Text("وظائف الأجزاء")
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
                    .accessibilityLabel("\(viewModel.visited.count) من \(viewModel.parts.count)")
            }
            .font(DS.Font.label)

            HStack(spacing: 0) {
                ForEach(viewModel.parts) { part in
                    PartTile(part: part, isVisited: viewModel.visited.contains(part)) { viewModel.open(part) }
                    if part != viewModel.parts.last { Spacer(minLength: DS.Space.xs) }
                }
            }
            .disabled(viewModel.state != .ready)

            Group {
                if viewModel.isComplete {
                    ChallengeButton(title: "متابعة", action: onFinish)
                } else {
                    Label("اضغط على جزء لترى وظيفته", systemImage: "hand.tap")
                        .font(DS.Font.caption)
                        .foregroundStyle(DS.Color.textSecondary)
                }
            }
            .padding(.top, DS.Space.md)

            if !viewModel.visited.isEmpty {
                RestartButton { viewModel.restart() }
            }
        }
        .sheetStyle()
    }
}

private struct PartTile: View {
    let part: CellPart
    let isVisited: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            CellPartArt(part: part)
                .frame(width: 32, height: 32)
                .frame(width: 52, height: 52)
                .background(isVisited ? DS.Color.skySoft : DS.Color.bgPrimary, in: RoundedRectangle(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(isVisited ? DS.Color.textPrimary : DS.Color.dotInactive,
                                      style: StrokeStyle(lineWidth: isVisited ? 2 : 1.5,
                                                         dash: isVisited ? [] : [6, 4]))
                }
                .overlay(alignment: .topTrailing) {
                    if isVisited {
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
        .accessibilityLabel(part.title)
        .accessibilityValue(isVisited ? "تم اكتشافه" : "")
    }
}

// MARK: - الورقة السفلية: وظيفة الجزء (06)

private struct PartFunctionSheet: View {
    let part: CellPart
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: DS.Space.lg) {
            SheetHandle()

            SignLanguagePanel(partTitle: part.title)

            HStack(alignment: .top, spacing: DS.Space.md) {
                Image(systemName: part.functionIcon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(DS.Color.textPrimary)
                    .frame(width: 44, height: 44)
                    .background(DS.Color.amberSoft, in: Circle())
                    .overlay(Circle().strokeBorder(DS.Color.amber, lineWidth: 2))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Text("الوظيفة")
                        .font(DS.Font.caption)
                        .foregroundStyle(DS.Color.textSecondary)
                    Text(part.function)
                        .font(DS.Font.readex(.semibold, 16, relativeTo: .body))
                        .foregroundStyle(DS.Color.textPrimary)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(DS.Space.md)
            .background(DS.Color.bgSecondary, in: RoundedRectangle(cornerRadius: 16))
            .accessibilityElement(children: .combine)

            ChallengeButton(title: "العودة إلى الخلية", action: onBack)
        }
        .sheetStyle()
    }
}

/// مكان فيديو لغة الإشارة (نفس شكل 06) — يتبدّل بالفيديو لما يجهز
private struct SignLanguagePanel: View {
    let partTitle: String

    var body: some View {
        VStack(spacing: DS.Space.sm) {
            Circle().frame(width: 54, height: 54)
            Capsule().frame(width: 115, height: 46)
        }
        .foregroundStyle(DS.Color.skyLight)
        .frame(maxWidth: .infinity)
        .frame(height: 170)
        .background(DS.Color.skySoft, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(DS.Color.textPrimary, style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
        }
        .overlay(alignment: .topLeading) {
            Text("فيديو لغة الإشارة")
                .font(DS.Font.readex(.semibold, 12, relativeTo: .caption))
                .foregroundStyle(DS.Color.textPrimary)
                .padding(.horizontal, DS.Space.lg)
                .frame(minHeight: 26)
                .background(DS.Color.bgPrimary, in: Capsule())
                .overlay(Capsule().strokeBorder(DS.Color.dotInactive, lineWidth: 1))
                .padding(DS.Space.md)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("فيديو لغة الإشارة: \(partTitle)")
    }
}

// MARK: - Sheet style

private struct SheetHandle: View {
    var body: some View {
        Capsule()
            .fill(DS.Color.dotInactive)
            .frame(width: 48, height: 5)
            .accessibilityHidden(true)
    }
}

private extension View {
    func sheetStyle() -> some View {
        self
            .padding(.horizontal, DS.Space.lg)
            .padding(.top, 10)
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

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    CellFunctionsView(lesson: Lesson(id: 2, title: "وظائف الخلايا", semester: .second, status: .current))
        .environment(AppRouter())
}
