//
//  RecentlyDeletedView.swift
//  Cutling
//
//  Created by Kenneth Johannes Fang on 10/03/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import SwiftUI

extension DeletedCutling {
    /// Whole days before permanent removal, counted up as Photos and Notes count them: 30 right after a delete, 1 on the
    /// last day, never 0 while the cutling is still here. Recently Deleted on iPhone, iPad and Mac all read this.
    var daysLeft: Int {
        max(1, Int((permanentDeletionDate.timeIntervalSinceNow / 86_400).rounded(.up)))
    }
}

#if !os(macOS)

struct RecentlyDeletedView: View {
    @EnvironmentObject var store: CutlingStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss

    @State private var showEmptyAllConfirmation = false
    @State private var itemToDelete: DeletedCutling?
    @State private var showDeleteConfirmation = false
    @State private var showLeaveTutorialAlert = false
    @State private var disappearingIDs: Set<UUID> = []
    /// A recover waiting for the unlock sheet: the cutling stays here until the person unlocks.
    @State private var unlockWaiting: UnlockWaiting?
    /// Why a recover was refused, shown as Limit Reached.
    @State private var blockedReason: String?

    private let cardShape = RoundedRectangle(cornerRadius: 24, style: .continuous)

    /// The cards' columns and height, shared with every other grid of cards (CardGrid in CardView.swift).
    private var grid = CardGrid()
    private var columns: [GridItem] { grid.columns }
    private var cardHeight: CGFloat { grid.cardHeight }

    /// True while the interactive walkthrough is running, so the destructive
    /// "Delete All" action stays locked during the recover step.
    private var tutorialLocksControls: Bool {
        #if os(iOS)
        return TutorialCoordinator.shared.isActive
        #else
        return false
        #endif
    }

    /// During the walkthrough's recover step the system Back button is hidden so
    /// leaving can't silently strand the tutorial on the grid. The only ways out
    /// stay Recover (which advances) or Skip (on the coach-mark overlay).
    private var tutorialLocksBack: Bool {
        #if os(iOS)
        let t = TutorialCoordinator.shared
        return t.isActive && (t.step == .recoverIntro || t.step == .recoverTap)
        #else
        return false
        #endif
    }

