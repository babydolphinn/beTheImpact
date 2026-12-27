//
//  SplashView.swift
//  View — شاشة البداية: حركة شعار نواة
//
//  الفكرة من إشارة "تعلّم" في لغة الإشارة السعودية: اليد المفتوحة هي مصدر المعرفة،
//  والمعرفة تطلع منها (النقاط ثم النجمة) وتدخل الراس — وهناك تصير النجمة هي النواة.
//

import Foundation
import SwiftUI

struct SplashView: View {
    /// ينادى مرة وحدة: لما تخلص الحركة أو لما يلمس المستخدم الشاشة
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startDate: Date?
    @State private var isFinished = false

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width * 0.9, geo.size.height * 0.66, 460)

            TimelineView(.animation) { timeline in
                let time = startDate.map { max(0, timeline.date.timeIntervalSince($0)) } ?? 0
                let frame = SplashFrame(time: time, reduceMotion: reduceMotion)

                VStack(spacing: 0) {
                    Canvas { context, size in
                        frame.draw(in: context, size: size)
                    }
                    .frame(width: side, height: side)

                    Text("نواة")
                        .font(DS.Font.readex(.bold, 44, relativeTo: .largeTitle))
                        .foregroundStyle(.white)
                        .opacity(frame.nameProgress)
                        .offset(y: reduceMotion ? 0 : 12 * (1 - frame.nameProgress))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(DS.Color.actionPrimary.ignoresSafeArea())
        .environment(\.layoutDirection, .leftToRight)      // الشعار ما ينعكس في RTL
        .contentShape(Rectangle())
        .onTapGesture(perform: finish)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("نواة")
        .accessibilityHint("المس للتخطّي")
        .accessibilityAction(.default, finish)
        .task {
            startDate = .now
            try? await Task.sleep(for: .seconds(SplashFrame.duration))
            guard !Task.isCancelled else { return }
            finish()
        }
    }

    private func finish() {
        guard !isFinished else { return }
        isFinished = true
        onFinish()
    }
}

// MARK: - SplashFrame (شكل الشعار في لحظة معيّنة)

/// كل التوقيتات هنا بالثواني — غيّرها من هنا لو تبي الحركة أسرع أو أبطأ
private struct SplashFrame {
    static let duration: Double = 3.6

    let time: Double
    let reduceMotion: Bool

    // MARK: Timing

    private var logoIn: Double     { progress(from: 0.0, for: 0.45) }     // اليد والراس
    private var starIn: Double     { progress(from: 0.85, for: 0.4) }     // النجمة تظهر
    private var flight: Double     { progress(from: 1.4, for: 1.15) }      // النجمة ← النواة
    private var settle: Double     { progress(from: 2.55, for: 0.5) }      // نبضة الوصول
    private var orbitIn: Double    { progress(from: 2.5, for: 0.55) }    // المدار ينرسم
    private var electronIn: Double { progress(from: 2.9, for: 0.2) }
    var nameProgress: Double       { smooth(progress(from: 2.6, for: 0.4)) }

    /// النقاط تطلع وحدة ورا الثانية: الأقرب لليد أول
    private func dotIn(_ index: Int) -> Double {
        progress(from: 0.35 + Double(index) * 0.15, for: 0.35)
    }

    private func progress(from start: Double, for length: Double) -> Double {
        min(max((time - start) / length, 0), 1)
    }

    private func smooth(_ t: Double) -> Double { t * t * (3 - 2 * t) }

    /// يتعدّى الحجم شوي ويرجع
    private func overshoot(_ t: Double) -> Double {
        let u = t - 1
        return 1 + 2.7 * u * u * u + 1.7 * u * u
    }

    // MARK: Drawing

    func draw(in canvas: GraphicsContext, size: CGSize) {
        var context = canvas
        let scale = min(size.width, size.height) / LogoArt.canvasSize
        context.scaleBy(x: scale, y: scale)

        drawHandAndHead(in: context)
        drawDots(in: context)
        drawOrbit(in: context)
        if reduceMotion {
            drawStarFade(in: context)
        } else {
            drawStarFlight(in: context)
        }
    }

