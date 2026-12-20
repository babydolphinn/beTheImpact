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

    /// دروس العلوم — بعدين تجي من ملف بيانات حسب المرحلة والفصل
    static func scienceLessons(for grade: Grade, _ semester: Semester) -> [Lesson] {
        [
            Lesson(id: 1, title: "عالم الخلايا", status: .current),
            Lesson(id: 2, title: "الدرس ٢", status: .locked),
            Lesson(id: 3, title: "الدرس ٣", status: .locked),
            Lesson(id: 4, title: "الدرس ٤", status: .locked),
            Lesson(id: 5, title: "الدرس ٥", status: .locked),
        ]
    }
}
