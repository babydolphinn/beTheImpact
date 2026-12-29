//
//  MapView.swift
//  View — 03a خريطة الدروس (+ 03b قائمة تغيير المستوى)
//

import SwiftUI

struct MapView: View {
    @ScaledMetric(relativeTo: .body) private var headerTop: CGFloat = 76
    @Environment(AppRouter.self) private var router
    @State private var viewModel: MapViewModel

    init(grade: Grade, semester: Semester) {
        _viewModel = State(initialValue: MapViewModel(grade: grade, semester: semester))
    }

    var body: some View {
        ZStack(alignment: .top) {
            if viewModel.isComingSoon {
                VStack(spacing: 0) {
                    header
                    ComingSoonMessage()
                }
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        header
                        LessonPath(
                            lessons: viewModel.lessons,
                            currentBadge: viewModel.currentBadge,
                            onTap: { viewModel.open($0, router: router) }
                        )
                        .padding(.top, DS.Space.xl)
                        .padding(.bottom, DS.Space.xxl)
                    }
                }
                .scrollIndicators(.hidden)
            }

            topBar
                .padding(.horizontal, DS.Space.lg)

            if viewModel.isLevelPickerOpen {
                levelPicker
            }
        }
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.snappy(duration: 0.25), value: viewModel.isLevelPickerOpen)
        .sensoryFeedback(.selection, trigger: viewModel.levelTitle)
        .task(id: viewModel.isComingSoon) {
            if !viewModel.isComingSoon { CellWorldAssets.shared.preload() }   // نجهّز عالم الخلايا من الحين
        }
    }

    // MARK: Top bar — زر المستوى + النقاط

    private var topBar: some View {
        HStack {
            Button(action: viewModel.toggleLevelPicker) {
                HStack(spacing: DS.Space.sm) {
                    Text(viewModel.levelTitle)
                        .font(DS.Font.label)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.leading)
                    Image(systemName: viewModel.isLevelPickerOpen ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(DS.Color.textPrimary)
                .padding(.horizontal, DS.Space.lg)
                .padding(.vertical, 6)
                .frame(minHeight: 44)
                .background(DS.Color.bgPrimary, in: Capsule())
                .overlay(Capsule().stroke(DS.Color.actionPrimary, lineWidth: 2))
            }
            .buttonStyle(.plain)
            .accessibilityHint("غيّر المرحلة أو الفصل")

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                    .font(.system(size: 13, weight: .bold))
                Text("\(viewModel.points)")
                    .font(DS.Font.label)
            }
            .foregroundStyle(DS.Color.textPrimary)
            .padding(.horizontal, DS.Space.lg)
            .frame(minHeight: 36)
            .fixedSize()
            .background(DS.Color.amberSoft, in: Capsule())
            .overlay(Capsule().stroke(DS.Color.amber, lineWidth: 1.5))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("نقاطك \(viewModel.points)")
        }
        .padding(.top, DS.Space.sm)
        .zIndex(2)
    }

    // MARK: Header — العنوان

    private var header: some View {
        VStack(spacing: DS.Space.xs) {
            Text(viewModel.title)
                .font(DS.Font.title1)
                .foregroundStyle(DS.Color.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(viewModel.subtitle)
                .font(DS.Font.caption)
                .foregroundStyle(DS.Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, headerTop)         // تحت الشريط العلوي — تكبر مع حجم الخط عشان ما يغطيها زر المستوى
        .padding(.bottom, DS.Space.lg)    // مسافة عن شارة "أنت هنا"
    }

    // MARK: 03b — قائمة تغيير المستوى

    private var levelPicker: some View {
        ZStack(alignment: .top) {
            DS.Color.actionPrimary.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture(perform: viewModel.toggleLevelPicker)

            VStack(alignment: .leading, spacing: DS.Space.md) {
                Text("المرحلة")
                    .font(DS.Font.label)
                    .foregroundStyle(DS.Color.textPrimary)
                HStack(spacing: DS.Space.sm) {
                    ForEach(Grade.allCases) { grade in
                        PickerChip(title: grade.shortTitle,
                                   isSelected: grade == viewModel.grade) { viewModel.select(grade) }
                    }
                }

                Text("الفصل")
                    .font(DS.Font.label)
                    .foregroundStyle(DS.Color.textPrimary)
                    .padding(.top, DS.Space.xs)
                HStack(spacing: DS.Space.sm) {
                    ForEach(Semester.allCases) { semester in
                        PickerChip(title: semester.shortTitle,
                                   isSelected: semester == viewModel.semester) { viewModel.select(semester) }
                    }
                }

                Divider().padding(.top, DS.Space.xs)

                Label("تقدّمك محفوظ لكل مستوى", systemImage: "checkmark")
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textPrimary)
            }
            .padding(DS.Space.lg)
            .background(DS.Color.bgPrimary, in: RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal, DS.Space.lg)
            .padding(.top, 64)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
        .zIndex(1)
    }
}

// MARK: - قريبًا (مستوى ما جهز محتواه)

private struct ComingSoonMessage: View {
    var body: some View {
        VStack(spacing: DS.Space.sm) {
            Image(systemName: "lock")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(DS.Color.lockedIcon)
                .frame(width: 88, height: 88)
                .background(DS.Color.lockedBg, in: Circle())
                .overlay(Circle().stroke(DS.Color.borderSubtle, lineWidth: 2))
                .padding(.bottom, DS.Space.sm)
                .accessibilityHidden(true)
            Text("قريبًا")
                .font(DS.Font.title2)
                .foregroundStyle(DS.Color.textPrimary)
            
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Lesson path (الدروس المتعرّجة)

private struct LessonPath: View {
    let lessons: [Lesson]
    let currentBadge: String
    let onTap: (Lesson) -> Void

    private let rowHeight: CGFloat = 130
    private let nodeSize: CGFloat = 88

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                ForEach(Array(lessons.enumerated()), id: \.element.id) { index, lesson in
                    let center = position(for: index, width: w)

                    if index < lessons.count - 1 {
                        PathDots(from: center, to: position(for: index + 1, width: w), isDone: lesson.status == .done)
                    }

                    LessonNode(lesson: lesson, badge: currentBadge, size: nodeSize) {
                        onTap(lesson)
                    }
                    .position(center)
                }
            }
        }
        .frame(height: CGFloat(lessons.count) * rowHeight + 40)
    }

    /// الدرس الأول يمين، وبعدها نتعرّج يسار/يمين.
    /// ملاحظة: في RTL الإحداثيات تنعكس، فـ x الصغير يطلع يمين الشاشة.
    private func position(for index: Int, width: CGFloat) -> CGPoint {
        let isFirstSide = index.isMultiple(of: 2)
        let x = isFirstSide ? width * 0.26 : width * 0.74
        return CGPoint(x: x, y: 70 + CGFloat(index) * rowHeight)
    }
}

/// ٣ نقاط سماوية بين كل درس والثاني
private struct PathDots: View {
    let from: CGPoint
    let to: CGPoint
    var isDone = false          // خلّص الدرس اللي قبلها ← النقاط تتلوّن
    @Environment(\.accessibilityDifferentiateWithoutColor) private var withoutColor

    var body: some View {
        let midY = (from.y + to.y) / 2 + 6
        let goingLeft = to.x < from.x
        ForEach(0..<3, id: \.self) { i in
            let x = goingLeft ? 240 - CGFloat(i) * 40 : 160 + CGFloat(i) * 40
            // "التمييز بدون ألوان": المكتمل نقاط ممتلئة، والباقي حلقات فاضية
            Circle()
                .fill(isDone ? DS.Color.amber : (withoutColor ? .clear : DS.Color.skyLight))
                .overlay { if withoutColor && !isDone { Circle().strokeBorder(DS.Color.textSecondary, lineWidth: 1.5) } }
                .frame(width: 10, height: 10)
                .position(x: x, y: midY + CGFloat(2 - i) * 6)
        }
        .accessibilityHidden(true)
    }
}

private struct LessonNode: View {
    let lesson: Lesson
    let badge: String
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: DS.Space.sm) {
                ZStack {
                    switch lesson.status {
                    case .current:
                        GlowPulse(size: size)                       // توهج "أنت هنا" حول الدرس الحالي
                        Circle().fill(DS.Color.skySoft).frame(width: size + 24, height: size + 24)
                        Circle().fill(DS.Color.actionPrimary).frame(width: size, height: size)
                            .overlay(Circle().stroke(DS.Color.sky, lineWidth: 4))
                        if lesson.id == 2 { FunctionsGlyph() } else { CellGlyph() }
                    case .done:
                        Circle().fill(DS.Color.actionPrimary).frame(width: size, height: size)
                        Circle()                                    // حلقة رفيعة كهرمانية = الدرس مكتمل
                            .strokeBorder(DS.Color.amber, lineWidth: 2.5)
                            .frame(width: size + 14, height: size + 14)
                        Image(systemName: "checkmark")              // خلّص الدرس ← ✓ بدون توهج
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(.white)
                    case .locked:
                        Circle().fill(DS.Color.lockedBg).frame(width: size, height: size)
                            .overlay(Circle().stroke(DS.Color.borderSubtle, lineWidth: 2))
                        Image(systemName: "lock")
                            .font(.system(size: 24, weight: .medium))
                            .foregroundStyle(DS.Color.lockedIcon)
                    }
                }
                .frame(width: size + 24, height: size + 24)
                .overlay(alignment: .top) {
                    if lesson.status == .current {
                        Text(badge)
                            .font(DS.Font.label)
                            .foregroundStyle(DS.Color.textPrimary)
                            .lineLimit(1)
                            .fixedSize()                              // ما تنقص "أنت هنا" مع الخط الكبير
                            .padding(.horizontal, DS.Space.md)
                            .frame(minHeight: 30)
                            .background(DS.Color.badge, in: Capsule())
                            .overlay(Capsule().stroke(DS.Color.textPrimary.opacity(0.6), lineWidth: 1))
                            .alignmentGuide(.top) { $0[.bottom] - 8 }  // تطلع فوق الدائرة مهما كبر الخط
                    }
                }

                Text(lesson.title)
                    .font(lesson.status == .locked ? DS.Font.caption : DS.Font.label)
                    .foregroundStyle(lesson.status == .locked ? DS.Color.textSecondary : DS.Color.textPrimary)
            }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(lesson.status != .locked)   // بدون تعتيم، نفس شكل التصميم
        .accessibilityLabel(lesson.status == .locked ? "\(lesson.title)، مقفل" : lesson.title)
    }
}

