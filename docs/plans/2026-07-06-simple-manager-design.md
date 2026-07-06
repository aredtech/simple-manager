# SimpleManager — macOS Force-Quit App

**Date:** 2026-07-06
**Status:** Approved
**Type:** Design

## Purpose

A native macOS utility that lets the user quickly force-quit multiple running
applications at once, or force-quit everything in one click (excluding itself).

## Tech Stack

- Swift + SwiftUI (native macOS app)
- AppKit (`NSWorkspace`, `NSRunningApplication`) for process enumeration and termination
- Standard `.app` bundle via Xcode / `swift build`
- No special entitlements required (force-quit is permitted for apps launched by the current user)

## What Gets Listed

Only user-facing apps that appear in the Dock / Cmd-Tab switcher.

- Source: `NSWorkspace.shared.runningApplications`
- Filter: `activationPolicy == .regular`
- This intentionally excludes background daemons, login items, and menu-bar-only
  helpers; users think of these as "running apps."

Apps that have no visible window but still have a Dock presence appear in the list
(which is what the user wants).

## UI

A single window with:

- Scrollable `List` of running apps
  - Each row: app icon, name, and a multi-selection checkbox/toggle
- Bottom action bar with two buttons:
  - **Force Quit Selected** — quits the apps the user has checked
  - **Force Quit All** — quits every app in the list except our own

## Quit Behavior

Graceful first, then force, per app:

1. Call `NSRunningApplication.terminate()` (graceful; lets the app save)
2. Wait ~2 seconds
3. If still running, call `forceTerminate()` (SIGKILL via the system)

The quit pipeline runs across all selected apps concurrently with a short overall
timeout. UI shows in-progress state per row (a ✓ / spinner), and rows leave the
list automatically when the underlying process terminates.

## Self-Protection

Our own app is excluded from the list and the "Quit All" action by matching its
own `Bundle.main.bundleIdentifier` against each candidate's `bundleIdentifier`.
No other apps are protected — the user accepts the consequences of quitting
Finder/Dock/etc. (Finder auto-relaunches on recent macOS).

## Live Refresh

Subscribe to `NSWorkspace` notifications and refresh the list automatically:

- `didLaunchApplicationNotification`
- `didTerminateApplicationNotification`

No manual refresh button required.

## Out of Scope

- Background processes / daemons
- Save-state inspection or "unsaved work" detection
- Scheduled quitting, rules, or persistent preferences
- Menu-bar-only apps (can be added later by relaxing the activation policy filter)

## Risks

- Quitting system apps (Dock, Finder) may briefly disrupt the shell; Finder relaunches
  on recent macOS, Dock does not. Mitigated by UI wording and self-protection only.
- `terminate()` + 2s wait can feel slow if many apps are selected; resolved by running
  quits concurrently and showing per-row progress.