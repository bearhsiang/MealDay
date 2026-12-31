import SwiftUI

@main
struct MealDayApp: App {
    @StateObject private var store: MealStore

    init() {
        let isUITesting = ProcessInfo.processInfo.arguments.contains("--ui-testing")
        _store = StateObject(wrappedValue: MealStore(uiTesting: isUITesting))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .tint(Color(red: 0.18, green: 0.43, blue: 0.34))
                .preferredColorScheme(.light)
        }
    }
}
