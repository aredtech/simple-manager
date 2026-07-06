# SimpleManager Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a native macOS SwiftUI utility that lists running user-facing apps, lets the user multi-select them, and force-quits the selection (or all apps except itself) using graceful-then-terminate semantics.

**Architecture:** Swift Package Manager project with a single executable target (`SimpleManager`) containing the SwiftUI app and ViewModel. Core process logic lives in `ProcessManager.swift` so it can be unit-tested in isolation. A build script (`Scripts/build_app.sh`) compiles the package and packages the binary into a minimal `.app` bundle with the right `Info.plist` and entitlements so it can be run from Finder/Launchpad.

**Tech Stack:** Swift 6.2, SwiftUI, AppKit (`NSWorkspace`, `NSRunningApplication`), XCTest, SwiftPM, macOS 26 SDK.

---

## Repository Layout

```
simple-manager/
├── Package.swift
├── Sources/
│   └── SimpleManager/
│       ├── SimpleManagerApp.swift     # @main SwiftUI app entry
│       ├── ContentView.swift          # main window UI
│       ├── AppRow.swift                # single app row view
│       ├── AppViewModel.swift          # ObservableObject VM
│       ├── AppItem.swift               # value type describing a running app
│       ├── ProcessManager.swift        # wraps NSWorkspace; enumerates + quits
│       ├── QuitPipeline.swift          # graceful-then-force logic (testable)
│       └── SelfExclusion.swift         # bundle-id helpers (testable)
├── Tests/
│   └── SimpleManagerTests/
│       ├── SelfExclusionTests.swift
│       └── QuitPipelineTests.swift
├── Scripts/
│   └── build_app.sh                   # builds + assembles .app bundle
└── docs/plans/...
```

---

## Task 1: Scaffold the SwiftPM project

**Files:**
- Create: `Package.swift`
- Create: `Sources/SimpleManager/Placeholder.swift`

**Step 1: Create `Package.swift`**

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SimpleManager",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "SimpleManager",
            path: "Sources/SimpleManager"
        ),
        .testTarget(
            name: "SimpleManagerTests",
            dependencies: ["SimpleManager"],
            path: "Tests/SimpleManagerTests"
        )
    ]
)
```

**Step 2: Create placeholder source**

`Sources/SimpleManager/Placeholder.swift`:

```swift
import Foundation
// Temporary. Replaced in later tasks.
```

**Step 3: Verify the empty package builds**

Run: `swift build`
Expected: build succeeds (no source yet beyond the placeholder).

**Step 4: Commit**

```bash
git init -q && git add -A && git commit -m "chore: scaffold SwiftPM package"
```

---

## Task 2: Self-exclusion helper (TDD)

**Files:**
- Create: `Sources/SimpleManager/SelfExclusion.swift`
- Create: `Tests/SimpleManagerTests/SelfExclusionTests.swift`

**Step 1: Write the failing test**

`Tests/SimpleManagerTests/SelfExclusionTests.swift`:

```swift
import XCTest
@testable import SimpleManager

final class SelfExclusionTests: XCTestCase {
    func test_isSelf_falseForForeignBundle() {
        XCTAssertFalse(SelfExclusion.isSelf(bundleIdentifier: "com.example.other"))
    }
}
```

**Step 2: Run test to verify it fails**

Run: `swift test --filter SelfExclusionTests`
Expected: FAIL — `SelfExclusion` not found.

**Step 3: Implement `SelfExclusion`**

```swift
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
```

**Step 4: Run test to verify it passes**

Run: `swift test --filter SelfExclusionTests`
Expected: PASS.

**Step 5: Commit**

```bash
git add -A && git commit -m "feat: add SelfExclusion helper"
```

---

## Task 3: `AppItem` value type

**Files:**
- Create: `Sources/SimpleManager/AppItem.swift`

**Step 1: Implement**

```swift
import Foundation

struct AppItem: Identifiable, Equatable {
    let id: pid_t
    let name: String
    let bundleIdentifier: String?
    let iconPath: String?

