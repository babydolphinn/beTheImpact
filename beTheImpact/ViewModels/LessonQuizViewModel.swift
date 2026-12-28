//
//  LessonQuizViewModel.swift
//  ViewModel — 07a التحدي: حل أو تخطَّ
//

import Observation

@Observable
final class LessonQuizViewModel {
    let lesson: Lesson
    private let progress: LessonProgress

    init(lesson: Lesson, progress: LessonProgress = .shared) {
        self.lesson = lesson
        self.progress = progress
    }

    /// اسم التحدي تحت مقطع الإشارة
    var challengeTitle: String { lesson.id == 2 ? "وظائف الخلايا" : "ابنِ الخلية" }

    /// "ابدأ التحدي": الدرس ١ ← ابنِ الخلية (07c)، الدرس ٢ ← تحدي الوظائف
    func start(router: AppRouter) {
        router.push(lesson.id == 2 ? .functionsQuiz(lesson) : .buildCell(lesson))
    }

    /// "تخطَّ" ← 07b: يفتح الدرس التالي بدون نقاط
    func skip(router: AppRouter) {
        progress.complete(lesson)
        router.push(.challengeResult(lesson, .skipped))
    }
}
