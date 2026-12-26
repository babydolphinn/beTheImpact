//
//  CellSceneView.swift
//  beTheImpact
//
//  Created by HANAN ABDALLAH on 26/12/2026.
//

import SwiftUI
import RealityKit
import ImageIO

struct CellSceneView: View {
    @State private var camera = PerspectiveCamera()
    @State private var yaw: Float = 0
    @State private var startYaw: Float?

    var body: some View {
        RealityView { content in
            content.camera = .virtual

            if let sky = await makeSkyDome() {
                content.add(sky)
            } else {
                print("environment ما تحملت")
            }

            do {
                let cell = try await Entity(named: "cell")
                cell.position -= cell.visualBounds(relativeTo: nil).center
                content.add(cell)
            } catch {
                print("cell ما تحملت:", error)
            }

            camera.camera.far = 1500
            updateCamera()
            content.add(camera)
        }
        .ignoresSafeArea()
        .gesture(
            DragGesture()
                .onChanged { value in
                    if startYaw == nil { startYaw = yaw }
                    yaw = (startYaw ?? 0) - Float(value.translation.width) * 0.006
                    updateCamera()
                }
                .onEnded { _ in startYaw = nil }
        )
    }

    private func makeSkyDome() async -> Entity? {
        let url = ["jpg", "jpeg", "png", "hdr", "exr"].lazy
            .compactMap { Bundle.main.url(forResource: "environment", withExtension: $0) }
            .first
        guard let url,
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let texture = try? await TextureResource(image: image, withName: "CellEnvironment",
                                                       options: .init(semantic: .color))
        else { return nil }

        var material = UnlitMaterial()
        material.color = .init(texture: .init(texture))
        material.faceCulling = .none
        let dome = ModelEntity(mesh: .generateSphere(radius: 600), materials: [material])
        dome.scale = [-1, 1, 1]
        return dome
    }

    private func updateCamera() {
        let distance: Float = 12   // صغريه يقرب، كبريه يبعد
        camera.look(at: .zero,
                    from: [sin(yaw) * distance, distance * 0.5, cos(yaw) * distance],
                    relativeTo: nil)
    }
}

#Preview { CellSceneView() }
