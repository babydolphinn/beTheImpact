//
//  FunctionsQuizView.swift
//  View — تحدي الدرس ٢: أي جزء يقوم بهذه الوظيفة؟
//

import SwiftUI

struct FunctionsQuizView: View {
    @Environment(AppRouter.self) private var router
    @State private var viewModel: FunctionsQuizViewModel
    @State private var shake: CellPart?

    init(lesson: Lesson) {
        _viewModel = State(initialValue: FunctionsQuizViewModel(lesson: lesson))
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(spacing: DS.Space.lg) {
                    functionCard
                        .id(viewModel.index)
                        .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity),
                                                removal: .opacity))

                    Label("أي جزء يقوم بهذه الوظيفة؟", systemImage: "hand.tap")
                        .font(DS.Font.label)
                        .foregroundStyle(DS.Color.textSecondary)

                    HStack(spacing: DS.Space.md) {
                        ForEach(viewModel.question.options, id: \.self) { part in
                            OptionCard(part: part, status: status(of: part)) { choose(part) }
                                .modifier(Shake(animatableData: shake == part ? 1 : 0))
                        }
                    }
                    .id("options\(viewModel.index)")
                }
                .padding(.horizontal, DS.Space.lg)
                .padding(.vertical, DS.Space.lg)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomButton }
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .animation(.snappy(duration: 0.35), value: viewModel.index)
        .animation(.snappy(duration: 0.25), value: viewModel.solved)
        .sensoryFeedback(.error, trigger: viewModel.mistakes)
        .sensoryFeedback(.success, trigger: viewModel.correctCount)
    }

    // MARK: Header — رجوع + العنوان + النقاط، وتحتها الطاقة والتقدّم

    private var header: some View {
        VStack(spacing: DS.Space.md) {
            TopBar(title: "وظائف الخلايا") { router.pop() }
                .overlay(alignment: .bottomLeading) {
                    HStack(spacing: DS.Space.xs) {
                        Text(verbatim: "+\(viewModel.points)")
                            .contentTransition(.numericText())
                        Image(systemName: "star.fill").font(.system(size: 12))
                    }
                    .font(DS.Font.readex(.semibold, 14, relativeTo: .caption))
                    .foregroundStyle(DS.Color.textPrimary)
                    .frame(minWidth: 82, minHeight: 30)
                    .background(DS.Color.amberSoft, in: Capsule())
                    .overlay(Capsule().strokeBorder(DS.Color.amber, lineWidth: 1.5))
                    .padding(.bottom, 7)
                    .animation(.snappy, value: viewModel.points)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("نقاطك \(viewModel.points)")
                }

            HStack(spacing: DS.Space.xs) {
                ForEach(viewModel.questions.indices, id: \.self) { i in
                    Capsule()
                        .fill(i < viewModel.index || (i == viewModel.index && viewModel.solved)
                              ? DS.Color.amber : (i == viewModel.index ? DS.Color.actionPrimary : DS.Color.dotInactive))
                        .frame(height: 6)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("السؤال \(viewModel.index + 1) من \(viewModel.questions.count)")
        }
        .padding(.horizontal, DS.Space.lg)
        .padding(.bottom, DS.Space.sm)
    }

    // MARK: الوظيفة — مقطع الإشارة + الرمز + الجملة

    private var functionCard: some View {
        let part = viewModel.question.answer
        return VStack(spacing: DS.Space.md) {
            if let video = part.functionVideoName {
                SignClipView(resource: video)
                    .frame(height: 170)
                    .id(video)
            }
            HStack(spacing: DS.Space.md) {
                Image(systemName: part.functionIcon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(DS.Color.textPrimary)
                    .frame(width: 48, height: 48)
                    .background(DS.Color.amberSoft, in: Circle())
                    .overlay(Circle().strokeBorder(DS.Color.amber, lineWidth: 2))
                    .accessibilityHidden(true)
                Text(viewModel.question.text)
                    .font(DS.Font.readex(.bold, 19, relativeTo: .title3))
                    .foregroundStyle(DS.Color.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(DS.Space.md)
        .background(DS.Color.bgPrimary, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(DS.Color.borderSubtle, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("الوظيفة: \(viewModel.question.text)")
    }

    // MARK: Bottom — التالي / إنهاء (يطلع بعد الجواب الصح)

    @ViewBuilder
    private var bottomButton: some View {
        if viewModel.solved {
            ChallengeButton(title: viewModel.isLast ? "إنهاء" : "التالي", kind: .amber) {
                if viewModel.isLast { viewModel.finish(router: router) } else { viewModel.next() }
            }
            .padding(.horizontal, DS.Space.lg)
            .padding(.vertical, DS.Space.sm)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // MARK: Helpers

    private func status(of part: CellPart) -> OptionCard.Status {
        if viewModel.solved && part == viewModel.question.answer { return .correct }
        if viewModel.wrongPicks.contains(part) { return .wrong }
        if viewModel.solved { return .dimmed }
        return .idle
    }

    private func choose(_ part: CellPart) {
        let wasWrong = part != viewModel.question.answer
        viewModel.pick(part)
        if wasWrong {
            withAnimation(.linear(duration: 0.4)) { shake = part }
            Task { try? await Task.sleep(for: .seconds(0.45)); shake = nil }
        }
    }
}

// MARK: - كرت الجزء (صورة + اسم)

private struct OptionCard: View {
    enum Status { case idle, correct, wrong, dimmed }

    let part: CellPart
    let status: Status
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: DS.Space.sm) {
                CellPartArt(part: part)
                    .frame(width: 54, height: 54)
                Text(part.title)
                    .font(DS.Font.readex(.semibold, 13, relativeTo: .caption))
                    .foregroundStyle(DS.Color.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 132)
            .background(background, in: RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18).strokeBorder(border, lineWidth: status == .idle ? 1.5 : 2.5)
            }
            .overlay(alignment: .topTrailing) { badge }
            .opacity(status == .dimmed ? 0.45 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(status != .idle)
        .accessibilityLabel(part.title)
        .accessibilityValue(status == .correct ? "صحيح" : status == .wrong ? "خطأ" : "")
    }

    private var background: Color {
        switch status {
        case .correct: DS.Color.amberSoft
        case .wrong:   DS.Color.error.opacity(0.08)
        default:       DS.Color.bgPrimary
        }
    }

    private var border: Color {
        switch status {
        case .correct: DS.Color.amber
        case .wrong:   DS.Color.error
        default:       DS.Color.dotInactive
        }
    }

    @ViewBuilder private var badge: some View {
        if status == .correct || status == .wrong {
            Image(systemName: status == .correct ? "checkmark" : "xmark")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(status == .correct ? DS.Color.amber : DS.Color.error, in: Circle())
                .offset(x: 6, y: -6)
                .transition(.scale.combined(with: .opacity))
        }
    }
}

/// هزّة خفيفة للاختيار الغلط
private struct Shake: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 8 * sin(animatableData * .pi * 4), y: 0))
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    FunctionsQuizView(lesson: Lesson(id: 2, title: "وظائف الخلايا", status: .current))
        .environment(AppRouter())
}
