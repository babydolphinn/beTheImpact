//
//  CellFunctionDemo.swift
//  الدرس ٢ (وظائف الخلايا) — شرح تفاعلي ثلاثي الأبعاد داخل الخلية نفسها:
//  • النواة: في المركز (دوائر تطلع منها) ← تضغطها ← أوامر تروح للأجزاء فتضوي.
//  • الميتوكندريا: صحون أكل تدخلها ← تشتغل وتضوي ← صواعق طاقة تطلع لأجزاء الخلية.
//  يبدأ بعد ما الكاميرا تقرّب على الجزء. بدون أي نص — كله حركة وأيقونات (للطلاب الصم).
//

import SwiftUI
import RealityKit
import AVFoundation
import Combine
import UIKit

// MARK: - مقاطع الوظيفة

extension CellPart {
    /// مقطع لغة الإشارة لوظيفة الجزء (Resources/SignVideos)
    var functionVideoName: String? {
        switch self {
        case .nucleus:        "nucleus_function_sign"
        case .mitochondria:   "mitochondria_function_sign"
        case .plasmaMembrane: "plasma_membrane_function_sign"
        case .cytoplasm:      "cytoplasm_function_sign"
        case .chromosomes:    "chromosomes_function_sign"
        case .vacuole:        "vacuole_function_sign"
        }
    }

    /// الأجزاء اللي لها شرح تفاعلي
    var hasFunctionDemo: Bool { self == .nucleus || self == .mitochondria }
}

// MARK: - الفجوة (مدفونة في المجسّم تحت سطح السيتوبلازم)

extension CellModel3D {
    /// نكبّر الفجوة شوي ونطلّعها فوق السطح بنفس مكانها (يمين النواة)، ونحرّك منطقة لمسها معها.
    func liftVacuole() {
        guard let vacuole = entities(of: .vacuole).first,
              let original = bounds(of: .vacuole),
              let cytoplasm = bounds(of: .cytoplasm),
              let membrane = bounds(of: .plasmaMembrane) else { return }

        // "فوق" = أنحف محور في السيتوبلازم، من جهة الوجه المقطوع (عكس قاع الغشاء)
        let e = cytoplasm.extents
        let axis = e.x < e.y ? (e.x < e.z ? 0 : 2) : (e.y < e.z ? 1 : 2)
        let side: Float = cytoplasm.center[axis] >= membrane.center[axis] ? 1 : -1

        vacuole.scale *= 1.8
        let grown = vacuole.visualBounds(relativeTo: root)
        let surface = side > 0 ? cytoplasm.max[axis] : cytoplasm.min[axis]
        var target = original.center
        target[axis] = surface + side * grown.extents[axis] * 0.3
        vacuole.setPosition(vacuole.position(relativeTo: root) + (target - grown.center), relativeTo: root)

        if let hit = root.children.first(where: { $0.name == Self.tapPrefix + "\(CellPart.vacuole)" }) {
            hit.position = target
            hit.components.set(CollisionComponent(shapes: [.generateBox(size: max(grown.extents, SIMD3(repeating: 0.6)))]))
        }
    }
}

// MARK: - الشرح التفاعلي

@MainActor
final class CellFunctionDemo {
    enum Kind { case nucleus, mitochondria }

    /// تحريك الكاميرا (من CellFunctionsViewModel): الهدف، الميلان، المسافة، المدة
    typealias Focus = (_ target: SIMD3<Float>, _ pitch: Float, _ distance: Float, _ duration: Double) -> Void

    private(set) var kind: Kind?
    private var ready = false
    private weak var model: CellModel3D?
    private let layer = Entity()
    private var tasks: [Task<Void, Never>] = []
    private var originals: [ObjectIdentifier: (entity: Entity, materials: [any RealityKit.Material])] = [:]
    private var rings: [Entity] = []
    private var hand: Entity?
    private var handBase: SIMD3<Float> = .zero
    private var vacuoleScale: SIMD3<Float> = .one

