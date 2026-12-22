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
    private let progress: LessonProgress
    private(set) var points: Int
    var isLevelPickerOpen = false

    init(grade: Grade, semester: Semester, points: Int = 0,
         progress: LessonProgress = .shared) {
        self.grade = grade
        self.semester = semester
        self.points = points
        self.progress = progress
    }

    /// تتحدّث تلقائيًا لما يتغيّر التقدّم (Observation)
    var lessons: [Lesson] {
        Lesson.scienceLessons(for: grade, semester, completed: progress.completed)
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
    }

    func select(_ semester: Semester) {
        guard semester != self.semester else { return }
        self.semester = semester
    }

    // MARK: Lessons

    func canOpen(_ lesson: Lesson) -> Bool {
        lesson.status != .locked
    }

    func open(_ lesson: Lesson, router: AppRouter) {
        guard canOpen(lesson) else { return }
        switch lesson.id {
        case 1:  router.push(.world(lesson))    // 04a عالم الخلايا (3D)
        default: router.push(.lesson(lesson))   // 05a وظائف الخلايا
        }
    }
}
