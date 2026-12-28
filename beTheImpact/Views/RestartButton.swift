//
//  RestartButton.swift
//  زر صغير "ابدأ من جديد" — يظهر بس لو الطالب عنده تقدّم محفوظ في المرحلة
//

import SwiftUI

struct RestartButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("ابدأ من جديد", systemImage: "arrow.counterclockwise")
                .font(DS.Font.readex(.medium, 13, relativeTo: .caption))
                .foregroundStyle(DS.Color.textSecondary)
                .padding(.horizontal, DS.Space.md)
                .frame(minHeight: 32)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityHint("يمسح اللي اكتشفته في هذي المرحلة")
    }
}
