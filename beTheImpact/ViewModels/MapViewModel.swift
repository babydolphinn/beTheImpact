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
    var isLevelPickerOpen = false

    init(grade: Grade, semester: Semester,
         progress: LessonProgress = .shared) {
        self.grade = grade
        self.semester = semester
        self.progress = progress
    }

    /// تتحدّث تلقائيًا لما يتغيّر التقدّم (Observation)
    var lessons: [Lesson] {
        Lesson.scienceLessons(for: grade, semester, completed: progress.completedIDs(for: grade, semester))
    }

    /// المستوى ما جهز محتواه ← خريطة فاضية مع رسالة "قريبًا"
    var isComingSoon: Bool { lessons.isEmpty }

    /// مجموع النقاط من كل المراحل والدروس (أفضل نتيجة لكل درس) — يتحدّث تلقائيًا لما يخلّص الطالب اختبار
    var points: Int { progress.totalPoints }

    /// النص اللي في زر تغيير المستوى: "أولى متوسط · الفصل الأول"
    var levelTitle: String { "\(grade.title) · \(semester.title)" }

    // MARK: Level picker (03b)

    func toggleLevelPicker() {
        isLevelPickerOpen.toggle()
    }

    /// تغيير المستوى من الخريطة ينحفظ بعد — يفتح عليه التطبيق المرة الجاية
    func select(_ grade: Grade) {
        guard grade != self.grade else { return }
        self.grade = grade
        progress.saveLevel(grade, semester)
    }

    func select(_ semester: Semester) {
        guard semester != self.semester else { return }
        self.semester = semester
        progress.saveLevel(grade, semester)
    }

    // MARK: Lessons

    func canOpen(_ lesson: Lesson) -> Bool {
        lesson.status != .locked
    }

    func open(_ lesson: Lesson, router: AppRouter) {
        guard canOpen(lesson) else { return }
        // نرجّعه لنفس الشاشة اللي طلع منها (والشاشات اللي قبلها تحتها عشان الرجوع)
        let last = progress.lastScreen(of: lesson)
        switch lesson.id {
        case 1:
            switch last {
            case .explore: router.push([.world(lesson), .cellExplore(lesson)])
            case .quiz:    router.push([.world(lesson), .cellExplore(lesson), .lessonQuiz(lesson)])
            default:       router.push(.world(lesson))      // 04a عالم الخلايا (3D)
            }
        default:
            switch last {
            case .quiz: router.push([.lesson(lesson), .lessonQuiz(lesson)])
            default:    router.push(.lesson(lesson))         // 05a وظائف الخلايا
            }
        }
    }
}
