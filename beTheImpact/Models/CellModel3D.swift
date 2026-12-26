//
//  CellModel3D.swift
//  Model — الخلية الحيوانية ثلاثية الأبعاد (cell.usdz) مقسّمة لأجزاء الكتاب (الشكل ٣)
//

import RealityKit
import UIKit

@MainActor
final class CellModel3D {
    /// الجذر اللي ينضاف للمشهد
    let root = Entity()

    /// الكيانات اللي تكوّن كل جزء (للتمييز والتقريب)
    private var parts: [CellPart: [Entity]] = [:]
    /// أجزاء موجودة في المجسّم لكن مو من أجزاء الدرس (شبكة إندوبلازمية، جولجي، رايبوسومات…)
    private var others: [Entity] = []

    /// أسماء العناصر داخل cell.usdz
    private static let nodeNames: [CellPart: [String]] = [
        .nucleus:        ["Icosphere", "Icosphere_002", "Roundcube", "Roundcube_001"],
        .mitochondria:   ["Sphere_002", "Sphere_005"],
        .cytoplasm:      ["Sphere_001"],
        .vacuole:        ["Vacuole"],
        .plasmaMembrane: ["Sphere"]
    ]
    private static let otherNames = ["Roundcube_000_0", "BezierCurve", "BezierCurve_002"]
    static let tapPrefix = "PartTap:"

    // MARK: Loading

    static func load() async throws -> CellModel3D {
        let model = try await Entity(named: "cell", in: .main)
        return CellModel3D(model: model)
    }

    private init(model: Entity) {
        root.addChild(model)

        for (part, names) in Self.nodeNames {
            parts[part] = names.compactMap { model.findEntity(named: $0) }
        }
        others = Self.otherNames.compactMap { model.findEntity(named: $0) }
        groupRibosomes(in: model)
        addChromosomes()
        addLights()
        addTapTargets()
    }

    /// مئات الرايبوسومات الصغيرة ← كيان واحد نتحكم في شفافيته مرة وحدة
    private func groupRibosomes(in model: Entity) {
        func collect(_ entity: Entity) -> [Entity] {
            if entity.name.hasPrefix("Ribosome_") { return [entity] }
            return entity.children.flatMap { collect($0) }
        }
        let holder = Entity()
        root.addChild(holder)
        for ribosome in collect(model) {
            ribosome.setParent(holder, preservingWorldTransform: true)
        }
        others.append(holder)
    }

    /// المجسّم ما فيه كروموسومات — نضيفها داخل النواة مثل الكتاب وتصميم Sketch (05)
    private func addChromosomes() {
        guard let nucleus = parts[.nucleus]?.first else { return }
        let center = nucleus.visualBounds(relativeTo: root).center
        let purple = UIColor(red: 0.30, green: 0.18, blue: 0.62, alpha: 1)
        let material = SimpleMaterial(color: purple, roughness: 0.5, isMetallic: false)
        let arm = MeshResource.generateBox(size: [0.075, 0.075, 0.30], cornerRadius: 0.0375)

        // على سطح النواة المقطوع (نصفها القريب من الطالب، ارتفاعه 0.14)
        let spots: [(offset: SIMD3<Float>, angle: Float)] = [
            ([-0.40, 0.18, 0.24], 0.3), ([0.38, 0.18, 0.26], -0.4), ([-0.02, 0.18, 0.48], 0.1)
        ]
        let holder = Entity()
        root.addChild(holder)
        for spot in spots {
            let chromosome = Entity()
            chromosome.position = center + spot.offset
            chromosome.orientation = simd_quatf(angle: spot.angle, axis: [0, 1, 0])
            for side: Float in [-1, 1] {
                let leg = ModelEntity(mesh: arm, materials: [material])
                leg.orientation = simd_quatf(angle: side * 0.45, axis: [0, 1, 0])
                chromosome.addChild(leg)
            }
            holder.addChild(chromosome)
        }
        parts[.chromosomes] = [holder]
    }

    private func addLights() {
        for (position, intensity) in [(SIMD3<Float>(-4, 9, 5), Float(2600)), (SIMD3<Float>(5, 5, 2), Float(1200))] {
            let light = DirectionalLight()
            light.light.intensity = intensity
            light.look(at: .zero, from: position, relativeTo: nil)
            root.addChild(light)
        }
    }

    // MARK: Tap targets

