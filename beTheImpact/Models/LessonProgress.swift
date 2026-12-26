//
//  LessonProgress.swift
//  Model — تقدّم الطالب في الدروس (يُحفظ على الجهاز)
//

import Foundation
import Observation

@Observable
final class LessonProgress {
    /// نسخة وحدة يشاركها التطبيق كله (الخريطة + شاشات الدروس)
    static let shared = LessonProgress()

    /// كل نجمة = ١٠ نقاط
    static let pointsPerStar = 10

    private let completedKey = "completedLessons"
    private let starsKey = "quizBestStars"
    private let defaults: UserDefaults

    /// الدروس اللي خلّصها الطالب (Lesson.progressKey: المرحلة + الفصل + رقم الدرس)
    private var completed: Set<String>

    /// أعلى عدد نجوم أخذه الطالب في كل اختبار (Lesson.quizKey)
    private var bestStars: [String: Int]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.completed = Set(defaults.stringArray(forKey: completedKey) ?? [])
        self.bestStars = defaults.dictionary(forKey: starsKey) as? [String: Int] ?? [:]
        #if DEBUG
        // مؤقت: نصفّر التقدّم مرة وحدة بعد تغيير حساب النقاط (كل اختبار يُحسب مرة وحدة)
        if !defaults.bool(forKey: "progressRuleV3") {
            reset()
            defaults.set(true, forKey: "progressRuleV3")
        }
        #endif
    }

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
            bestStars[lesson.quizKey] = stars
            defaults.set(bestStars, forKey: starsKey)
        }
        completed.insert(lesson.progressKey)
        defaults.set(Array(completed), forKey: completedKey)
    }

    /// للتجربة: يرجّع كل الدروس من البداية
    func reset() {
        completed.removeAll()
        bestStars.removeAll()
        defaults.removeObject(forKey: completedKey)
        defaults.removeObject(forKey: starsKey)
    }
}
