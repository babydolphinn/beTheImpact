//
//  Components.swift
//  مكوّنات مشتركة بين الشاشات
//

import SwiftUI

// MARK: - TopBar

struct TopBar: View {
    var title: String? = nil              // بدون عنوان = زر الرجوع بس
    var onBack: (() -> Void)? = nil       // بدون رجوع = مساحة فاضية بنفس الارتفاع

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
            }

            Spacer()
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
            Image(systemName: "chevron.backward")       // ينعكس تلقائيًا في RTL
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
                .frame(height: 56)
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
                .frame(height: 48)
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
