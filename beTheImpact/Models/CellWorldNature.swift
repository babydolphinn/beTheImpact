//
//  CellWorldNature.swift
//  يخلي المشهد "حي": أرض أخضر، ورد وصخور زيادة، شمس، وحركة للعشب والأبقار.
//  كله بنسخ (clone) من مجسمات موجودة أصلًا — تشارك نفس الـ mesh، فما يثقل المشهد.
//

import RealityKit
import UIKit

enum CellWorldNature {

    /// منطقة البركة (عشان ما نحط ورد أو صخور داخل الموية)
    private static let pondCenter = SIMD2<Float>(-1.5, 3)
    private static let pondRadius = SIMD2<Float>(8, 5.5)

    @MainActor
    static func enliven(_ world: Entity) {
        var rng = SeededRandom(seed: 20)
        thinFoliage(in: world)
        greenGround(in: world)
        addSun(to: world)
        let height = heightSampler(world: world)
        let cows = world.children.filter { $0.name.hasPrefix("Cow_") }
        let cowSpots = cows.map { SIMD2($0.position(relativeTo: world).x, $0.position(relativeTo: world).z) }

        scatter(templates: templates(in: world, prefixes: ["IP_flower_gazania_", "IP_dandelion_01_"]),
                count: 60, scale: 0.85...1.35, in: world, height: height, avoid: cowSpots, rng: &rng, sway: true)
        scatter(templates: templates(in: world, prefixes: ["IP_rock_moss_set_01_rock", "IP_rock_moss_set_02_rock", "IP_stone_01"]),
                count: 12, scale: 0.7...1.3, in: world, height: height, avoid: cowSpots, rng: &rng, sway: false)
    }

    /// يشغّل كل الحركة — لازم ينادى بعد ما ينضاف المشهد للشاشة
    /// (RealityKit ما يشغّل الأنيميشن على مجسمات مو موجودة في مشهد)
    @MainActor
    static func startMotion(in world: Entity, except highlighted: String? = nil) {
        world.stopAllAnimations(recursive: true)
        var rng = SeededRandom(seed: 7)

        // أنيميشن ملف الـ USDZ (تمايل الأشجار والشجيرات)
        func playFileAnimations(_ entity: Entity) {
            for animation in entity.availableAnimations { entity.playAnimation(animation.repeat()) }
            entity.children.forEach(playFileAnimations)
        }
        playFileAnimations(world)

        // العشب والورد يتمايلون بهدوء
        // (نحدّد العدد: مئات الأنيميشن المتزامنة تثقل المشهد وتغرق السجل بأخطاء)
        let swaying = world.children.filter {
            $0.name.hasPrefix("IP_grass_medium_02_inst") || $0.name.hasPrefix("Scatter_flower")
        }
        for clump in swaying.prefix(40) {
            sway(clump, angle: 0.07, duration: Double.random(in: 2.2...3.6, using: &rng))
        }
        // الأبقار تاكل من العشب: تنزل راسها، تمضغ، وترفع — كل بقرة بتوقيت مختلف
        for cow in world.children where cow.name.hasPrefix("Cow_") && cow.name != highlighted {
            eat(cow, pause: Double.random(in: 1.5...4.0, using: &rng))
        }
    }

    /// يخفف الغطاء النباتي الكثيف (آلاف المجسمات) — ما يأثر على محتوى الدرس (الأبقار والبركة والجبال)
    @MainActor
    private static func thinFoliage(in world: Entity) {
        var grassIndex = 0
        for child in Array(world.children) {
            if child.name.hasPrefix("IP_fern_02_inst") || child.name.hasPrefix("IP_moss_01_inst") {
                child.removeFromParent()                       // سراخس وطحلب: تفاصيل صغيرة جدًا
            } else if child.name.hasPrefix("IP_grass_medium_02_inst") {
                grassIndex += 1
                if grassIndex % 3 != 0 { child.removeFromParent() }   // نبقي ثلث العشب بس
            }
        }
    }

    // MARK: Ground & light

