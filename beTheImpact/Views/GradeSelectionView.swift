//
//  GradeSelectionView.swift
//  View — 02a اختيار المرحلة (أول شاشة)
//

import SwiftUI

struct GradeSelectionView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: GradeSelectionViewModel

    init(viewModel: GradeSelectionViewModel = GradeSelectionViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            TopBar()                                      // أول شاشة: بدون رجوع

            ScreenHeader(title: viewModel.title, subtitle: viewModel.subtitle)
                .padding(.top, DS.Space.xl)

            VStack(spacing: DS.Space.md) {
                ForEach(viewModel.options) { grade in
                    OptionRow(
                        title: grade.title,
                        isSelected: viewModel.isSelected(grade),
                        onSelect: { viewModel.select(grade) }
                    )
                }
            }
            .padding(.top, DS.Space.xl)

            Spacer(minLength: DS.Space.xl)

            PrimaryButton(title: viewModel.nextButtonTitle) {
                viewModel.next(router: router)
            }

            PageDots(count: viewModel.pageCount, current: viewModel.pageIndex)
                .padding(.top, DS.Space.md)
                .padding(.bottom, DS.Space.sm)
        }
        .screenStyle()
        .sensoryFeedback(.selection, trigger: viewModel.selected)
    }
}

#Preview("02a لحالها") {
    let _ = FontRegistrar.registerBundledFonts()
    GradeSelectionView()
        .environment(AppRouter())
}

#Preview("02a → 02b (مع التنقل)") {
    let _ = FontRegistrar.registerBundledFonts()
    RootView()
}
