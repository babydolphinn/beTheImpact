//
//  SemesterSelectionView.swift
//  View — 02b اختيار الفصل (ثاني شاشة)
//

import SwiftUI

struct SemesterSelectionView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: SemesterSelectionViewModel

    init(grade: Grade) {
        _viewModel = State(initialValue: SemesterSelectionViewModel(grade: grade))
    }

    var body: some View {
        VStack(spacing: 0) {
            TopBar(onBack: { viewModel.back(router: router) })   // زر الرجوع بس

            ScreenHeader(title: viewModel.title, subtitle: viewModel.subtitle)
                .padding(.top, DS.Space.xl)

            VStack(spacing: DS.Space.md) {
                ForEach(viewModel.options) { semester in
                    OptionRow(
                        title: semester.title,
                        isSelected: viewModel.isSelected(semester),
                        onSelect: { viewModel.select(semester) }
                    )
                }
            }
            .padding(.top, DS.Space.xl)

            Spacer(minLength: DS.Space.xl)

            PrimaryButton(title: viewModel.startButtonTitle) {
                viewModel.start(router: router)
            }

            PageDots(count: viewModel.pageCount, current: viewModel.pageIndex)
                .padding(.top, DS.Space.md)
                .padding(.bottom, DS.Space.sm)
        }
        .screenStyle()
        .sensoryFeedback(.selection, trigger: viewModel.selected)
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    SemesterSelectionView(grade: .first)
        .environment(AppRouter())
}
