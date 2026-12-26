//
//  LessonQuizView.swift
//  View — 07a التحدي: حل أو تخطَّ — حسب تصميم Sketch (صفحة ghadeer)
//

import SwiftUI

struct LessonQuizView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: LessonQuizViewModel

    init(lesson: Lesson) {
        _viewModel = State(initialValue: LessonQuizViewModel(lesson: lesson))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text("التحدي")
                    .font(DS.Font.readex(.bold, 40, relativeTo: .largeTitle))
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)

                Text("ابنِ الخلية")
                    .font(DS.Font.headline)
                    .foregroundStyle(DS.Color.sky)
                    .padding(.top, DS.Space.md)

                CellPreview()
                    .padding(.top, DS.Space.md)

                SignVideoSlot(label: "إشارة: التحدي")
                    .padding(.top, DS.Space.xxl)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 60)
            .padding(.bottom, DS.Space.lg)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        .background(DS.Color.actionPrimary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var actions: some View {
        VStack(spacing: DS.Space.md) {
            ChallengeButton(title: "ابدأ التحدي", kind: .amber) { viewModel.start(router: router) }
            ChallengeButton(title: "تخطَّ", kind: .outline) { viewModel.skip(router: router) }
            Text("التخطي يفتح الدرس التالي بدون نقاط")
                .font(DS.Font.readex(.medium, 11, relativeTo: .caption2))
                .foregroundStyle(DS.Color.skyLight)
        }
        .padding(.horizontal, DS.Space.lg)
        .padding(.top, DS.Space.sm)
        .background(DS.Color.actionPrimary)
    }
}

/// رسمة الخلية داخل الدائرة
private struct CellPreview: View {
    var body: some View {
        ZStack {
            Circle().fill(DS.Color.navySoft)
            Circle().strokeBorder(DS.Color.sky, lineWidth: 4)
            Ellipse()
                .stroke(DS.Color.skyLight, lineWidth: 3)
                .frame(width: 140, height: 115)
            Circle()
                .fill(DS.Color.skyLight)
                .frame(width: 45, height: 45)
        }
        .frame(width: 212, height: 212)
        .accessibilityHidden(true)
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    LessonQuizView(lesson: Lesson(id: 1, title: "عالم الخلايا", status: .current))
        .environment(AppRouter())
}