    private func drawHandAndHead(in canvas: GraphicsContext) {
        var context = canvas
        context.opacity = smooth(logoIn)
        context.stroke(LogoArt.head, with: .color(.white),
                       style: StrokeStyle(lineWidth: 28, lineCap: .round, lineJoin: .round))
        if !reduceMotion {
            context.translateBy(x: 0, y: 24 * (1 - smooth(logoIn)))
        }
        context.fill(LogoArt.palm, with: .color(.white))
    }

    private func drawDots(in canvas: GraphicsContext) {
        for (index, dot) in LogoArt.dots.enumerated() {
            let t = smooth(dotIn(index))
            guard t > 0 else { continue }
            var context = canvas
            context.opacity = t
            let grow: CGFloat = reduceMotion ? 1 : 0.4 + 0.6 * t
            let rise: CGFloat = reduceMotion ? 0 : 60 * (1 - t)
            let width: CGFloat = dot.radius.width * grow
            let height: CGFloat = dot.radius.height * grow
            let rect = CGRect(x: dot.center.x - width, y: dot.center.y - height + rise,
                              width: width * 2, height: height * 2)
            context.fill(Path(ellipseIn: rect), with: .color(dot.color))
        }
    }

    private func drawOrbit(in canvas: GraphicsContext) {
        guard orbitIn > 0 else { return }
        var context = canvas
        if reduceMotion { context.opacity = orbitIn }
        let drawn = reduceMotion ? 1 : smooth(orbitIn)
        for arc in LogoArt.orbitArcs {
            context.stroke(arc.trimmedPath(from: 0, to: drawn), with: .color(LogoArt.orbitGray),
                           style: StrokeStyle(lineWidth: 8.67, lineCap: .round))
        }
        context.opacity = electronIn
        for center in LogoArt.electrons {
            context.fill(LogoArt.circle(at: center, radius: 7.33), with: .color(LogoArt.orbitGray))
        }
    }

    /// النجمة تدخل من فتحة الجبهة، ورؤوسها تنعم وهي تمشي لين تصير دائرة
    private func drawStarFlight(in canvas: GraphicsContext) {
        guard starIn > 0 else { return }
        let travel = smooth(flight)
        let position = LogoArt.flightPoint(at: travel)

        // هالة تتوسّع وتختفي لحظة الوصول
        if settle > 0, settle < 1 {
            var halo = canvas
            halo.opacity = 0.45 * (1 - settle)
            halo.fill(LogoArt.circle(at: position, radius: 32 + 50 * smooth(settle)),
                      with: .color(LogoArt.yellow))
        }

        let roundness = pow(min(travel / 0.92, 1), 0.8)
        let squeeze = 1 - 0.18 * sin(travel * .pi)                     // تصغر شوي وهي تعبر الجبهة
        let pulse = 1 + 0.22 * sin(settle * .pi)
        let grow = overshoot(starIn) * squeeze * pulse
        guard grow > 0 else { return }

        var context = canvas
        context.opacity = min(starIn * 2, 1)
        context.translateBy(x: position.x, y: position.y)
        context.rotate(by: .degrees(-45 * (1 - smooth(starIn))))       // لمعة خفيفة وهي تظهر
        context.scaleBy(x: grow, y: grow)
        context.fill(LogoArt.starToCircle(roundness), with: .color(LogoArt.yellow))
    }

    /// "تقليل الحركة": النجمة تتلاشى والنواة تظهر مكانها داخل الراس بدون طيران
    private func drawStarFade(in canvas: GraphicsContext) {
        var star = canvas
        star.opacity = smooth(starIn) * (1 - smooth(flight))
        star.translateBy(x: LogoArt.starCenter.x, y: LogoArt.starCenter.y)
        star.fill(LogoArt.starToCircle(0), with: .color(LogoArt.yellow))

        var nucleus = canvas
        nucleus.opacity = smooth(flight)
        nucleus.translateBy(x: LogoArt.nucleusCenter.x, y: LogoArt.nucleusCenter.y)
        nucleus.fill(LogoArt.starToCircle(1), with: .color(LogoArt.yellow))
    }
}

// MARK: - LogoArt (نفس أشكال وألوان ملف الشعار SVG، على مساحة 1024×1024)

private enum LogoArt {
    static let canvasSize: CGFloat = 1024

    static let yellow    = Color(hex: 0xFFB800)
    static let orbitGray = Color(hex: 0x838998)

