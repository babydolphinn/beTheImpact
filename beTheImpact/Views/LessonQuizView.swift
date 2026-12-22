//
//  LessonQuizView.swift
//  View — مكان مؤقت لجزء الخلية الحيوانية + اختبار الدرس (لين نبنيهم)
//

import SwiftUI

struct LessonQuizView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: LessonQuizViewModel

    init(lesson: Lesson) {
        _viewModel = State(initialValue: LessonQuizViewModel(lesson: lesson))
    }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(title: viewModel.lesson.title) { router.pop() }
                .padding(.horizontal, DS.Space.lg)

            Spacer()

            VStack(spacing: DS.Space.md) {
                Image(systemName: "checklist")
                    .font(.system(size: 52, weight: .medium))
                    .foregroundStyle(DS.Color.sky)
                    .accessibilityHidden(true)
                Text("اختبار الدرس")
                    .font(DS.Font.title2)
                    .foregroundStyle(DS.Color.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("جزء الخلية الحيوانية والاختبار قريبًا")
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textSecondary)
            }

            Spacer()

            VStack(spacing: DS.Space.sm) {
                PrimaryButton(title: "ابدأ الاختبار") { viewModel.finish(router: router) }
                Button("تخطّي") { viewModel.finish(router: router) }
                    .font(DS.Font.button)
                    .foregroundStyle(DS.Color.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .accessibilityHint("يفتح لك الدرس الثاني")
            }
            .padding(.horizontal, DS.Space.lg)
            .padding(.bottom, DS.Space.lg)
        }
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    LessonQuizView(lesson: Lesson(id: 1, title: "عالم الخلايا", status: .current))
        .environment(AppRouter())
}
