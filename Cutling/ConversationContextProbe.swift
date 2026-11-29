//
//  ConversationContextProbe.swift
//  Cutling
//
//  Debug only, with `-CONTEXT_TEST`: gives the setup guide's test field a UIMessageConversationContext (made-up people), the way a
//  messaging app does for the system keyboard's Smart Reply, so the Cutling keyboard's read of `conversationContext` can be checked.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if DEBUG && os(iOS)
import SwiftUI
import UIKit

struct ConversationContextProbe: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView { ProbeView() }
    func updateUIView(_ view: UIView, context: Context) {}

    private final class ProbeView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil, ProcessInfo.processInfo.arguments.contains("-CONTEXT_TEST") else { return }
            DispatchQueue.main.async { [weak self] in
                guard let root = self?.window else { return }
                func input(in view: UIView) -> UIView? {
                    if view is UITextField || view is UITextView { return view }
                    return view.subviews.lazy.compactMap(input(in:)).first
                }
                guard #available(iOS 18.4, *), let field = input(in: root) else { return }
                let context = UIMessageConversationContext()
                context.threadIdentifier = "cutling-test-thread"
                context.selfIdentifiers = ["me"]
                context.responsePrimaryRecipientIdentifiers = ["p1"]
                var me = PersonNameComponents(); me.givenName = "Owner"
                var other = PersonNameComponents(); other.givenName = "Sari"; other.familyName = "Wulandari"
                context.participantNameByIdentifier = ["me": me, "p1": other]
                let entry = UIMessageConversationContext.MessageEntry()
                entry.text = "Where is my order?"
                entry.senderIdentifier = "p1"
                entry.sentDate = Date()
                entry.entryIdentifier = "e1"
                entry.primaryRecipientIdentifiers = ["me"]
                context.entries = [entry]
                if let view = field as? UITextView { view.conversationContext = context } else if let view = field as? UITextField { view.conversationContext = context }
            }
        }
    }
}
#endif
