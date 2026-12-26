//
//  CellPart.swift
//  Model — أجزاء الخلية الحيوانية: تحدي الدرس ١ (07c) + وظائف الخلايا (الدرس ٢)
//  المحتوى من كتاب العلوم (الجزء الثاني)، الفصل ٩، ص ٨٢–٨٤ والشكل ٣
//

import Foundation

enum CellPart: CaseIterable, Identifiable, Hashable {
    // الترتيب = ترتيب المربعات من اليمين لليسار في التصميم (05)
    case nucleus, mitochondria, cytoplasm, vacuole, chromosomes, plasmaMembrane

    /// أجزاء تحدي "ابنِ الخلية" — ترتيب الكروت من اليسار لليمين (07c)
    static let challengeParts: [CellPart] = [.nucleus, .plasmaMembrane, .mitochondria]

    var id: Self { self }

    /// الاسم بنفس كتابة الكتاب
    var title: String {
        switch self {
        case .nucleus:        "النواة"
        case .plasmaMembrane: "الغشاء البلازمي"
        case .mitochondria:   "الميتوكندريا"
        case .cytoplasm:      "السيتوبلازم"
        case .vacuole:        "الفجوة"
        case .chromosomes:    "الكروموسومات"
        }
    }

    /// الوظيفة من الشكل ٣ في الكتاب (السيتوبلازم: الشكل ٣ + ص ٨٣)
    var function: String {
        switch self {
        case .nucleus:        "تنظم معظم أنشطة الخلية"
        case .plasmaMembrane: "ينظم مرور المواد من الخلية وإليها"
        case .mitochondria:   "تحول طاقة الغذاء إلى شكل آخر من الطاقة تستطيع الخلية استخدامه"
        case .cytoplasm:      "مادة شبه هلامية تحتوي على العديد من المواد الكيميائية التي تحتاج إليها الخلية، وتحدث فيها معظم العمليات الحيوية"
        case .vacuole:        "تخزن الغذاء والماء والأملاح المعدنية والفضلات"
        case .chromosomes:    "توجد داخل النواة، وتحتوي على الـ DNA الذي يحدد صفات المخلوق الحي"
        }
    }

    /// رمز الوظيفة (مكان الإفلات في 07c + شاشة الوظيفة في الدرس ٢)
    var functionIcon: String {
        switch self {
        case .nucleus:        "gearshape"      // تنظيم الأنشطة
        case .plasmaMembrane: "shield"         // يحيط بالخلية ويحميها
        case .mitochondria:   "bolt"           // الطاقة
        case .cytoplasm:      "drop"           // مادة هلامية معظمها ماء
        case .vacuole:        "archivebox"     // التخزين
        case .chromosomes:    "list.bullet.clipboard"  // صفات المخلوق الحي
        }
    }
}

// MARK: - نتيجة التحدي

enum ChallengeOutcome: Hashable {
    case passed(stars: Int)                   // 07d
    case skipped                              // 07b

    var stars: Int {
        switch self {
        case .passed(let stars): stars
        case .skipped:           0
        }
    }

    /// ١٠ نقاط لكل نجمة
    var points: Int { stars * LessonProgress.pointsPerStar }
}
