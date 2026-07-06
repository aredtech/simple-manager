import AppKit
import SwiftUI

struct ContentView: View {
    @StateObject private var vm = AppViewModel()

    var body: some View {
        VStack(spacing: 0) {
            statusBar
            Divider().opacity(0.4)
            appList
            Divider().opacity(0.4)
            actionBar
        }
        .frame(minWidth: 540, minHeight: 480)
        .background(
            LinearGradient(
                colors: [Color(NSColor.windowBackgroundColor), Color(NSColor.windowBackgroundColor).opacity(0.85)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .onAppear { vm.onAppear() }
        .onDisappear { vm.onDisappear() }
    }

    // MARK: Status bar — running count, selection progress, select-all, refresh

    private var statusBar: some View {
        HStack(spacing: 12) {
            runningPill
            if vm.apps.isEmpty {
                Spacer()
            } else {
                selectionProgress
                Spacer(minLength: 4)
                selectAllButton
            }
            refreshButton
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    /// Animated green dot + "N running" — feels alive, like Activity Monitor.
    private var runningPill: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(.green)
                .frame(width: 7, height: 7)
                .shadow(color: .green.opacity(0.6), radius: 3)
                .modifier(PulseEffect())
            Text(vm.apps.isEmpty ? "nothing running" : "\(vm.apps.count) running")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule().fill(.quaternary.opacity(0.35))
        )
    }

    /// Selection progress as a slim capsule with a fill bar —
    /// shows "M of N selected" and visually how far along you are.
    private var selectionProgress: some View {
        let total = max(vm.apps.count, 1)
        let ratio = Double(vm.selected.count) / Double(total)

        return HStack(spacing: 6) {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.quaternary.opacity(0.5))
                    .frame(width: 54, height: 6)
                Capsule()
                    .fill(LinearGradient(colors: [.accentColor.opacity(0.7), .accentColor], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(54 * ratio, ratio > 0 ? 6 : 0), height: 6)
            }
            Text(vm.selected.isEmpty
                 ? "none selected"
                 : "\(vm.selected.count) of \(vm.apps.count) selected")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(vm.selected.isEmpty ? .tertiary : .secondary)
                .monospacedDigit()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule().fill(.quaternary.opacity(0.25))
        )
    }

    /// Toggle that adapts its icon/label based on selection state.
    private var selectAllButton: some View {
        Button {
            if vm.allSelected { vm.clearSelection() } else { vm.selectAll() }
        } label: {
            Label(
                vm.allSelected ? "Deselect All" : "Select All",
                systemImage: vm.allSelected ? "checkmark.circle.fill" : "checkmark.circle"
            )
            .font(.system(size: 11, weight: .medium, design: .rounded))
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .disabled(vm.apps.isEmpty)
    }

    /// Refresh spins the icon briefly — gives feedback that a refresh happened.
    private var refreshButton: some View {
        Button {
            vm.refresh()
        } label: {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.borderless)
        .help("Refresh list")
    }

    // MARK: App list

    @ViewBuilder
    private var appList: some View {
        if vm.apps.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "tray")
                    .font(.system(size: 30))
                    .foregroundStyle(.tertiary)
                Text("No running apps")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                Text("Launch other apps and they'll show up here.")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(vm.apps) { item in
                        AppRow(
                            item: item,
                            isSelected: vm.selected.contains(item.id),
                            isQuitting: vm.quitting.contains(item.id),
                            onToggle: { vm.toggle(item) },
                            onOpen: { vm.openApp(item) }
                        )
                    }
                }
                .padding(10)
            }
        }
    }

    // MARK: Action bar

    private var actionBar: some View {
        HStack(spacing: 12) {
            Button {
                vm.forceQuitSelected()
            } label: {
                Label(
                    "Force Quit Selected",
                    systemImage: "xmark.circle.fill"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(vm.noneSelected || !vm.quitting.isEmpty)

            Button {
                vm.forceQuitAll()
            } label: {
                Label(
                    "Quit All",
                    systemImage: "burst.fill"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.orange)
            .disabled(vm.apps.isEmpty || !vm.quitting.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

/// Subtle infinite pulse — used on the green running indicator dot.
private struct PulseEffect: ViewModifier {
    @State private var pulse = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(pulse ? 1.35 : 1.0)
            .opacity(pulse ? 0.55 : 1.0)
            .animation(
                .easeInOut(duration: 1.1).repeatForever(autoreverses: true),
                value: pulse
            )
            .onAppear { pulse = true }
    }
}