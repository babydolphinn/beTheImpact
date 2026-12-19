//
//  GradeSelectionView.swift
//  02a اختيار المرحلة — أول شاشة — SwiftUI (iOS 17+)
//
//  الألوان والمسافات والخطوط في DesignSystem/DS.swift
//

import SwiftUI

// MARK: - Model

enum Grade: String, CaseIterable, Identifiable {
    case first  = "أولى متوسط"
    case second = "ثاني متوسط"
    case third  = "ثالث متوسط"
    var id: Self { self }
}

// MARK: - Screen

struct GradeSelectionView: View {
    @State private var selected: Grade = .first

    var onNext: (Grade) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 0) {
            TopBar()                                      // أول شاشة: بدون رجوع

            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text("اختر المرحلة الدراسية")
                    .font(DS.Font.title2)
                    .foregroundStyle(DS.Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                Text("فلنتعلم معاً")
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, DS.Space.xl)

            VStack(spacing: DS.Space.md) {
                ForEach(Grade.allCases) { grade in
                    OptionRow(
                        title: grade.rawValue,
                        isSelected: grade == selected,
                        onSelect: { selected = grade }
                    )
                }
            }
            .padding(.top, DS.Space.xl)

            Spacer(minLength: DS.Space.xl)

            PrimaryButton(title: "التالي") { onNext(selected) }

            PageDots(count: 2, current: 0)               // الصفحة الأولى (تظهر يمين في RTL)
                .padding(.top, DS.Space.md)
                .padding(.bottom, DS.Space.sm)
        }
        .padding(.horizontal, DS.Space.lg)
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .sensoryFeedback(.selection, trigger: selected)
    }
}

// MARK: - Preview

#Preview("02a → 02b (مع التنقل)") {
    let _ = FontRegistrar.registerBundledFonts()
    RootView()
}

#Preview("02a لحالها") {
    let _ = FontRegistrar.registerBundledFonts()
    GradeSelectionView()
}
