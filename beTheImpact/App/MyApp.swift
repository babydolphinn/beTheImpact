//
//  MyApp.swift
//  نقطة البداية للتطبيق
//

import SwiftUI
import SwiftData

@main struct MyApp: App {
    @State private var isShowingSplash = true

    init() {
        FontRegistrar.registerBundledFonts()   // خط Readex Pro من Resources/Fonts
        CellWorldAssets.shared.preload()       // تحميل المشهد ثلاثي الأبعاد من أول تشغيل، فيكون جاهز لما يفتح الدرس
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()                      // 02a المرحلة → 02b الفصل → 03a الخريطة
                    .accessibilityHidden(isShowingSplash)

                if isShowingSplash {            // حركة الشعار أول ما ينفتح التطبيق
                    SplashView {
                        withAnimation(.easeOut(duration: 0.4)) { isShowingSplash = false }
                    }
                    .transition(.opacity)
                    .zIndex(1)
                }
            }
            .modelContainer(AppDatabase.container)     // SwiftData: تقدّم الطالب ومرحلته محفوظين على الجهاز
        }
    }
}