    var isSelf: Bool { SelfExclusion.isSelf(bundleIdentifier: bundleIdentifier) }
}
```

**Step 2: Verify package compiles**

Run: `swift build`
Expected: SUCCESS.

**Step 3: Commit**

```bash
git add -A && git commit -m "feat: add AppItem value type"
```

---

## Task 4: Quit pipeline (TDD)

**Files:**
- Create: `Sources/SimpleManager/QuitPipeline.swift`
- Create: `Tests/SimpleManagerTests/QuitPipelineTests.swift`

**Step 1: Write failing tests**

`Tests/SimpleManagerTests/QuitPipelineTests.swift`:

```swift
import XCTest
@testable import SimpleManager

final class QuitPipelineTests: XCTestCase {
    /// A fake "running app" that records calls and lets us control termination.
    final class FakeApp {
        var isTerminated = false
        var terminateCalls = 0
        var forceTerminateCalls = 0
        var refusesTermination = false
        let pid: pid_t
        init(_ pid: pid_t) { self.pid = pid }
    }

    func test_graceful_only_when_app_terminates() async {
        let app = FakeApp(100)
        let result = await QuitPipeline.run(
            terminate: { app.isTerminated = true; app.terminateCalls += 1 },
            forceTerminate: { app.isTerminated = true; app.forceTerminateCalls += 1 },
            isTerminated: { app.isTerminated },
            graceSeconds: 2,
            clock: { _ in 0 }
        )
        XCTAssertEqual(app.terminateCalls, 1)
        XCTAssertEqual(app.forceTerminateCalls, 0)
        XCTAssertTrue(result.didForce)
    }

    func test_forces_when_app_refuses() async {
        let app = FakeApp(101)
        let result = await QuitPipeline.run(
            terminate: { app.terminateCalls += 1 },
            forceTerminate: { app.isTerminated = true; app.forceTerminateCalls += 1 },
            isTerminated: { app.isTerminated },
            graceSeconds: 2,
            clock: { sleepCallsInOutcome in sleepCallsInOutcome() } // each sleep resolves
        )
        XCTAssertEqual(app.terminateCalls, 1)
        XCTAssertEqual(app.forceTerminateCalls, 1)
        XCTAssertFalse(result.didForce == false) // result.didForce == true
        XCTAssertTrue(result.didForce)
    }
}
```

**Step 2: Run test to verify it fails**

Run: `swift test --filter QuitPipelineTests`
Expected: FAIL — `QuitPipeline` not found.

**Step 3: Implement `QuitPipeline`**

```swift
import Foundation

enum QuitOutcome {
    case terminated
    case forced
    case failed
}

enum QuitPipeline {
    /// - Parameters:
    ///   - terminate: graceful quit (e.g. NSRunningApplication.terminate()).
    ///   - forceTerminate: SIGKILL-equivalent (e.g. forceTerminate()).
    ///   - isTerminated: polled after the graceful wait.
    ///   - graceSeconds: how long to wait after graceful before forcing.
    ///   - clock: async sleep function injected for testability.
    static func run(
        terminate: @escaping () -> Void,
        forceTerminate: @escaping () -> Void,
        isTerminated: @escaping () -> Bool,
        graceSeconds: Int,
        sleep: @escaping (UInt64) async -> Void = { nanos in try? await Task.sleep(nanoseconds: nanos) }
    ) async -> (didForce: Bool) {
        terminate()
        await sleep(UInt64(graceSeconds) * 1_000_000_000)
        if isTerminated() {
            return (false)
        }
        forceTerminate()
        return (true)
    }
}
```

> Note: adjust test to match the actual signature; tests are the spec — refine the test bodies in Step 1 so they compile cleanly against the final signature. The example above shows intent; the implementer should reconcile `clock:` vs `sleep:` injection.

**Step 4: Run test to verify it passes**

Run: `swift test --filter QuitPipelineTests`
Expected: PASS.

**Step 5: Commit**

```bash
git add -A && git commit -m "feat: add QuitPipeline with graceful-then-force logic"
```

---

## Task 5: ProcessManager (wraps NSRunningApplication)

**Files:**
- Create: `Sources/SimpleManager/ProcessManager.swift`

**Step 1: Implement**

```swift
import AppKit
import Foundation

