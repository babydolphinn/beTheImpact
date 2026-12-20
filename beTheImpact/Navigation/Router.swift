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
    case lessonQuiz(Lesson)              // نهاية الدرس: جزء الخلية + الاختبار
}

// MARK: - AppRouter

@Observable
final class AppRouter {
    var path: [Route] = []

    func push(_ route: Route) {
        path.append(route)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// يرجع أكثر من شاشة مرة وحدة (مثلًا من الاختبار للخريطة)
    func pop(_ count: Int) {
        path.removeLast(min(count, path.count))
    }

    func popToRoot() {
        path.removeAll()
    }
}

// MARK: - RootView

struct RootView: View {
    @State private var router = AppRouter()

    var body: some View {
        NavigationStack(path: $router.path) {
            GradeSelectionView()
                .hideNavigationBar()
                .navigationDestination(for: Route.self) { route in
                    destination(for: route)
                        .hideNavigationBar()
                }
        }
        .environment(router)
        .environment(\.layoutDirection, .rightToLeft)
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
