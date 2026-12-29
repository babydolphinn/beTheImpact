//
//  BuildCellView.swift
//  View — 07c ابنِ الخلية (سحب وإفلات) — حسب تصميم Sketch (صفحة ghadeer)
//
//  اللوحة نفسها LTR عشان إحداثيات السحب تطابق التصميم، والنصوص والشريط العلوي RTL.
//

import SwiftUI
import RealityKit

struct BuildCellView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: BuildCellViewModel

    @State private var drag: ActiveDrag?
    @State private var slotFrames: [CellPart: CGRect] = [:]
    @State private var cardFrames: [CellPart: CGRect] = [:]
    @GestureState private var isTouching = false
    @State private var model: CellModel3D?

    private struct ActiveDrag {
        let part: CellPart
        var center: CGPoint
        var isReturning = false
    }

    init(lesson: Lesson) {
        _viewModel = State(initialValue: BuildCellViewModel(lesson: lesson))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            stage
            tray
        }
        .overlay { draggedPart }
        .coordinateSpace(.named("board"))
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .leftToRight)
        .animation(.snappy(duration: 0.3), value: viewModel.isRetryVisible)
        .sensoryFeedback(.error, trigger: viewModel.mistakes)
        .sensoryFeedback(.success, trigger: viewModel.placed)
        .onChange(of: isTouching) { _, touching in
            // لو النظام قطع السحبة (مكالمة مثلًا) نرجّع الجزء لمكانه
            if !touching, let drag, !drag.isReturning { returnToTray(drag.part) }
        }
        .task(id: viewModel.mistakes) {
            guard viewModel.mistakes > 0 else { return }
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { viewModel.hideRetry() }
        }
        .task(id: viewModel.isComplete) {
            guard viewModel.isComplete else { return }
            try? await Task.sleep(for: .seconds(1.1))       // يشوف الخلية مكتملة قبل النتيجة
            if !Task.isCancelled { viewModel.finish(router: router) }
        }
    }

    // MARK: Header — رجوع + العنوان + النقاط + الطاقة

    private var header: some View {
        VStack(spacing: DS.Space.sm) {
            TopBar(title: "ابنِ الخلية") { router.pop() }
                .environment(\.layoutDirection, .rightToLeft)
                .overlay(alignment: .bottomLeading) {
                    HStack(spacing: DS.Space.xs) {
                        Text(verbatim: "+\(viewModel.points)")
                            .contentTransition(.numericText())
                        Image(systemName: "star.fill")
                            .font(.system(size: 12))
                    }
                    .font(DS.Font.readex(.semibold, 14, relativeTo: .caption))
                    .foregroundStyle(DS.Color.textPrimary)
                    .frame(minWidth: 82, minHeight: 30)
                    .background(DS.Color.amberSoft, in: Capsule())
                    .overlay(Capsule().strokeBorder(DS.Color.amber, lineWidth: 1.5))
                    .padding(.bottom, 7)
                    .animation(.snappy, value: viewModel.points)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("نقاطك \(viewModel.points)")
                }

            EnergyBar(energy: viewModel.energy)
                .padding(.trailing, 22)
        }
        .padding(.horizontal, DS.Space.lg)
        .padding(.bottom, DS.Space.md)
    }

    // MARK: Stage — الخلية وأماكن الإفلات

    private var stage: some View {
        GeometryReader { geo in
            // مقاسات التصميم: المسرح 402×430
            let k = min(geo.size.width / 402, geo.size.height / 430)

            ZStack {
                if let model {
                    RealityView { content in
                        content.camera = .virtual
                        content.add(model.root)
                        let camera = PerspectiveCamera()
                        camera.camera.fieldOfViewInDegrees = 50
                        camera.look(at: [-0.2, -0.3, 0.33], from: [-0.2, 7.08, 3.9], relativeTo: nil)
                        content.add(camera)
                    }
                    .allowsHitTesting(false)

                    ForEach(CellPart.challengeParts) { part in
                        slot(for: part, scale: k)
                            .position(slotPosition(of: part, model: model, in: geo.size))
                    }
                } else {
                    ProgressView("نجهّز الخلية…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .background(DS.Color.stage)
        .accessibilityIgnoresInvertColors()   // "عكس ذكي": الصور والفيديو والـ 3D ما تنعكس
        .padding(.bottom, 30)
        .overlay(alignment: .bottom) {
            if viewModel.isRetryVisible {
                RetryMessage()
                    .padding(.bottom, 20)
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
            }
        }
        .task { model = try? await CellModel3D.load() }
    }

    /// يحوّل مكان الجزء في المجسّم إلى نقطة على الشاشة
    private func slotPosition(of part: CellPart, model: CellModel3D, in size: CGSize) -> CGPoint {
        var point: SIMD3<Float> = model.focusBounds(of: part)?.center ?? .zero
        if part == .plasmaMembrane, let box = model.bounds(of: part) {
            point = box.center + SIMD3<Float>(box.extents.x * 0.36, box.extents.y / 2, box.extents.z * 0.3)
        }
        let d = point - SIMD3<Float>(-0.2, 7.08, 3.9)
        let depth: Float = -(d.y * 0.9 + d.z * 0.436)
        let up: Float = d.y * 0.436 - d.z * 0.9
        let focal = Float(size.height / 2) / tan(25 * Float.pi / 180)
        return CGPoint(x: size.width / 2 + CGFloat(d.x / depth * focal),
                       y: size.height / 2 - CGFloat(up / depth * focal))
    }

    /// بُعد مركز كل مكان عن مركز الخلية (من التصميم)
    private func slotOffset(of part: CellPart) -> CGSize {
        switch part {
        case .nucleus:        .zero
        case .mitochondria:   CGSize(width: -71, height: -95)
        case .plasmaMembrane: CGSize(width: 64, height: 95)
        default:              .zero                      // مو من أجزاء التحدي
        }
    }

    private func slot(for part: CellPart, scale k: CGFloat) -> some View {
        let isPlaced = viewModel.placed.contains(part)
        let size: CGFloat = (part == .nucleus ? 96 : 66) * k

        return ZStack {
            if !isPlaced {
                DropSlot(icon: part.functionIcon, isTargeted: targetedSlot == part)
                    .transition(.opacity)
            } else {
                CellPartArt(part: part)
                    .transition(.scale(scale: 0.5).combined(with: .opacity))
            }
        }
        .frame(width: size, height: size)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("board")) } action: {
            slotFrames[part] = $0
        }
        .animation(.bouncy(duration: 0.4), value: isPlaced)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isPlaced ? "\(part.title) في مكانها" : "مكان فاضي: \(part.function)")
    }

    // MARK: Tray — الأجزاء

    private var tray: some View {
        VStack(spacing: DS.Space.md) {
            Capsule()
                .fill(DS.Color.dotInactive)
                .frame(width: 60, height: 6)
                .padding(.top, DS.Space.md)
                .accessibilityHidden(true)

            Text("اسحب الجزء إلى رمز وظيفته")
                .font(DS.Font.readex(.semibold, 16, relativeTo: .body))
                .foregroundStyle(DS.Color.textPrimary)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 14) {
                ForEach(CellPart.challengeParts) { card(for: $0) }
            }
        }
        .padding(.horizontal, DS.Space.lg)
        .padding(.bottom, 56)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                .fill(DS.Color.bgPrimary)
                .stroke(DS.Color.borderSubtle, lineWidth: 1)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func card(for part: CellPart) -> some View {
        let isPlaced = viewModel.placed.contains(part)

        return PartCard(part: part, isPlaced: isPlaced, isLifted: drag?.part == part)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("board")) } action: {
                cardFrames[part] = $0
            }
            .gesture(dragGesture(for: part), isEnabled: !isPlaced)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(isPlaced ? "\(part.title)، في مكانها" : part.title)
            .accessibilityActions {                          // بديل السحب لـ VoiceOver
                if !isPlaced {
                    ForEach(viewModel.emptySlots) { slot in
                        Button("ضعه على: \(slot.function)") { drop(part, on: slot) }
                    }
                }
            }
    }

    // MARK: Drag & drop

    @ViewBuilder
    private var draggedPart: some View {
        if let drag {
            CellPartArt(part: drag.part)
                .frame(width: 64, height: 64)
                .shadow(color: DS.Color.actionPrimary.opacity(0.25), radius: 10, y: 6)
                .position(drag.center)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    private func dragGesture(for part: CellPart) -> some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .named("board"))
            .updating($isTouching) { _, touching, _ in touching = true }
            .onChanged { value in
                let center = CGPoint(x: value.location.x, y: value.location.y - 24)   // فوق الإصبع شوي
                if drag == nil {
                    drag = ActiveDrag(part: part, center: center)
                } else if drag?.part == part, drag?.isReturning == false {
                    drag?.center = center
                }
            }
            .onEnded { _ in
                guard let drag, drag.part == part, !drag.isReturning else { return }
                if let slot = targetedSlot {
                    drop(part, on: slot)
                } else {
                    returnToTray(part)                       // أفلته برّا الأماكن: مو خطأ
                }
            }
    }

    /// أقرب مكان فاضي تحت الجزء المسحوب
    private var targetedSlot: CellPart? {
        guard let drag, !drag.isReturning else { return nil }
        func distance(to slot: CellPart) -> CGFloat {
            guard let frame = slotFrames[slot] else { return .infinity }
            return hypot(frame.midX - drag.center.x, frame.midY - drag.center.y)
        }
        guard let nearest = viewModel.emptySlots.min(by: { distance(to: $0) < distance(to: $1) }),
              let frame = slotFrames[nearest],
              distance(to: nearest) <= frame.width / 2 + 20 else { return nil }
        return nearest
    }

    private func drop(_ part: CellPart, on slot: CellPart) {
        switch viewModel.drop(part, on: slot) {
        case .correct:
            drag = nil
        case .wrong:
            AccessibilityNotification.Announcement("حاول مرة أخرى").post()
            returnToTray(part)
        }
    }

    private func returnToTray(_ part: CellPart) {
        guard drag?.part == part, let home = cardFrames[part] else { drag = nil; return }
        drag?.isReturning = true
        withAnimation(.snappy(duration: 0.35)) {
            drag?.center = CGPoint(x: home.midX, y: home.minY + 40)
        } completion: {
            drag = nil
        }
    }
}

