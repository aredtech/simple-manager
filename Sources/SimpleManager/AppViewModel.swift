import AppKit
import Foundation
import SwiftUI

@MainActor
final class AppViewModel: ObservableObject {
    @Published private(set) var apps: [AppItem] = []
    @Published var selected: Set<pid_t> = []
    @Published private(set) var quitting: Set<pid_t> = []

    private let pm: ProcessManager
    private var launchObserver: NSObjectProtocol?
    private var terminateObserver: NSObjectProtocol?

    init(pm: ProcessManager = .shared) {
        self.pm = pm
    }

    func onAppear() {
        refresh()
        let center = NSWorkspace.shared.notificationCenter
        launchObserver = center.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        terminateObserver = center.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    func onDisappear() {
        let center = NSWorkspace.shared.notificationCenter
        if let o = launchObserver { center.removeObserver(o) }
        if let o = terminateObserver { center.removeObserver(o) }
        launchObserver = nil
        terminateObserver = nil
    }

    func refresh() {
        apps = pm.runningApps()
        let valid = Set(apps.map(\.id))
        selected = selected.intersection(valid)
        quitting = quitting.intersection(valid)
    }

    func toggle(_ item: AppItem) {
        if selected.contains(item.id) {
            selected.remove(item.id)
        } else {
            selected.insert(item.id)
        }
    }

    func selectAll() {
        selected = Set(apps.map(\.id))
    }

    func clearSelection() {
        selected.removeAll()
    }

    var allSelected: Bool { !apps.isEmpty && selected.count == apps.count }
    var noneSelected: Bool { selected.isEmpty }

    func forceQuitSelected() {
        let targets = apps.filter { selected.contains($0.id) }
        Task {
            for t in targets { quitting.insert(t.id) }
            await withTaskGroup(of: Void.self) { group in
                for t in targets {
                    group.addTask { [weak self] in
                        _ = await self?.pm.quit(t)
                    }
                }
            }
            quitting = []
            selected = []
            refresh()
        }
    }

    func forceQuitAll() {
        selected = Set(apps.map(\.id))
        forceQuitSelected()
    }

    /// Bring the given app to the foreground.
    @discardableResult
    func openApp(_ item: AppItem) -> Bool {
        guard let app = NSRunningApplication(processIdentifier: item.id) else { return false }
        return app.activate(options: [.activateAllWindows])
    }
}