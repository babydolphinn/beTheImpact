//
//  DS.swift
//  Design System tokens — من صفحة "Design System" في Sketch
//

import SwiftUI
import CoreText

// MARK: - Design tokens (من صفحة Design System)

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
    }

    enum Space {
        static let xs: CGFloat  = 4
        static let sm: CGFloat  = 8
        static let md: CGFloat  = 12
        static let lg: CGFloat  = 16   // هامش الشاشة
        static let xl: CGFloat  = 24
        static let xxl: CGFloat = 32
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

        static let title2   = readex(.bold, 22, relativeTo: .title2)       // اختر المرحلة الدراسية
        static let title3   = readex(.semibold, 20, relativeTo: .title3)   // عنوان الشريط العلوي
        static let headline = readex(.semibold, 18, relativeTo: .headline) // نص الخيار
        static let button   = readex(.semibold, 17, relativeTo: .body)
        static let caption  = readex(.medium, 14, relativeTo: .caption)    // فلنتعلم معاً
    }
}

// MARK: - Font registration
// يسجّل خطوط Readex Pro من داخل التطبيق، فما نحتاج نعدّل Info.plist.

enum FontRegistrar {
    static func registerBundledFonts() {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [])
                 + (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: "Fonts") ?? [])
        guard !urls.isEmpty else { return }
        CTFontManagerRegisterFontURLs(urls as CFArray, .process, true, nil)
    }
}

// MARK: - Helpers

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red:   Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8)  & 0xFF) / 255,
                  blue:  Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