    static let starCenter    = CGPoint(x: 436.67, y: 328.33)
    static let nucleusCenter = CGPoint(x: 725.33, y: 371.33)

    struct Dot {
        let center: CGPoint
        let radius: CGSize
        let color: Color
    }

    /// من الأقرب لليد إلى الأقرب للنجمة
    static let dots: [Dot] = [
        Dot(center: CGPoint(x: 253.6, y: 581.33), radius: CGSize(width: 19.2, height: 18.67), color: Color(hex: 0x918F8F)),
        Dot(center: CGPoint(x: 281.6, y: 496), radius: CGSize(width: 28.53, height: 26.67), color: Color(hex: 0xD3D1D1)),
        Dot(center: CGPoint(x: 343.33, y: 412), radius: CGSize(width: 32.4, height: 30), color: .white),
    ]

    static let electrons = [CGPoint(x: 800, y: 296), CGPoint(x: 650.67, y: 448)]

    static func circle(at center: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                               width: radius * 2, height: radius * 2))
    }

    /// مسار النجمة: قوس خفيف يمر من نص فتحة الجبهة
    static func flightPoint(at t: CGFloat) -> CGPoint {
        let bend = CGPoint(x: 580, y: 290)
        let a = (1 - t) * (1 - t), b = 2 * t * (1 - t), c = t * t
        return CGPoint(x: a * starCenter.x + b * bend.x + c * nucleusCenter.x,
                       y: a * starCenter.y + b * bend.y + c * nucleusCenter.y)
    }

    // النجمة والدائرة كلها ٤ منحنيات بنفس الترتيب، فنقدر نمزج بينهم نقطة بنقطة
    private static let starPoints: [CGPoint] = [
        CGPoint(x: 0, y: -70.67),
        CGPoint(x: 12, y: -32), CGPoint(x: 26.67, y: -14.67), CGPoint(x: 68, y: 0),
        CGPoint(x: 26.67, y: 14.67), CGPoint(x: 12, y: 32), CGPoint(x: 0, y: 72),
        CGPoint(x: -12, y: 32), CGPoint(x: -26.67, y: 14.67), CGPoint(x: -69.33, y: 0),
        CGPoint(x: -26.67, y: -14.67), CGPoint(x: -12, y: -32), CGPoint(x: 0, y: -70.67),
    ]
    private static let circlePoints: [CGPoint] = [
        CGPoint(x: 0, y: -32),
        CGPoint(x: 17.67, y: -32), CGPoint(x: 32, y: -17.67), CGPoint(x: 32, y: 0),
        CGPoint(x: 32, y: 17.67), CGPoint(x: 17.67, y: 32), CGPoint(x: 0, y: 32),
        CGPoint(x: -17.67, y: 32), CGPoint(x: -32, y: 17.67), CGPoint(x: -32, y: 0),
        CGPoint(x: -32, y: -17.67), CGPoint(x: -17.67, y: -32), CGPoint(x: 0, y: -32),
    ]

    /// 0 = نجمة، 1 = نواة دائرية (المركز عند نقطة الصفر)
    static func starToCircle(_ amount: CGFloat) -> Path {
        let p = zip(starPoints, circlePoints).map { star, circle in
            CGPoint(x: star.x + (circle.x - star.x) * amount,
                    y: star.y + (circle.y - star.y) * amount)
        }
        var path = Path()
        path.move(to: p[0])
        for i in stride(from: 1, to: p.count, by: 3) {
            path.addCurve(to: p[i + 2], control1: p[i], control2: p[i + 1])
        }
        path.closeSubpath()
        return path
    }

    static let head = Path { path in
        path.move(to: CGPoint(x: 528, y: 246.67))
        path.addCurve(to: CGPoint(x: 710.67, y: 145.33),
                      control1: CGPoint(x: 572, y: 182.67), control2: CGPoint(x: 633.33, y: 145.33))
        path.addCurve(to: CGPoint(x: 941.33, y: 384),
                      control1: CGPoint(x: 837.33, y: 145.33), control2: CGPoint(x: 941.33, y: 252))
        path.addCurve(to: CGPoint(x: 869.33, y: 564),
                      control1: CGPoint(x: 941.33, y: 450.67), control2: CGPoint(x: 912, y: 510.67))
        path.addCurve(to: CGPoint(x: 829.33, y: 680),
                      control1: CGPoint(x: 838.67, y: 601.33), control2: CGPoint(x: 825.33, y: 634.67))
        path.move(to: CGPoint(x: 532, y: 388))
        path.addLine(to: CGPoint(x: 526.67, y: 417.33))
        path.addCurve(to: CGPoint(x: 517.33, y: 440),
                      control1: CGPoint(x: 525.33, y: 425.33), control2: CGPoint(x: 521.33, y: 433.33))
        path.addLine(to: CGPoint(x: 472, y: 517.33))
        path.addCurve(to: CGPoint(x: 485.33, y: 540),
                      control1: CGPoint(x: 465.33, y: 528), control2: CGPoint(x: 473.33, y: 540))
        path.addLine(to: CGPoint(x: 532, y: 540))
        path.addLine(to: CGPoint(x: 532, y: 601.33))
        path.addCurve(to: CGPoint(x: 589.33, y: 657.33),
                      control1: CGPoint(x: 532, y: 634.67), control2: CGPoint(x: 554.67, y: 657.33))
        path.addLine(to: CGPoint(x: 652, y: 657.33))
        path.addLine(to: CGPoint(x: 652, y: 720))
    }

    static let palm = Path { path in
        path.move(to: CGPoint(x: 401.33, y: 840))
        path.addLine(to: CGPoint(x: 373.33, y: 794.67))
        path.addLine(to: CGPoint(x: 306.67, y: 769.33))
        path.addCurve(to: CGPoint(x: 212, y: 710.67),
                      control1: CGPoint(x: 268, y: 754.67), control2: CGPoint(x: 240, y: 737.33))
        path.addLine(to: CGPoint(x: 122.67, y: 626.67))
        path.addCurve(to: CGPoint(x: 158.67, y: 593.33),
                      control1: CGPoint(x: 97.33, y: 602.67), control2: CGPoint(x: 128, y: 569.33))
        path.addLine(to: CGPoint(x: 257.33, y: 670.67))
        path.addLine(to: CGPoint(x: 317.33, y: 698.67))
        path.addLine(to: CGPoint(x: 289.33, y: 668))
        path.addCurve(to: CGPoint(x: 325.33, y: 636),
                      control1: CGPoint(x: 265.33, y: 642.67), control2: CGPoint(x: 300, y: 614.67))
        path.addLine(to: CGPoint(x: 396, y: 698.67))
        path.addCurve(to: CGPoint(x: 445.33, y: 768),
                      control1: CGPoint(x: 417.33, y: 717.33), control2: CGPoint(x: 433.33, y: 741.33))
        path.addLine(to: CGPoint(x: 500, y: 806.67))
        path.addCurve(to: CGPoint(x: 494.67, y: 836),
                      control1: CGPoint(x: 512, y: 816), control2: CGPoint(x: 509.33, y: 830.67))
        path.addLine(to: CGPoint(x: 432, y: 852))
        path.addCurve(to: CGPoint(x: 401.33, y: 840),
                      control1: CGPoint(x: 418.67, y: 856), control2: CGPoint(x: 408, y: 850.67))
        path.closeSubpath()
    }

    static let orbitArcs: [Path] = [
        Path { path in
            path.move(to: CGPoint(x: 634.67, y: 428))
            path.addCurve(to: CGPoint(x: 649.01, y: 296.73),
                          control1: CGPoint(x: 608.53, y: 386.19), control2: CGPoint(x: 614.46, y: 331.91))
            path.addCurve(to: CGPoint(x: 780, y: 280),
                          control1: CGPoint(x: 683.56, y: 261.55), control2: CGPoint(x: 737.72, y: 254.63))
        },
        Path { path in
            path.move(to: CGPoint(x: 816, y: 316))
            path.addCurve(to: CGPoint(x: 801.66, y: 447.27),
                          control1: CGPoint(x: 842.13, y: 357.81), control2: CGPoint(x: 836.2, y: 412.09))
            path.addCurve(to: CGPoint(x: 670.67, y: 464),
                          control1: CGPoint(x: 767.11, y: 482.45), control2: CGPoint(x: 712.95, y: 489.37))
        },
    ]
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    SplashView { }
}
