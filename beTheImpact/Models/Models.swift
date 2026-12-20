//
//  Models.swift
//  Models — بيانات التطبيق
//

import Foundation

// MARK: - Grade

enum Grade: String, CaseIterable, Identifiable, Hashable {
    case first  = "أولى متوسط"
    case second = "ثاني متوسط"
    case third  = "ثالث متوسط"

    var id: Self { self }
    var title: String { rawValue }

    var shortTitle: String {          // للأزرار الصغيرة في قائمة تغيير المستوى
        switch self {
        case .first:  "أولى"
        case .second: "ثانية"
        case .third:  "ثالثة"
        }
    }
}

// MARK: - Semester

enum Semester: String, CaseIterable, Identifiable, Hashable {
    case first  = "الفصل الأول"
    case second = "الفصل الثاني"

    var id: Self { self }
    var title: String { rawValue }

    var shortTitle: String {
        switch self {
        case .first:  "الأول"
        case .second: "الثاني"
        }
    }
}

// MARK: - Lesson

struct Lesson: Identifiable, Hashable {
    enum Status: Hashable { case done, current, locked }

    let id: Int                       // رقم الدرس
    let title: String
    var status: Status

    /// الدروس اللي لها محتوى فعلي (الباقي placeholders مقفلة)
    static let playableIDs: Set<Int> = [1, 2]

    /// دروس العلوم — الحالة تُحسب من تقدّم الطالب:
    /// الدرس الأول مفتوح دايمًا، وكل درس يفتح لما يخلّص اللي قبله.
    static func scienceLessons(for grade: Grade, _ semester: Semester,
                               completed: Set<Int> = []) -> [Lesson] {
        let titles = [1: "عالم الخلايا", 2: "وظائف الخلايا", 3: "الدرس ٣", 4: "الدرس ٤", 5: "الدرس ٥"]
        return (1...5).map { id in
            Lesson(id: id, title: titles[id]!, status: status(of: id, completed: completed))
        }
    }

    private static func status(of id: Int, completed: Set<Int>) -> Status {
        guard playableIDs.contains(id) else { return .locked }          // placeholder
        if completed.contains(id) { return .done }
        let previousDone = id == 1 || completed.contains(id - 1)
        return previousDone ? .current : .locked
    }
}
