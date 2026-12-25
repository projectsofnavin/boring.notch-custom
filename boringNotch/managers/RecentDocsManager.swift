//
//  RecentDocsManager.swift
//  boringNotch
//
//  Tracks recently used documents via Spotlight (NSMetadataQuery).
//

import AppKit
import Combine
import Foundation

struct RecentDocItem: Identifiable, Hashable {
    var id: String { url.path }
    let url: URL
    let name: String
    let lastUsedDate: Date

    var icon: NSImage {
        NSWorkspace.shared.icon(forFile: url.path)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(url.path)
    }

    static func == (lhs: RecentDocItem, rhs: RecentDocItem) -> Bool {
        lhs.url.path == rhs.url.path && lhs.lastUsedDate == rhs.lastUsedDate
    }
}

@MainActor
final class RecentDocsManager: ObservableObject {
    static let shared = RecentDocsManager()

    @Published private(set) var recentDocs: [RecentDocItem] = []

    nonisolated(unsafe) private var metadataQuery: NSMetadataQuery?
    nonisolated(unsafe) private var observers: [NSObjectProtocol] = []
    private let maxItems = 10

    private init() {
        startQuery()
    }

    deinit {
        metadataQuery?.stop()
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func startQuery() {
        stopQuery()

        let query = NSMetadataQuery()
        query.searchScopes = [NSMetadataQueryUserHomeScope]

        let sevenDaysAgo = Date().addingTimeInterval(-7 * 24 * 60 * 60)
        query.predicate = NSPredicate(
            format: "%K >= %@",
            NSMetadataItemLastUsedDateKey,
            sevenDaysAgo as NSDate
        )
        query.sortDescriptors = [
            NSSortDescriptor(key: NSMetadataItemLastUsedDateKey, ascending: false)
        ]

        let finishObserver = NotificationCenter.default.addObserver(
            forName: .NSMetadataQueryDidFinishGathering,
            object: query,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.processQueryResults()
            }
        }

        let updateObserver = NotificationCenter.default.addObserver(
            forName: .NSMetadataQueryDidUpdate,
            object: query,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.processQueryResults()
            }
        }

        observers = [finishObserver, updateObserver]
        metadataQuery = query
        query.start()
    }

    private func stopQuery() {
        metadataQuery?.stop()
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
        observers.removeAll()
        metadataQuery = nil
    }

    private func processQueryResults() {
        guard let query = metadataQuery else { return }
        query.disableUpdates()
        defer { query.enableUpdates() }

        var items: [RecentDocItem] = []

        let count = query.resultCount
        for index in 0..<count {
            guard let item = query.result(at: index) as? NSMetadataItem,
                  let path = item.value(forAttribute: NSMetadataItemPathKey) as? String else {
                continue
            }

            let url = URL(fileURLWithPath: path)
            if url.pathExtension.lowercased() == "app" || url.hasDirectoryPath {
                continue
            }

            var isDirectory: ObjCBool = false
            if FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue {
                continue
            }

            if url.lastPathComponent.hasPrefix(".") || url.pathComponents.contains("Library") {
                continue
            }

            guard let lastUsed = item.value(forAttribute: NSMetadataItemLastUsedDateKey) as? Date else {
                continue
            }

            items.append(
                RecentDocItem(
                    url: url,
                    name: url.lastPathComponent,
                    lastUsedDate: lastUsed
                )
            )
        }

        items.sort { $0.lastUsedDate > $1.lastUsedDate }
        recentDocs = Array(items.prefix(maxItems))
    }

    func refreshIfNeeded() {
        guard let query = metadataQuery else {
            startQuery()
            return
        }
        if !query.isGathering {
            processQueryResults()
        }
    }

    func open(_ doc: RecentDocItem) {
        NSWorkspace.shared.open(doc.url)
    }
}