@MainActor
final class ProcessManager {
    static let shared = ProcessManager()

    /// Returns running user-facing apps, excluding this app.
    func runningApps() -> [AppItem] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .filter { !$0.isTerminated }
            .map { app in
                AppItem(
                    id: app.processIdentifier,
                    name: app.localizedName ?? "(unknown)",
                    bundleIdentifier: app.bundleIdentifier,
                    iconPath: app.icon?.accessibilityDescription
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
```

**Step 2: Verify it compiles**

Run: `swift build`
Expected: SUCCESS.

**Step 3: Commit**

```bash
git add -A && git commit -m "feat: add ProcessManager"
```

---

## Task 6: AppViewModel (ObservableObject)

**Files:**
- Create: `Sources/SimpleManager/AppViewModel.swift`

**Step 1: Implement**

```swift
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
        launchObserver = center.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        terminateObserver = center.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
    }

    func onDisappear() {
        let center = NSWorkspace.shared.notificationCenter
        if let o = launchObserver { center.removeObserver(o) }
        if let o = terminateObserver { center.removeObserver(o) }
    }

    func refresh() {
        apps = pm.runningApps()
        selected.subtract(selected.filter { id in !apps.contains(where: { $0.id == id }) })
    }

    func toggle(_ item: AppItem) {
        if selected.contains(item.id) { selected.remove(item.id) }
        else { selected.insert(item.id) }
    }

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
}
```

**Step 2: Verify it compiles**

Run: `swift build`
Expected: SUCCESS.

**Step 3: Commit**

```bash
git add -A && git commit -m "feat: add AppViewModel"
```

---

## Task 7: AppRow and ContentView

**Files:**
- Create: `Sources/SimpleManager/AppRow.swift`
- Create: `Sources/SimpleManager/ContentView.swift`

**Step 1: `AppRow.swift`**

```swift
import SwiftUI

struct AppRow: View {
    let item: AppItem
    let isSelected: Bool
    let isQuitting: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Toggle("", isOn: Binding(get: isSelected, set: { _ in onToggle() }))
                .toggleStyle(.checkbox)
                .labelsHidden()
            if let rep = NSWorkspace.shared.icon(forFile: "/Applications/\(item.name).app") as NSImage? {
                Image(nsImage: rep).resizable().frame(width: 24, height: 24)
            }
            Text(item.name)
            Spacer()
            if isQuitting {
                ProgressView().controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
}
```

**Step 2: `ContentView.swift`**

```swift
import SwiftUI

struct ContentView: View {
    @StateObject private var vm = AppViewModel()

