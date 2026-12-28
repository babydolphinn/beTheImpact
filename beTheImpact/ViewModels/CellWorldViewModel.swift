//
//  CellWorldViewModel.swift
//  ViewModel — 04a صفحة الدرس (البيئة): المرج ثلاثي الأبعاد
//

import Observation
import RealityKit
import CoreGraphics
import ImageIO
import Foundation
import UIKit

@Observable
@MainActor
final class CellWorldViewModel {
    enum LoadState: Equatable { case loading, ready, failed(String) }

    /// الأشياء اللي يكتشفها الطالب في المشهد (كروت "اكتشف")
    enum Discovery: Hashable, CaseIterable {
        case animalCell, plantCell

        var title: String {
            switch self {
            case .animalCell: "الخلية الحيوانية"
            case .plantCell:  "الخلية نباتية"
            }
        }
        var icon: String {
            switch self {
            case .animalCell: "pawprint.fill"
            case .plantCell:  "leaf.fill"
            }
        }
    }

    let lesson: Lesson
    private(set) var state: LoadState = .loading
    private(set) var discovered: Set<Discovery> = []
    private(set) var hasExplored = false            // يخفي تلميح السحب بعد أول سحبة

    // MARK: Camera (تدور حول المشهد)

    private(set) var yaw: Float = 2.89               // الزاوية اللي اختارتها بسنت: البقرة قدّام، البركة والقرية والجبال ورا
    private(set) var pitch: Float = 0.1              // قريب من مستوى العين — يحس الطالب إنه واقف في المرج
    private(set) var distance: Float = 12.16
    let target = SIMD3<Float>(1.5, 0.8, -0.5)        // بين البركة والأبقار

    private var yawAtDragStart: Float?
    private var pitchAtDragStart: Float?
    private var distanceAtPinchStart: Float?

    // MARK: Scene

    private(set) var world: Entity?
    let camera = PerspectiveCamera()
    /// تجي بعد المشهد بشوي (من التحميل المسبق)
    var skyDome: Entity? { CellWorldAssets.shared.skyDome }
    private var highlight: CowHighlight?

    /// البقرة اللي عليها التوهج (وحدة بس)
    static let questCowName = "Cow_1"
    static let tapTargetPrefix = "CowTap:"

    // MARK: Zoom + transition
    private(set) var isZooming = false             // يوقف السحب واللمس أثناء الزوم
    private(set) var isShowingVideo = false
    private var zoomTask: Task<Void, Never>?

    private let progress: LessonProgress

    init(lesson: Lesson, progress: LessonProgress = .shared) {
        self.lesson = lesson
        self.progress = progress
        // اكتشف البقرة قبل؟ نرجّعه لنفس المكان (الكرت مكتشف وزر "التالي" ظاهر)
        discovered = Set(progress.found(in: lesson, .world).compactMap { name in
            Discovery.allCases.first { "\($0)" == name }
        })
        if !discovered.isEmpty { hasExplored = true }
        camera.camera.fieldOfViewInDegrees = 50
        camera.camera.far = 1500
        updateCamera()
    }

    var title: String { lesson.title }
    var canContinue: Bool { discovered.contains(.animalCell) }

    // MARK: Loading

