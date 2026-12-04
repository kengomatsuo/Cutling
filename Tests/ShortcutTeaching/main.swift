// Checks for Cutling/ShortcutTeaching.swift: run counts and show rules. Run: bash Tests/ShortcutTeaching/run.sh
import Foundation
var failed = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    print(ok ? "ok  " : "FAIL", name, ok ? "" : detail()); if !ok { failed += 1 }
}
let suite = "shortcut-teaching-test"
let d = UserDefaults(suiteName: suite)!
d.removePersistentDomain(forName: suite)

check("absent counts read as 0", ShortcutTeaching.addFromClipboardRunCount(defaults: d) == 0)
check("absent last run reads nil", ShortcutTeaching.addFromClipboardLastRun(defaults: d) == nil)
let t0 = Date()
ShortcutTeaching.recordAddFromClipboardRun(now: t0, defaults: d)
ShortcutTeaching.recordAddFromClipboardRun(now: t0.addingTimeInterval(5), defaults: d)
check("runs count up", ShortcutTeaching.addFromClipboardRunCount(defaults: d) == 2)
check("last run is the latest", ShortcutTeaching.addFromClipboardLastRun(defaults: d) == t0.addingTimeInterval(5))
ShortcutTeaching.recordCopyCutlingRun(defaults: d)
check("copy run counts apart", d.integer(forKey: ShortcutTeaching.Key.copyRunCount) == 1 && ShortcutTeaching.addFromClipboardRunCount(defaults: d) == 2)

check("hero idle at 0", !ShortcutTeaching.heroRan(runCount: 0))
check("hero ran at 1 and 2", ShortcutTeaching.heroRan(runCount: 1) && ShortcutTeaching.heroRan(runCount: 2))
check("guide idle with no run", !ShortcutTeaching.guideRan(lastRun: nil, appearedAt: t0))
check("guide idle for a run before it opened", !ShortcutTeaching.guideRan(lastRun: t0.addingTimeInterval(-1), appearedAt: t0))
check("guide ran for a later run", ShortcutTeaching.guideRan(lastRun: t0.addingTimeInterval(1), appearedAt: t0))

func tip(siriTips: Bool = true, dismissed: Bool = false, runs: Int = 0, sessions: Int = 0, pasted: Bool = true,
         new: Bool = true, walkthrough: Bool = false) -> Bool {
    ShortcutTeaching.saveTipShows(siriTips: siriTips, dismissed: dismissed, addRunCount: runs, sessions: sessions,
                                  textFromClipboard: pasted, isNewTextEditor: new, walkthroughActive: walkthrough)
}
check("tip shows on a paste", tip())
check("tip hidden before a paste", !tip(pasted: false))
check("tip hidden with tips off", !tip(siriTips: false))
check("tip hidden once dismissed", !tip(dismissed: true))
check("tip hidden once the shortcut ran", !tip(runs: 1))
check("tip shows in session 3, not 4", tip(sessions: 2) && !tip(sessions: 3))
check("tip hidden in the edit editor", !tip(new: false))
check("tip hidden in the walkthrough", !tip(walkthrough: true))

let s = UserDefaults(suiteName: suite + ".std")!
s.set(true, forKey: ShortcutTeaching.Key.saveTipDismissed)
s.set(true, forKey: ShortcutTeaching.Key.copyTipDismissed)
s.set(3, forKey: ShortcutTeaching.Key.saveTipSessions)
s.set(true, forKey: "hasDismissedSiriTip")
ShortcutTeaching.clearTipHistory(defaults: s)
check("switching tips on clears dismissals and sessions",
      !s.bool(forKey: ShortcutTeaching.Key.saveTipDismissed) && !s.bool(forKey: ShortcutTeaching.Key.copyTipDismissed)
      && s.integer(forKey: ShortcutTeaching.Key.saveTipSessions) == 0)

let app = ShortcutTeaching.groups[1].entries[0]
check("phrase fills app and cutling names",
      ShortcutTeaching.phrase(app, cutlingName: "Home Address", appName: "Cutling", locale: Locale(identifier: "en_US")) == "“Copy Home Address from Cutling”")
check("ten shortcuts in all", 1 + ShortcutTeaching.groups.reduce(0) { $0 + $1.entries.count } == 10)

d.removePersistentDomain(forName: suite); s.removePersistentDomain(forName: suite + ".std")
if failed > 0 { print("\(failed) failed"); exit(1) }
print("all passed")
