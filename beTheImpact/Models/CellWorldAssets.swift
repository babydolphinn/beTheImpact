//
//  CellWorldAssets.swift
//  تحميل مسبق للمشهد ثلاثي الأبعاد — يبدأ من شاشة الخريطة، ويُحمَّل مرة وحدة بس
//

import Observation
import RealityKit
import CoreGraphics
import ImageIO
import Foundation

@Observable
@MainActor
final class CellWorldAssets {
    static let shared = CellWorldAssets()

    private(set) var world: Entity?
    private(set) var skyDome: Entity?
    private(set) var swayControllers: [AnimationPlaybackController] = []

    private var loadTask: Task<Void, Error>?

    var isReady: Bool { world != nil }

    /// ينادى من الخريطة: يبدأ التحميل بالخلفية بدون ما ينتظر
    func preload() {
        guard loadTask == nil, world == nil else { return }
        loadTask = Task { try await loadAll() }
    }

    /// ينادى من شاشة الدرس: لو التحميل بدأ ينتظره، ولو خلص يرجع فورًا
    func load() async throws {
        if world != nil { return }
        preload()
        do {
            try await loadTask?.value
        } catch {
            loadTask = nil            // نسمح بإعادة المحاولة لو فشل
            throw error
        }
    }

    private func loadAll() async throws {
        // ١) المشهد نفسه — أول ما يجهز نعرضه
        let scene = try await Entity(named: "CellWorld", in: .main)
        scene.name = "CellWorld"
        CellWorldNature.enliven(scene)          // أخضر + ورد وصخور + شمس (الحركة تبدأ لما يظهر)          // أخضر + ورد وصخور + شمس + حركة
        world = scene

        // ٢) السماء والإضاءة بعدين بالخلفية — ما توقف عرض المشهد
        Task { await addSky(to: scene) }
    }

    private func addSky(to scene: Entity) async {
        guard let skyImage = Self.loadImage(named: "Sky", ext: "jpg") else { return }
        skyDome = try? await Self.makeSkyDome(from: skyImage)

        #if !targetEnvironment(simulator)
        // إضاءة من صورة السماء — ثقيلة على المحاكي، فنخليها للجهاز الحقيقي بس
        if let env = try? await EnvironmentResource(equirectangular: skyImage, withName: "Sky") {
            scene.components.set(ImageBasedLightComponent(source: .single(env), intensityExponent: 0.4))
            scene.components.set(ImageBasedLightReceiverComponent(imageBasedLight: scene))
        }
        #endif
    }

    // MARK: Builders

    private static func playAllAnimations(in root: Entity) -> [AnimationPlaybackController] {
        var controllers: [AnimationPlaybackController] = []
        func walk(_ entity: Entity) {
            for animation in entity.availableAnimations {
                controllers.append(entity.playAnimation(animation.repeat()))
            }
            entity.children.forEach(walk)
        }
        walk(root)
        return controllers
    }

    private static func loadImage(named name: String, ext: String) -> CGImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    /// كرة كبيرة مقلوبة عليها صورة السماء من الداخل
    private static func makeSkyDome(from image: CGImage) async throws -> Entity {
        let texture = try await TextureResource(image: image, withName: "SkyDome",
                                                options: .init(semantic: .color))
        var material = UnlitMaterial()
        material.color = .init(texture: .init(texture))
        material.faceCulling = .none
        let dome = ModelEntity(mesh: .generateSphere(radius: 600), materials: [material])
        dome.name = "SkyDome"
        dome.scale = [-1, 1, 1]
        return dome
    }
}
