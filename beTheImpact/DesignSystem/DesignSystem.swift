//
//  DesignSystem.swift
//  الألوان والمسافات والخطوط — من صفحة Design System في Sketch
//

import SwiftUI
import CoreText

// MARK: - Tokens

enum DS {
    enum Color {
        static let bgPrimary     = SwiftUI.Color(hex: 0xFFFFFF)
        static let bgSecondary   = SwiftUI.Color(hex: 0xF7FAFC)
        static let textPrimary   = SwiftUI.Color(hex: 0x1E3A5F)
        static let textSecondary = SwiftUI.Color(hex: 0x5B6B7F)
        static let actionPrimary = SwiftUI.Color(hex: 0x1E3A5F)
        static let actionPressed = SwiftUI.Color(hex: 0x172C49)
        static let skySoft       = SwiftUI.Color(hex: 0xE0F2FE)
        static let borderSubtle  = SwiftUI.Color(hex: 0xE2E8F0)
        static let dotInactive   = SwiftUI.Color(hex: 0xCBD5E1)
        static let iconSoftBg    = SwiftUI.Color(hex: 0xE8EEF5)
        static let sky           = SwiftUI.Color(hex: 0x38BDF8)
        static let skyLight      = SwiftUI.Color(hex: 0xBAE6FD)
        static let amber         = SwiftUI.Color(hex: 0xF59E0B)
        static let amberSoft     = SwiftUI.Color(hex: 0xFEF3C7)
        static let lockedBg      = SwiftUI.Color(hex: 0xF1F5F9)
        static let lockedIcon    = SwiftUI.Color(hex: 0x94A3B8)
        static let error         = SwiftUI.Color(hex: 0xD70015)

        // شاشات التحدي (07)
        static let navySoft      = SwiftUI.Color(hex: 0x274A73)
        static let navyMuted     = SwiftUI.Color(hex: 0x4A6C93)
        static let stage         = SwiftUI.Color(hex: 0xEEF6FD)

        // أجزاء الخلية
        static let cytoplasm     = SwiftUI.Color(hex: 0xE0F4FE)
        static let nucleus       = SwiftUI.Color(hex: 0x8E7CC3)
        static let nucleusSoft   = SwiftUI.Color(hex: 0xD9D2F0)
        static let mito          = SwiftUI.Color(hex: 0xE0A987)
        static let mitoSoft      = SwiftUI.Color(hex: 0xF2D3BE)
        static let cytoplasmEdge = SwiftUI.Color(hex: 0x8CCBEB)
        static let chromosome    = SwiftUI.Color(hex: 0x6F57AE)
    }

    enum Space {
        static let xs: CGFloat  = 4
        static let sm: CGFloat  = 8
        static let md: CGFloat  = 12
        static let lg: CGFloat  = 16   // هامش الشاشة
        static let xl: CGFloat  = 24
        static let xxl: CGFloat = 32
        static let bottomAction: CGFloat = 28   // مسافة الزر السفلي عن خط الآيفون (Home indicator)
    }

    enum Font {
        static func readex(_ weight: SwiftUI.Font.Weight, _ size: CGFloat,
                           relativeTo style: SwiftUI.Font.TextStyle) -> SwiftUI.Font {
            let name: String
            switch weight {
            case .bold:     name = "ReadexPro-Bold"
            case .semibold: name = "ReadexPro-SemiBold"
            case .medium:   name = "ReadexPro-Medium"
            default:        name = "ReadexPro-Regular"
            }
            return .custom(name, size: size, relativeTo: style)
        }

        static let title1   = readex(.bold, 28, relativeTo: .title)        // العلوم
        static let title2   = readex(.bold, 22, relativeTo: .title2)       // اختر المرحلة الدراسية
        static let title3   = readex(.semibold, 20, relativeTo: .title3)   // عنوان الشريط العلوي
        static let headline = readex(.semibold, 18, relativeTo: .headline) // نص الخيار
        static let button   = readex(.semibold, 17, relativeTo: .body)
        static let label    = readex(.semibold, 15, relativeTo: .subheadline) // نص الأزرار الصغيرة
        static let caption  = readex(.medium, 14, relativeTo: .caption)    // فلنتعلم معاً
    }
}

// MARK: - Font registration

enum FontRegistrar {
    static func registerBundledFonts() {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [])
                 + (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: "Fonts") ?? [])
        guard !urls.isEmpty else { return }
        CTFontManagerRegisterFontURLs(urls as CFArray, .process, true, nil)
    }
}

// MARK: - Color(hex:)

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red:   Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8)  & 0xFF) / 255,
                  blue:  Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}