    private var plateTexture: TextureResource?
    private var boltTexture: TextureResource?
    private var handTexture: TextureResource?
    private var ringMesh: MeshResource?

    // أماكن الأجزاء في الخلية (نفس أرقام CellModel3D)
    private let mito = SIMD3<Float>(-0.29, 0.12, 2.46)
    private var nucleusCenter = SIMD3<Float>(-0.3, 0, -0.46)
    private var nucleusTop: SIMD3<Float> { [nucleusCenter.x, 0.55, nucleusCenter.z] }
    private var vacuoleCenter = SIMD3<Float>(1.45, 0.1, -0.16)

    private struct Target { let part: CellPart; let point: SIMD3<Float> }
    private var targets: [Target] {
        [Target(part: .mitochondria, point: [-0.29, 0.12, 2.46]),
         Target(part: .mitochondria, point: [0.69, 0.12, -1.86]),
         Target(part: .mitochondria, point: [-2.10, 0.12, 0.0]),
         Target(part: .vacuole, point: vacuoleCenter),
         Target(part: .plasmaMembrane, point: [1.58, 0.08, 1.6]),
         Target(part: .cytoplasm, point: [1.15, 0.08, -0.95])]
    }

    private static let purple = UIColor(red: 0.50, green: 0.47, blue: 0.87, alpha: 1)   // 7F77DD
    private static let amber = UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1)    // F59E0B
    private static let gold = UIColor(red: 0.98, green: 0.78, blue: 0.46, alpha: 1)     // FAC775
    private static let brown = UIColor(red: 0.73, green: 0.46, blue: 0.09, alpha: 1)    // BA7517

    // MARK: Setup

    func attach(to model: CellModel3D) async {
        self.model = model
        model.root.addChild(layer)
        if let b = model.entities(of: .nucleus).first?.visualBounds(relativeTo: model.root) { nucleusCenter = b.center }
        if let b = model.bounds(of: .vacuole) { vacuoleCenter = b.center }
        vacuoleScale = model.entities(of: .vacuole).first?.scale ?? .one
        ringMesh = try? Self.ring(inner: 0.94, outer: 1.0)
        plateTexture = await Self.texture(Self.drawPlate())
        boltTexture = await Self.texture(Self.drawBolt())
        handTexture = await Self.texture(Self.drawHand())
    }

    /// يبدأ بعد ما الكاميرا تخلص الزوم على الجزء
    func begin(_ part: CellPart, focus: @escaping Focus) {
        stop()
        let kind: Kind
        switch part {
        case .nucleus:      kind = .nucleus
        case .mitochondria: kind = .mitochondria
        default:            return
        }
        spawn { [self] in
            try? await Task.sleep(for: .milliseconds(950))
            guard !Task.isCancelled else { return }
            self.kind = kind
            startAmbient()
            if kind == .nucleus { await startNucleus(focus) } else { await startMitochondria(focus) }
        }
    }

    /// ضغطة على جزء وقت الشرح: إذا هو جزء الشرح نفسه، يشتغل
    func handleTap(on part: CellPart) -> Bool {
        switch kind {
        case .nucleus? where part == .nucleus || part == .chromosomes:
            if ready { sendCommands() }
            return true
        case .mitochondria? where part == .mitochondria:
            if ready { makeEnergy() }
            return true
        default:
            return kind != nil
        }
    }

    func stop() {
        tasks.forEach { $0.cancel() }
        tasks = []
        ready = false
        kind = nil
        for child in Array(layer.children) { child.removeFromParent() }
        rings = []
        hand = nil
        for (_, saved) in originals {
            if var comp = saved.entity.components[ModelComponent.self] {
                comp.materials = saved.materials
                saved.entity.components.set(comp)
            }
        }
        originals = [:]
        model?.entities(of: .vacuole).first?.scale = vacuoleScale
    }

    // MARK: النواة — المركز + الأوامر

    private func startNucleus(_ focus: Focus) async {
        // دوائر "أنا المركز"
        for i in 0..<2 {
            guard let ringMesh else { break }
            let ring = ModelEntity(mesh: ringMesh, materials: [Self.unlit(Self.purple)])
            ring.position = [nucleusCenter.x, 0.1, nucleusCenter.z]
            ring.components.set(OpacityComponent(opacity: 0))
            ring.name = "ring\(i)"
            layer.addChild(ring)
            rings.append(ring)
        }
        try? await Task.sleep(for: .milliseconds(1100))
        guard !Task.isCancelled else { return }

        // نبعد شوي عشان تبان الأجزاء اللي حولها، والأجزاء ترجع واضحة
        focus([nucleusCenter.x + 0.1, -0.25, nucleusCenter.z + 0.75], 1.28, 6.2, 1.2)
        model?.highlight(nil)

        // خطوط نقاط من النواة لكل جزء
        let dotMesh = MeshResource.generateSphere(radius: 0.05)
        let dotMaterial = Self.unlit(Self.brown)
        for target in targets {
            for k in 1..<12 {
                let dot = ModelEntity(mesh: dotMesh, materials: [dotMaterial])
                dot.position = Self.arc(nucleusTop, target.point, Float(k) / 12)
                dot.components.set(OpacityComponent(opacity: 0.75))
                layer.addChild(dot)
            }
        }
        try? await Task.sleep(for: .milliseconds(1200))
        guard !Task.isCancelled else { return }
        showHand(above: nucleusTop)
        ready = true
    }

    private func sendCommands() {
        ready = false
        let list = targets
        for (i, target) in list.enumerated() {
            spawn { [self] in
                try? await Task.sleep(for: .milliseconds(180 * i))
                guard !Task.isCancelled else { return }
                let ball = makeBall(color: Self.amber, radius: 0.17)
                await animate(0.75) { ball.position = Self.arc(self.nucleusTop, target.point, $0) }
                ball.removeFromParent()
                guard !Task.isCancelled else { return }
                arrive(target)
                if i == list.count - 1 {
                    try? await Task.sleep(for: .milliseconds(900))
                    if !Task.isCancelled { ready = true }
                }
            }
        }
    }

    // MARK: الميتوكندريا — غذاء يدخل ← طاقة تطلع

    private func startMitochondria(_ focus: Focus) async {
        focus([-0.25, -0.25, 1.55], 1.3, 5.4, 1.1)     // منظر واحد ثابت: الميتوكندريا وباقي الخلية
        model?.highlight(nil)
        try? await Task.sleep(for: .milliseconds(1100))
        guard !Task.isCancelled else { return }
        showHand(above: mito)
        ready = true
    }

    private func makeEnergy() {
        ready = false
        // ١) صحون أكل تطلع داخل الخلية وتمشي للميتوكندريا
        let plates = 4
        for i in 0..<plates {
            spawn { [self] in
                try? await Task.sleep(for: .milliseconds(380 * i))
                guard !Task.isCancelled, let plateTexture else { return }
                let a = Float.pi * (1.2 + 0.6 * Float(i) / Float(plates - 1))
                let from = SIMD3<Float>(mito.x + cos(a) * 1.5, 0.5, mito.z + sin(a) * 1.4)
                let plate = makeIcon(plateTexture)
                plate.position = from
                await animate(0.3) { plate.scale = .init(repeating: 0.75 * $0) }
                await animate(1.0) { e in
                    plate.position = simd_mix(from, self.mito, SIMD3(repeating: e))
                    plate.scale = .init(repeating: 0.75 * (1 - e * 0.75))
                }
                plate.removeFromParent()
                guard !Task.isCancelled else { return }
                await animate(0.3) { self.glow(.mitochondria, Self.amber, 0.6 * sin($0 * .pi)) }
            }
        }
        // ٢) الميتوكندريا تشتغل: تنبض وتضوي — ٣) صواعق طاقة تطلع لأجزاء الخلية
        spawn { [self] in
            try? await Task.sleep(for: .milliseconds(380 * plates + 1400))
            guard !Task.isCancelled else { return }
            await animate(1.4) { self.glow(.mitochondria, Self.amber, 0.5 + 1.3 * abs(sin($0 * .pi * 3))) }
            guard !Task.isCancelled else { return }
            glow(.mitochondria, Self.amber, 0.4)

            let list = [Target(part: .nucleus, point: nucleusTop)] + targets.filter { $0.part != .mitochondria }
            for (i, target) in list.enumerated() {
                spawn { [self] in
                    try? await Task.sleep(for: .milliseconds(260 * i))
                    guard !Task.isCancelled, let boltTexture else { return }
                    let bolt = makeIcon(boltTexture)
                    bolt.position = mito
                    await animate(0.3) { bolt.scale = .init(repeating: 0.8 * $0) }
                    await animate(1.1) { bolt.position = Self.arc(self.mito, target.point, $0) }
                    guard !Task.isCancelled else { return }
                    arrive(target)
                    await animate(0.4) { bolt.scale = .init(repeating: 0.8 * (1 - $0)) }
                    bolt.removeFromParent()
                    if i == list.count - 1 {
                        try? await Task.sleep(for: .milliseconds(1200))
                        guard !Task.isCancelled else { return }
                        glow(.mitochondria, .black, 0)
                        ready = true
                    }
                }
            }
        }
    }

    // MARK: لما يوصل الأمر/الطاقة للجزء

    private func arrive(_ target: Target) {
        // ومضة دائرية عند الجزء
        if let ringMesh {
            let burst = ModelEntity(mesh: ringMesh, materials: [Self.unlit(Self.amber)])
            burst.position = target.point + [0, 0.05, 0]
            burst.scale = .init(repeating: 0.2)
            layer.addChild(burst)
            spawn { [self] in
                await animate(0.9) { e in
                    burst.scale = .init(repeating: 0.2 + e * 0.6)
                    burst.components.set(OpacityComponent(opacity: 1 - e))
                }
                burst.removeFromParent()
            }
        }
        // الجزء يضوي ويرجع
        let big = target.part == .cytoplasm || target.part == .plasmaMembrane
        spawn { [self] in
            await animate(1.3) { self.glow(target.part, Self.amber, sin($0 * .pi) * (big ? 0.35 : 1.1)) }
            if !Task.isCancelled { glow(target.part, .black, 0) }
        }
        // الفجوة تنبض
        if target.part == .vacuole, let vacuole = model?.entities(of: .vacuole).first {
            let base = vacuoleScale
            spawn { [self] in
                await animate(0.7) { vacuole.scale = base * (1 + sin($0 * .pi) * 0.25) }
                vacuole.scale = base
            }
        }
    }

    // MARK: حركة مستمرة (الدوائر، نبض النواة/الميتوكندريا، اليد)

    private func startAmbient() {
        spawn { [self] in
            let start = ContinuousClock.now
            while !Task.isCancelled {
                let t = Float((ContinuousClock.now - start) / .seconds(1))
                for (i, ring) in rings.enumerated() {
                    let phase = (t / 1.6 + Float(i) * 0.5).truncatingRemainder(dividingBy: 1)
                    ring.scale = .init(repeating: 1 + phase * 2.2)
                    ring.components.set(OpacityComponent(opacity: 0.8 * (1 - phase)))
                }
                if kind == .nucleus { glow(.nucleus, Self.purple, 0.25 + 0.2 * sin(t * 3.3)) }
                if kind == .mitochondria && ready { glow(.mitochondria, Self.amber, 0.2 + 0.2 * sin(t * 3.3)) }
                if let hand {
                    hand.isEnabled = ready
                    hand.position = handBase + [0, 0.08 * sin(t * 5), 0]
                }
                try? await Task.sleep(for: .milliseconds(40))
            }
        }
    }

    // MARK: Pieces

    private func showHand(above point: SIMD3<Float>) {
        guard let handTexture else { return }
        let icon = makeIcon(handTexture)
        icon.scale = .init(repeating: 0.5)
        handBase = point + [0.35, 0.45, 0.3]
        icon.position = handBase
        hand = icon
    }

    private func makeIcon(_ texture: TextureResource) -> ModelEntity {
        var material = UnlitMaterial()
        material.color = .init(tint: .white, texture: .init(texture))
        material.blending = .transparent(opacity: 1.0)
        material.faceCulling = .none
        let icon = ModelEntity(mesh: .generatePlane(width: 1, height: 1), materials: [material])
        icon.components.set(BillboardComponent())
        icon.scale = .init(repeating: 0.01)
        layer.addChild(icon)
        return icon
    }

    private func makeBall(color: UIColor, radius: Float) -> ModelEntity {
        let ball = ModelEntity(mesh: .generateSphere(radius: radius), materials: [Self.unlit(color)])
        let halo = ModelEntity(mesh: .generateSphere(radius: radius * 1.9), materials: [Self.unlit(color)])
        halo.components.set(OpacityComponent(opacity: 0.35))
        ball.addChild(halo)
        ball.position = nucleusTop
        layer.addChild(ball)
        return ball
    }

    /// ضوء على الجزء (emissive)، والألوان الأصلية محفوظة عشان ترجع
    private func glow(_ part: CellPart, _ color: UIColor, _ level: Float) {
        for entity in model?.entities(of: part) ?? [] { setGlow(color, level, on: entity) }
    }

    private func setGlow(_ color: UIColor, _ level: Float, on entity: Entity) {
        if var comp = entity.components[ModelComponent.self] {
            let key = ObjectIdentifier(entity)
            if originals[key] == nil { originals[key] = (entity, comp.materials) }
            let base = originals[key]?.materials ?? comp.materials
            if level <= 0.01 {
                comp.materials = base
            } else {
                comp.materials = base.map { mat -> any RealityKit.Material in
                    if var pbr = mat as? PhysicallyBasedMaterial {
                        pbr.emissiveColor = .init(color: color)
                        pbr.emissiveIntensity = level
                        return pbr
                    }
                    if let simple = mat as? SimpleMaterial {
                        var pbr = PhysicallyBasedMaterial()
                        pbr.baseColor = .init(tint: simple.color.tint)
                        pbr.roughness = 0.5
                        pbr.emissiveColor = .init(color: color)
                        pbr.emissiveIntensity = level
                        return pbr
                    }
                    return mat
                }
            }
            entity.components.set(comp)
        }
        for child in entity.children { setGlow(color, level, on: child) }
    }

    private func spawn(_ operation: @escaping @MainActor () async -> Void) {
        tasks.append(Task { @MainActor in await operation() })
    }

    /// حركة بسيطة: تنادي step بقيمة من ٠ إلى ١ (ease in-out) لين تخلص المدة
    private func animate(_ seconds: Double, _ step: (Float) -> Void) async {
        let start = ContinuousClock.now
        while true {
            let p = min(Float((ContinuousClock.now - start) / .seconds(seconds)), 1)
            step(p < 0.5 ? 2 * p * p : 1 - pow(-2 * p + 2, 2) / 2)
            if p >= 1 || Task.isCancelled { return }
            try? await Task.sleep(for: .milliseconds(16))
        }
    }

    private static func arc(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ t: Float) -> SIMD3<Float> {
        var mid = (a + b) / 2
        mid.y += 0.9
        let u = 1 - t
        return u * u * a + 2 * u * t * mid + t * t * b
    }

    private static func unlit(_ color: UIColor) -> UnlitMaterial {
        var material = UnlitMaterial(color: color)
        material.faceCulling = .none
        return material
    }

    /// حلقة مسطّحة على مستوى سطح الخلية
    private static func ring(inner: Float, outer: Float, segments: Int = 64) throws -> MeshResource {
        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        for i in 0...segments {
            let a = Float(i) / Float(segments) * 2 * .pi
            positions.append([cos(a) * inner, 0, sin(a) * inner])
            positions.append([cos(a) * outer, 0, sin(a) * outer])
        }
        for i in 0..<segments {
            let b = UInt32(i * 2)
            indices += [b, b + 1, b + 2, b + 1, b + 3, b + 2]
        }
        var descriptor = MeshDescriptor(name: "ring")
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.primitives = .triangles(indices)
        return try MeshResource.generate(from: [descriptor])
    }

    // MARK: Icons (صحن أكل، صاعقة طاقة، يد)

    private static func texture(_ image: UIImage) async -> TextureResource? {
        guard let cg = image.cgImage else { return nil }
        return try? await TextureResource(image: cg, withName: nil, options: .init(semantic: .color))
    }

    private static func rgb(_ hex: UInt32) -> UIColor {
        UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    /// دائرة بيضاء بإطار ملوّن، والرسمة داخلها (مساحة ١٢٨×١٢٨)
    private static func badge(stroke: UInt32, lineWidth: CGFloat = 7, _ draw: (CGContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128), format: format).image { r in
            let ctx = r.cgContext
            let circle = UIBezierPath(arcCenter: CGPoint(x: 64, y: 64), radius: 56, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            UIColor.white.setFill(); circle.fill()
            rgb(stroke).setStroke(); circle.lineWidth = lineWidth; circle.stroke()
            draw(ctx)
        }
    }

    static func drawPlate() -> UIImage {
        badge(stroke: 0x0F6E56) { ctx in
            ctx.translateBy(x: 64, y: 60)
            ctx.scaleBy(x: 1.3, y: 1.3)
            let dish = UIBezierPath(ovalIn: CGRect(x: -42, y: -7, width: 84, height: 34))
            rgb(0xE6F1FB).setFill(); dish.fill()
            rgb(0x85B7EB).setStroke(); dish.lineWidth = 4; dish.stroke()
            rgb(0xE24B4A).setFill()
            UIBezierPath(arcCenter: CGPoint(x: -14, y: -2), radius: 14, startAngle: 0, endAngle: .pi * 2, clockwise: true).fill()
            let stem = UIBezierPath(); stem.move(to: CGPoint(x: -14, y: -15)); stem.addLine(to: CGPoint(x: -12, y: -24))
            rgb(0x5E3A1A).setStroke(); stem.lineWidth = 4; stem.stroke()
            let bread = UIBezierPath(roundedRect: CGRect(x: 2, y: -15, width: 24, height: 19), cornerRadius: 7)
            rgb(0xEF9F27).setFill(); bread.fill()
            rgb(0x854F0B).setStroke(); bread.lineWidth = 3; bread.stroke()
            let leaf = UIBezierPath(); leaf.move(to: CGPoint(x: -5, y: 7))
            leaf.addQuadCurve(to: CGPoint(x: 15, y: 4), controlPoint: CGPoint(x: 4, y: -9)); leaf.close()
            rgb(0x97C459).setFill(); leaf.fill()
            rgb(0x3B6D11).setStroke(); leaf.lineWidth = 3; leaf.stroke()
        }
    }

    static func drawBolt() -> UIImage {
        badge(stroke: 0x854F0B) { _ in
            let bolt = UIBezierPath()
            let pts: [(CGFloat, CGFloat)] = [(72, 18), (38, 70), (60, 70), (50, 110), (90, 54), (67, 54), (80, 18)]
            bolt.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
            for p in pts.dropFirst() { bolt.addLine(to: CGPoint(x: p.0, y: p.1)) }
            bolt.close()
            rgb(0xFAC775).setFill(); bolt.fill()
            rgb(0x854F0B).setStroke(); bolt.lineWidth = 5; bolt.lineJoinStyle = .round; bolt.stroke()
        }
    }

    static func drawHand() -> UIImage {
        badge(stroke: 0x534AB7, lineWidth: 5) { _ in
            let config = UIImage.SymbolConfiguration(pointSize: 56, weight: .semibold)
            if let symbol = UIImage(systemName: "hand.point.up.left.fill", withConfiguration: config)?
                .withTintColor(rgb(0x534AB7), renderingMode: .alwaysOriginal) {
                let size = symbol.size
                symbol.draw(in: CGRect(x: 64 - size.width / 2, y: 64 - size.height / 2, width: size.width, height: size.height))
            }
        }
    }
}

