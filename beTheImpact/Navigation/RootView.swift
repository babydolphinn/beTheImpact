//
//  RootView.swift
//  التنقل بين الشاشات: 02a (المرحلة) → 02b (الفصل) → 03a (الخريطة)
//

import SwiftUI

enum Route: Hashable {
    case semester(Grade)                 // 02b
    case map(Grade, Semester)            // 03a
}

struct RootView: View {
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            GradeSelectionView(
                onNext: { grade in path.append(.semester(grade)) }
            )
            .hideNavigationBar()
            .navigationDestination(for: Route.self) { route in
                destination(for: route)
                    .hideNavigationBar()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .semester(let grade):
            SemesterSelectionView(
                grade: grade,
                onBack: { path.removeLast() },
                onStart: { semester in path.append(.map(grade, semester)) }
            )
        case .map(let grade, let semester):
            MapPlaceholderView(
                grade: grade,
                semester: semester,
                onBack: { path.removeLast() }
            )
        }
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    RootView()
}

private extension View {
    @ViewBuilder
    func hideNavigationBar() -> some View {
        #if os(iOS)
        self.toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }
}
