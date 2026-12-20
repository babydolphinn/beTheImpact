//
//  MyApp.swift
//  نقطة البداية للتطبيق
//

import SwiftUI

@main struct MyApp: App {
    init() {
        FontRegistrar.registerBundledFonts()   // خط Readex Pro من Resources/Fonts
    }

    var body: some Scene {
        WindowGroup {
            RootView()                          // 02a المرحلة → 02b الفصل → 03a الخريطة
        }
    }
}
