//
//  CellPart.swift
//  Model — أجزاء الخلية اللي يركّبها الطالب في التحدي (07c)
//  المحتوى من كتاب العلوم (الجزء الثاني)، الفصل ٩، ص ٨٢–٨٤ والشكل ٣
//

import Foundation

enum CellPart: CaseIterable, Identifiable, Hashable {
    // الترتيب = ترتيب الكروت من اليسار لليمين في التصميم
    case nucleus, plasmaMembrane, mitochondria

    var id: Self { self }

    /// الاسم بنفس كتابة الكتاب
    var title: String {
        switch self {
        case .nucleus:        "النواة"
        case .plasmaMembrane: "الغشاء البلازمي"
        case .mitochondria:   "الميتوكندريا"
        }
    }

    /// الوظيفة من الشكل ٣ في الكتاب (يقرأها VoiceOver بدل الرمز)
    var function: String {
        switch self {
        case .nucleus:        "تنظم معظم أنشطة الخلية"
        case .plasmaMembrane: "ينظم مرور المواد من الخلية وإليها"
        case .mitochondria:   "تحول طاقة الغذاء إلى شكل آخر من الطاقة تستطيع الخلية استخدامه"
        }
    }

    /// رمز الوظيفة داخل مكان الإفلات
    var functionIcon: String {
        switch self {
        case .nucleus:        "gearshape"      // تنظيم الأنشطة
        case .plasmaMembrane: "shield"         // يحيط بالخلية ويحميها
        case .mitochondria:   "bolt"           // الطاقة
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