    var body: some View {
        ScrollView {
            if store.recentlyDeleted.isEmpty {
                emptyState
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Items will be permanently deleted after 30 days.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .padding(.top, 8)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.recentlyDeleted) { item in
                            let isDisappearing = disappearingIDs.contains(item.id)
                            let isFirst = item.id == store.recentlyDeleted.first?.id
                            deletedCard(item)
                                .frame(height: cardHeight)
                                .opacity(isDisappearing ? 0 : 1)
                                .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.2), value: isDisappearing)
                                .transition(.asymmetric(
                                    insertion: .scale(scale: 0.85).combined(with: .opacity),
                                    removal: .identity
                                ))
                                #if os(iOS)
                                // During the recover step only the spotlighted
                                // (first) card is actionable.
                                .disabled(!TutorialCoordinator.shared.recoverRowEnabled(isFirst: isFirst))
                                .tutorialFirstRecoverCard(isFirst)
                                #endif
                        }
                    }
                    .padding()
                    .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.2), value: store.recentlyDeleted.map(\.id))
                }
            }
        }
        #if os(iOS)
        .background {
            Color(uiColor: .systemGroupedBackground)
                .padding(-50)
                .ignoresSafeArea()
        }
        #endif
        #if os(macOS)
        .background(.background)
        #endif
        .navigationTitle("Recently Deleted")
        .unlockSheet($unlockWaiting)
        .limitAlert($blockedReason)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(tutorialLocksBack)
        .tutorialOverlay(.recentlyDeleted)
        // After the overlay, so the bar draws above the dim.
        .tutorialHUD(.recentlyDeleted)
        #endif
        .toolbar {
            #if os(iOS)
            // Mirror the create sheet: a visible Back that routes through the
            // "Leave Tutorial?" confirmation (the system back + edge-swipe are
            // hidden/disabled via navigationBarBackButtonHidden above).
            if tutorialLocksBack {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showLeaveTutorialAlert = true
                    } label: {
                        Label("Back", systemImage: "chevron.backward")
                            .labelStyle(.titleAndIcon)
                    }
                }
            }
            #endif
            ToolbarItem(placement: .primaryAction) {
                // One condition drives both the colour and `disabled`: keyed off
                // emptiness alone, the button stayed fully red while the
                // walkthrough had it locked, so it read as tappable.
                let deleteAllDisabled = store.recentlyDeleted.isEmpty || tutorialLocksControls
                Button("Delete All", role: .destructive) {
                    showEmptyAllConfirmation = true
                }
                .foregroundStyle(deleteAllDisabled ? Color.secondary : Color.red)
                .disabled(deleteAllDisabled)
                .confirmationDialog(
                    "Delete All Permanently?",
                    isPresented: $showEmptyAllConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Delete All", role: .destructive) {
                        withAccessibleAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                            store.emptyRecentlyDeleted()
                        }
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This will permanently delete all \(store.recentlyDeleted.count) items. This action cannot be undone.")
                }
            }
        }
        .alert(
            "Delete Permanently?",
            isPresented: $showDeleteConfirmation,
            presenting: itemToDelete
            ) { item in
                Button("Delete", role: .destructive) {
                    beginDisappear(item) { store.permanentlyDelete($0) }
                    itemToDelete = nil
                }
                Button("Cancel", role: .cancel) {
                    itemToDelete = nil
                }
            } message: { item in
                Text("\"\(item.cutling.name)\" will be deleted permanently.")
            }
        #if os(iOS)
        .alert("Leave Tutorial?", isPresented: $showLeaveTutorialAlert) {
            Button("Leave", role: .destructive) {
                TutorialCoordinator.shared.skip()
                dismiss()
            }
            Button("Continue Tutorial", role: .cancel) {}
        } message: {
            Text("You can restart it anytime from How to Use Cutling in the keyboard settings.")
        }
        #endif
    }

    // MARK: - Empty State

    private var emptyState: some View {
        ContentUnavailableView(
            "No Recently Deleted Items",
            systemImage: "trash",
            description: Text("Deleted cutlings will appear here for 30 days.")
        )
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }

    // MARK: - Deleted Card

    @ViewBuilder
    private func deletedCard(_ item: DeletedCutling) -> some View {
        let cutling = item.cutling

        Group {
            if cutling.kind == .text {
                textDeletedCard(item)
            } else {
                imageDeletedCard(item)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        #if os(iOS)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        #endif
        #if os(macOS)
        .background(.background.secondary)
        #endif
        .contentShape(cardShape)
        .clipShape(cardShape)
        #if os(iOS)
        .contentShape(.contextMenuPreview, cardShape)
        #endif
        .opacity(0.75)
        #if os(iOS)
        .contextMenu {
            Button {
                recover(item)
            } label: {
                Label("Recover", systemImage: "arrow.uturn.backward")
            }
            // During the walkthrough only Recover is offered: a permanent delete
            // also drops the count and would falsely "complete" the recover step.
            if !tutorialLocksControls {
                Divider()
                Button(role: .destructive) {
                    itemToDelete = item
                    showDeleteConfirmation = true
                } label: {
                    Label("Delete Permanently", systemImage: "trash")
                }
            }
        } preview: {
            deletedPreviewContent(item)
        }
        #endif
        #if os(macOS)
        .contextMenu {
            Button {
                withAccessibleAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                    store.restore(item)
                }
            } label: {
                Label("Recover", systemImage: "arrow.uturn.backward")
            }
            Divider()
            Button(role: .destructive) {
                itemToDelete = item
                showDeleteConfirmation = true
            } label: {
                Label("Delete Permanently", systemImage: "trash")
            }
        }
        #endif
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(cutling.name), \(String(localized: "\(item.daysLeft) days left"))")
    }

    /// A recovered cutling takes a slot like any other, so at the free limit the unlock sheet opens first and the
    /// recover runs when it unlocks; closing the sheet leaves the cutling here.
    private func recover(_ item: DeletedCutling) {
        guard store.needsUnlock else { recoverOrSayWhy(item); return }
        unlockWaiting = UnlockWaiting(icon: item.cutling.icon, onUnlocked: { recoverOrSayWhy(item) })
    }

    /// The card leaves only when the store will take it back; a count or character cap says which instead, and the
    /// cutling stays here.
    private func recoverOrSayWhy(_ item: DeletedCutling) {
        if let reason = store.restoreBlockReason(item) {
            blockedReason = reason
        } else {
            beginDisappear(item) { store.restore($0) }
        }
    }

    // MARK: - State-driven disappearance

    /// Animate the card out via `disappearingIDs`, then run `action` (which removes
    /// the item from the store) once the animation finishes. Sidesteps the
    /// context-menu / alert dismissal transactions that swallow `withAnimation`.
    private func beginDisappear(_ item: DeletedCutling, perform action: @escaping (DeletedCutling) -> Void) {
        guard !disappearingIDs.contains(item.id) else { return }
        let duration: Double = reduceMotion ? 0.15 : 0.35
        disappearingIDs.insert(item.id)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            withAccessibleAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                action(item)
            }
            disappearingIDs.remove(item.id)
        }
    }

    // MARK: - Text Deleted Card

    private func textDeletedCard(_ item: DeletedCutling) -> some View {
        let cutling = item.cutling
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                Image(systemName: cutling.icon)
                    .font(.title2)
                    .foregroundStyle(cutling.tintColor)
                Spacer()
                daysLabel(item)
            }
            Text(cutling.shownName)
                .font(.headline)
                .lineLimit(1)
            TextPreviewView(text: cutling.value, format: cutling.textFormat, style: .subheadline, secondary: true, maxLines: 3, hidesCursor: true)
        }
        .padding()
    }

    // MARK: - Image Deleted Card

    private func imageDeletedCard(_ item: DeletedCutling) -> some View {
        let cutling = item.cutling
        return GeometryReader { geo in
            ZStack(alignment: .bottomLeading) {
                if let filename = cutling.imageFilename {
                    thumbnailView(filename: filename, size: geo.size)
                } else {
                    Image(systemName: cutling.icon)
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                        .frame(width: geo.size.width, height: geo.size.height)
                }

                VStack(alignment: .leading) {
                    HStack {
                        Spacer()
                        daysLabel(item)
                            .shadow(radius: 2)
                    }
                    Spacer()
                    Text(cutling.shownName)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
                        .lineLimit(1)
                }
                .padding()
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                .background(
                    LinearGradient(
                        colors: [.clear, .clear, .black.opacity(0.4)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
    }

    // MARK: - Context Menu Preview

    #if os(iOS)
    @ViewBuilder
    private func deletedPreviewContent(_ item: DeletedCutling) -> some View {
        let cutling = item.cutling
        switch cutling.kind {
        case .text:
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: cutling.icon)
                        .font(.title2)
                        .foregroundStyle(cutling.tintColor)
                    Text(cutling.shownName)
                        .font(.headline)
                    Spacer()
                }

                TextPreviewView(text: cutling.value, format: cutling.textFormat, style: .body, maxLines: 18, hidesCursor: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
            .frame(width: 300)
            .background(.background)

        case .image:
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: cutling.icon)
                        .foregroundStyle(cutling.tintColor)
                    Text(cutling.shownName)
                        .font(.headline)
                    Spacer()
                }
                .padding()
                .background(.background)

                if let filename = cutling.imageFilename,
                   let data = store.loadImageData(named: filename),
                   let img = loadDisplayImage(from: data) {
                    Image(platformImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 500)
                }
            }
            .frame(width: 300)
        }
    }
    #endif

    // MARK: - Helpers

    @ViewBuilder
    private func daysLabel(_ item: DeletedCutling) -> some View {
        Text("\(item.daysLeft) days left")
            .font(.caption2)
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private func thumbnailView(filename: String, size: CGSize) -> some View {
        #if os(iOS)
        if let thumbnail = store.loadThumbnail(named: filename) {
            Image(uiImage: thumbnail)
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .clipped()
        }
        #endif
        #if os(macOS)
        if let thumbnail = store.loadThumbnail(named: filename) {
            Image(nsImage: thumbnail)
                .resizable()
                .scaledToFill()
                .frame(width: size.width, height: size.height)
                .clipped()
        }
        #endif
    }
}

#Preview {
    RecentlyDeletedView()
        .environmentObject(CutlingStore.shared)
}

#endif

