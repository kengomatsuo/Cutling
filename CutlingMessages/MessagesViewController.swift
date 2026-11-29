//
//  MessagesViewController.swift
//  CutlingMessages
//
//  Cutling in Messages: a person opens Cutling from the + menu and one tap puts a saved picture or text into the message
//  field. Messages draws the panel, the field and Send; this view draws only the cutlings on it. Nothing is ever sent for
//  the person: insertText and insertAttachment stage, and Send stays theirs. A picture goes in as the saved file, so a GIF
//  still moves; a keyboard cannot insert pictures at all (docs/aso/apple-feedback/01-insert-images-and-files.md).
//  Design and build spec: docs/plans/imessage/design.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Messages
import SwiftUI
import UIKit

final class MessagesViewController: MSMessagesAppViewController {
    private let model = MessagesModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        model.host = self
        let hosting = UIHostingController(rootView: MessagesPage(model: model))
        hosting.view.backgroundColor = .clear
        addChild(hosting)
        view.addSubview(hosting.view)
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        hosting.didMove(toParent: self)
        listenForChanges()
    }

    deinit {
        CFNotificationCenterRemoveEveryObserver(CFNotificationCenterGetDarwinNotifyCenter(), Unmanaged.passUnretained(self).toOpaque())
    }

    /// Another target saved the lists (the app, the keyboard, Share): read them again, as every target does.
    private func listenForChanges() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(center, observer, { _, observer, _, _, _ in
            guard let observer else { return }
            let address = UInt(bitPattern: observer)
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let pointer = UnsafeRawPointer(bitPattern: address) else { return }
                    Unmanaged<MessagesViewController>.fromOpaque(pointer).takeUnretainedValue().model.reload()
                }
            }
        }, "com.matsuokengo.Cutling.cutlingsChanged" as CFString, nil, .deliverImmediately)
    }

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        model.style = presentationStyle
        model.reload()
    }

    override func didResignActive(with conversation: MSConversation) {
        super.didResignActive(with: conversation)
        model.endSearch()
    }

    override func willTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.willTransition(to: presentationStyle)
        if presentationStyle == .compact { model.endSearch() }
    }

    override func didTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        super.didTransition(to: presentationStyle)
        model.style = presentationStyle
        model.didTransition()
    }

    // MARK: - What the page asks of Messages

    func expand() {
        if presentationStyle == .expanded { model.didTransition() } else { requestPresentationStyle(.expanded) }
    }

    func collapse() {
        if presentationStyle != .compact { requestPresentationStyle(.compact) }
    }

    func insertText(_ text: String, done: @escaping @MainActor @Sendable (Bool) -> Void) {
        guard let conversation = activeConversation else { done(false); return }
        conversation.insertText(text) { error in
            let ok = error == nil
            Task { @MainActor in done(ok) }
        }
    }

    func insertAttachment(_ url: URL, done: @escaping @MainActor @Sendable (Bool) -> Void) {
        guard let conversation = activeConversation else { done(false); return }
        conversation.insertAttachment(url, withAlternateFilename: nil) { error in
            let ok = error == nil
            Task { @MainActor in done(ok) }
        }
    }

    /// Opens the app at a cutling:// link (a new text or image cutling).
    func openApp(_ url: URL) {
        extensionContext?.open(url) { [weak self] opened in
            if !opened { Task { @MainActor in self?.model.showToast(.openFailed) } }
        }
    }
}
