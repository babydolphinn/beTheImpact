//
//  Components.swift
//  مكوّنات مشتركة بين الشاشات
//

import SwiftUI

// MARK: - TopBar

struct TopBar: View {
    var title: String? = nil              // بدون عنوان = زر الرجوع بس
    var onBack: (() -> Void)? = nil       // بدون رجوع = مساحة فاضية بنفس الارتفاع
    var accessory: AnyView? = nil         // شي اختياري في الطرف الثاني (مثل النقاط)

    var body: some View {
        HStack(spacing: DS.Space.md) {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.backward")   // ينعكس تلقائيًا في RTL
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(DS.Color.textPrimary)
                        .frame(width: 36, height: 36)
                        .background(DS.Color.bgPrimary, in: Circle())
                        .overlay(Circle().stroke(DS.Color.borderSubtle, lineWidth: 1.5))
                        .frame(width: 44, height: 44)        // منطقة لمس ≥ 44
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("رجوع")
            } else {
                Color.clear.frame(width: 44, height: 44)
            }

            if let title {
                Text(title)
                    .font(DS.Font.title3)
                    .foregroundStyle(DS.Color.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: DS.Space.sm)

            if let accessory { accessory }
        }
        .padding(.top, DS.Space.sm)
    }
}

// MARK: - FloatingBackButton
// زر رجوع دائري أبيض بظل — فوق الصور (04a، 04b)

struct FloatingBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")           // مثل التصميم: سهم لليسار
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(DS.Color.textPrimary)
                .frame(width: 38, height: 38)
                .background(DS.Color.bgPrimary, in: Circle())
                .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                .frame(width: 44, height: 44)            // منطقة لمس ≥ 44
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("رجوع")
    }
}

// MARK: - ScreenHeader

struct ScreenHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text(title)
                .font(DS.Font.title2)
                .foregroundStyle(DS.Color.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text(subtitle)
                .font(DS.Font.caption)
                .foregroundStyle(DS.Color.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - OptionRow

struct OptionRow: View {
    let title: String
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            Text(title)
                .font(DS.Font.headline)
                .foregroundStyle(DS.Color.textPrimary)
                .frame(maxWidth: .infinity)               // النص في النص
                .frame(minHeight: 56)
                .background(isSelected ? DS.Color.skySoft : DS.Color.bgPrimary, in: Capsule())
                .overlay(
                    Capsule().stroke(isSelected ? DS.Color.actionPrimary : DS.Color.borderSubtle,
                                     lineWidth: isSelected ? 2 : 1.5)
                )
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.snappy(duration: 0.2), value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - PrimaryButton

struct PrimaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(DS.Font.button)
                .foregroundStyle(DS.Color.bgPrimary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 48)
        }
        .buttonStyle(PressableCapsuleStyle())
    }
}

struct PressableCapsuleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? DS.Color.actionPressed : DS.Color.actionPrimary,
                        in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - BottomActionArea
// الزر السفلي + النقاط بنفس المكان في كل الشاشات (فوق خط الآيفون)

struct BottomActionArea<Content: View>: View {
    var pageCount: Int? = nil             // بدون نقاط = نحجز نفس المساحة عشان الزر يبقى بنفس الارتفاع
    var pageIndex: Int = 0
    @ViewBuilder let button: () -> Content

    var body: some View {
        VStack(spacing: DS.Space.md) {
            button()
                .frame(minHeight: 48)
            if let pageCount {
                PageDots(count: pageCount, current: pageIndex)
            } else {
                Color.clear.frame(height: 8)
            }
        }
        .padding(.top, DS.Space.md)
        .padding(.bottom, DS.Space.bottomAction)
    }
}

// MARK: - TapHint
// مؤشر "اضغط هنا" — يد تنبض داخل دائرة بيضاء

struct TapHint: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(DS.Color.amber, lineWidth: 3)
                .frame(width: 52, height: 52)
                .scaleEffect(pulse ? 1.35 : 1)
                .opacity(pulse ? 0 : 0.9)
            Image(systemName: "hand.tap.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(DS.Color.textPrimary)
                .frame(width: 48, height: 48)
                .background(DS.Color.bgPrimary, in: Circle())
                .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                .scaleEffect(pulse ? 0.92 : 1)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.1).repeatForever(autoreverses: false)) { pulse = true }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - SwipeHint
// مؤشر "اسحب" — يد تتحرك يمين ويسار بين سهمين

struct SwipeHint: View {
    @State private var move = false

    var body: some View {
        HStack(spacing: DS.Space.sm) {
            Image(systemName: "chevron.left")
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 20, weight: .semibold))
                .offset(x: move ? -10 : 10)
            Image(systemName: "chevron.right")
        }
        .font(.system(size: 13, weight: .bold))
        .foregroundStyle(DS.Color.textPrimary)
        .padding(.horizontal, DS.Space.lg)
        .frame(minHeight: 40)
        .background(DS.Color.bgPrimary, in: Capsule())
        .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        .environment(\.layoutDirection, .leftToRight)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { move = true }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - PageDots

struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: DS.Space.sm) {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(i == current ? DS.Color.actionPrimary : DS.Color.dotInactive)
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("صفحة \(current + 1) من \(count)")
    }
}

// MARK: - Screen style

extension View {
    func screenStyle() -> some View {
        self
            .padding(.horizontal, DS.Space.lg)
            .background(DS.Color.bgSecondary.ignoresSafeArea())
            .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - أرقام عربية (١٢٣)

extension Int {
    var arabicDigits: String {
        formatted(.number.grouping(.never).locale(Locale(identifier: "ar_SA@numbers=arab")))
    }
}
