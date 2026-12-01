//
//  DictationProbe.swift
//  Cutling
//
//  Debug only: `-DICTATION_PROBE` opens a sheet with each native search control side by side, to see which one iOS
//  gives its dictation mic in the running app (Shortcuts' Search Symbols shows the system's Dictate button).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS) && DEBUG
import SwiftUI
import UIKit

private struct ProbeBar: UIViewRepresentable {
    let title: String
    let configure: (UISearchBar) -> Void
    func makeUIView(context: Context) -> UISearchBar {
        let bar = UISearchBar(); bar.placeholder = title; configure(bar); return bar
    }
    func updateUIView(_ bar: UISearchBar, context: Context) {}
}

private struct ProbeField: UIViewRepresentable {
    func makeUIView(context: Context) -> UISearchTextField {
        let field = UISearchTextField(); field.placeholder = "UISearchTextField"; return field
    }
    func updateUIView(_ field: UISearchTextField, context: Context) {}
}

struct DictationProbeSheet: View {
    @State private var text = ""
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ProbeBar(title: "UISearchBar default") { _ in }.frame(height: 56)
                    ProbeBar(title: "minimal") { $0.searchBarStyle = .minimal }.frame(height: 56)
                    ProbeBar(title: "lookToDictate") { $0.isLookToDictateEnabled = true }.frame(height: 56)
                    ProbeBar(title: "minimal + lookToDictate") { $0.searchBarStyle = .minimal; $0.isLookToDictateEnabled = true }.frame(height: 56)
                    ProbeField().frame(height: 44)
                }
                .padding()
            }
            .navigationTitle("Dictation probe")
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "searchable + inline dictation")
            .searchDictationBehavior(.inline(activation: .onSelect))
        }
    }
}
#endif
