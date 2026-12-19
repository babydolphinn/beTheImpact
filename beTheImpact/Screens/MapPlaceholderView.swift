//
//  MapPlaceholderView.swift
//  مكان مؤقت لشاشة 03a الخريطة — بنبدّله بالتصميم الحقيقي لاحقًا
//

import SwiftUI

struct MapPlaceholderView: View {
    let grade: Grade
    let semester: Semester
    var onBack: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            TopBar(title: "العلوم", onBack: onBack)

            Spacer()

            VStack(spacing: DS.Space.md) {
                Image(systemName: "map")
                    .font(.system(size: 48, weight: .regular))
                    .foregroundStyle(DS.Color.textPrimary)
                Text("\(grade.rawValue) · \(semester.rawValue)")
                    .font(DS.Font.headline)
                    .foregroundStyle(DS.Color.textPrimary)
                Text("03a الخريطة — قريبًا")
                    .font(DS.Font.caption)
                    .foregroundStyle(DS.Color.textSecondary)
            }

            Spacer()
        }
        .padding(.horizontal, DS.Space.lg)
        .frame(maxWidth: .infinity)
        .background(DS.Color.bgSecondary.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    let _ = FontRegistrar.registerBundledFonts()
    MapPlaceholderView(grade: .first, semester: .first)
}
