//
//  LessonEnvironmentView.swift
//  View — 04a صفحة الدرس (البيئة)
//  الصورة ثابتة للحين — بنبدّلها ببيئة 3D بعدين
//

import SwiftUI

struct LessonEnvironmentView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: LessonEnvironmentViewModel

    init(lesson: Lesson) {
        _viewModel = State(initialValue: LessonEnvironmentViewModel(lesson: lesson))
    }

    /// مقاسات الصورة في التصميم (Sketch)
    private let designWidth: CGFloat = 402
    private let sceneHeight: CGFloat = 640

    var body: some View {
        GeometryReader { geo in
            let scale = geo.size.width / designWidth

            ZStack(alignment: .top) {
                scene(scale: scale)

                VStack(spacing: 0) {
                    Color.clear
                        .frame(height: 600 * scale)       // الشيت يبدأ من y=600 مثل التصميم
                        .allowsHitTesting(false)
                    discoverSheet
                        .frame(maxHeight: .infinity)
                }

                topBar
                    .padding(.horizontal, DS.Space.lg)
                    .padding(.top, 52)
            }
        }
        .ignoresSafeArea()
        .background(DS.Color.bgPrimary)
        .environment(\.layoutDirection, .rightToLeft)
    }

    // MARK: Scene — الصورة + البقرة قابلة للضغط

    private func scene(scale: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image("lesson_environment")
                .resizable()
                .scaledToFit()
                .accessibilityHidden(true)

            // البقرة: دائرة شفافة فوق الدائرة البرتقالية في التصميم (المركز 287,440 — القطر 200)
            Button {
                viewModel.openAnimal(router: router)
            } label: {
                Circle()
                    .fill(.clear)
                    .contentShape(Circle())
                    .frame(width: 200 * scale, height: 200 * scale)
            }
            .buttonStyle(.plain)
            .position(x: 287 * scale, y: 440 * scale)
            .accessibilityLabel("البقرة")
            .accessibilityHint("اكتشف الخلية الحيوانية")
        }
        .frame(width: designWidth * scale, height: sceneHeight * scale)
        .environment(\.layoutDirection, .leftToRight)   // نستخدم إحداثيات التصميم كما هي
    }

    // MARK: Top bar — عنوان الدرس + إغلاق

    private var topBar: some View {
        HStack {
            Text(viewModel.title)
                .font(DS.Font.label)
                .foregroundStyle(DS.Color.textPrimary)
                .padding(.horizontal, DS.Space.xl)
                .frame(height: 38)
                .background(DS.Color.bgPrimary, in: Capsule())

            Spacer()

            Button {
                viewModel.close(router: router)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DS.Color.textPrimary)
                    .frame(width: 36, height: 36)
                    .background(DS.Color.bgPrimary, in: Circle())
                    .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("إغلاق")
        }
    }

    // MARK: Bottom sheet — اكتشف

    private var discoverSheet: some View {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            Capsule()
                .fill(DS.Color.borderSubtle)
                .frame(width: 60, height: 6)
                .frame(maxWidth: .infinity)
                .padding(.top, DS.Space.md)

            Text(viewModel.discoverTitle)
                .font(DS.Font.title3)
                .foregroundStyle(DS.Color.textPrimary)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: DS.Space.md) {
                ForEach(viewModel.cards) { card in
                    DiscoverCardView(title: card.title, isDiscovered: card.isDiscovered)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, DS.Space.lg)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(DS.Color.bgPrimary)
        )
    }
}

private struct DiscoverCardView: View {
    let title: String
    let isDiscovered: Bool

    var body: some View {
        VStack(spacing: DS.Space.sm) {
            Text(isDiscovered ? "✓" : "؟")
                .font(DS.Font.headline)
            Text(title)
                .font(DS.Font.label)
        }
        .foregroundStyle(DS.Color.textPrimary)
        .frame(maxWidth: .infinity)
        .frame(height: 100)
        .background(DS.Color.bgSecondary, in: RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(DS.Color.dotInactive, style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(isDiscovered ? title : "\(title)، لم تُكتشف بعد")
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    LessonEnvironmentView(lesson: Lesson(id: 1, title: "عالم الخلايا", status: .current))
        .environment(AppRouter())
}
