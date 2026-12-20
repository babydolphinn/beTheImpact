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

    private let storeKey = "completedLessonIDs"
    private let defaults: UserDefaults

    /// أرقام الدروس اللي خلّصها الطالب
    private(set) var completed: Set<Int>

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.completed = Set(defaults.array(forKey: storeKey) as? [Int] ?? [])
        #if DEBUG
        // مؤقت: نصفّر التقدّم مرة وحدة بعد تغيير قاعدة الفتح (الاختبار هو اللي يفتح الدرس الثاني)
        if !defaults.bool(forKey: "progressRuleV2") {
            reset()
            defaults.set(true, forKey: "progressRuleV2")
        }
        #endif
    }

    func isCompleted(_ lessonID: Int) -> Bool {
        completed.contains(lessonID)
    }

    /// يعلّم الدرس "منتهي" ويحفظه — هذا اللي يفتح الدرس اللي بعده
    func complete(_ lessonID: Int) {
        completed.insert(lessonID)
        defaults.set(Array(completed), forKey: storeKey)
    }

    /// للتجربة: يرجّع كل الدروس من البداية
    func reset() {
        completed.removeAll()
        defaults.removeObject(forKey: storeKey)
    }
}
