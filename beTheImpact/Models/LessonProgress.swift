//
//  LessonProgress.swift
//  Model — تقدّم الطالب في الدروس (محفوظ بـ SwiftData في AppDatabase)
//
//  نفس الواجهة اللي تستخدمها الشاشات (completedIDs / complete / totalPoints)،
//  بس الحفظ صار في قاعدة بيانات SwiftData بدل UserDefaults، ومعه المرحلة والفصل.
//

import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class LessonProgress {
    /// نسخة وحدة يشاركها التطبيق كله (الخريطة + شاشات الدروس)
    static let shared = LessonProgress()

    /// كل نجمة = ١٠ نقاط
    static let pointsPerStar = 10

    /// تقييم النجوم في التحديات — مريح وعادل:
    /// ٠–١ خطأ ← ٣ نجوم، ٢–٣ أخطاء ← نجمتين، ٤ وأكثر ← نجمة (ما فيه صفر)
    static func stars(forMistakes mistakes: Int) -> Int {
        switch mistakes {
        case ...1: 3
        case 2...3: 2
        default: 1
        }
    }

    /// شريط الطاقة ينزل بهدوء مع كل خطأ (يخلص بعد ٦ أخطاء)
    static func energy(forMistakes mistakes: Int) -> Double {
        Double(max(6 - mistakes, 0)) / 6
    }

    @ObservationIgnored private let context: ModelContext

    /// نسخة في الذاكرة من اللي في القاعدة (عشان الخريطة تتحدّث فورًا)
    private var completed: Set<String> = []
    private var bestStars: [String: Int] = [:]
    private(set) var profile: StudentProfile?

    init(container: ModelContainer = AppDatabase.container) {
        context = container.mainContext
        importOldUserDefaultsIfNeeded()
        reload()
    }

    // MARK: المرحلة والفصل

    /// الطالب اختار مرحلته وفصله قبل؟ (لو إيه نفتح الخريطة على طول بدون شاشات الاختيار)
    var savedLevel: (grade: Grade, semester: Semester)? {
        profile.map { ($0.grade, $0.semester) }
    }

    /// يحفظ المرحلة والفصل (من شاشة الفصل، أو لما يغيّر المستوى من الخريطة)
    func saveLevel(_ grade: Grade, _ semester: Semester) {
        if let profile {
            profile.gradeKey = "\(grade)"
            profile.semesterKey = "\(semester)"
            profile.updatedAt = .now
        } else {
            let new = StudentProfile(grade: grade, semester: semester)
            context.insert(new)
            profile = new
        }
        save()
    }

    // MARK: الدروس والنقاط

    /// مجموع النقاط ★ في الخريطة: أفضل نتيجة لكل اختبار، مرة وحدة مهما كانت المرحلة
    var totalPoints: Int {
        bestStars.values.reduce(0, +) * Self.pointsPerStar
    }

    /// أرقام الدروس المنتهية في مرحلة وفصل معيّنين
    func completedIDs(for grade: Grade, _ semester: Semester) -> Set<Int> {
        Set((1...Lesson.count).filter {
            completed.contains(Lesson.progressKey(grade, semester, id: $0))
        })
    }

    /// يعلّم الدرس "منتهي" ويحفظه — هذا اللي يفتح الدرس اللي بعده.
    /// إعادة الاختبار تبدّل نتيجة الدرس فقط إذا كانت النجوم أكثر من قبل (ما تنجمع عليها).
    func complete(_ lesson: Lesson, stars: Int = 0) {
        if stars > bestStars[lesson.quizKey, default: 0] {
            if let result = fetchQuiz(lesson.quizKey) {
                result.bestStars = stars
                result.updatedAt = .now
            } else {
                context.insert(QuizResult(quizKey: lesson.quizKey, bestStars: stars))
            }
            bestStars[lesson.quizKey] = stars
        }
        if !completed.contains(lesson.progressKey) {
            context.insert(CompletedLesson(key: lesson.progressKey, lessonID: lesson.id))
            completed.insert(lesson.progressKey)
        }
        // خلّص الدرس ← المرة الجاية يبدأ من أوله (اكتشافاته تبقى)
        if let screen = fetchCheckpoint(key(lesson, .screen)) { context.delete(screen) }
        save()
    }

    // MARK: وين وصل داخل الدرس

    enum Stage: String { case world, explore, functions, screen }

    /// الشاشة اللي كان فيها الطالب داخل الدرس — لما يرجع من الخريطة نفتحها له مباشرة
    enum Screen: String { case world, explore, functions, quiz }

    func lastScreen(of lesson: Lesson) -> Screen? {
        found(in: lesson, .screen).first.flatMap(Screen.init(rawValue:))
    }

    func setLastScreen(_ screen: Screen, of lesson: Lesson) {
        guard !completed.contains(lesson.progressKey) || screen != .world else {
            // درس منتهي يرجع يبدأ من أوله (مراجعة) — ما نحتاج نحفظ أول شاشة
            return clearFound(in: lesson, .screen)
        }
        saveFound([screen.rawValue], in: lesson, .screen)
    }

    /// اللي اكتشفه الطالب في مرحلة من الدرس (يرجع له لو طلع ورجع)
    func found(in lesson: Lesson, _ stage: Stage) -> Set<String> {
        Set(fetchCheckpoint(key(lesson, stage))?.found ?? [])
    }

    /// يحفظ أول بأول — كل اكتشاف جديد
    func saveFound(_ items: Set<String>, in lesson: Lesson, _ stage: Stage) {
        let k = key(lesson, stage)
        if let checkpoint = fetchCheckpoint(k) {
            checkpoint.found = items.sorted()
            checkpoint.updatedAt = .now
        } else {
            context.insert(LessonCheckpoint(key: k, found: items.sorted()))
        }
        save()
    }

    /// "ابدأ من جديد": الطالب بنفسه يبي يعيد المرحلة
    func clearFound(in lesson: Lesson, _ stage: Stage) {
        if let checkpoint = fetchCheckpoint(key(lesson, stage)) {
            context.delete(checkpoint)
            save()
        }
    }

    private func key(_ lesson: Lesson, _ stage: Stage) -> String { "\(lesson.progressKey):\(stage.rawValue)" }

    private func fetchCheckpoint(_ key: String) -> LessonCheckpoint? {
        var descriptor = FetchDescriptor<LessonCheckpoint>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// للتجربة: يرجّع كل الدروس من البداية (المرحلة والفصل يبقون)
    func reset() {
        try? context.delete(model: CompletedLesson.self)
        try? context.delete(model: QuizResult.self)
        try? context.delete(model: LessonCheckpoint.self)
        save()
        completed.removeAll()
        bestStars.removeAll()
    }

    // MARK: Private

    private func reload() {
        let lessons = (try? context.fetch(FetchDescriptor<CompletedLesson>())) ?? []
        completed = Set(lessons.map(\.key))
        let quizzes = (try? context.fetch(FetchDescriptor<QuizResult>())) ?? []
        bestStars = Dictionary(quizzes.map { ($0.quizKey, $0.bestStars) }, uniquingKeysWith: max)
        var latest = FetchDescriptor<StudentProfile>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        latest.fetchLimit = 1
        profile = try? context.fetch(latest).first
    }

    private func fetchQuiz(_ key: String) -> QuizResult? {
        var descriptor = FetchDescriptor<QuizResult>(predicate: #Predicate { $0.quizKey == key })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private func save() {
        do { try context.save() } catch { print("⚠️ SwiftData save: \(error)") }
    }

    /// مرة وحدة: ننقل التقدّم القديم من UserDefaults للقاعدة (عشان ما يضيع شي)
    private func importOldUserDefaultsIfNeeded() {
        let defaults = UserDefaults.standard
        let flag = "movedProgressToSwiftData"
        guard !defaults.bool(forKey: flag) else { return }
        for key in defaults.stringArray(forKey: "completedLessons") ?? [] {
            let id = Int(key.split(separator: "-").last ?? "") ?? 0
            context.insert(CompletedLesson(key: key, lessonID: id))
        }
        for (key, stars) in defaults.dictionary(forKey: "quizBestStars") as? [String: Int] ?? [:] {
            context.insert(QuizResult(quizKey: key, bestStars: stars))
        }
        save()
        defaults.removeObject(forKey: "completedLessons")
        defaults.removeObject(forKey: "quizBestStars")
        defaults.set(true, forKey: flag)
    }
}