    /// يخلي الأرض أخضر وحيوي بدل الرمادي
    @MainActor
    private static func greenGround(in world: Entity) {
        guard let ground = world.findEntity(named: "Ground") else { return }
        visit(ground) { entity in
            guard var model = entity.components[ModelComponent.self] else { return }
            model.materials = model.materials.map { material in
                guard var pbr = material as? PhysicallyBasedMaterial else { return material }
                pbr.baseColor.tint = UIColor(red: 0.62, green: 0.92, blue: 0.42, alpha: 1)
                pbr.roughness = .init(floatLiteral: 0.95)
                return pbr
            }
            entity.components.set(model)
        }
    }

    /// شمس دافية بظلال — تعطي المشهد عمق ولون
    @MainActor
    private static func addSun(to world: Entity) {
        let sun = DirectionalLight()
        sun.light.color = UIColor(red: 1, green: 0.95, blue: 0.85, alpha: 1)
        sun.light.intensity = 3200
        // بدون ظلال: ظلال المشهد الكبير ثقيلة جدًا على الجوال
        sun.look(at: .zero, from: [-12, 18, 10], relativeTo: nil)
        world.addChild(sun)
    }

    // MARK: Scatter

    /// يجمع نماذج (ورد/صخور) موجودة في المشهد عشان ننسخها
    @MainActor
    private static func templates(in world: Entity, prefixes: [String]) -> [Entity] {
        var found: [Entity] = []
        for group in world.children {
            for child in group.children where prefixes.contains(where: { child.name.hasPrefix($0) })
                && !child.name.contains("_inst") {
                found.append(child)
                if found.count > 24 { return found }
            }
        }
        return found
    }

    @MainActor
    private static func scatter(templates: [Entity], count: Int, scale: ClosedRange<Float>, in world: Entity,
                                height: (Float, Float) -> Float, avoid: [SIMD2<Float>],
                                rng: inout SeededRandom, sway shouldSway: Bool) {
        guard !templates.isEmpty else { return }
        var placed = 0, tries = 0
        while placed < count && tries < count * 6 {
            tries += 1
            let p = SIMD2<Float>(Float.random(in: -15...17, using: &rng), Float.random(in: -14...11, using: &rng))
            let d = (p - pondCenter) / pondRadius
            if simd_length_squared(d) < 1.15 { continue }                     // مو داخل البركة
            if avoid.contains(where: { simd_distance($0, p) < 1.4 }) { continue } // مو فوق الأبقار

            let template = templates[Int.random(in: 0..<templates.count, using: &rng)]
            let baseScale = template.scale(relativeTo: world)
            let baseRotation = template.orientation(relativeTo: world)
            let copy = template.clone(recursive: true)       // يشارك نفس الـ mesh
            world.addChild(copy)
            copy.setScale(baseScale * Float.random(in: scale, using: &rng), relativeTo: world)
            copy.setOrientation(simd_quatf(angle: .random(in: 0...(2 * .pi), using: &rng), axis: [0, 1, 0]) * baseRotation,
                                relativeTo: world)
            copy.setPosition([p.x, height(p.x, p.y), p.y], relativeTo: world)
            copy.name = shouldSway ? "Scatter_flower_\(placed)" : "Scatter_rock_\(placed)"
            placed += 1
        }
    }

    // MARK: Motion

    /// تمايل خفيف من الجذر (نسيم)
    @MainActor
    private static func sway(_ entity: Entity, angle: Float, duration: Double) {
        let from = entity.transform
        var to = from
        to.rotation = from.rotation * simd_quatf(angle: angle, axis: simd_normalize([1, 0, 0.4]))
        play(from: from, to: to, duration: duration, on: entity)
    }

