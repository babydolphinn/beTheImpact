//
//  MapViewModel.swift
//  ViewModel — 03a خريطة الدروس
//

import Observation

@Observable
final class MapViewModel {
    let title = "العلوم"
    let subtitle = "خريطة الدروس"
    let currentBadge = "أنت هنا"

    private(set) var grade: Grade
    private(set) var semester: Semester
    private(set) var lessons: [Lesson]
    private(set) var points: Int
    var isLevelPickerOpen = false

    init(grade: Grade, semester: Semester, points: Int = 0) {
        self.grade = grade
        self.semester = semester
        self.points = points
        self.lessons = Lesson.scienceLessons(for: grade, semester)
    }

    /// النص اللي في زر تغيير المستوى: "أولى متوسط · الفصل الأول"
    var levelTitle: String { "\(grade.title) · \(semester.title)" }

    // MARK: Level picker (03b)

    func toggleLevelPicker() {
        isLevelPickerOpen.toggle()
    }

    func select(_ grade: Grade) {
        guard grade != self.grade else { return }
        self.grade = grade
        reloadLessons()
    }

    func select(_ semester: Semester) {
        guard semester != self.semester else { return }
        self.semester = semester
        reloadLessons()
    }

    private func reloadLessons() {
        lessons = Lesson.scienceLessons(for: grade, semester)
    }

    // MARK: Lessons

    func canOpen(_ lesson: Lesson) -> Bool {
        lesson.status != .locked
    }

    func open(_ lesson: Lesson, router: AppRouter) {
        guard canOpen(lesson) else { return }
        // TODO: router.push(.lesson(lesson)) — لما نبني شاشة الدرس 04a
    }
}
