//
//  BuildCellViewModel.swift
//  ViewModel — 07c ابنِ الخلية: السحب والإفلات + الطاقة + النجوم
//

import Observation

@Observable
final class BuildCellViewModel {
    enum DropResult { case correct, wrong }

    static let maxStars = 3

    let lesson: Lesson
    private let progress: LessonProgress

    private(set) var placed: Set<CellPart> = []
    private(set) var mistakes = 0
    private(set) var isRetryVisible = false     // رسالة "حاول مرة أخرى"

    init(lesson: Lesson, progress: LessonProgress = .shared) {
        self.lesson = lesson
        self.progress = progress
    }

    // MARK: Score

    /// شريط الطاقة: ممتلئ في البداية، وكل خطأ ينقص الثلث (نجمة وحدة)
    var energy: Double {
        Double(max(Self.maxStars - mistakes, 0)) / Double(Self.maxStars)
    }

    /// النجوم في 07d: بدون أخطاء ٣، خطأ واحد ٢، خطأين أو أكثر ١
    /// (اللي يكمّل التحدي ياخذ نجمة على الأقل — صفر نجوم للتخطّي بس)
    var stars: Int { max(Self.maxStars - mistakes, 1) }

    /// النقاط اللي بياخذها لو كمّل الحين: ٣٠، وتنقص ١٠ مع كل نجمة تروح
    var points: Int { stars * LessonProgress.pointsPerStar }
    var isComplete: Bool { placed.count == CellPart.challengeParts.count }
    var emptySlots: [CellPart] { CellPart.challengeParts.filter { !placed.contains($0) } }

    // MARK: Actions

    /// الطالب أفلت جزء فوق رمز وظيفة
    @discardableResult
    func drop(_ part: CellPart, on slot: CellPart) -> DropResult {
        guard part == slot else {
            mistakes += 1
            isRetryVisible = true
            return .wrong
        }
        placed.insert(part)
        isRetryVisible = false
        return .correct
    }

    func hideRetry() { isRetryVisible = false }

    /// كل الأجزاء في مكانها ← الدرس ينتهي ونروح لـ 07d
    func finish(router: AppRouter) {
        guard isComplete else { return }
        progress.complete(lesson, stars: stars)
        router.replaceTop(with: .challengeResult(lesson, .passed(stars: stars)))
    }
}
