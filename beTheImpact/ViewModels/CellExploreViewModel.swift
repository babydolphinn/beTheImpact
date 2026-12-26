//
//  CellExploreViewModel.swift
//  ViewModel — الدرس ١: استكشاف أجزاء الخلية الحيوانية (05)
//  نفس خلية ومشهد درس "وظائف الخلايا" (CellFunctionsViewModel):
//  نفس المجسّم والقبة والكاميرا، والضغط على جزء يقرّب الكاميرا له ويخفّف الباقي.
//  الفرق: هنا الطالب "يكتشف" الأجزاء — اللي لسا ما انكشفت تضوي بخفوت،
//  والورقة السفلية فيها مقطع لغة الإشارة لاسم الجزء.
//

import Observation
import RealityKit
import SwiftUI
import UIKit

@Observable
@MainActor
final class CellExploreViewModel {
    enum LoadState: Equatable { case loading, ready, failed(String) }

    let lesson: Lesson
    let parts = CellPart.allCases

    private(set) var state: LoadState = .loading
    private(set) var selected: CellPart?             // nil = الخلية كاملة
    private(set) var discovered: Set<CellPart> = []

    @ObservationIgnored private(set) var model: CellModel3D?
    @ObservationIgnored let camera = PerspectiveCamera()

    // MARK: Camera (نفس كاميرا درس الوظائف)

    private struct Orbit {
        var target: SIMD3<Float>
        var yaw: Float = 0
        var pitch: Float
        var distance: Float
    }
    private static let home = Orbit(target: [-0.2, -0.3, 0.33], pitch: 1.12, distance: 8.2)

    @ObservationIgnored private var orbit = CellExploreViewModel.home
    @ObservationIgnored private var orbitAtDragStart: Orbit?
    @ObservationIgnored private var distanceAtPinchStart: Float?
    @ObservationIgnored private var zoomRange: ClosedRange<Float> = 4...11

    init(lesson: Lesson) {
        self.lesson = lesson
        camera.camera.fieldOfViewInDegrees = 50
        camera.camera.far = 1500                     // القبة نصف قطرها ٦٠٠
        camera.transform = Self.transform(for: orbit)
    }

    // MARK: Text

    /// الشريط العلوي: اسم الجزء لما يفتحه، وإلا "الخلية الحيوانية"
    var title: String { selected?.title ?? "الخلية الحيوانية" }
    var counter: String { "\(discovered.count.arabicDigits)/\(parts.count.arabicDigits)" }
    var isComplete: Bool { discovered.count == parts.count }

    // MARK: Loading

