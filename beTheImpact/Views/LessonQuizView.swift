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
        GeometryReader { geo in
        ScrollView {
            VStack(spacing: 0) {
                // الجملة كاملة بلغة الإشارة، وتحتها نفس الجملة مكتوبة
                SignClipView(resource: viewModel.signVideo)
                    .frame(width: 306)
                    .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(DS.Color.borderSubtle, lineWidth: 1.5))
                    .accessibilityLabel(viewModel.challengeTitle)
                    .accessibilityAddTraits(.isHeader)

                Text(viewModel.challengeTitle)
                    .font(DS.Font.readex(.bold, 24, relativeTo: .title2))
                    .foregroundStyle(DS.Color.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.top, DS.Space.xl)
            }
            .padding(.vertical, DS.Space.lg)
            .frame(maxWidth: .infinity, minHeight: geo.size.height)     // الإشارة والاسم في نص الشاشة
        }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear { LessonProgress.shared.setLastScreen(.quiz, of: viewModel.lesson) }
    }

    private var actions: some View {
        VStack(spacing: DS.Space.md) {
            ChallengeButton(title: "ابدأ التحدي", kind: .amber) { viewModel.start(router: router) }
            ChallengeButton(title: "تخطَّ", kind: .outline) { viewModel.skip(router: router) }
            Text("التخطي يفتح الدرس التالي بدون نقاط")
                .font(DS.Font.readex(.medium, 11, relativeTo: .caption2))
                .foregroundStyle(DS.Color.textSecondary)
        }
        .padding(.horizontal, DS.Space.lg)
        .padding(.top, DS.Space.sm)
        .background(DS.Color.bgSecondary)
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
