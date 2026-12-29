//
//  CellLocationView.swift
//  View — 04b موقع الخلية
//  ٤ صفحات تنسحب يمين/يسار: السؤال ← جسم الكائن ← نسيج ← خلية
//  زر "التالي" يطلع بس بعد ما يوصل آخر صفحة
//

import SwiftUI

struct CellLocationView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel = CellLocationViewModel()

    var body: some View {
        VStack(spacing: 0) {
            pager
                .frame(height: 440)
                .overlay(alignment: .top) { topBar }
                .overlay(alignment: .bottom) {
                    if !viewModel.hasSwiped {
                        SwipeHint()
                            .padding(.bottom, DS.Space.lg)
                            .transition(.opacity)
                    }
                }

            VStack(spacing: DS.Space.md) {
                Breadcrumb(current: viewModel.currentStep)
                    .padding(.top, DS.Space.lg)

                StepBar(count: viewModel.steps.count, current: viewModel.currentIndex)

                LocationSignVideoSlot(title: viewModel.currentStep.signTitle)
                    .padding(.top, DS.Space.md)

                Spacer(minLength: DS.Space.md)

                BottomActionArea {
                    if viewModel.showsNextButton {
                        PrimaryButton(title: viewModel.nextButtonTitle) {
                            viewModel.next(router: router)
                        }
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else {
                        Color.clear
                    }
                }
            }
            .padding(.horizontal, DS.Space.lg)
        }
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.snappy(duration: 0.3), value: viewModel.showsNextButton)
        .animation(.easeOut(duration: 0.25), value: viewModel.hasSwiped)
        .onChange(of: viewModel.currentIndex) { _, index in
            viewModel.visit(index)
        }
        .sensoryFeedback(.selection, trigger: viewModel.currentIndex)
    }

    // MARK: Pager — الصور

    private var pager: some View {
        TabView(selection: $viewModel.currentIndex) {
            ForEach(viewModel.steps) { step in
                Image(step.imageName)
                    .resizable()
                    .scaledToFit()                     // الصورة كاملة بدون قص
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .tag(step.rawValue)
                    .accessibilityLabel(step.signTitle)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .background(DS.Color.skySoft)
    }

    // MARK: Top bar — عنوان + رجوع

    private var topBar: some View {
        HStack(spacing: DS.Space.sm) {
            FloatingBackButton { viewModel.back(router: router) }
            Text(viewModel.title)
                .font(DS.Font.label)
                .foregroundStyle(DS.Color.textPrimary)
                .padding(.horizontal, DS.Space.xl)
                .frame(minHeight: 38)
                .background(DS.Color.bgPrimary, in: Capsule())
            Spacer()
        }
        .padding(.horizontal, DS.Space.md)
        .padding(.top, 52)
    }
}

// MARK: - Breadcrumb — جسم الكائن ← نسيج ← خلية

private struct Breadcrumb: View {
    let current: CellLocationStep

    private let words = [CellLocationStep.body, .tissue, .cell]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(words.enumerated()), id: \.offset) { index, step in
                let isCurrent = step == current
                Text(step.breadcrumbWord ?? "")
                    .font(isCurrent ? DS.Font.label : DS.Font.caption)
                    .foregroundStyle(isCurrent ? DS.Color.textPrimary : DS.Color.textSecondary)
                if index < words.count - 1 {
                    Text("←")
                        .font(DS.Font.caption)
                        .foregroundStyle(DS.Color.textSecondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Step bar — ٤ خطوط، الحالي كحلي

private struct StepBar: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: DS.Space.sm) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == current ? DS.Color.actionPrimary : DS.Color.dotInactive)
                    .frame(height: 8)
            }
        }
        .animation(.snappy(duration: 0.2), value: current)
        .accessibilityElement()
        .accessibilityLabel("صفحة \(current + 1) من \(count)")
    }
}

// MARK: - Sign video slot — مكان فيديو الإشارة

private struct LocationSignVideoSlot: View {
    let title: String

    var body: some View {
        VStack(spacing: DS.Space.lg) {
            Text("فيديو الإشارة: \(title)")
                .font(DS.Font.label)
                .foregroundStyle(DS.Color.textPrimary)
                .padding(.top, DS.Space.md)

            VStack(spacing: DS.Space.md) {
                Circle()
                    .fill(DS.Color.skyLight)
                    .frame(width: 56, height: 56)
                RoundedRectangle(cornerRadius: 28)
                    .fill(DS.Color.skyLight)
                    .frame(width: 104, height: 60)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 230)
        .background(DS.Color.skySoft, in: RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(DS.Color.actionPrimary, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
        )
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    CellLocationView()
        .environment(AppRouter())
}
