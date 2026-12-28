//
//  AppDatabase.swift
//  SwiftData — قاعدة بيانات التطبيق على الجهاز
//
//  نحفظ فيها ٣ أشياء:
//  ١) StudentProfile  — المرحلة والفصل اللي اختارهم الطالب (وجوده = الطالب مو جديد، فنتخطى شاشات الاختيار)
//  ٢) CompletedLesson — كل درس خلّصه الطالب (يفتح الدرس اللي بعده في الخريطة)
//  ٣) QuizResult      — أفضل عدد نجوم في كل تحدي (منها تنحسب النقاط ★)
//  ٤) LessonCheckpoint — وين وصل داخل الدرس: البقرة، الأجزاء اللي اكتشفها، الوظائف اللي شافها
//

import Foundation
import SwiftData

// MARK: - الطالب: المرحلة والفصل

@Model
final class StudentProfile {
    var gradeKey: String          // "first" / "second" / "third"
    var semesterKey: String       // "first" / "second"
    var createdAt: Date
    var updatedAt: Date

    init(grade: Grade, semester: Semester) {
        gradeKey = "\(grade)"
        semesterKey = "\(semester)"
        createdAt = .now
        updatedAt = .now
    }

    var grade: Grade { Grade.allCases.first { "\($0)" == gradeKey } ?? .first }
    var semester: Semester { Semester.allCases.first { "\($0)" == semesterKey } ?? .first }
}

// MARK: - درس منتهي

@Model
final class CompletedLesson {
    @Attribute(.unique) var key: String      // Lesson.progressKey — مثال: first-second-1
    var lessonID: Int
    var completedAt: Date

    init(key: String, lessonID: Int) {
        self.key = key
        self.lessonID = lessonID
        completedAt = .now
    }
}

// MARK: - نتيجة التحدي

@Model
final class QuizResult {
    @Attribute(.unique) var quizKey: String  // Lesson.quizKey — مثال: lesson-1
    var bestStars: Int
    var updatedAt: Date

    init(quizKey: String, bestStars: Int) {
        self.quizKey = quizKey
        self.bestStars = bestStars
        updatedAt = .now
    }
}

// MARK: - وين وصل الطالب داخل الدرس (يبقى لو رجع أو قفل التطبيق)

@Model
final class LessonCheckpoint {
    @Attribute(.unique) var key: String      // Lesson.progressKey + ":" + المرحلة (world / explore / functions)
    var found: [String]                      // اللي اكتشفه: "animalCell"، "nucleus"، …
    var updatedAt: Date

    init(key: String, found: [String]) {
        self.key = key
        self.found = found
        updatedAt = .now
    }
}

// MARK: - الحاوية

enum AppDatabase {
    static let schema = Schema([StudentProfile.self, CompletedLesson.self, QuizResult.self, LessonCheckpoint.self])

    /// ملف واحد على الجهاز يبقى بعد إغلاق التطبيق (يروح بس لو انحذف التطبيق)
    static let container: ModelContainer = {
        do {
            return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema))
        } catch {
            // ما نخلي التطبيق يطيح: نشتغل بذاكرة مؤقتة لين يُصلح الملف
            print("⚠️ SwiftData: \(error)")
            return try! ModelContainer(for: schema,
                                       configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
        }
    }()
}