// MARK: - الورقة السفلية: مقطع الوظيفة + العودة

struct FunctionVideoSheet: View {
    let part: CellPart
    let video: String
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: DS.Space.lg) {
            Capsule().fill(DS.Color.dotInactive).frame(width: 48, height: 5)
                .accessibilityHidden(true)

            SignClipView(resource: video)
                .frame(height: 170)
                .id(part)

            FunctionTextCard(part: part)

            ChallengeButton(title: "العودة إلى الخلية", action: onBack)
        }
        .padding(.horizontal, DS.Space.lg)
        .padding(.top, 10)
        .padding(.bottom, DS.Space.lg)
        .frame(maxWidth: .infinity)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24)
                .fill(DS.Color.bgPrimary)
                .stroke(DS.Color.borderSubtle, lineWidth: 1)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

// MARK: - نص الوظيفة (تحت المقطع)

struct FunctionTextCard: View {
    let part: CellPart

    var body: some View {
        HStack(alignment: .top, spacing: DS.Space.md) {
            Image(systemName: part.functionIcon)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(DS.Color.textPrimary)
                .frame(width: 44, height: 44)
                .background(DS.Color.amberSoft, in: Circle())
                .overlay(Circle().strokeBorder(DS.Color.amber, lineWidth: 2))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text("الوظيفة")
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textSecondary)
                Text(part.function)
                    .font(DS.Font.readex(.semibold, 16, relativeTo: .body))
                    .foregroundStyle(DS.Color.textPrimary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(DS.Space.md)
        .background(DS.Color.bgSecondary, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - مقطع إشارة (مرة وحدة، وبعدها زر إعادة)

struct SignClipView: View {
    let resource: String
    @State private var player: AVPlayer?
    @State private var finished = false

    private static let aspect: CGFloat = 940.0 / 806.0

    var body: some View {
        Group {
            if let url = Bundle.main.url(forResource: resource, withExtension: "mp4") {
                ZStack {
                    if let player { ClipLayerView(player: player).accessibilityIgnoresInvertColors() }
                    if finished {
                        Color.black.opacity(0.25)
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(DS.Color.textPrimary)
                            .frame(width: 60, height: 60)
                            .background(.white, in: Circle())
                    }
                }
                .aspectRatio(Self.aspect, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(DS.Color.borderSubtle, lineWidth: 1))
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    guard finished, let player else { return }
                    withAnimation(.easeOut(duration: 0.2)) { finished = false }
                    player.seek(to: .zero)
                    player.play()
                }
                .onAppear {
                    guard player == nil else { return }
                    let p = AVPlayer(url: url)
                    p.isMuted = true
                    p.actionAtItemEnd = .pause
                    player = p
                    p.play()
                }
                .onDisappear { player?.pause() }
                .onReceive(NotificationCenter.default.publisher(for: AVPlayerItem.didPlayToEndTimeNotification).receive(on: RunLoop.main)) { note in
                    guard let item = note.object as? AVPlayerItem, item === player?.currentItem else { return }
                    withAnimation(.easeOut(duration: 0.2)) { finished = true }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("فيديو لغة الإشارة")
                .accessibilityAddTraits(.isButton)
            } else {
                RoundedRectangle(cornerRadius: 18).fill(DS.Color.skySoft)
            }
        }
    }
}

private struct ClipLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> LayerView {
        let view = LayerView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect
        return view
    }

    func updateUIView(_ uiView: LayerView, context: Context) { uiView.playerLayer.player = player }

    final class LayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}