    /// مناطق لمس بسيطة وأكبر من الجزء نفسه (أسهل للطالب).
    /// السيتوبلازم والغشاء تحت الباقي، فالأجزاء الصغيرة تنلمس أول.
    private func addTapTargets() {
        func add(_ part: CellPart, center: SIMD3<Float>, size: SIMD3<Float>) {
            let hit = Entity()
            hit.name = Self.tapPrefix + "\(part)"
            hit.position = center
            hit.components.set(CollisionComponent(shapes: [.generateBox(size: size)]))
            hit.components.set(InputTargetComponent())
            root.addChild(hit)
        }

        if let box = bounds(of: .vacuole) {
            add(.vacuole, center: box.center, size: max(box.extents, SIMD3(repeating: 0.6)))
        }
        // النواة: القبة الخلفية كاملة، والنص الأمامي المقطوع منخفض عشان تنلمس الكروموسومات فوقه
        if let box = bounds(of: .nucleus) {
            let c = box.center, e = box.extents
            add(.nucleus, center: c - [0, 0, e.z / 4], size: [e.x, e.y, e.z / 2])
            add(.nucleus, center: [c.x, c.y - e.y / 4 + 0.07, c.z + e.z / 4], size: [e.x, e.y / 2 + 0.14, e.z / 2])
        }
        if let holder = parts[.chromosomes]?.first {
            for chromosome in holder.children {
                add(.chromosomes, center: chromosome.position + [0, 0.03, 0], size: [0.34, 0.14, 0.34])
            }
        }
        // ثلاث ميتوكندريا في عنصر واحد — أماكنها من المجسّم
        for spot in [SIMD3<Float>(-0.29, 0, 2.46), [0.69, 0, -1.86], [-2.10, 0, 0.0]] {
            add(.mitochondria, center: spot, size: [0.8, 0.5, 0.8])
        }
        if let box = bounds(of: .cytoplasm) {
            add(.cytoplasm, center: box.center + [0, 0.05, 0], size: [box.extents.x * 0.86, 0.1, box.extents.z * 0.86])
        }
        if let box = bounds(of: .plasmaMembrane) {
            add(.plasmaMembrane, center: box.center - [0, 0.1, 0], size: box.extents)
        }
    }

    func part(for entity: Entity) -> CellPart? {
        guard entity.name.hasPrefix(Self.tapPrefix) else { return nil }
        let name = entity.name.dropFirst(Self.tapPrefix.count)
        return CellPart.allCases.first { "\($0)" == name }
    }

    /// الكيانات اللي تكوّن الجزء (لصفحة الاستكشاف: التوهّج + العرض المكبّر)
    func entities(of part: CellPart) -> [Entity] { parts[part] ?? [] }

    // MARK: Focus

    func bounds(of part: CellPart) -> BoundingBox? {
        guard let entities = parts[part], let first = entities.first else { return nil }
        return entities.dropFirst().reduce(first.visualBounds(relativeTo: root)) {
            $0.union($1.visualBounds(relativeTo: root))
        }
    }

    /// المكان اللي تقرّب له الكاميرا (الميتوكندريا: المقطوعة اللي يبان داخلها)
    func focusBounds(of part: CellPart) -> BoundingBox? {
        if part == .mitochondria, let inner = parts[.mitochondria]?.last {
            return inner.visualBounds(relativeTo: root)
        }
        return bounds(of: part)
    }

    /// السيتوبلازم شبه شفاف في المجسّم، فنلوّنه (لون الهلام في الشكل ٣) لما يكون هو المختار
    private var cytoplasmMaterials: [ObjectIdentifier: [any Material]] = [:]

    private func tintCytoplasm(_ isOn: Bool) {
        func models(in entity: Entity) -> [Entity] {
            (entity.components.has(ModelComponent.self) ? [entity] : []) + entity.children.flatMap { models(in: $0) }
        }
        for entity in (parts[.cytoplasm] ?? []).flatMap({ models(in: $0) }) {
            guard var component = entity.components[ModelComponent.self] else { continue }
            let id = ObjectIdentifier(entity)
            if isOn {
                if cytoplasmMaterials[id] == nil { cytoplasmMaterials[id] = component.materials }
                var gel = PhysicallyBasedMaterial()
                gel.baseColor = .init(tint: UIColor(red: 0.93, green: 0.62, blue: 0.33, alpha: 1))
                gel.roughness = 0.35
                gel.faceCulling = .none
                component.materials = component.materials.map { _ in gel }
            } else if let original = cytoplasmMaterials.removeValue(forKey: id) {
                component.materials = original
            }
            entity.components.set(component)
        }
    }

    /// يبرز جزء واحد ويخفّف الباقي. nil = كل الخلية واضحة
    func highlight(_ selected: CellPart?) {
        tintCytoplasm(selected == .cytoplasm)
        for (part, entities) in parts {
            var opacity: Float = selected == nil || part == selected ? 1 : 0.16
            if selected == .nucleus && part == .chromosomes { opacity = 1 }
            if selected == .chromosomes && part == .nucleus { opacity = 0.35 }
            entities.forEach { Self.setOpacity(opacity, on: $0) }
        }
        others.forEach { Self.setOpacity(selected == nil ? 1 : 0.10, on: $0) }
    }

    private static func setOpacity(_ value: Float, on entity: Entity) {
        if value >= 1 {
            entity.components.remove(OpacityComponent.self)
        } else {
            entity.components.set(OpacityComponent(opacity: value))
        }
    }
}
