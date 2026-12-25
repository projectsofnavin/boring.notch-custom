//
//  RecentsView.swift
//  boringNotch
//
//  Displays recently activated apps and recently opened documents in the notch.
//

import SwiftUI

struct RecentsView: View {
    @ObservedObject private var appsManager = RecentAppsManager.shared
    @ObservedObject private var docsManager = RecentDocsManager.shared
    @State private var hoveredAppID: pid_t?
    @State private var hoveredDocID: String?

    private let docColumns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        VStack(spacing: 8) {
            if !appsManager.recentApps.isEmpty {
                recentAppsRow
            }

            recentDocsCard
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear {
            docsManager.refreshIfNeeded()
        }
    }

    private var recentAppsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(appsManager.recentApps) { appItem in
                    Button {
                        appsManager.activate(appItem)
                    } label: {
                        VStack(spacing: 3) {
                            Group {
                                if let icon = appItem.icon {
                                    Image(nsImage: icon)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                } else {
                                    Image(systemName: "app.fill")
                                        .font(.title3)
                                        .foregroundStyle(.gray)
                                }
                            }
                            .frame(width: 28, height: 28)
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                            .scaleEffect(hoveredAppID == appItem.id ? 1.08 : 1.0)

                            Text(appItem.localizedName)
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(hoveredAppID == appItem.id ? .white : .gray)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .frame(maxWidth: 64)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(hoveredAppID == appItem.id ? Color.white.opacity(0.12) : Color.clear)
                        )
                        .animation(.easeOut(duration: 0.15), value: hoveredAppID == appItem.id)
                    }
                    .buttonStyle(.plain)
                    .help(appItem.localizedName)
                    .onHover { hovering in
                        hoveredAppID = hovering ? appItem.id : nil
                    }
                }
            }
            .padding(.horizontal, 6)
        }
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private var recentDocsCard: some View {
        Group {
            if docsManager.recentDocs.isEmpty {
                emptyDocsView
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVGrid(columns: docColumns, alignment: .leading, spacing: 6) {
                        ForEach(docsManager.recentDocs) { doc in
                            Button {
                                docsManager.open(doc)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(nsImage: doc.icon)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(width: 18, height: 18)

                                    Text(doc.name)
                                        .font(.system(.caption, design: .rounded))
                                        .fontWeight(.medium)
                                        .foregroundStyle(hoveredDocID == doc.id ? .white : Color(white: 0.88))
                                        .lineLimit(1)
                                        .truncationMode(.middle)

                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(hoveredDocID == doc.id ? Color.white.opacity(0.14) : Color.white.opacity(0.05))
                                )
                            }
                            .buttonStyle(.plain)
                            .help(doc.url.path)
                            .onHover { hovering in
                                hoveredDocID = hovering ? doc.id : nil
                            }
                        }
                    }
                    .padding(8)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private var emptyDocsView: some View {
        VStack(spacing: 6) {
            Image(systemName: "doc.text.magnifyingglass")
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.white, .gray)
                .imageScale(.large)
            Text("No recent documents")
                .foregroundStyle(.gray)
                .font(.system(.callout, design: .rounded))
                .fontWeight(.medium)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
