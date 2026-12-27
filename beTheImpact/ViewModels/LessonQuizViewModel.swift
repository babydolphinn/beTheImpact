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

    /// "ابدأ التحدي" ← 07c
    func start(router: AppRouter) {
        router.push(.buildCell(lesson))
    }

    /// "تخطَّ" ← 07b: يفتح الدرس التالي بدون نقاط
    func skip(router: AppRouter) {
        progress.complete(lesson)
        router.push(.challengeResult(lesson, .skipped))
    }
}
