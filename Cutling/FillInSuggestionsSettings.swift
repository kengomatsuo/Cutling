//
//  FillInSuggestionsSettings.swift
//  Cutling
//
//  The iPhone and iPad page of the fill-in switches (v3 picture 06): each one's footer says what off means or the one
//  constraint, never what on does. The switches are App Group keys the keyboard reads on its next appearance.
//  Full account: docs/plans/smart-fill-ins/README.md (SF9)
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

struct FillInSuggestionsSettings: View {
    private static let group = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
    @AppStorage(FillInShared.suggestDatesKey, store: group) private var suggestDates = true
    @AppStorage(FillInShared.lookAutoKey, store: group) private var lookAuto = false
    @AppStorage(FillInNameModel.enabledKey, store: FillInNameModel.defaults) private var findNames = true
    @AppStorage(CutlingWords.enabledKey, store: group) private var suggestByWords = true
    @State private var offerShared = FillInShared.enabled
    #if DEBUG
    @AppStorage(FillIns.offKey, store: group) private var fillInsOff = false
    @AppStorage(PurchaseManager.debugFreeLimitKey) private var freeLimitReached = false
    #endif

    var body: some View {
        Form {
            Section {
                Toggle("Suggest Dates", isOn: $suggestDates)
            }
            Section {
                Toggle("Look in Copied Text Automatically", isOn: $lookAuto)
            } footer: {
                Text("Off: only when you tap Look in Copied Text. Needs Full Access.")
            }
            Section {
                Toggle("Offer Shared Values in the Keyboard", isOn: $offerShared)
                    .onChange(of: offerShared) { _, on in FillInShared.setEnabled(on) }
            } footer: {
                Text("For 10 minutes after Fill a Cutling. Stores the values found, not the text or picture.")
            }
            Section {
                NavigationLink {
                    ScreenFillSetup()
                } label: {
                    LabeledContent("Fill from the Screen", value: ScreenFill.hasRun && offerShared ? String(localized: "On") : String(localized: "Off"))
                }
                .accessibilityIdentifier("screenFillRow")
            }
            Section {
                Toggle("Suggest by Keywords", isOn: $suggestByWords)
                    .accessibilityIdentifier("suggestByKeywordsSwitch")
            } footer: {
                Text("A cutling comes first when you type words it is about. The words stay on this device.")
            }
            if FillInNameModel.available {
                Section {
                    Toggle("Find Names with Apple Intelligence", isOn: $findNames)
                } footer: {
                    UIDevice.current.userInterfaceIdiom == .pad
                        ? Text("Runs on this iPad. Nothing is sent to Apple or used to train a model.")
                        : Text("Runs on this iPhone. Nothing is sent to Apple or used to train a model.")
                }
            }
            #if DEBUG
            // Lets the keyboard journey (UI tests) reach these two states in the running app instead of by a relaunch.
            Section {
                Toggle(isOn: $fillInsOff) { Text(verbatim: "Fill-ins off") }
                    .accessibilityIdentifier("debugFillInsOff")
                Toggle(isOn: $freeLimitReached) { Text(verbatim: "Free limit reached") }
                    .accessibilityIdentifier("debugFreeLimit")
                    .onChange(of: freeLimitReached) { _, _ in Task { await PurchaseManager.shared.refresh() } }
            } header: {
                Text(verbatim: "Testing")
            }
            #endif
        }
        .navigationTitle("Fill-In Suggestions")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("fillInSuggestionsSettings")
    }
}
#endif
