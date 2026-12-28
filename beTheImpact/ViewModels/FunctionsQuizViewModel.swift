//
//  FunctionsQuizViewModel.swift
//  ViewModel — تحدي الدرس ٢ (وظائف الخلايا): نشوف الوظيفة ← نختار الجزء
//  بسيط وبصري للطلاب الصم: مقطع إشارة الوظيفة + رمزها + جملة قصيرة، وثلاث صور أجزاء نختار منها.
//

import Observation
import Foundation

@Observable
final class FunctionsQuizViewModel {
    struct Question: Hashable {
        let answer: CellPart
        let options: [CellPart]          // ٣ اختيارات (فيها الجواب)
        let text: String                 // الوظيفة بجملة قصيرة وسهلة
    }

    static let maxStars = 3

    /// ٤ أسئلة بوظائف واضحة ومختلفة عن بعض
    let questions: [Question] = [
        Question(answer: .nucleus,        options: [.mitochondria, .nucleus, .vacuole],       text: "تنظّم أنشطة الخلية"),
        Question(answer: .mitochondria,   options: [.plasmaMembrane, .vacuole, .mitochondria], text: "تعطي الخلية الطاقة"),
        Question(answer: .vacuole,        options: [.vacuole, .nucleus, .plasmaMembrane],      text: "تخزّن الماء والغذاء"),
        Question(answer: .plasmaMembrane, options: [.nucleus, .plasmaMembrane, .mitochondria], text: "تدخل المواد للخلية وتطلع منها عن طريقه")
    ]

    let lesson: Lesson
    private let progress: LessonProgress

    private(set) var index = 0
    private(set) var mistakes = 0
    private(set) var wrongPicks: Set<CellPart> = []     // الاختيارات الغلط في السؤال الحالي
    private(set) var solved = false                     // جاوب السؤال الحالي صح
    private(set) var correctCount = 0

    init(lesson: Lesson, progress: LessonProgress = .shared) {
        self.lesson = lesson
        self.progress = progress
    }

    var question: Question { questions[index] }
    var isLast: Bool { index == questions.count - 1 }
    var isFinished: Bool { solved && isLast }

    /// نفس نظام "ابنِ الخلية": بدون أخطاء ٣ نجوم، خطأ واحد ٢، خطأين أو أكثر ١
    var stars: Int { max(Self.maxStars - mistakes, 1) }
    var points: Int { stars * LessonProgress.pointsPerStar }
    var energy: Double { Double(max(Self.maxStars - mistakes, 0)) / Double(Self.maxStars) }

    // MARK: Actions

    func pick(_ part: CellPart) {
        guard !solved, !wrongPicks.contains(part) else { return }
        if part == question.answer {
            solved = true
            correctCount += 1
        } else {
            wrongPicks.insert(part)
            mistakes += 1
        }
    }

    func next() {
        guard solved, !isLast else { return }
        index += 1
        solved = false
        wrongPicks = []
    }

    func finish(router: AppRouter) {
        guard isFinished else { return }
        progress.complete(lesson, stars: stars)
        router.replaceTop(with: .challengeResult(lesson, .passed(stars: stars)))
    }
}
