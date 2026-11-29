E_ = ["-SNAPSHOT_SCREEN", "editor"]
SETS["editor"] = [
  ("editor", E_, [("shot", "editor-text"), ("scroll", 0.5), ("shot", "editor-text-2"), ("scroll", 1.0), ("shot", "editor-text-3"),
                  ("scroll", 0.0), ("press", "Change Icon"), ("sleep", 1.5), ("shot", "editor-icon", "all")]),
  ("editor-fill", E_ + ["-FILLIN_TEST"], [("shot", "editor-fillin"), ("scroll", 0.45), ("shot", "editor-fillin-2")]),
  ("new-text", E_, [("menu", "Window", "New Text Cutling"), ("away",), ("sleep", 1), ("shot", "new-text", "named:New")]),
  ("new-image", E_, [("menu", "Window", "New Image Cutling"), ("away",), ("sleep", 1), ("shot", "new-image", "named:New")]),
]
SETS["probe"] = [("probe", E_, [("menu", "Window", "Welcome to Cutling"), ("away",), ("sleep", 1), ("dump", 8)])]
SETS["editor"].append(("editor-auto", E_, [("scroll", 1.0), ("pressrole", "AXCheckBox", 0), ("scroll", 1.0), ("shot", "editor-text-autodelete")]))
W_ = E_ + ["-iCloudSyncEnabled", "NO"]
SETS["welcome"] = [("welcome", W_, [("menu", "Window", "Welcome to Cutling"), ("away",), ("sleep", 1), ("shot", "welcome-1", "named:Welcome to Cutling"),
    ("press", "Continue"), ("shot", "welcome-2", "named:Welcome to Cutling"), ("press", "Next"), ("shot", "welcome-3", "named:Welcome to Cutling"),
    ("press", "Next"), ("shot", "welcome-4", "named:Welcome to Cutling"), ("press", "Next"), ("shot", "welcome-5", "named:Welcome to Cutling")])]
SETS["deleted"] = [("deleted", E_, [("press", "Delete Cutling"), ("sleep", 1), ("menu", "Cutling", "Settings…"), ("away",), ("press", "Recently Deleted"), ("away",), ("sleep", 1),
    ("shot", "settings-deleted-items", "named:Recently Deleted"), ("press", "Delete"), ("sleep", 1), ("shot", "settings-deleted-confirm", "all"), ("dump", 6)])]
U_ = ["-UnlockAsNewUser", "-UnlockMacWindow", "-UnlockDemoStore"]
SETS["unlock"] = [
  ("ask5", U_ + ["-UnlockMacCutlings", "5"], [("fastaway",), ("shot", "unlock-ask-5", "named:Unlock Cutling")]),
  ("ask3", U_ + ["-UnlockMacCutlings", "3"], [("fastaway",), ("shot", "unlock-ask-3", "named:Unlock Cutling")]),
  ("locked", ["-SNAPSHOT_SCREEN", "settings", "-UnlockAsNewUser", "-UnlockMacCutlings", "3"], [("shot", "settings-general-locked")]),
  ("mid", U_ + ["-UnlockMacCutlings", "5", "-UnlockMacBuy", "-UnlockFreezeMs", "700"], [("fastaway",), ("sleep", 2), ("shot", "unlock-mid", "named:Unlock Cutling")]),
  ("done", U_ + ["-UnlockMacCutlings", "5", "-UnlockMacBuy", "-UnlockFreezeMs", "99999"], [("fastaway",), ("sleep", 2), ("shot", "unlock-done", "named:Unlock Cutling")]),
]
SETS["verify"] = [("verify", ["-SNAPSHOT_SCREEN", "settings"], [("dump", 5)])]
SETS["hint"] = [("hint", ["-hasOnboarded", "NO", "-hasSeenMenuBarHint", "NO", "-iCloudSyncEnabled", "NO"], [("menu", "Window", "Welcome to Cutling"), ("away",), ("press", "Continue"), ("press", "Next"), ("press", "Next"), ("press", "Next"),
    ("press", "Get Started"), ("sleep", 2.5), ("shot", "hint", "hint")])]
SETS["redo"] = [SETS["settings"][0], SETS["settings"][2]]