// MARK: - شريط الطاقة (ينقص مع كل خطأ)

private struct EnergyBar: View {
    let energy: Double

    var body: some View {
        HStack(spacing: DS.Space.md) {
            GeometryReader { geo in
                ZStack(alignment: .trailing) {
                    Capsule().fill(DS.Color.borderSubtle)
                    Capsule().fill(DS.Color.amber)
                        .frame(width: geo.size.width * energy)
                }
            }
            .frame(height: 10)

            Image(systemName: "bolt.fill")
                .foregroundStyle(DS.Color.amber)
                .overlay(Image(systemName: "bolt").foregroundStyle(DS.Color.textPrimary))
                .font(.system(size: 17, weight: .medium))
                .frame(width: 20, height: 20)
        }
        .animation(.snappy(duration: 0.45), value: energy)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("الطاقة")
        .accessibilityValue(Text(energy, format: .percent.precision(.fractionLength(0))))
    }
}

// MARK: - جسم الخلية

private struct CellBody: View {
    let hasMembrane: Bool
    let scale: CGFloat

    var body: some View {
        ZStack {
            Ellipse().fill(DS.Color.cytoplasm)
            Ellipse().strokeBorder(DS.Color.sky, lineWidth: 6 * scale)
            if hasMembrane {                                 // طبقة مزدوجة مثل ما يوصفها الكتاب ص ٨٣
                Ellipse()
                    .strokeBorder(DS.Color.sky, lineWidth: 6 * scale)
                    .padding(11 * scale)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .animation(.bouncy(duration: 0.5), value: hasMembrane)
        .accessibilityHidden(true)
    }
}

// MARK: - مكان الإفلات (رمز الوظيفة)

private struct DropSlot: View {
    let icon: String
    let isTargeted: Bool

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 24, weight: .medium))
            .foregroundStyle(DS.Color.textPrimary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(isTargeted ? DS.Color.amberSoft : DS.Color.bgPrimary, in: Circle())
            .overlay {
                Circle().strokeBorder(DS.Color.textPrimary,
                                      style: StrokeStyle(lineWidth: 2.5, dash: [6, 5]))
            }
            .scaleEffect(isTargeted ? 1.12 : 1)
            .animation(.snappy(duration: 0.2), value: isTargeted)
    }
}

