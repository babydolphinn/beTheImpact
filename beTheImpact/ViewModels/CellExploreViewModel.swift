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

    @ObservationIgnored private let progress: LessonProgress

    init(lesson: Lesson, progress: LessonProgress = .shared) {
        self.lesson = lesson
        self.progress = progress
        // الأجزاء اللي اكتشفها قبل تبقى مكتشفة
        discovered = Set(progress.found(in: lesson, .explore).compactMap { name in
            CellPart.allCases.first { "\($0)" == name }
        })
        camera.camera.fieldOfViewInDegrees = 50
        camera.camera.far = 1500                     // القبة نصف قطرها ٦٠٠
        camera.transform = Self.transform(for: orbit)
    }

    // MARK: Text

    /// الشريط العلوي: اسم الجزء لما يفتحه، وإلا "الخلية الحيوانية"
    /// العنوان ثابت — اسم الجزء يطلع تحت في ورقة المترجم
    var title: String { "أجزاء الخلية" }
    var counter: String { "\(discovered.count.arabicDigits)/\(parts.count.arabicDigits)" }
    var isComplete: Bool { discovered.count == parts.count }

    // MARK: Loading

    func load() async {
        guard model == nil else { return }
        do {
            let loaded = try await CellModel3D.load()
            loaded.liftVacuole()                     // الفجوة كانت مدفونة تحت السيتوبلازم
            model = loaded
            state = .ready
            lastDiscovery = .now
            await makeHintRing()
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
        clearHint()
        selected = part
        if discovered.insert(part).inserted {
            progress.saveFound(Set(discovered.map { "\($0)" }), in: lesson, .explore)
        }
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
        lastDiscovery = .now                          // نعطيه وقت يدوّر بنفسه قبل التلميح
        refreshGlow()
    }

    /// "ابدأ من جديد": كل الأجزاء ترجع تضوي
    func restart() {
        progress.clearFound(in: lesson, .explore)
        if selected != nil { closePart() }
        discovered = []
        lastDiscovery = .now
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
                self.pulse = Float(0.5 + 0.5 * sin(t * 4.5))    // نبض أسرع للجزء اللي نلمّح له
                self.updateHint()
                self.refreshGlow()
            }
        }
    }

    private func refreshGlow() {
        guard selected == nil else { return }
        for part in parts {
            let level: Float
            if discovered.contains(part) { level = 0 }
            else if part == hintPart { level = 0.7 + 0.9 * pulse }      // تلميح: يضوي أقوى
            else { level = 0.22 + 0.22 * breath }
            model?.entities(of: part).forEach { setGlow(level, on: $0) }
        }
    }

    // MARK: Hint — لو تأخر الطالب، جزء واحد يضوي أقوى وتطلع حوله هالة نور (بدون كلمة "اضغط")

    /// كم ثانية بدون اكتشاف جديد قبل ما نلمّح
    private static let hintDelay: TimeInterval = 7
    /// نبدأ بالأجزاء الصغيرة اللي صعب يلقاها
    private static let hintOrder: [CellPart] = [.chromosomes, .vacuole, .mitochondria, .nucleus, .cytoplasm, .plasmaMembrane]

    @ObservationIgnored private var lastDiscovery: Date = .now
    @ObservationIgnored private var pulse: Float = 0
    @ObservationIgnored private(set) var hintPart: CellPart?
    @ObservationIgnored private var hintRing: ModelEntity?

    private func updateHint() {
        let waited = Date.now.timeIntervalSince(lastDiscovery) > Self.hintDelay
        let next = waited ? Self.hintOrder.first { !discovered.contains($0) } : nil
        if next != hintPart {
            hintPart = next
            placeRing(on: next)
        }
        guard let ring = hintRing, ring.isEnabled else { return }
        let grow = 1 + 0.14 * pulse
        ring.scale = SIMD3(ringBaseScale * grow, 1, ringBaseScale * grow)
        ring.components.set(OpacityComponent(opacity: 0.45 + 0.55 * pulse))
    }

    private func clearHint() {
        hintPart = nil
        hintRing?.isEnabled = false
    }

    @ObservationIgnored private var ringBaseScale: Float = 1

    /// الهالة على الأجزاء الصغيرة بس — السيتوبلازم والغشاء كبار، يكفيهم الضوء
    private func placeRing(on part: CellPart?) {
        guard let ring = hintRing else { return }
        guard let part, part != .cytoplasm, part != .plasmaMembrane,
              let box = model?.focusBounds(of: part) else {
            ring.isEnabled = false
            return
        }
        ringBaseScale = min(max(max(box.extents.x, box.extents.z) * 1.6, 0.7), 2.4)
        ring.position = [box.center.x, box.max.y + 0.04, box.center.z]
        ring.isEnabled = true
    }

    private func makeHintRing() async {
        guard let model, hintRing == nil,
              let image = Self.drawHalo().cgImage,
              let texture = try? await TextureResource(image: image, withName: "HintHalo",
                                                       options: .init(semantic: .color)) else { return }
        var material = UnlitMaterial()
        material.color = .init(tint: .white, texture: .init(texture))
        material.blending = .transparent(opacity: .init(floatLiteral: 1.0))
        let ring = ModelEntity(mesh: .generatePlane(width: 1, depth: 1), materials: [material])
        ring.name = "HintHalo"
        ring.isEnabled = false
        model.root.addChild(ring)
        hintRing = ring
    }

    /// حلقة نور كهرماني ناعمة (نفس لون التوهج)
    private static func drawHalo() -> UIImage {
        let size: CGFloat = 256
        return UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { ctx in
            let c = ctx.cgContext
            let center = CGPoint(x: size / 2, y: size / 2)
            let colors = [UIColor(red: 0.98, green: 0.78, blue: 0.30, alpha: 0).cgColor,
                          UIColor(red: 0.98, green: 0.72, blue: 0.20, alpha: 0.95).cgColor,
                          UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 0).cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.55, 0.78, 1.0]) {
                c.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                                     endCenter: center, endRadius: size / 2, options: [])
            }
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
}
