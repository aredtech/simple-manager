import SwiftUI

@main
struct SimpleManagerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 440, minHeight: 400)
        }
        .windowResizability(.contentSize)
    }
}