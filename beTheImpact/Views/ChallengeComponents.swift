//
//  ChallengeComponents.swift
//  مكوّنات شاشات التحدي (07a – 07d)
//

import SwiftUI

// MARK: - زر التحدي (52pt)

struct ChallengeButton: View {
    enum Kind { case navy, amber, outline }

    let title: String
    var kind: Kind = .navy
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(DS.Font.headline)
                .foregroundStyle(kind == .navy ? .white : DS.Color.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
        }
        .buttonStyle(ChallengeButtonStyle(kind: kind))
    }
}

private struct ChallengeButtonStyle: ButtonStyle {
    let kind: ChallengeButton.Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(fill, in: Capsule())
            .overlay {
                if kind == .outline {      // فاتح: أبيض بإطار كحلي
                    Capsule().strokeBorder(DS.Color.actionPrimary, lineWidth: 2)
                }
            }
            .shadow(color: DS.Color.actionPrimary.opacity(0.12), radius: 12, y: 8)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }

    private var fill: Color {
        switch kind {
        case .amber:   DS.Color.amber
        case .navy:    DS.Color.actionPrimary
        case .outline: DS.Color.bgPrimary
        }
    }
}

// MARK: - مكان فيديو لغة الإشارة (لين تجهز الفيديوهات)

struct SignVideoSlot: View {
    let label: String

    var body: some View {
        VStack(spacing: 0) {
            Text(label)
                .font(DS.Font.readex(.semibold, 13, relativeTo: .caption))
                .foregroundStyle(.white)
                .padding(.top, DS.Space.md)

            Spacer(minLength: DS.Space.sm)

            VStack(spacing: DS.Space.lg) {
                Circle()
                    .frame(width: 46, height: 46)
                Capsule()
                    .frame(width: 84, height: 49)
            }
            .foregroundStyle(DS.Color.navyMuted)
            .padding(.bottom, DS.Space.xl)
        }
        .frame(width: 306, height: 190)
        .background(DS.Color.navySoft, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(DS.Color.skyLight, style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
}

// MARK: - كبسولة النقاط

struct PointsPill: View {
    let text: String

    var body: some View {
        Text(text)
            .font(DS.Font.readex(.semibold, 14, relativeTo: .caption))
            .foregroundStyle(DS.Color.textPrimary)
            .padding(.horizontal, DS.Space.lg)
            .frame(minWidth: 160, minHeight: 30)
            .background(DS.Color.amberSoft, in: Capsule())
            .overlay(Capsule().strokeBorder(DS.Color.amber, lineWidth: 1.5))
    }
}

// MARK: - رسومات أجزاء الخلية

struct CellPartArt: View {
    let part: CellPart

    var body: some View {
        switch part {
        case .nucleus:        NucleusArt()
        case .plasmaMembrane: MembraneArt()
        case .mitochondria:   MitochondriaArt()
        case .cytoplasm:      CytoplasmArt()
        case .vacuole:        VacuoleArt()
        case .chromosomes:    ChromosomesArt()
        }
    }
}

private struct NucleusArt: View {
    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().fill(DS.Color.nucleusSoft)
                Circle().strokeBorder(DS.Color.nucleus, lineWidth: max(size * 0.054, 3))
                Circle()
                    .fill(DS.Color.nucleus)
                    .frame(width: size * 0.39, height: size * 0.39)
                    .offset(x: size * 0.06, y: size * 0.04)
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}

private struct MembraneArt: View {
    var body: some View {
        Circle()
            .fill(DS.Color.cytoplasm)
            .overlay(Circle().strokeBorder(DS.Color.sky, lineWidth: 3))
            .accessibilityHidden(true)
    }
}

/// بيضاوية بغشاء داخلي وثنيات — مثل الشكلين ٣ و ٥ في الكتاب
private struct MitochondriaArt: View {
    private let folds: [CGFloat] = [-0.12, 0.10, -0.12, 0.10, -0.12]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = min(geo.size.height, w * 0.58)
            ZStack {
                Ellipse().fill(DS.Color.mitoSoft)
                Ellipse().strokeBorder(DS.Color.mito, lineWidth: max(w * 0.035, 2.5))
                Ellipse()
                    .strokeBorder(DS.Color.mito, lineWidth: max(w * 0.012, 1))
                    .padding(w * 0.075)
                HStack(spacing: w * 0.09) {
                    ForEach(folds.indices, id: \.self) { i in
                        Capsule()
                            .fill(DS.Color.mito)
                            .frame(width: max(w * 0.03, 1.5), height: h * 0.36)
                            .offset(y: folds[i] * h)
                    }
                }
            }
            .frame(width: w, height: h)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}

private struct CytoplasmArt: View {
    // أماكن الحبيبات نسبةً للمقاس
    private let dots: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [
        (-0.22, -0.10, 0.10), (0.02, 0.14, 0.08), (0.20, -0.12, 0.08), (0.24, 0.12, 0.10), (-0.10, 0.10, 0.06)
    ]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                Ellipse().fill(DS.Color.skyLight.opacity(0.7))
                Ellipse().strokeBorder(DS.Color.cytoplasmEdge, lineWidth: max(w * 0.045, 1.5))
                ForEach(dots.indices, id: \.self) { i in
                    Circle()
                        .fill(DS.Color.sky)
                        .frame(width: dots[i].size * w, height: dots[i].size * w)
                        .offset(x: dots[i].x * w, y: dots[i].y * w)
                }
            }
            .frame(width: w, height: min(geo.size.height, w * 0.82))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}

private struct VacuoleArt: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                Ellipse().fill(DS.Color.skyLight)
                Ellipse().strokeBorder(DS.Color.sky, lineWidth: max(w * 0.07, 2.5))
                Circle()
                    .fill(DS.Color.sky)
                    .frame(width: w * 0.18, height: w * 0.18)
                    .offset(x: w * 0.10, y: w * 0.08)
                Capsule()
                    .fill(.white.opacity(0.8))
                    .frame(width: w * 0.22, height: w * 0.08)
                    .offset(x: -w * 0.12, y: -w * 0.14)
            }
            .frame(width: w, height: min(geo.size.height, w * 0.82))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}

private struct ChromosomesArt: View {
    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                ForEach([-1.0, 1.0], id: \.self) { side in
                    Capsule()
                        .fill(DS.Color.chromosome)
                        .frame(width: size * 0.24, height: size * 0.96)
                        .rotationEffect(.degrees(side * 24))
                }
                Circle()
                    .fill(.white)
                    .frame(width: size * 0.11, height: size * 0.11)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}
