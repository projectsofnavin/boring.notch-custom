//
//  RecentAppsManager.swift
//  boringNotch
//
//  Maintains an MRU list of recently activated regular macOS applications.
//

import AppKit
import Combine
import Foundation

struct RecentAppItem: Identifiable, Hashable {
    var id: pid_t { app.processIdentifier }
    let app: NSRunningApplication
    let localizedName: String
    let icon: NSImage?

    func hash(into hasher: inout Hasher) {
        hasher.combine(app.processIdentifier)
    }

    static func == (lhs: RecentAppItem, rhs: RecentAppItem) -> Bool {
        lhs.app.processIdentifier == rhs.app.processIdentifier
    }
}

@MainActor
final class RecentAppsManager: ObservableObject {
    static let shared = RecentAppsManager()

    @Published private(set) var recentApps: [RecentAppItem] = []

    nonisolated(unsafe) private var observers: [NSObjectProtocol] = []
    private let maxApps = 8

    private init() {
        seedInitialApps()
        observeWorkspaceNotifications()
    }

    deinit {
        let center = NSWorkspace.shared.notificationCenter
        for observer in observers {
            center.removeObserver(observer)
        }
    }

    private func seedInitialApps() {
        let currentBundleID = Bundle.main.bundleIdentifier
        let running = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && $0.bundleIdentifier != currentBundleID
        }

        let frontmostPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let sorted = running.sorted { lhs, rhs in
            if lhs.processIdentifier == frontmostPID { return true }
            if rhs.processIdentifier == frontmostPID { return false }
            return (lhs.localizedName ?? "") < (rhs.localizedName ?? "")
        }

        recentApps = sorted.prefix(maxApps).compactMap { makeItem(from: $0) }
    }

    private func observeWorkspaceNotifications() {
        let center = NSWorkspace.shared.notificationCenter

        let activateObserver = center.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            Task { @MainActor in
                guard let self, let app else { return }
                self.recordActivation(of: app)
            }
        }

        let terminateObserver = center.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            Task { @MainActor in
                guard let self, let app else { return }
                self.recentApps.removeAll { $0.app.processIdentifier == app.processIdentifier }
            }
        }

        observers = [activateObserver, terminateObserver]
    }

    private func recordActivation(of app: NSRunningApplication) {
        guard app.activationPolicy == .regular,
              app.bundleIdentifier != Bundle.main.bundleIdentifier else {
            return
        }

        guard let item = makeItem(from: app) else { return }

        var updated = recentApps.filter { $0.app.processIdentifier != app.processIdentifier }
        updated.insert(item, at: 0)
        if updated.count > maxApps {
            updated = Array(updated.prefix(maxApps))
        }
        recentApps = updated
    }

    private func makeItem(from app: NSRunningApplication) -> RecentAppItem? {
        guard let name = app.localizedName, !name.isEmpty else { return nil }
        return RecentAppItem(app: app, localizedName: name, icon: app.icon)
    }

    func activate(_ item: RecentAppItem) {
        item.app.activate()
    }
}
