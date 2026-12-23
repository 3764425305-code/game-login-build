import SwiftUI

@main
struct GameLoginApp: App {
    @StateObject private var store = AppStore()
    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(store)
                .tint(Tokens.primary(dark: false))
        }
    }
}
