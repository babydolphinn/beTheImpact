//
//  SemesterSelectionView.swift
//  02b اختيار الفصل — ثاني شاشة — SwiftUI (iOS 17+)
//

import SwiftUI

// MARK: - Model

enum Semester: String, CaseIterable, Identifiable, Hashable {
    case first  = "الفصل الأول"
    case second = "الفصل الثاني"
    var id: Self { self }
}

// MARK: - Screen

struct SemesterSelectionView: View {
    var grade: Grade = .first

    @State private var selected: Semester = .first

    var onBack: () -> Void = {}
    var onStart: (Semester) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(onBack: onBack)                        // زر الرجوع بس

            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text("اختر الفصل الدراسي")
                    .font(DS.Font.title2)
                    .foregroundStyle(DS.Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                Text(grade.rawValue)                      // المرحلة اللي اختارها في 02a
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, DS.Space.xl)

            VStack(spacing: DS.Space.md) {
                ForEach(Semester.allCases) { semester in
                    OptionRow(
                        title: semester.rawValue,
                        isSelected: semester == selected,
                        onSelect: { selected = semester }
                    )
                }
            }
            .padding(.top, DS.Space.xl)

            Spacer(minLength: DS.Space.xl)

            PrimaryButton(title: "ابدأ") { onStart(selected) }

            PageDots(count: 2, current: 1)               // الصفحة الثانية (تظهر يسار في RTL)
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

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    SemesterSelectionView()
}
