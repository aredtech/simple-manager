import AppKit
import Foundation

@MainActor
final class ProcessManager {
    static let shared = ProcessManager()

    /// Running user-facing apps (Dock / Cmd-Tab visible), excluding this app itself.
    func runningApps() -> [AppItem] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .filter { !$0.isTerminated }
            .map { app in
                AppItem(
                    id: app.processIdentifier,
                    name: app.localizedName ?? "(unknown)",
                    bundleIdentifier: app.bundleIdentifier,
                    icon: app.icon
                )
            }
            .filter { !$0.isSelf }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func quit(_ item: AppItem) async -> QuitOutcome {
        guard let app = NSRunningApplication(processIdentifier: item.id) else {
            return .failed
        }
        let didForce = await QuitPipeline.run(
            terminate: { app.terminate() },
            forceTerminate: { app.forceTerminate() },
            isTerminated: { app.isTerminated },
            graceSeconds: 2
        )
        return didForce ? .forced : .terminated
    }
}