//
//  CellFunctionsViewModel.swift
//  ViewModel — الدرس ٢: وظائف الخلايا (الخلية الحيوانية)
//

import Observation
import RealityKit
import CoreGraphics
import Foundation

@Observable
@MainActor
final class CellFunctionsViewModel {
    enum LoadState: Equatable { case loading, ready, failed(String) }

    let lesson: Lesson
    let parts = CellPart.allCases
    private let progress: LessonProgress

    private(set) var state: LoadState = .loading
    private(set) var selected: CellPart?             // nil = الخلية كاملة
    private(set) var visited: Set<CellPart> = []

    @ObservationIgnored private(set) var model: CellModel3D?
    @ObservationIgnored let camera = PerspectiveCamera()
    /// شرح تفاعلي للنواة والميتوكندريا (CellFunctionDemo.swift)
    @ObservationIgnored let demo = CellFunctionDemo()

    // MARK: Camera (تدور حول الخلية)

    private struct Orbit {
        var target: SIMD3<Float>
        var yaw: Float = 0
        var pitch: Float
        var distance: Float
    }
    private static let home = Orbit(target: [-0.2, -0.3, 0.33], pitch: 1.12, distance: 8.2)

    @ObservationIgnored private var orbit = CellFunctionsViewModel.home
    @ObservationIgnored private var orbitAtDragStart: Orbit?
    @ObservationIgnored private var distanceAtPinchStart: Float?
    @ObservationIgnored private var zoomRange: ClosedRange<Float> = 4...11

    init(lesson: Lesson, progress: LessonProgress = .shared) {
        self.lesson = lesson
        self.progress = progress
        // الوظائف اللي شافها قبل تبقى ✓
        visited = Set(progress.found(in: lesson, .functions).compactMap { name in
            CellPart.allCases.first { "\($0)" == name }
        })
        camera.camera.fieldOfViewInDegrees = 50
        camera.transform = Self.transform(for: orbit)
    }

    // MARK: Text

    /// الشريط العلوي: اسم الجزء لما يفتحه، وإلا اسم الدرس
    var title: String { selected?.title ?? lesson.title }
    var counter: String { "\(visited.count.arabicDigits)/\(parts.count.arabicDigits)" }
    var isComplete: Bool { visited.count == parts.count }

    // MARK: Loading

    func load() async {
        guard model == nil else { return }
        do {
            let loaded = try await CellModel3D.load()
            loaded.liftVacuole()                      // الفجوة كانت مدفونة تحت السيتوبلازم
            await demo.attach(to: loaded)
            model = loaded
            state = .ready
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    // MARK: Parts

    func open(_ part: CellPart) {
        guard state == .ready, selected == nil else { return }
        selected = part
        if visited.insert(part).inserted {
            progress.saveFound(Set(visited.map { "\($0)" }), in: lesson, .functions)
        }
        model?.highlight(part)

        guard let box = model?.focusBounds(of: part) else { return }
        // الأجزاء الكبيرة نشوفها كاملة، والصغيرة نقرّب منها
        let size = max(box.extents.x, box.extents.z)
        let distance = min(max(size * 2.1, 1.7), 7.2)
        zoomRange = (distance * 0.6)...(distance * 1.6)
        move(to: Orbit(target: box.center, pitch: part == .plasmaMembrane ? 0.75 : 1.0, distance: distance))

        // النواة والميتوكندريا: بعد الزوم يبدأ الشرح التفاعلي
        if part.hasFunctionDemo {
            demo.begin(part) { [weak self] target, pitch, distance, duration in
                self?.focusDemo(target: target, pitch: pitch, distance: distance, duration: duration)
            }
        }
    }

    /// الكاميرا وقت الشرح التفاعلي
    private func focusDemo(target: SIMD3<Float>, pitch: Float, distance: Float, duration: Double) {
        zoomRange = (distance * 0.6)...(distance * 1.6)
        orbit = Orbit(target: target, pitch: pitch, distance: distance)
        orbitAtDragStart = nil
        camera.move(to: Self.transform(for: orbit), relativeTo: nil, duration: duration, timingFunction: .easeInOut)
    }

    func tapped(_ entity: Entity) {
        guard let part = model?.part(for: entity) else { return }
        if demo.handleTap(on: part) { return }     // وقت الشرح: الضغطة له
        open(part)
    }

    /// "العودة إلى الخلية"
    func closePart() {
        guard selected != nil else { return }
        demo.stop()
        selected = nil
        model?.highlight(nil)
        zoomRange = 4...11
        move(to: Self.home)
    }

    /// "ابدأ من جديد": كل الوظائف ترجع غير مشاهدة
    func restart() {
        progress.clearFound(in: lesson, .functions)
        if selected != nil { closePart() }
        visited = []
    }

    /// زر الرجوع: من الجزء للخلية، ومن الخلية للخريطة
    func back(router: AppRouter) {
        if selected == nil { router.pop() } else { closePart() }
    }

    /// عرف كل الوظائف ← اختبار الدرس (التحدي: حل أو تخطَّ — هو اللي يكمّل الدرس ويعطي النقاط)
    func finish(router: AppRouter) {
        guard isComplete else { return }
        demo.stop()
        router.push(.lessonQuiz(lesson))
    }

    // MARK: Gestures

    func drag(by translation: CGSize) {
        if orbitAtDragStart == nil { orbitAtDragStart = orbit }
        guard let start = orbitAtDragStart else { return }
        orbit.yaw = start.yaw - Float(translation.width) * 0.008
        orbit.pitch = min(max(start.pitch + Float(translation.height) * 0.006, 0.25), 1.5)
        updateCamera()
    }

    func endDrag() { orbitAtDragStart = nil }

    func pinch(by magnification: CGFloat) {
        if distanceAtPinchStart == nil { distanceAtPinchStart = orbit.distance }
        let distance = (distanceAtPinchStart ?? orbit.distance) / Float(max(magnification, 0.1))
        orbit.distance = min(max(distance, zoomRange.lowerBound), zoomRange.upperBound)
        updateCamera()
    }

    func endPinch() { distanceAtPinchStart = nil }

    // MARK: Camera

    private func move(to new: Orbit) {
        orbit = new
        orbitAtDragStart = nil
        camera.move(to: Self.transform(for: new), relativeTo: nil, duration: 0.8, timingFunction: .easeInOut)
    }

    private func updateCamera() {
        camera.stopAllAnimations()
        camera.transform = Self.transform(for: orbit)
    }

    private static func transform(for orbit: Orbit) -> Transform {
        let direction = SIMD3<Float>(sin(orbit.yaw) * cos(orbit.pitch), sin(orbit.pitch), cos(orbit.yaw) * cos(orbit.pitch))
        let entity = Entity()
        entity.look(at: orbit.target, from: orbit.target + direction * orbit.distance, relativeTo: nil)
        return entity.transform
    }
}
