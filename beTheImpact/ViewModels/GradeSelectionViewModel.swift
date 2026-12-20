//
//  GradeSelectionViewModel.swift
//  ViewModel — 02a اختيار المرحلة
//

import Observation

@Observable
final class GradeSelectionViewModel {
    let title = "اختر المرحلة الدراسية"
    let subtitle = "فلنتعلم معاً"
    let nextButtonTitle = "التالي"
    let options: [Grade] = Grade.allCases
    let pageIndex = 0                     // أول صفحة (النقطة اليمين)
    let pageCount = 2

    private(set) var selected: Grade

    init(selected: Grade = .first) {
        self.selected = selected
    }

    func isSelected(_ grade: Grade) -> Bool {
        grade == selected
    }

    func select(_ grade: Grade) {
        selected = grade
    }

    func next(router: AppRouter) {
        router.push(.semester(selected))
    }
}
