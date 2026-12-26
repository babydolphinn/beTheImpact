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
    var grade: Grade = .first
    var semester: Semester = .first
    var status: Status

    /// عدد الدروس في كل خريطة
    static let count = 5

    /// مفتاح نتيجة الاختبار. كل المراحل والفصول تعرض نفس الدروس حاليًا، فالاختبار واحد
    /// ونقاطه تُحسب مرة وحدة وين ما فتحه الطالب.
    /// لما يصير لمرحلة محتوى خاص فيها، نعطي اختبارها مفتاح مختلف هنا.
    var quizKey: String { "lesson-\(id)" }

    /// مفتاح "الدرس منتهي" — محفوظ لكل مرحلة وفصل
    var progressKey: String { Self.progressKey(grade, semester, id: id) }

    static func progressKey(_ grade: Grade, _ semester: Semester, id: Int) -> String {
        "\(grade)-\(semester)-\(id)"             // مثال: first-second-1
    }

    /// الدروس اللي لها محتوى فعلي (الباقي placeholders مقفلة)
    static let playableIDs: Set<Int> = [1, 2]

    /// المستويات اللي محتواها جاهز. الكتاب الحالي: العلوم — أولى متوسط، الجزء الثاني.
    /// لما يجهز مستوى جديد نضيفه هنا، وتطلع خريطته بدل "قريبًا".
    static func hasContent(_ grade: Grade, _ semester: Semester) -> Bool {
        grade == .first && semester == .second
    }

    /// دروس العلوم (فاضية إذا المستوى ما جهز) — الحالة تُحسب من تقدّم الطالب:
    /// الدرس الأول مفتوح دايمًا، وكل درس يفتح لما يخلّص اللي قبله.
    static func scienceLessons(for grade: Grade, _ semester: Semester,
                               completed: Set<Int> = []) -> [Lesson] {
        guard hasContent(grade, semester) else { return [] }
        let titles = [1: "عالم الخلايا", 2: "وظائف الخلايا", 3: "الدرس ٣", 4: "الدرس ٤", 5: "الدرس ٥"]
        return (1...count).map { id in
            Lesson(id: id, title: titles[id]!, grade: grade, semester: semester,
                   status: status(of: id, completed: completed))
        }
    }

    private static func status(of id: Int, completed: Set<Int>) -> Status {
        guard playableIDs.contains(id) else { return .locked }          // placeholder
        if completed.contains(id) { return .done }
        let previousDone = id == 1 || completed.contains(id - 1)
        return previousDone ? .current : .locked
    }
}

// MARK: - Cell location steps (04b)

/// صفحات 04b: السؤال ← جسم الكائن ← نسيج ← خلية
enum CellLocationStep: Int, CaseIterable, Identifiable {
    case question, body, tissue, cell

    var id: Int { rawValue }

    /// اسم الصورة في Assets
    var imageName: String {
        switch self {
        case .question: "cell_location_question"
        case .body:     "cell_location_body"
        case .tissue:   "cell_location_tissue"
        case .cell:     "cell_location_cell"
        }
    }

    /// عنوان فيديو الإشارة لكل صفحة
    var signTitle: String {
        switch self {
        case .question: "أين توجد الخلية؟"
        case .body:     "جسم الكائن"
        case .tissue:   "نسيج"
        case .cell:     "خلية"
        }
    }

    /// الكلمة في سطر "جسم الكائن ← نسيج ← خلية" (السؤال ما له كلمة)
    var breadcrumbWord: String? {
        switch self {
        case .question: nil
        case .body:     "جسم الكائن"
        case .tissue:   "نسيج"
        case .cell:     "خلية"
        }
    }
}
