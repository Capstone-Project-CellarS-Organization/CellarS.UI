import SwiftUI

@main
struct CellarS_UIApp: App {
    @AppStorage("cellars.appearance") private var appearance = 0
    @AppStorage("cellars.interfaceTextSize") private var interfaceTextSize = 1.0

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(
                    appearance == 1 ? .light :
                    appearance == 2 ? .dark : nil
                )
                .dynamicTypeSize(
                    interfaceTextSize < 0.90 ? .xSmall :
                    interfaceTextSize < 0.98 ? .small :
                    interfaceTextSize < 1.08 ? .medium :
                    interfaceTextSize < 1.18 ? .large :
                    interfaceTextSize < 1.30 ? .xLarge : .xxLarge
                )
        }
    }
}