    /// البقرة تاكل: تميل لقدّام من عند رجولها الأمامية (فينزل راسها للعشب)،
    /// تهز راسها شوي كأنها تمضغ، بعدين ترفع — وتعيد.
    @MainActor
    static func eat(_ cow: Entity, pause: Double) {
        let up = cow.transform
        // نعرف وين "فوق" داخل إحداثيات البقرة (Blender يحفظها Z-up، و RealityKit Y-up)
        let localUp = cow.orientation(relativeTo: nil).inverse.act([0, 1, 0])
        let headDirection: SIMD3<Float> = abs(localUp.z) > 0.7 ? [0, -1, 0] : [0, 0, 1]
        // نقطة الدوران تنحسب من حجم البقرة الفعلي: عند الرجول الأمامية (قدّام + تحت)
        let bounds = cow.visualBounds(relativeTo: cow)
        let ext = bounds.extents * up.scale
        let halfLength = simd_dot(simd_abs(headDirection), ext) / 2
        let halfHeight = simd_dot(simd_abs(localUp), ext) / 2
        let pivotLocal = bounds.center * up.scale + headDirection * (halfLength * 0.6) - localUp * halfHeight
        let pivot = up.translation + up.rotation.act(pivotLocal)
        // محور الدوران: أفقي، عمودي على اتجاه الراس (بإحداثيات الأب)
        let forward = up.rotation.act(headDirection)
        let upward = up.rotation.act(localUp)
        let axis = simd_normalize(simd_cross(upward, forward))
        func tilted(_ angle: Float) -> Transform {
            let q = simd_quatf(angle: angle, axis: axis)    // زاوية موجبة = الراس ينزل
            var t = up
            t.rotation = q * up.rotation
            t.translation = pivot + q.act(up.translation - pivot)
            return t
        }
        let down = tilted(0.3), chew = tilted(0.24)
        func step(_ a: Transform, _ b: Transform, _ d: Double) -> AnimationResource? {
            try? AnimationResource.generate(with: FromToByAnimation<Transform>(
                from: a, to: b, duration: d, timing: .easeInOut, bindTarget: .transform))
        }
        let parts = [step(up, up, pause),            // واقفة تطالع
                     step(up, down, 1.1),            // تنزل للعشب
                     step(down, chew, 0.35), step(chew, down, 0.35),
                     step(down, chew, 0.35), step(chew, down, 0.35),   // تمضغ
                     step(down, up, 1.0)].compactMap { $0 }           // ترفع راسها
        if let cycle = try? AnimationResource.sequence(with: parts) {
            cow.playAnimation(cycle.repeat())
        }
    }

    @MainActor
    private static func play(from: Transform, to: Transform, duration: Double, on entity: Entity) {
        let animation = FromToByAnimation<Transform>(from: from, to: to, duration: duration,
                                                     timing: .easeInOut, bindTarget: .transform,
                                                     repeatMode: .autoReverse)
        if let resource = try? AnimationResource.generate(with: animation) {
            entity.playAnimation(resource)
        }
    }

    // MARK: Helpers

    @MainActor
    private static func visit(_ entity: Entity, _ body: (Entity) -> Void) {
        body(entity)
        entity.children.forEach { visit($0, body) }
    }

    /// خريطة ارتفاعات بسيطة من نقاط الأرض — عشان الورد يقعد على الأرض بالضبط
    @MainActor
    private static func heightSampler(world: Entity) -> (Float, Float) -> Float {
        var cells: [SIMD2<Int32>: Float] = [:]
        if let ground = world.findEntity(named: "Ground") {
            visit(ground) { entity in
                guard let mesh = entity.components[ModelComponent.self]?.mesh else { return }
                // المصفوفة تنحسب مرة وحدة لكل مجسم (بدل convert لكل نقطة — كان بطيء جدًا)
                let matrix = entity.transformMatrix(relativeTo: world)
                for model in mesh.contents.models {
                    for part in model.parts {
                        // نقرأ كل ٤ نقاط بس — دقة كافية للورد وأسرع بكثير
                        for p in part.positions.enumerated().lazy.filter({ $0.offset % 4 == 0 }).map(\.element) {
                            let h = matrix * SIMD4<Float>(p.x, p.y, p.z, 1)
                            let w = SIMD3<Float>(h.x, h.y, h.z)
                            let key = SIMD2<Int32>(Int32((w.x).rounded()), Int32((w.z).rounded()))
                            cells[key] = max(cells[key] ?? -.infinity, w.y)
                        }
                    }
                }
            }
        }
        return { x, z in
            let key = SIMD2<Int32>(Int32(x.rounded()), Int32(z.rounded()))
            if let y = cells[key] { return y }
            for dx in -1...1 { for dz in -1...1 {
                if let y = cells[key &+ SIMD2(Int32(dx), Int32(dz))] { return y }
            } }
            return 0
        }
    }
}

/// رقم عشوائي ثابت — نفس توزيع الورد كل مرة
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &* 6364136223846793005 &+ 1 }
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}
