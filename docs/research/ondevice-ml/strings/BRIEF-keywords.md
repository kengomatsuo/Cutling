# Keywords rename (ASG121): what each string means

The owner renamed "Suggest for Words" to Keywords. Cutling is a snippet app: saved texts are "cutlings", typed from Cutling's
keyboard on iPhone and pasted from a picker on the Mac. Each cutling has a list of keywords; when the person types one of them,
that cutling is offered first. Write each string from its meaning, the way that language's iOS and macOS system UI talks, reusing
the words the language's `Cutling/<lang>.lproj/Localizable.strings` already uses (its form of "cutling"; and the strings under
`/* MARK: - Suggest for Words, Suggested Blanks (ASG121) */` there, which these replace, for tone).

| # | key (English) | meaning and place |
|---|---|---|
| 1 | Keywords | Title of a section in a cutling's editor, above "Suggest for Input Types": the list of the cutling's keywords. The common word an app uses for keywords/tags in that language. |
| 2 | Type one of these and this cutling comes first. | Footer under that list. "these" = these keywords. "comes first" = appears at the top of the keyboard and picker. |
| 3 | Suggest by Keywords | The switch in Settings that turns the feature on or off: cutlings are suggested by their keywords. Title case where the language's Settings switches use it. |

Write `docs/research/ondevice-ml/strings/group_kw.py` defining `T = {"<lang>": [s1, s2, s3], ...}` for every base language:
ar bg bn ca cs da de el es et fa fi fil fr gu he hi hr hu id it ja kn ko lt lv ml mr ms nb nl or pa pl pt ro ru sk sl sr sv sw ta te
th tr uk ur vi zh-Hans zh-Hant (sr in the script `Cutling/sr.lproj` uses), plus "pt-PT" where European Portuguese differs from `pt`
(Brazilian). Then `group_kw-backcheck.md`: each string translated back into English without looking at the English.
