//
//  CellLocationViewModel.swift
//  ViewModel — 04b موقع الخلية (سحب يمين/يسار بين ٤ صفحات)
//

import Observation

@Observable
final class CellLocationViewModel {
    let title = "الخلية الحيوانية"
    let nextButtonTitle = "التالي"
    let steps: [CellLocationStep] = CellLocationStep.allCases

    var currentIndex = 0
    private var visited: Set<Int> = [0]

    var currentStep: CellLocationStep { steps[currentIndex] }

    /// مؤشر السحب يختفي بعد أول سحبة
    var hasSwiped: Bool { visited.count > 1 }

    /// زر "التالي" يطلع بس لما يوصل آخر صفحة، ويبقى ظاهر بعدها
    var showsNextButton: Bool { visited.count == steps.count }

    func visit(_ index: Int) {
        visited.insert(index)
    }

    /// زر الرجوع → 04a
    func back(router: AppRouter) {
        router.pop()
    }

    func next(router: AppRouter) {
        // TODO: 04b ما لها مسار حاليًا — الاستكشاف يفتح من صفحة البقرة (CellWorldView)
    }
}