    var body: some View {
        VStack(spacing: 0) {
            Text("SimpleManager — pick apps to force-quit")
                .font(.headline)
                .padding()

            List(vm.apps) { item in
                AppRow(
                    item: item,
                    isSelected: vm.selected.contains(item.id),
                    isQuitting: vm.quitting.contains(item.id),
                    onToggle: { vm.toggle(item) }
                )
            }

            HStack {
                Button("Force Quit Selected (\(vm.selected.count))") {
                    vm.forceQuitSelected()
                }
                .disabled(vm.selected.isEmpty)
                .buttonStyle(.borderedProminent)
                .tint(.red)

                Button("Force Quit All (except this app)") {
                    vm.forceQuitAll()
                }
                .buttonStyle(.bordered)

                Button("Refresh") { vm.refresh() }

                Spacer()
            }
            .padding()
        }
        .frame(minWidth: 420, minHeight: 380)
        .onAppear { vm.onAppear() }
        .onDisappear { vm.onDisappear() }
    }
}
```

> Note: the icon lookup above is a placeholder heuristic. In Task 8 we replace it with the real `NSRunningApplication.icon` via `ProcessManager`.

**Step 3: Verify it compiles**

Run: `swift build`
Expected: SUCCESS.

**Step 4: Commit**

```bash
git add -A && git commit -m "feat: add AppRow and ContentView"
```

---

## Task 8: Carry real app icon in `AppItem`

**Files:**
- Modify: `Sources/SimpleManager/AppItem.swift`
- Modify: `Sources/SimpleManager/ProcessManager.swift`
- Modify: `Sources/SimpleManager/AppRow.swift`

**Step 1: Change `AppItem.iconPath` to `AppItem.icon: NSImage?`**

```swift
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
```

**Step 2: In `ProcessManager.runningApps()` set `icon: app.icon`** (replace the current `iconPath:` line).

**Step 3: In `AppRow.swift` use `Image(nsImage: item.icon ?? NSImage())` instead of the heuristic lookup. Update the body accordingly.

**Step 4: Build**

Run: `swift build`
Expected: SUCCESS.

**Step 5: Commit**

```bash
git add -A && git commit -m "feat: carry real NSRunningApplication icon in AppItem"
```

---

## Task 9: SwiftUI app entry

**Files:**
- Delete: `Sources/SimpleManager/Placeholder.swift`
- Create: `Sources/SimpleManager/SimpleManagerApp.swift`

**Step 1: Implement `SimpleManagerApp.swift`**

```swift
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
```

**Step 2: Remove `Placeholder.swift`.**

Run: `rm Sources/SimpleManager/Placeholder.swift`

**Step 3: Build the app**

Run: `swift build`
Expected: SUCCESS — executable target produces a binary.

**Step 4: Smoke-run**

Run: `swift run SimpleManager` (kill with Ctrl-C once the window appears).
Expected: a window opens with the list of running apps.

**Step 5: Commit**

```bash
git add -A && git commit -m "feat: add SwiftUI app entry point"
```

---

## Task 10: `.app` bundle packaging script

**Files:**
- Create: `Scripts/build_app.sh`

**Step 1: Implement**

```bash
#!/usr/bin/env bash
set -euo pipefail

APP_NAME="SimpleManager"
BUNDLE_ID="com.novatra.simplemanager"
BUILD_DIR=".build/app"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"

echo "==> Building release binary"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/$APP_NAME"

echo "==> Assembling .app bundle"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$APP_NAME</string>
    <key>CFBundleDisplayName</key><string>SimpleManager</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleExecutable</key><string>$APP_NAME</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><false/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF

echo "==> Done: $APP_BUNDLE"
echo "    Run: open \"$APP_BUNDLE\""
```

**Step 2: Make it executable**

Run: `chmod +x Scripts/build_app.sh`

**Step 3: Run it**

Run: `./Scripts/build_app.sh && open .build/app/SimpleManager.app`
Expected: the SimpleManager window appears, `Bundle.main.bundleIdentifier` is `com.novatra.simplemanager`, and our own app is excluded from the list (verifies self-exclusion works in a real bundle, which `swift run` does not).

**Step 4: Commit**

```bash
git add -A && git commit -m "chore: add .app bundling script"
```

---

## Task 11: Final verification

**Step 1: Run tests**

Run: `swift test`
Expected: all tests PASS.

**Step 2: Lint check (manual)**

Run: `swift run SimpleManager &` then quit apps, confirm UI updates as apps launch/terminate.

**Step 3: Build the .app and verify self-exclusion**

Run: `./Scripts/build_app.sh && open .build/app/SimpleManager.app`
Expected: SimpleManager opens; "SimpleManager" never appears in the list; launching another app adds it; quitting it (via this app) removes it.

**Step 4: Final commit (if any docs updates)**

```bash
git add -A && git commit -m "docs: project complete" || true
```

---

## Notes for the implementer

- All Swift files use `import AppKit` where needed (SwiftUI pulls it in implicitly for our usage but be explicit in `AppItem.swift`, `ProcessManager.swift`, `AppRow.swift`).
- `NSRunningApplication` is only available on macOS — no Linux port is possible.
- The graceful-then-force grace period is **2 seconds**. Do not reduce below 1s; some apps need the time to flush unsaved state.
- Keep `ProcessManager` on `@MainActor` to avoid AppKit threading issues; `quit(_:)` is allowed to `await` the pause internally.
- The "Force Quit All" button does **not** silently include our own app — `runningApps()` already filters `isSelf`.