/// توهج ينبض حول الدرس الحالي (يطفى لما يخلص الدرس)
private struct GlowPulse: View {
    let size: CGFloat
    @State private var on = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Circle()
            .fill(DS.Color.sky.opacity(0.35))
            .frame(width: size + 24, height: size + 24)
            .scaleEffect(on ? 1.32 : 1.0)
            .opacity(on ? 0 : 0.9)
            .blur(radius: 4)
            .onAppear {
                guard !reduceMotion else { return }     // "تقليل الحركة": التوهج ثابت بدون نبض
                withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) { on = true }
            }
            .accessibilityHidden(true)
    }
}

/// رمز وظائف الخلايا: خلية (مفرّغة) وفيها صاعقة طاقة — الخلية تشتغل
private struct FunctionsGlyph: View {
    var body: some View {
        ZStack {
            Ellipse()
                .stroke(DS.Color.skyLight, lineWidth: 3)
                .frame(width: 56, height: 38)
            Image(systemName: "bolt")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(DS.Color.skyLight)
        }
        .accessibilityHidden(true)
    }
}

/// رمز الخلية داخل الدرس الحالي
private struct CellGlyph: View {
    var body: some View {
        ZStack {
            Ellipse()
                .stroke(DS.Color.skyLight, lineWidth: 3)
                .frame(width: 56, height: 38)
            Circle()
                .fill(DS.Color.skyLight)
                .frame(width: 16, height: 16)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Picker chip (03b)

private struct PickerChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(DS.Font.label)
                .foregroundStyle(DS.Color.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(isSelected ? DS.Color.skySoft : DS.Color.iconSoftBg, in: Capsule())
                .overlay(Capsule().stroke(isSelected ? DS.Color.actionPrimary : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview("الخريطة") {
    let _ = FontRegistrar.registerBundledFonts()
    MapView(grade: .first, semester: .second)
        .environment(AppRouter())
}

#Preview("قريبًا") {
    let _ = FontRegistrar.registerBundledFonts()
    MapView(grade: .second, semester: .first)
        .environment(AppRouter())
}