    func load() async {
        guard model == nil else { return }
        do {
            let loaded = try await CellModel3D.load()
            Self.liftVacuole(in: loaded)             // الفجوة كانت مدفونة تحت السيتوبلازم
            model = loaded
            state = .ready
            startGlowLoop()
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func stop() { glowTask?.cancel() }

    // MARK: Parts

    /// ضغطة على الخلية: مناطق اللمس اللي في CellModel3D
    func tapped(_ entity: Entity) {
        guard let part = model?.part(for: entity) else { return }
        open(part)
    }

    /// مربعات الأجزاء تحت: بس المكتشفة تنفتح (الطالب لازم يلقاها في الخلية أول)
    func openFromTile(_ part: CellPart) {
        guard discovered.contains(part) else { return }
        open(part)
    }

    func open(_ part: CellPart) {
        guard state == .ready, selected == nil else { return }
        setAllGlow(0)                                 // نرجّع الألوان الأصلية قبل الإبراز
        selected = part
        discovered.insert(part)
        model?.highlight(part)

        guard let box = model?.focusBounds(of: part) else { return }
        // الأجزاء الكبيرة نشوفها كاملة، والصغيرة نقرّب منها
        let size = max(box.extents.x, box.extents.z)
        let distance = min(max(size * 2.1, 1.7), 7.2)
        zoomRange = (distance * 0.6)...(distance * 1.6)
        move(to: Orbit(target: box.center, pitch: part == .plasmaMembrane ? 0.75 : 1.0, distance: distance))
    }

    /// "العودة إلى الخلية"
    func closePart() {
        guard selected != nil else { return }
        selected = nil
        model?.highlight(nil)
        zoomRange = 4...11
        move(to: Self.home)
        refreshGlow()
    }

    /// زر الرجوع: من الجزء للخلية، ومن الخلية للصفحة اللي قبل
    func back(router: AppRouter) {
        if selected == nil { stop(); router.pop() } else { closePart() }
    }

    /// اكتشف كل الأجزاء ← اختبار الدرس
    func finish(router: AppRouter) {
        guard isComplete else { return }
        stop()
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

    // MARK: Glow — الأجزاء اللي لسا ما انكشفت تضوي بخفوت (تبيّن وش اللي ينضغط)

    @ObservationIgnored private var originalMaterials: [ObjectIdentifier: [any RealityKit.Material]] = [:]
    @ObservationIgnored private var breath: Float = 0
    @ObservationIgnored private var glowTask: Task<Void, Never>?

    private func startGlowLoop() {
        glowTask?.cancel()
        glowTask = Task { [weak self] in
            var t: Double = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(80))
                guard let self else { return }
                if self.selected != nil { continue }       // وقت الإبراز ما نلمس الألوان
                t += 0.08
                self.breath = Float(0.5 + 0.5 * sin(t * 2.2))   // نفَس هادي (حوالي ٣ ثواني)
                self.refreshGlow()
            }
        }
    }

    private func refreshGlow() {
        guard selected == nil else { return }
        for part in parts {
            let level: Float = discovered.contains(part) ? 0 : 0.22 + 0.22 * breath
            model?.entities(of: part).forEach { setGlow(level, on: $0) }
        }
    }

    private func setAllGlow(_ level: Float) {
        for part in parts { model?.entities(of: part).forEach { setGlow(level, on: $0) } }
    }

    private func setGlow(_ level: Float, on entity: Entity) {
        if var comp = entity.components[ModelComponent.self] {
            let key = ObjectIdentifier(entity)
            if originalMaterials[key] == nil { originalMaterials[key] = comp.materials }
            let originals = originalMaterials[key] ?? comp.materials
            if level <= 0.01 {
                comp.materials = originals
            } else {
                let amber = UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1)
                comp.materials = originals.map { mat -> any RealityKit.Material in
                    if var pbr = mat as? PhysicallyBasedMaterial {
                        pbr.emissiveColor = .init(color: amber)
                        pbr.emissiveIntensity = level
                        return pbr
                    }
                    if let simple = mat as? SimpleMaterial {            // الكروموسومات
                        var pbr = PhysicallyBasedMaterial()
                        pbr.baseColor = .init(tint: simple.color.tint)
                        pbr.roughness = 0.5
                        pbr.emissiveColor = .init(color: amber)
                        pbr.emissiveIntensity = level
                        return pbr
                    }
                    return mat
                }
            }
            entity.components.set(comp)
        }
        for child in entity.children { setGlow(level, on: child) }
    }

    // MARK: Vacuole

    /// الفجوة في المجسّم صغيرة ومدفونة تحت سطح السيتوبلازم، فما تبان ولا يبان ضوها.
    /// نكبّرها شوي ونطلّعها فوق السطح بنفس مكانها (يمين النواة)، ونحرّك منطقة لمسها معها.
    private static func liftVacuole(in model: CellModel3D) {
        let root = model.root
        guard let vacuole = model.entities(of: .vacuole).first,
              let original = model.bounds(of: .vacuole),
              let cytoplasm = model.bounds(of: .cytoplasm),
              let membrane = model.bounds(of: .plasmaMembrane) else { return }

        // اتجاه "فوق" = أنحف محور في السيتوبلازم، من جهة الوجه المقطوع (عكس قاع الغشاء)
        let e = cytoplasm.extents
        let axis = e.x < e.y ? (e.x < e.z ? 0 : 2) : (e.y < e.z ? 1 : 2)
        let side: Float = cytoplasm.center[axis] >= membrane.center[axis] ? 1 : -1

        vacuole.scale *= 1.8
        let grown = vacuole.visualBounds(relativeTo: root)
        let surface = side > 0 ? cytoplasm.max[axis] : cytoplasm.min[axis]
        var target = original.center
        target[axis] = surface + side * grown.extents[axis] * 0.3   // أغلبها فوق السطح
        let delta = target - grown.center
        vacuole.setPosition(vacuole.position(relativeTo: root) + delta, relativeTo: root)

        if let hit = root.children.first(where: { $0.name == CellModel3D.tapPrefix + "\(CellPart.vacuole)" }) {
            hit.position = target
            hit.components.set(CollisionComponent(shapes: [.generateBox(size: max(grown.extents, SIMD3(repeating: 0.6)))]))
        }
    }
}
