//
//  Router.swift
//  التنقل: Route + AppRouter + RootView
//

import SwiftUI
import Observation

// MARK: - Route

enum Route: Hashable {
    case semester(Grade)                 // 02b اختيار الفصل
    case map(Grade, Semester)            // 03a الخريطة
    case world(Lesson)                   // 04a عالم الخلايا (3D)
    case lesson(Lesson)                  // 05a وظائف الخلايا
    case lessonQuiz(Lesson)              // 07a التحدي: حل أو تخطَّ
    case buildCell(Lesson)               // 07c ابنِ الخلية (تحدي الدرس ١)
    case functionsQuiz(Lesson)           // تحدي الدرس ٢: وظائف الخلايا
    case challengeResult(Lesson, ChallengeOutcome)   // 07b تخطّيت / 07d نجحت
    case cellLocation                    // 04b موقع الخلية
    case cellExplore(Lesson)             // 05 استكشاف الخلية (3D)
}


// MARK: - AppRouter

@Observable
final class AppRouter {
    var path: [Route] = []

    func push(_ route: Route) {
        path.append(route)
    }

    /// يفتح أكثر من شاشة مرة وحدة (نرجّع الطالب لمكانه داخل الدرس، والرجوع يمشي خطوة خطوة)
    func push(_ routes: [Route]) {
        path.append(contentsOf: routes)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// يرجع أكثر من شاشة مرة وحدة (مثلًا من الاختبار للخريطة)
    func pop(_ count: Int) {
        path.removeLast(min(count, path.count))
    }

    /// يبدّل الشاشة الحالية (مثلًا التحدي ← النتيجة) عشان الرجوع ما يفتح تحدي منتهي
    func replaceTop(with route: Route) {
        guard !path.isEmpty else { return push(route) }
        path[path.count - 1] = route
    }

    /// يرجع لخريطة الدروس من أي شاشة بعدها
    func popToMap() {
        let mapIndex = path.lastIndex { route in
            if case .map = route { true } else { false }
        }
        guard let mapIndex else { return popToRoot() }
        path.removeSubrange((mapIndex + 1)...)
    }

    func popToRoot() {
        path.removeAll()
    }
}

// MARK: - RootView

struct RootView: View {
    @State private var router = AppRouter()
    @Environment(\.legibilityWeight) private var legibilityWeight

    /// طالب رجع للتطبيق ← الخريطة على آخر مستوى اختاره.
    /// طالب جديد ← الخريطة على طول على أولى متوسط · الفصل الثاني (المحتوى الجاهز الوحيد حاليًا)،
    /// ويقدر يغيّر المستوى من الزر اللي فوق في الخريطة.
    @State private var savedLevel: SavedLevel = {
        if let saved = LessonProgress.shared.savedLevel {
            return SavedLevel(grade: saved.grade, semester: saved.semester)
        }
        LessonProgress.shared.saveLevel(.first, .second)
        return SavedLevel(grade: .first, semester: .second)
    }()

    private struct SavedLevel { let grade: Grade; let semester: Semester }

    var body: some View {
        NavigationStack(path: $router.path) {
            MapView(grade: savedLevel.grade, semester: savedLevel.semester)
                .hideNavigationBar()
                .navigationDestination(for: Route.self) { route in
                    destination(for: route)
                        .hideNavigationBar()
                }
        }
        .environment(router)
        .environment(\.layoutDirection, .rightToLeft)
        // "نص أكبر" (Larger Text): كل النصوص تكبر، بحد أعلى يحفظ التصميم من التكسّر
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        // "نص عريض": نعيد رسم الشاشات لما يتغيّر والتطبيق مفتوح
        .id(legibilityWeight == .bold)
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .semester(let grade):
            SemesterSelectionView(grade: grade)
        case .map(let grade, let semester):
            MapView(grade: grade, semester: semester)
        case .world(let lesson):
            CellWorldView(lesson: lesson)
        case .lesson(let lesson):
            LessonView(lesson: lesson)
        case .lessonQuiz(let lesson):
            LessonQuizView(lesson: lesson)
        case .buildCell(let lesson):
            BuildCellView(lesson: lesson)
        case .functionsQuiz(let lesson):
            FunctionsQuizView(lesson: lesson)
        case .challengeResult(let lesson, let outcome):
            ChallengeResultView(lesson: lesson, outcome: outcome)
        case .cellLocation:
            CellLocationView()
        case .cellExplore(let lesson):
            CellExploreView(lesson: lesson)
        }
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    RootView()
}

// MARK: - Hide system navigation bar

extension View {
    @ViewBuilder
    func hideNavigationBar() -> some View {
        #if os(iOS)
        self.toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }
}
