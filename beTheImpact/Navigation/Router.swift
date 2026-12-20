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
    case lesson(Lesson)                  // 04a صفحة الدرس (البيئة)
    case cellLocation                    // 04b موقع الخلية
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
        case .lesson(let lesson):
            LessonEnvironmentView(lesson: lesson)
        case .cellLocation:
            CellLocationView()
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
