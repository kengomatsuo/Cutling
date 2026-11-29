#!/bin/bash
# Every state of the reimagined Mac windows, light and dark (docs/plans/mac-windows):
#   [ONLY=regex of state ids] scripts/mac-all-states.sh new|old <Cutling.app> <out dir>
# "new" drives the rebuilt app; "old" drives the build before it (its windows reached through Accessibility, since it has
# no flag for most of them). Needs /tmp/mac-ax (swiftc -O scripts/mac-ax.swift -o /tmp/mac-ax).
set -u
which="$1"; app="$2"; out="$3"
here="$(cd "$(dirname "$0")" && pwd)"
st() { id="$1"; shift; if [ -n "${ONLY:-}" ] && ! [[ "$id" =~ $ONLY ]]; then return; fi; "$here/mac-states.py" "$app" "$out" "$id" "$@" 2>&1 | grep -v "^/" ; }
if [ "$which" = new ]; then
  st R-01-list --ax -- -SNAPSHOT_SCREEN deleted -SNAPSHOT_DELETED 5
  st R-02-menu --step More -- -SNAPSHOT_SCREEN deleted -SNAPSHOT_DELETED 5
  st R-03-confirm-one -- -SNAPSHOT_SCREEN deleted -SNAPSHOT_DELETED 5 -SNAPSHOT_CONFIRM one
  st R-04-confirm-all -- -SNAPSHOT_SCREEN deleted -SNAPSHOT_DELETED 5 -SNAPSHOT_CONFIRM all
  st R-05-empty --ax -- -SNAPSHOT_SCREEN deleted
  st R-06-many -- -SNAPSHOT_SCREEN deleted -SNAPSHOT_DELETED 40
  st S-01-general --ax -- -SNAPSHOT_SCREEN settings -UnlockAsNewUser
  st S-02-general-unlocked --ax -- -SNAPSHOT_SCREEN settings
  st S-04-shortcut-recording --step "Show Cutling" -- -SNAPSHOT_SCREEN settings
  st S-05-shortcut-refused -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SHORTCUT_REFUSED
  st S-06-shortcut-custom -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SHORTCUT_CUSTOM
  st S-10-clipboard --ax -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB clipboard
  st S-11-clipboard-paste-on --ax -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB clipboard -pasteDirectly YES
  st S-12-clipboard-not-granted --ax -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB clipboard -pasteDirectly YES -SNAPSHOT_NO_ACCESS
  st S-13-clipboard-folder-menu --step "Ask each time" -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB clipboard
  st S-20-icloud-off --ax -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB icloud
  st S-21-icloud-on -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB icloud -iCloudSyncEnabled YES
  st S-22-icloud-syncing -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB icloud -iCloudSyncEnabled YES -SNAPSHOT_SYNCING
  st S-30-storage --ax -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB storage -SNAPSHOT_IMAGES
  st S-31-storage-orphaned -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB storage -SNAPSHOT_IMAGES -SNAPSHOT_ORPHAN
  st S-32-storage-empty -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB storage
  st E-01-edit-text --ax -- -SNAPSHOT_SCREEN editor
  st E-02-new-text --ax -- -SNAPSHOT_SCREEN newText
  st E-03-variables-menu --step "Add Variable" -- -SNAPSHOT_SCREEN editor
  st E-04-ask-each-time --ax -- -SNAPSHOT_SCREEN editor -SNAPSHOT_POPOVER ask
  st E-05-all-variables --ax -- -SNAPSHOT_SCREEN editor -SNAPSHOT_POPOVER all
  st E-06-code -- -SNAPSHOT_SCREEN editor -SNAPSHOT_EDIT_KIND code
  st E-07-formatted-sensitive -- -SNAPSHOT_SCREEN editor -SNAPSHOT_EDIT_KIND sensitive
  st E-08-near-limit -- -SNAPSHOT_SCREEN editor -SNAPSHOT_EDIT_KIND near
  st E-09-icon-colour --ax --step "Change Icon" -- -SNAPSHOT_SCREEN editor
  st E-10-suggest --ax --step Address -- -SNAPSHOT_SCREEN editor
  st E-12-new-image --ax -- -SNAPSHOT_SCREEN newImage
  st E-13-edit-image --wait 8 -- -SNAPSHOT_SCREEN editImage -SNAPSHOT_IMAGES
  st E-15-not-found -- -SNAPSHOT_SCREEN notFound
  st E-16-auto-delete -- -SNAPSHOT_SCREEN editor -SNAPSHOT_EDIT_KIND autodelete
  st W-01-welcome --ax -- -SNAPSHOT_SCREEN welcome
  st W-02-set-up --ax -- -SNAPSHOT_SCREEN welcome -SNAPSHOT_WELCOME_STEP 1
  st W-03-all-set -- -SNAPSHOT_SCREEN welcome -SNAPSHOT_WELCOME_STEP 1 -pasteDirectly YES
  st U-01-ask --ax --wait 7 -- -UnlockMacWindow -UnlockAsNewUser -UnlockMacCutlings 5
  st U-02-ask-3 --ax --wait 7 -- -UnlockMacWindow -UnlockAsNewUser -UnlockMacCutlings 3
  st U-03-buying --wait 4.5 -- -UnlockMacWindow -UnlockAsNewUser -UnlockDemoStore -UnlockMacBuy -UnlockMacCutlings 5
  st U-04-done --wait 14 -- -UnlockMacWindow -UnlockAsNewUser -UnlockDemoStore -UnlockMacBuy -UnlockMacCutlings 5
  st H-01-hint --ax --wait 6 -- -SNAPSHOT_SCREEN hint -hasSeenMenuBarHint NO -showMenuBarIcon YES
else
  st S-01-general --ax -- -SNAPSHOT_SCREEN settings -UnlockAsNewUser
  st S-02-general-unlocked -- -SNAPSHOT_SCREEN settings
  st S-04-shortcut-recording --step Hotkey --step Record -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB hotkey
  st S-06-shortcut-custom -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB hotkey
  st S-10-clipboard -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB paste
  st S-11-clipboard-paste-on -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB paste -pasteDirectly YES
  st S-20-icloud-off -- -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB sync
  st S-30-storage --step Storage -- -SNAPSHOT_SCREEN settings -SNAPSHOT_IMAGES
  st S-32-storage-empty --step Storage -- -SNAPSHOT_SCREEN settings
  st R-01-list --step "Recently Deleted" -- -SNAPSHOT_SCREEN settings -SNAPSHOT_DELETED 5
  st R-05-empty --step "Recently Deleted" -- -SNAPSHOT_SCREEN settings
  st E-01-edit-text -- -SNAPSHOT_SCREEN editor
  st E-02-new-text --step "New Text Cutling" -- -SNAPSHOT_SCREEN settings
  st E-09-icon-colour --step "Change Icon" -- -SNAPSHOT_SCREEN editor
  st E-12-new-image --step "New Image Cutling" -- -SNAPSHOT_SCREEN settings
  st W-01-welcome -- -hasOnboarded NO
  st W-02-set-up --step Continue --step Next -- -hasOnboarded NO
  st U-01-ask --wait 7 -- -UnlockMacWindow -UnlockAsNewUser -UnlockMacCutlings 5
  st U-02-ask-3 --wait 7 -- -UnlockMacWindow -UnlockAsNewUser -UnlockMacCutlings 3
  st H-01-hint --wait 6 -- -SNAPSHOT_SCREEN hint -hasSeenMenuBarHint NO -showMenuBarIcon YES
fi
