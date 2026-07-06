import Foundation

enum SelfExclusion {
    static var currentBundleIdentifier: String? {
        Bundle.main.bundleIdentifier
    }

    static func isSelf(bundleIdentifier: String?) -> Bool {
        guard let bid = bundleIdentifier else { return false }
        return bid == currentBundleIdentifier
    }
}