//
//  GetLatestCutlingTextIntent.swift
//  Cutling
//
//  Returns the value of the most recently saved text cutling. Pairs the
//  string return value with a snippet view that surfaces the icon, name,
//  preview, and Copy / View actions so the result is actually usable when
//  the intent is run standalone instead of being chained into another
//  Shortcut action.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import AppIntents
import SwiftUI

struct GetLatestCutlingTextIntent: AppIntent {
    static var title: LocalizedStringResource = "Get Latest Cutling"
    static var description = IntentDescription("Get the text from your most recently saved cutling.")

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog & ShowsSnippetView {
        let store = CutlingStore.shared
        store.reloadIfChangedOnDisk()
        let live = store.cutlings.filter { !$0.isExpired }
        // Saved, not edited: an edit, a sync from another device or a recovery restamps an old card's modified date.
        // No text cutling returns "" as it always has, so a shortcut testing the result goes on; the dialog says why.
        guard let latest = live.filter({ $0.kind == .text }).max(by: { $0.createdDate < $1.createdDate }) else {
            let reason = live.isEmpty ? CutlingIntentError.empty : CutlingIntentError.noText
            return .result(value: "", dialog: IntentDialog(reason.localizedStringResource), view: LatestCutlingSnippetView(item: nil))
        }

        let item = CutlingSnippetItem(
            id: latest.id,
            name: latest.name,
            icon: latest.icon,
            kind: latest.kind,
            preview: latest.plainValue,
            entity: CutlingAppEntity(id: latest.id, name: latest.name)
        )

        // Stamps are dated; blanks stay as written for a shortcut to replace.
        let text = latest.filled(.withLatestShortcutResults(for: latest)).cutling.plainValue
        FillInCounters.advance(after: latest)
        return .result(
            value: text,
            dialog: IntentDialog(stringLiteral: text),
            view: LatestCutlingSnippetView(item: item)
        )
    }
}

struct LatestCutlingSnippetView: View {
    let item: CutlingSnippetItem?

    var body: some View {
        if let item {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: item.icon).symbolRenderingMode(.hierarchical)
                        .font(.title2)
                        .foregroundStyle(.tint)
                        .frame(width: 32, height: 32)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name)
                            .font(.headline)
                            .lineLimit(1)
                        Text(item.preview)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(4)
                    }
                    Spacer(minLength: 0)
                }

                HStack(spacing: 8) {
                    Button(intent: CopyCutlingIntent(target: item.entity)) {
                        Label("Copy", systemImage: "doc.on.doc")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(.brandGreen)

                    Button(intent: ViewCutlingIntent(target: item.entity)) {
                        Label("Open", systemImage: "arrow.up.right.square")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
        } else {
            VStack(spacing: 8) {
                Image(systemName: "tray")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                Text("No Cutlings Yet")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding()
        }
    }
}

struct CutlingSnippetItem: Identifiable {
    let id: UUID
    let name: String
    let icon: String
    let kind: CutlingKind
    let preview: String
    let entity: CutlingAppEntity
}
