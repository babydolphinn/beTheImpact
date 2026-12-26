//
//  LessonView.swift
//  View — يختار شاشة الدرس (الدروس اللي ما جهزت تطلع لها "قريبًا")
//

import SwiftUI

struct LessonView: View {
    @Environment(AppRouter.self) private var router
    let lesson: Lesson

    var body: some View {
        switch lesson.id {
        case 2:  CellFunctionsView(lesson: lesson)       // وظائف الخلايا
        default: placeholder
        }
    }

    private var placeholder: some View {
        VStack(spacing: 0) {
            TopBar(title: lesson.title) { router.pop() }
                .padding(.horizontal, DS.Space.lg)

            Spacer()

            VStack(spacing: DS.Space.md) {
                Image(systemName: "circle.hexagongrid")
                    .font(.system(size: 56, weight: .medium))
                    .foregroundStyle(DS.Color.sky)
                    .accessibilityHidden(true)
                Text(lesson.title)
                    .font(DS.Font.title2)
                    .foregroundStyle(DS.Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("محتوى الدرس قريبًا")
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textSecondary)
            }

            Spacer()
        }
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    LessonView(lesson: Lesson(id: 2, title: "وظائف الخلايا", status: .current))
        .environment(AppRouter())
}
