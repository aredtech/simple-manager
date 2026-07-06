import AppKit
import Foundation

struct AppItem: Identifiable, Equatable {
    let id: pid_t
    let name: String
    let bundleIdentifier: String?
    let icon: NSImage?

    static func == (lhs: AppItem, rhs: AppItem) -> Bool { lhs.id == rhs.id }

    var isSelf: Bool { SelfExclusion.isSelf(bundleIdentifier: bundleIdentifier) }
}