// MARK: - رسالة الخطأ

private struct RetryMessage: View {
    var body: some View {
        HStack(spacing: DS.Space.sm) {
            Text("حاول مرة أخرى")
                .font(DS.Font.readex(.regular, 15, relativeTo: .subheadline))
            Image(systemName: "xmark.circle")
                .font(.system(size: 17, weight: .medium))
        }
        .foregroundStyle(DS.Color.error)
        .frame(minWidth: 200, minHeight: 44)
        .background(DS.Color.bgPrimary, in: Capsule())
        .overlay(Capsule().strokeBorder(DS.Color.error, lineWidth: 2))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - كرت الجزء

private struct PartCard: View {
    let part: CellPart
    let isPlaced: Bool
    let isLifted: Bool

    var body: some View {
        VStack(spacing: DS.Space.sm) {
            CellPartArt(part: part)
                .frame(width: 52, height: 50)
                .opacity(isLifted ? 0.25 : 1)
            Text(part.title)
                .font(DS.Font.readex(.semibold, 12, relativeTo: .caption))
                .foregroundStyle(DS.Color.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 100)
        .background(isPlaced ? DS.Color.skySoft : DS.Color.bgPrimary,
                    in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(isPlaced ? DS.Color.textPrimary : DS.Color.borderSubtle,
                              style: StrokeStyle(lineWidth: isPlaced ? 2 : 1.5,
                                                 dash: isPlaced ? [6, 5] : []))
        }
        .overlay(alignment: .topTrailing) {
            if isPlaced {
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 33, height: 33)
                    .background(DS.Color.textPrimary, in: Circle())
                    .offset(x: 10, y: -8)         // ما يغطي نص التعليمات فوقه
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: 20))
        .animation(.bouncy(duration: 0.35), value: isPlaced)
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    BuildCellView(lesson: Lesson(id: 1, title: "عالم الخلايا", status: .current))
        .environment(AppRouter())
}
