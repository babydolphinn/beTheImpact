//
//  ChallengeResultView.swift
//  View — 07d نجحت / 07b تخطّيت التحدي — حسب تصميم Sketch (صفحة ghadeer)
//

import SwiftUI

struct ChallengeResultView: View {
    @Environment(AppRouter.self) private var router
    @State private var isRevealed = false

    let lesson: Lesson
    let outcome: ChallengeOutcome

    private var isSkipped: Bool { outcome == .skipped }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text("أكملت التحدي")
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textSecondary)
                    .opacity(isSkipped ? 0 : 1)              // 07b بدون هذا السطر
                    .accessibilityHidden(isSkipped)

                StarsRow(filled: isRevealed ? outcome.stars : 0)
                    .padding(.top, 44)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(outcome.stars) من \(BuildCellViewModel.maxStars) نجوم")

                // الرسالة ثابتة مهما كان عدد النجوم
                Text(isSkipped ? "تخطّيت التحدي" : "أحسنت!")
                    .font(DS.Font.readex(isSkipped ? .regular : .bold, 34, relativeTo: .largeTitle))
                    .foregroundStyle(DS.Color.textPrimary)
                    .padding(.top, DS.Space.sm)
                    .accessibilityAddTraits(.isHeader)

                badge
                    .padding(.top, DS.Space.md)

                PointsPill(text: isSkipped ? "٠ نقطة" : "+\(outcome.points.arabicDigits) نقطة")
                    .padding(.top, 22)

                UnlockCard(title: "الدرس \((lesson.id + 1).arabicDigits)", isOpen: isRevealed)
                    .padding(.top, 31)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, DS.Space.lg)
            .padding(.top, DS.Space.xl)
            .padding(.bottom, DS.Space.lg)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ChallengeButton(title: "العودة إلى الخريطة") { router.popToMap() }
                .padding(.horizontal, DS.Space.lg)
                .padding(.vertical, DS.Space.sm)
        }
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
        .sensoryFeedback(.success, trigger: isRevealed) { _, revealed in revealed && !isSkipped }
        .task {
            try? await Task.sleep(for: .milliseconds(350))
            isRevealed = true
        }
    }

    private var badge: some View {
        Text(isSkipped ? "✔️" : "🏅")
            .font(.system(size: 56))
            .frame(width: 145, height: 145)
            .background(isSkipped ? DS.Color.dotInactive : DS.Color.amberSoft, in: Circle())
            .overlay {
                Circle().strokeBorder(isSkipped ? DS.Color.textPrimary : DS.Color.amber, lineWidth: 5)
            }
            .accessibilityHidden(true)
    }
}

// MARK: - النجوم (تمتلئ من اليمين)

private struct StarsRow: View {
    let filled: Int

    var body: some View {
        HStack(spacing: 14) {
            ForEach(0..<BuildCellViewModel.maxStars, id: \.self) { i in
                Image(systemName: "star.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(i < filled ? DS.Color.amber : DS.Color.dotInactive)
                    .scaleEffect(i < filled ? 1 : 0.92)
                    .animation(.bouncy(duration: 0.45).delay(Double(i) * 0.18), value: filled)
                    .offset(y: i == 1 ? -7 : 7)              // النجمة الوسطى أعلى
            }
        }
        .frame(height: 58)
    }
}

// MARK: - كرت الدرس اللي انفتح

private struct UnlockCard: View {
    let title: String
    let isOpen: Bool

    var body: some View {
        HStack(spacing: DS.Space.md) {
            Image(systemName: isOpen ? "lock.open" : "lock")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(DS.Color.textPrimary)
                .contentTransition(.symbolEffect(.replace))
                .animation(.snappy, value: isOpen)
                .frame(width: 52, height: 52)
                .background(DS.Color.skySoft, in: Circle())
            Text(title)
                .font(DS.Font.headline)
                .foregroundStyle(DS.Color.textPrimary)
            Spacer()
        }
        .padding(.horizontal, DS.Space.lg)
        .frame(minHeight: 76)
        .background(DS.Color.bgPrimary, in: RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22).strokeBorder(DS.Color.borderSubtle, lineWidth: 1.5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("انفتح \(title)")
    }
}

// MARK: - أرقام عربية (١٢٣)

private extension Int {
    var arabicDigits: String {
        formatted(.number.grouping(.never).locale(Locale(identifier: "ar_SA@numbers=arab")))
    }
}

#Preview("07d نجحت") {
    let _ = FontRegistrar.registerBundledFonts()
    ChallengeResultView(lesson: Lesson(id: 1, title: "عالم الخلايا", status: .current),
                        outcome: .passed(stars: 2))
        .environment(AppRouter())
}

#Preview("07b تخطّيت") {
    let _ = FontRegistrar.registerBundledFonts()
    ChallengeResultView(lesson: Lesson(id: 1, title: "عالم الخلايا", status: .current),
                        outcome: .skipped)
        .environment(AppRouter())
}
