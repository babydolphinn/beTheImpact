import SwiftUI

@main struct MyApp: App {
    init() {
        FontRegistrar.registerBundledFonts()   // خط Readex Pro من مجلد Fonts
    }

    var body: some Scene {
        WindowGroup {
            RootView()                          // 02a اختيار المرحلة → 02b اختيار الفصل → الخريطة
        }
    }
}
