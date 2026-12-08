import SwiftUI

@main struct OnDeviceAIApp: App {
    @State private var dependencies = AppCompositionRoot()

    var body: some Scene {
        WindowGroup {
            HomeView(dependencies: dependencies)
        }
    }
}
