//
//  LessonEnvironmentViewModel.swift
//  ViewModel — 04a صفحة الدرس (البيئة)
//

import Observation

@Observable
final class LessonEnvironmentViewModel {
    struct DiscoverCard: Identifiable {
        let id: String
        let title: String
        var isDiscovered: Bool
    }

    let lesson: Lesson
    let discoverTitle = "اكتشف"
    private(set) var cards: [DiscoverCard] = [
        DiscoverCard(id: "animal", title: "الخلية حيوانية", isDiscovered: false),
        DiscoverCard(id: "plant",  title: "الخلية نباتية",  isDiscovered: false),
    ]

    init(lesson: Lesson) {
        self.lesson = lesson
    }

    var title: String { lesson.title }

    /// الضغط على البقرة → 04b موقع الخلية
    func openAnimal(router: AppRouter) {
        router.push(.cellLocation)
    }

    /// زر الرجوع → الخريطة
    func back(router: AppRouter) {
        router.pop()
    }
}
