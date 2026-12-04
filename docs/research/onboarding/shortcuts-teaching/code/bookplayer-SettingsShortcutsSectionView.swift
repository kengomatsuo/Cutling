// https://github.com/TortugaPower/BookPlayer/blob/39a6af9c84e06658b91c485da20d3d05b4fa79ad/BookPlayer/Settings/Sections/SettingsShortcutsSectionView.swift
//
//  SettingsShortcutsSectionView.swift
//  BookPlayer
//
//  Created by Gianni Carlo on 19/7/25.
//  Copyright © 2025 BookPlayer LLC. All rights reserved.
//

import AppIntents
import BookPlayerKit
import SwiftUI

struct SettingsShortcutsSectionView: View {
  @EnvironmentObject var theme: ThemeViewModel
  
  var body: some View {
    ThemedSection {
      ShortcutsLink()
        .shortcutsLinkStyle(theme.useDarkVariant ? .dark : .light)
    } header: {
      Text("settings_shortcuts_title")
        .bpFont(.subheadline)
        .foregroundStyle(theme.secondaryColor)
    }
  }
}

#Preview {
  NavigationStack {
    Form {
      SettingsShortcutsSectionView()
    }
  }
  .environmentObject(ThemeViewModel())
}
