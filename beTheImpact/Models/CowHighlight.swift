//
//  CowHighlight.swift
//  يميّز البقرة المطلوبة بصريًا (مهم للطالب الأصم): جسمها يتوهج بنبض دافي،
//  وكل كم ثانية تنط نطّة صغيرة وتلف راسها — والأبقار الثانية تكمّل أكلها.
//

import RealityKit
import UIKit

@MainActor
final class CowHighlight {
    private let cow: Entity
    private var originals: [(Entity, [any Material])] = []
    private var pulseTask: Task<Void, Never>?
    private let rest: Transform

    init(cow: Entity) {
        self.cow = cow
        self.rest = cow.transform
    }

    func start() {
        saveMaterials(cow)
        hop()
        // نبض التوهج: يطلع وينزل بنعومة (~1.6 ثانية للنبضة)
        pulseTask = Task { [weak self] in
            var t: Double = 0
            while !Task.isCancelled {
                let glow = Float((sin(t * 2 * .pi / 2.6) + 1) / 2)     // 0 → 1 → 0
                self?.applyGlow(glow)
                // تحديث المواد مكلف — النبض بطيء فيكفي ٨ مرات بالثانية
                try? await Task.sleep(for: .milliseconds(120))
                t += 0.12
            }
        }
    }

    func stop() {
        pulseTask?.cancel()
        pulseTask = nil
        for (entity, materials) in originals {
            entity.components[ModelComponent.self]?.materials = materials
        }
        cow.stopAllAnimations()
        cow.transform = rest
        CellWorldNature.eat(cow, pause: 1.0)       // ترجع تاكل مع الباقي
    }

    // MARK: Glow

    private func saveMaterials(_ entity: Entity) {
        if let model = entity.components[ModelComponent.self] {
            originals.append((entity, model.materials))
        }
        entity.children.forEach(saveMaterials)
    }

    private func applyGlow(_ amount: Float) {
        // لون هادئ (أزرق سماوي ناعم) بدل الأصفر، وشدة خفيفة
        let soft = UIColor(red: 0.55, green: 0.78, blue: 1.0, alpha: 1)
        for (entity, materials) in originals {
            entity.components[ModelComponent.self]?.materials = materials.map { material in
                guard var pbr = material as? PhysicallyBasedMaterial else { return material }
                pbr.emissiveColor = .init(color: soft)
                pbr.emissiveIntensity = 0.05 + amount * 0.3
                return pbr
            }
        }
    }

    // MARK: Hop

    /// نطّة صغيرة + لفّة راس، تتكرر — حركة مختلفة عن باقي الأبقار فتلفت النظر
    private func hop() {
        // بدون نط: ميلان بطيء وناعم فقط (يمين ثم يسار) مع راحة طويلة
        var turned = rest
        turned.rotation = rest.rotation * simd_quatf(angle: 0.2, axis: [0, 1, 0])

        func step(_ a: Transform, _ b: Transform, _ d: Double, _ timing: AnimationTimingFunction = .easeInOut) -> AnimationResource? {
            try? AnimationResource.generate(with: FromToByAnimation<Transform>(
                from: a, to: b, duration: d, timing: timing, bindTarget: .transform))
        }
        let parts = [step(rest, turned, 1.4), step(turned, turned, 0.8),
                     step(turned, rest, 1.4), step(rest, rest, 2.5)].compactMap { $0 }
        if let cycle = try? AnimationResource.sequence(with: parts) {
            cow.playAnimation(cycle.repeat())
        }
    }
}
