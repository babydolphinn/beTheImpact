//
//  CellEnvironment.swift.swift
//  beTheImpact
//
//  Created by HANAN ABDALLAH on 26/12/2026.
//

import RealityKit
import ImageIO
import Foundation

@MainActor
enum CellEnvironment {
    static func makeDome() async -> Entity? {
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
}
