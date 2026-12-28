//
//  SemesterSelectionViewModel.swift
//  ViewModel — 02b اختيار الفصل
//

import Observation

@Observable
final class SemesterSelectionViewModel {
    let grade: Grade
    let title = "اختر الفصل الدراسي"
    let startButtonTitle = "ابدأ"
    let options: [Semester] = Semester.allCases
    let pageIndex = 1                     // ثاني صفحة (النقطة اليسار)
    let pageCount = 2

    private(set) var selected: Semester

    init(grade: Grade, selected: Semester = .first) {
        self.grade = grade
        self.selected = selected
    }

    var subtitle: String { grade.title }  // المرحلة اللي اختارها في 02a

    func isSelected(_ semester: Semester) -> Bool {
        semester == selected
    }

    func select(_ semester: Semester) {
        selected = semester
    }

    /// "ابدأ": نحفظ المرحلة والفصل (SwiftData) — المرة الجاية يفتح التطبيق على الخريطة مباشرة
    func start(router: AppRouter) {
        LessonProgress.shared.saveLevel(grade, selected)
        router.push(.map(grade, selected))
    }

    func back(router: AppRouter) {
        router.pop()
    }
}
