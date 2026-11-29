# Fill from Other Windows: what Cutling reads, and how to check it

Cutling can fill the empty spots in a saved reply from the window you were typing in. It is off until you turn it on.

**What is read.** One window, the one you were in when you opened the reply, only when you open a reply that has blanks to fill.
Mail, Safari, Notes and most apps are read as text. An app that does not let others read its text (WhatsApp) is read from one screenshot of
its window, if you allow that separately. Fields marked as passwords are never read, and apps on your Never Read list are never read or captured.

**Reading a screenshot.** The words in a screenshot are read by Apple's text recognition, built into macOS and run on this Mac. The first time, macOS
takes up to about 2 minutes to get it ready; nothing is downloaded from Cutling or anyone else. In the direct-download version a window is never
captured while a password field has the cursor, and in both versions apps on the Never Read list (password managers are on it by default) are never
captured. Cutling > Settings > Never Read shows the list and lets you add or remove apps. The App Store version cannot see whether a password field
has the cursor, which is why it names the Never Read list instead.

**Where it goes.** Nowhere. Cutling has no server for this and makes no network request while reading. What it reads is held in memory while the
reply is open and let go when it closes. A screenshot is never written to disk. You can check it: run Little Snitch or `nettop` while a reply fills
from a Mail window, and look at the files under `~/Library/Containers/com.matsuokengo.Cutling` and the App Group folder, which hold no screenshot or message text.
The one thing kept is a name or number you type yourself, as a recent value; a value Cutling filled for you is not kept.

**The "control this computer" prompt.** macOS shows this wording for any app that reads other windows or sends the paste keystroke. Cutling uses it
only to read the window you were typing in and to paste. The App Store version of Cutling cannot read other windows this way; it uses the screenshot route only.

**Turning it off.** Cutling > Settings > Fill from Other Windows. To remove the macOS permission as well: System Settings > Privacy & Security >
Accessibility (and Screen & System Audio Recording for screenshots), then switch Cutling off.

**For administrators.** Both switches are off by default. To keep them off, deploy a configuration profile that forces the managed preference
`BlockFillFromOtherWindows` (boolean, true) for the domain `com.matsuokengo.Cutling`: Cutling then asks no question, reads and captures nothing,
and shows its switches off and disabled. You can also withhold the Accessibility and Screen Recording permissions with a PPPC profile.

To fix apps onto the Never Read list for everyone, force the managed preference `NeverReadBundleIDs` (an array of bundle IDs) for the domain
`com.matsuokengo.Cutling`: those apps are never read or captured, appear locked in Cutling Settings, and the person cannot remove them.
