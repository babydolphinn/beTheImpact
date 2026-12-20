//
//  LessonQuizViewModel.swift
//  ViewModel — نهاية الدرس: الاختبار (أو تخطّيه) هو اللي يقفل الدرس ويفتح اللي بعده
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

    /// الطالب خلّص الاختبار أو تخطّاه → الدرس منتهي، ونرجع للخريطة
    func finish(router: AppRouter) {
        progress.complete(lesson.id)
        router.pop(2)                       // الاختبار ← المشهد ← الخريطة
    }
}