    /// المشهد غالبًا جاهز (بدأ تحميله من الخريطة) — هنا بس ننتظره لو ما خلص
    func load() async {
        guard world == nil else { return }
        let assets = CellWorldAssets.shared
        do {
            try await assets.load()
            guard let scene = assets.world else { return }

            // منطقة لمس على كل بقرة (المشهد يُعاد استخدامه، فنشيل القديم أول)
            for old in scene.children.filter({ $0.name.hasPrefix(Self.tapTargetPrefix) }) {
                old.removeFromParent()
            }
            let cows = Self.findCows(in: scene)
            for cow in cows {
                Self.makeTapTarget(around: cow, in: scene)
            }
            print("🐄 عدد الأبقار اللي تنضغط: \(cows.count)")

            clearView(in: scene)
            world = scene
            state = .ready
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// يشيل الأشجار/الشجيرات اللي قدّام الكاميرا بالضبط، عشان المشهد الأول يطلع نظيف
    private func clearView(in scene: Entity) {
        let offset = SIMD3<Float>(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
        let eye = target + offset
        let blockers = ["IP_fir", "IP_pine", "IP_dead_tree", "IP_shrub", "IP_tree_stump"]
        for group in scene.children where blockers.contains(where: { group.name.hasPrefix($0) }) {
            for tree in group.children {
                let p = tree.position(relativeTo: scene)
                let flat = SIMD2(p.x - eye.x, p.z - eye.z)
                // قريب من الكاميرا، أو واقف بين الكاميرا والهدف
                let toTarget = SIMD2(target.x - eye.x, target.z - eye.z)
                let along = simd_dot(flat, simd_normalize(toTarget))
                let side = abs(flat.x * simd_normalize(toTarget).y - flat.y * simd_normalize(toTarget).x)
                if simd_length(flat) < 4.5 || (along > 0 && along < simd_length(toTarget) * 0.6 && side < 2.2) {
                    tree.isEnabled = false
                }
            }
        }
    }

    // MARK: Gestures

    func drag(by translation: CGSize) {
        guard !isZooming else { return }
        if yawAtDragStart == nil { yawAtDragStart = yaw; pitchAtDragStart = pitch }
        hasExplored = true
        yaw = (yawAtDragStart ?? yaw) - Float(translation.width) * 0.006
        pitch = min(max((pitchAtDragStart ?? pitch) + Float(translation.height) * 0.004, 0.1), 1.2)
        updateCamera()
    }

    func endDrag() { yawAtDragStart = nil; pitchAtDragStart = nil }

    func pinch(by magnification: CGFloat) {
        guard !isZooming else { return }
        if distanceAtPinchStart == nil { distanceAtPinchStart = distance }
        distance = min(max((distanceAtPinchStart ?? distance) / Float(magnification), 7), 40)
        updateCamera()
    }

    func endPinch() { distanceAtPinchStart = nil }

    /// يحسب مكان الكاميرا على كرة حول نقطة الهدف
    private func updateCamera() {
        let offset = SIMD3<Float>(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
        camera.look(at: target, from: target + offset, relativeTo: nil)
    }

    // MARK: Actions

    /// الطالب لمس أي بقرة
    func tapped(_ entity: Entity) {
        var node: Entity? = entity
        while let current = node {
            if current.name.hasPrefix(Self.tapTargetPrefix) {
                zoom(toCowNamed: String(current.name.dropFirst(Self.tapTargetPrefix.count)))
                return
            }
            node = current.parent
        }
    }

    /// يقرّب الكاميرا من البقرة وبعدها يشغّل المقطع
    func zoom(toCowNamed name: String) {
        guard !isZooming, let world, let cow = world.findEntity(named: name) else { return }
        isZooming = true
        hasExplored = true

        let bounds = cow.visualBounds(relativeTo: nil)
        let closeDistance = simd_length(bounds.extents) * 0.1    // أصغر = أقرب
        let closePitch: Float = 0.2
        let offset = SIMD3<Float>(sin(yaw) * cos(closePitch), sin(closePitch),
                                  cos(yaw) * cos(closePitch)) * closeDistance
        let goal = Entity()
        goal.look(at: bounds.center, from: bounds.center + offset, relativeTo: nil)
        camera.move(to: goal.transform, relativeTo: nil, duration: 1.8, timingFunction: .easeIn)

        zoomTask = Task {
            try? await Task.sleep(for: .seconds(1.67))
            guard !Task.isCancelled else { return }
            isShowingVideo = true
        }
    }

    /// خلص المقطع (أو تخطّاه الطالب)
    func finishTransition(router: AppRouter) {
        guard isShowingVideo else { return }
        isShowingVideo = false
        discover(.animalCell)
        continueLesson(router: router)
    }

    /// يرجّع الكاميرا لمكانها لما نطلع من الشاشة أو نرجع لها
    func resetZoom() {
        zoomTask?.cancel()
        camera.stopAllAnimations()
        isZooming = false
        isShowingVideo = false
        updateCamera()
    }

    func discover(_ item: Discovery) {
        guard !discovered.contains(item) else { return }
        discovered.insert(item)
        progress.saveFound(Set(discovered.map { "\($0)" }), in: lesson, .world)
        if item == .animalCell {
            highlight?.stop()                     // الوهج يطفى والبقرة ترجع تاكل مع الباقي
            highlight = nil
        }
    }

    /// يشغّل حركة المشهد — ينادى من الـ View أول ما ينضاف المشهد للشاشة
    func sceneDidAppear() {
        guard let world else { return }
        CellWorldNature.startMotion(in: world, except: Self.questCowName)
        if let cow = world.findEntity(named: Self.questCowName), !discovered.contains(.animalCell) {
            highlight = CowHighlight(cow: cow)
            highlight?.start()
        }
    }

    /// "ابدأ من جديد": البقرة ترجع تلمع
    func restart() {
        progress.clearFound(in: lesson, .world)
        discovered = []
        hasExplored = false
        resetZoom()
        if let world, let cow = world.findEntity(named: Self.questCowName), highlight == nil {
            highlight = CowHighlight(cow: cow)
            highlight?.start()
        }
    }

    /// "الخلية الحيوانية" أو "التالي" → 05 استكشاف الخلية (3D)
    func continueLesson(router: AppRouter) {
        router.push(.cellExplore(lesson))
    }

    // MARK: Builders

    /// يدور على الأبقار في كل مستويات المشهد (مو بس أول مستوى)
    private static func findCows(in entity: Entity) -> [Entity] {
        if entity.name.hasPrefix("Cow_") { return [entity] }
        return entity.children.flatMap { findCows(in: $0) }
    }

    /// منطقة لمس كبيرة على البقرة (أسهل للطالب)
    private static func makeTapTarget(around cow: Entity, in world: Entity) {
        let bounds = cow.visualBounds(relativeTo: world)
        let hit = Entity()
        hit.name = tapTargetPrefix + cow.name
        world.addChild(hit)
        hit.setPosition(bounds.center, relativeTo: world)
        hit.components.set(CollisionComponent(shapes: [.generateBox(size: bounds.extents * 1.2)]))
        hit.components.set(InputTargetComponent())
    }
}
