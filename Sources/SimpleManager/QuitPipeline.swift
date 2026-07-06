import Foundation

enum QuitOutcome {
    case terminated
    case forced
    case failed
}

enum QuitPipeline {
    /// Graceful quit first, then force after `graceSeconds`.
    /// - Parameters:
    ///   - terminate: graceful quit (e.g. NSRunningApplication.terminate()).
    ///   - forceTerminate: SIGKILL-equivalent (e.g. forceTerminate()).
    ///   - isTerminated: polled after the graceful wait.
    ///   - graceSeconds: how long to wait after graceful before forcing.
    ///   - sleep: async sleep injection point for testability.
    static func run(
        terminate: @escaping () -> Void,
        forceTerminate: @escaping () -> Void,
        isTerminated: @escaping () -> Bool,
        graceSeconds: Int,
        sleep: @escaping (UInt64) async -> Void = { nanos in
            try? await Task.sleep(nanoseconds: nanos)
        }
    ) async -> Bool {
        terminate()
        await sleep(UInt64(graceSeconds) * 1_000_000_000)
        if isTerminated() {
            return false
        }
        forceTerminate()
        return true
    }
}