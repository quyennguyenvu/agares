# Agares features & verification

A complete inventory of what Agares does, where each feature lives, and how it is verified. It doubles as a regression checklist: after any change, everything here should still hold. "Verified" names the automated test that asserts it; "Manual" means it needs a hand check on a real Mac, listed at the bottom.

## Verification at a glance

- `bash scripts/test.sh` runs the Swift Testing suite in `Tests/AgaresEngineTests`, which covers everything in `Sources/AgaresEngine`: the Telex engine, the hotkey rules, version comparison and the diagnostics log.
- `Sources/Agares` (key hook, text replacement, menu bar item, panel, update check) has no automated tests. It needs the Accessibility grant and a real text field, so it is checked by hand.
- `python3 scripts/sync-plans.py` checks that source printed in the implementation plans still matches the repo.
- `scripts/release.sh` runs both before tagging, and the release workflow re-runs the tests and checks the signer before publishing.

## Typing: the Telex engine

- **Vowel and consonant marks**: `aa` â, `aw` ă, `ee` ê, `oo` ô, `ow` ơ, `uw` ư, `dd` đ. A doubling vowel or a `w` marks an earlier vowel only when the result is a vowel group Vietnamese has (`circumflexGroups`, `hornGroups`), however many letters came in between: `layas` gives `lấy`, while `khoee` and `aiw` stay plain. Impl: `Engine.swift` (`circumflex`, `horn`, `stroke`), `Shape.swift`, `Letter.swift`. Verified: `EngineTests.swift` (`specExamples`, `moreRules`), `LetterTests.swift`.
- **A bare `w` is ư**: `tw` gives `tư` and `nhw` gives `như`, when that leaves a valid syllable. Impl: `Engine.horn`. Verified: `moreRules`, and the bare-w words in `KeyOrderTests.swift`.
- **One `w` for `ươ`**: `uo` plus `w` is `uơ` at the end of a word (`thuở`) and `ươ` once a letter follows (`mươn`, `lương`, `người`). Impl: `Engine.hornTargets`, `completeHornPair`. Verified: `specExamples`, `moreRules`.
- **Tones**: `s` sắc, `f` huyền, `r` hỏi, `x` ngã, `j` nặng, `z` removes the tone. A syllable ending in a stop (c, ch, k, p, t) takes only sắc or nặng, so `catf` stays `catf`. Impl: `Engine.setTone`, `accepts`. Verified: `specExamples`, `ShapeTests.onlyStopFinalsRestrictTheTone`.
- **Traditional tone placement**: `hòa`, `thủy`, `hoàn`. A marked vowel takes the tone (`người`, `giữa`), and the u of `qu` and the i of `gi` before a vowel are not part of the vowel group. Impl: `Shape.toneIndex`. Verified: `ShapeTests` (`plainVowelsPlaceTheToneByCount`, `aMarkedVowelTakesTheTone`, `vowelGroupLeavesOutTheGlideOfQuAndGi`).
- **Keys in any order**: a mark or tone key works anywhere after the letter it belongs to. Verified: `KeyOrderTests.everyKeyOrderGivesTheSameWord` types at least one word for every vowel group, plus the `gi` and `qu` initials, in every such order, each in lower case, in capitals and capitalised.
- **Repeat a key to undo it**: `aaa` gives `aa`, `ass` gives `as`, `ddd` gives `dd`, `ww` gives `w`, `aww` gives `aw`. The key then stays a plain letter until the word ends (`spent`). Verified: `specExamples`, `moreRules`.
- **Capitals**: each letter keeps its own case, so `DDaij` gives `Đại` and `VIEEJT` gives `VIỆT`. Shift and Caps Lock arrive already applied to the typed character. Impl: `Letter.upper`, `KeyTap.letter(of:)`. Verified: `LetterTests.rendersMarkToneAndCase`, `KeyOrderTests`, `KeyActionTests.shiftAloneIsTyping`.
- **Only words shaped like Vietnamese take marks**: a word must split into an initial consonant, a vowel group and a final consonant from fixed lists, so `css` and `class` are refused. `kr` as an initial and `k` as a final are accepted for highland place names (`Krông`, `Đắk Lắk`). Impl: `Shape.isValid`. Verified: `ShapeTests` (`acceptsVietnameseShapes`, `rejectsOtherShapes`).
- **z, w, j, f as initial consonants** (option, off by default): `zoo` gives `zô`, `jif` gives `jì`, and a `w` that starts the word is a consonant instead of ư. Impl: `Engine(allowsZFWJ:)`, `Shape`. Verified: `EngineTests.zfwjAsConsonants`.
- **Backspace edits the word, not just the field**: it removes one letter and re-renders, so the tone moves (`hoàn` gives `hòa`), deleting the vowel that carries the tone deletes the tone, and deleting the plain letter an accidental repeat left behind makes that key a mark key again. Impl: `Engine.backspace`. Verified: `EngineTests` (`backspace`, `backspaceThatMovesTheToneIsAnEdit`, `backspaceOnAnEmptyWordPassesThrough`).
- **Picking a word back up after Space**: Space ends the word but keeps it, and Backspace over every space typed since makes it the current word again. Only the last word is kept, and any other key forgets it. Impl: `Engine.space`, `kept`, `KeyAction.swift`. Verified: `KeyActionTests` (`backspaceOverTheSpacePicksTheWordUp`, `aShortcutAfterTheSpaceForgetsTheWord`, `aResetAfterTheSpaceForgetsTheWord`).
- **Where a word ends**: any key that is not a letter, Space or Backspace; a shortcut with Control, Option or Command; a mouse click; an app switch; a mode switch; keys typed by another app. Impl: `Engine.press`, `KeyTap.handle`. Verified: `KeyActionTests` (`aShortcutReachesTheAppAndEndsTheWord`, `spaceEndsTheWordAndKeepsTheSpotlightAnswer`, `anotherKeyEndsTheWordAndMayMoveSpotlight`), `EngineTests` (`resetStartsANewWord`, `anythingButALetterEndsTheWord`); the click and the app switch are Manual.
- **The smallest possible edit**: a change deletes back to the first character that differs and types the rest, and a key that changes nothing reaches the app untouched. Impl: `Edit.swift`. Verified: `EditTests.swift`, `EngineTests` (`aMarkRewritesFromTheFirstChangedCharacter`, `plainLettersPassThrough`, `bareWNeedsNoBackspace`).
- **English mode leaves every key alone.** Impl: `Engine.press`. Verified: `KeyActionTests.englishModeLeavesEveryKeyAlone`.

## Putting the text in the app

- **No composing text**: a system-wide key hook swallows a key only when a complete edit is ready, then replays the edit as synthetic key events. They are posted through the hook so they stay in order with keys still queued, and tagged so the hook lets them through. Impl: `KeyTap.swift`, `Typist.swift`. Verified: Manual.
- **Fields with inline autocomplete** (browser address bars): an invisible character is typed first so it replaces the highlighted suggestion, and the backspaces then delete real text. Impl: `Typist.send`. Verified: Manual.
- **Spotlight**: the old characters are selected with Shift+Left and typed over. The check for Spotlight also recognises the macOS 27 search bar, which the Siri app shows, and its answer is cached for up to two seconds and dropped on a shortcut, an unusual key, a click or an app switch. Impl: `Typist.spotlightIsOpen`, `lookForSpotlight`, `forgetSpotlight`. Verified: Manual.
- **Precomposed Unicode (NFC)** output. Impl: `Typist.send`. Verified: Manual.
- **Held modifiers stay off the synthetic events**: a private event source keeps a physically held Shift from capitalising the replacement. Impl: `Typist.source`. Verified: Manual.
- **Shortcuts reach the app unchanged**: a key pressed with Control, Option or Command is never converted. Impl: `Engine.press`. Verified: `KeyActionTests.aShortcutReachesTheAppAndEndsTheWord`.
- **Keys typed by another app are left alone** (option, on by default): a password manager's auto-type or a text expander's output is neither converted nor taken for the hotkey. Each such app is noted once in Diagnostics. Impl: `KeyTap.isFromAnotherApp`. Verified: Manual.
- **Password fields are never touched**: macOS Secure Input withholds those keys from every hook. Verified: Manual.

## Switching between Vietnamese and English

- **The hotkey**: ⌃⇧Space by default, with ⌃⌥Z and a bare ⌃⌥ as the other presets. A key hotkey fires only when the held modifiers are exactly the hotkey's, the key is swallowed, and holding it down does not toggle again. Impl: `Hotkey.swift` (`Hotkey.presets`, `HotkeyMatcher`), `KeyTap.handle`. Verified: `HotkeyTests.swift` (`aKeyShortcutFiresOnlyOnItsExactCombination`, `aKeyShortcutIgnoresBareModifierTaps`, `theControlOptionZPresetNeedsControlNotShift`, `everyPresetIsValid`); the swallow and the auto-repeat are Manual.
- **A hotkey of modifiers alone** fires when they are released, if nothing else happened during the hold. A larger chord such as ⌃⇧⌘4, another key or a click spoils the hold until every modifier is up. Impl: `HotkeyMatcher.modifiersChanged`, `otherInput`. Verified: `HotkeyTests` (`tappingTheModifiersFiresOnRelease`, `aLargerChordPassingThroughTheShortcutNeverFires`, `theNextTapWorksAfterALargerChord`, `aKeyPressedDuringTheHoldCancelsIt`, `aClickDuringTheHoldCancelsIt`, `typingBeforehandDoesNotBlockTheTap`).
- **Recording a custom hotkey**: the next valid combination pressed becomes the hotkey. Valid means two or more modifiers alone, or a key with Control, Option or Command; Command+Tab is never accepted. Esc alone, a click or the panel losing focus cancels, and Record is disabled while Accessibility is missing. A stored hotkey that is not valid falls back to the default. Impl: `HotkeyRecorder`, `Hotkey.isValid`, `KeyTap.record`, `AppModel.record`, `storedHotkey`. Verified: `HotkeyTests` (`recordsAKeyWithModifiers`, `recordsModifiersAloneWhenTheyAreReleased`, `ignoresWhatCannotBeAShortcut`, `escapeCancelsARecording`, `commandTabStaysWithTheAppSwitcher`); the panel side is Manual.
- **The hotkey shown as keycaps and in words** ("Control + Shift + Space"), because ⌃ is easily read as an arrow. Impl: `Hotkey.keycaps`, `Hotkey.name`, `Panel.swift` (`Keycaps`). Verified: `HotkeyTests` (`showsKeycapsInMacOSOrder`, `spellsTheShortcutOutInWords`).
- **The menu bar menu's Vietnamese item** (with a checkmark) and **the seal in the panel** switch too. Impl: `StatusMenu.menuNeedsUpdate`, `Panel.swift` (`Seal`). Verified: Manual.
- **A sound on every switch** (option, on by default): Tink for Vietnamese, Pop for English. It is started off the main thread, and one still waiting is dropped when the next toggle comes. Impl: `AppModel.toggle`. Verified: Manual.
- **A mode for each app** (option, off by default): only the user's own switches are remembered, by bundle id. Coming back to an app restores its mode without a sound, and an app never switched in keeps whatever mode is on. Impl: `AppModel.appCameToFront`, `toggle`, `appModes`. Verified: Manual.
- **The mode survives a restart.** Impl: `AppModel.vietnameseOn`. Verified: Manual.

## The menu bar item

- **`V` or `E` in a square**, changed at the moment the mode changes. The item has its natural width, the same for both letters. Impl: `StatusMenu.refreshItem`. Verified: Manual.
- **A yellow warning triangle** on the square while Accessibility is missing, and **a yellow lock** while Secure Input is on. The badge is laid over the square, so the square does not move. Impl: `StatusMenu.warningBadge`. Verified: Manual.
- **A dot at the upper right of the square** when a newer release is waiting. Like the badge it is laid over the item, in its margin, so the item keeps its width and the items beside it stay where they are. Impl: `StatusMenu.updateDot`. Verified: Manual.
- **The menu**: Open Accessibility Settings… (while the permission is missing), or two greyed lines saying typing is paused by Secure Input and in which app; Version … Available… (when there is one); Vietnamese; Open Agares…; Check for Updates…; Diagnostics…; Quit Agares. Impl: `StatusMenu.menuNeedsUpdate`. Verified: Manual.

## The panel

- **What it holds**: the seal, a field to try typing in, the hotkey presets and Record…, the five checkboxes (z, w, j, f; other apps' keys; per-app mode; sound; Launch at login), the Accessibility state with Grant Accessibility… and Reset Permission while it is missing, the running version with Check for Updates… or Get …, and the Diagnostics button. Impl: `Panel.swift`. Verified: Manual.
- **It opens by itself at launch while Accessibility is missing**, and whenever Agares is opened again from Launchpad, Spotlight or the Dock. Impl: `StatusMenu.applicationDidFinishLaunching`, `applicationShouldHandleReopen`. Verified: Manual.
- **A Dock icon only while the panel is open.** Impl: `Panel.show`, `windowWillClose`, `main.swift`. Verified: Manual.
- **Only the menu bar item quits**: ⌘Q, ⌘W and the Dock's Quit close the panel. Logout, restart and shutdown still quit the app. Impl: `StatusMenu.applicationShouldTerminate`, `systemIsShuttingDown`, `mainMenu`. Verified: Manual.
- **Launch at login**, re-read whenever the panel comes to the front because System Settings can change it too. A failure shows the system's alert and writes a diagnostics line. Impl: `AppModel.setLaunchAtLogin`, `refreshLaunchAtLogin`. Verified: Manual.
- **Cut, copy, paste and select all work in the try field.** Impl: `StatusMenu.mainMenu`. Verified: Manual.

## Permission and recovery

- **Asks once, then watches**: macOS shows its Accessibility prompt at launch, and every two seconds Agares re-checks. The hook starts as soon as the permission is granted, with no relaunch, and stops when it is withdrawn. Impl: `AppModel.start`, `checkPermission`. Verified: Manual.
- **Reset Permission** clears a grant left behind by a build from another signer, which macOS still lists as switched on but no longer honours, then asks again. If the reset fails, an alert explains how to remove the entry by hand. Impl: `AppModel.resetPermission`. Verified: Manual.
- **A hook macOS switched off is switched back on**: at once when macOS says so, and within two seconds when it does not. The word being tracked is dropped, because keys typed meanwhile never reached the engine. Impl: `KeyTap.handle`, `KeyTap.revive`. Verified: Manual.
- **Secure Input is watched** every two seconds. While it is on, the menu bar shows the lock and the menu names the app holding it. Impl: `Diagnostics.tick`, `secureInputHolder`, `StatusMenu.menuNeedsUpdate`. Verified: Manual.
- **In any doubt the original key reaches the app.** Impl: `KeyTap.handle`. Verified: Manual.

## Updates

- **A quiet check once a day**: it only switches the menu bar dot, the menu's Version … Available… item and the panel's Get … button on or off. The next check is booked before the request goes out, so a failed one waits for the next day, and a booking more than a day ahead (a clock that was wrong) is ignored. Impl: `AppModel.checkForUpdatesIfDue`, `note`. Verified: Manual.
- **Check for Updates…** always answers with an alert: a newer version with a button to its release page, up to date, or could not check. Impl: `AppModel.checkForUpdates`, `UpdateCheck.report`. Verified: Manual.
- **Agares never downloads or installs anything.** Every path opens the release page in the browser, at a URL built from the hardcoded repository and a validated version, never from the response. Impl: `UpdateCheck.releasePage`. Verified: Manual.
- **Versions are three plain numbers**, with or without a leading `v`, compared by number. Anything else is refused. Impl: `Version.swift`. Verified: `VersionTests.swift` (`readsPlainVersionsAndReleaseTags`, `refusesAnythingElse`, `ordersByNumberNotByText`).

## Diagnostics

- **The page**: five facts read at that moment (key hook, Secure Input and the app holding it, input source, other typing tools running, last app in front), each with a green or amber dot, above the log lines, newest first. It refreshes when a line is written and every two seconds while open. Impl: `Diagnostics.page`, `Panel.swift` (`DiagnosticsPage`), `AppModel.refreshDiagnostics`. Verified: Manual.
- **The lines**: `[app] started <version>`, `[app] woke from sleep`, `[perm] accessibility granted`, `[perm] accessibility withdrawn`, `[perm] granted, but macOS refused the tap`, `[perm] reset failed`, `[tap] disabled by timeout`, `[tap] disabled by user input`, `[tap] found disabled, re-enabled`, `[tap] secure input on` and `off`, `[tap] passing keys from <app>`, `[tap] slow callback: <n> ms (<what>)`, `[typist] spotlight mode on` and `off`, `[update] check failed: <cause>`, `[login] launch at login failed: <domain> <code>`. Impl: `Diagnostics.note` and its callers. Verified: Manual.
- **Never a key, a character or a word**, and never a line per keystroke: only state changes and failures. The log keeps the newest 200 lines. Impl: `DiagnosticLog.swift`. Verified: `DiagnosticLogTests.keepsTheNewestLinesAndDropsTheOldest`.
- **Copy** puts a report on the clipboard: the version, macOS version and uptime; the settings; the current state; then every line, oldest first. Impl: `AppModel.copyDiagnostics`, `Diagnostics.report`, `DiagnosticLog.report`. Verified: `DiagnosticLogTests` (`reportPutsTheHeaderFirstThenTheLinesOldestFirst`, `reportOfAnEmptyLogIsTheHeaderAlone`).
- **Text Agares did not write cannot forge a line**: another app's bundle id is cut to ASCII letters, digits, `.`, `-` and `_`, at most 80 characters. Impl: `DiagnosticLog.clean`. Verified: `DiagnosticLogTests` (`cleanLeavesABundleIdAsItIs`, `cleanDropsWhatCouldForgeALine`, `cleanClipsAtEightyCharacters`).
- **Timestamps**: a line written today shows its time, an older one its day and its time to the minute. Impl: `DiagnosticLog.parts`, `Parts.stamp`. Verified: `DiagnosticLogTests` (`takesAStoredLineApart`, `refusesALineOfAnotherShape`, `stampsTodayWithTheTimeAndOlderLinesWithTheDay`).
- **Every line also goes to the macOS unified log**, so the history outlives the app. Impl: `Diagnostics.note`. Verified: Manual (the `log show` command in [DEVELOPING.md](DEVELOPING.md)).

## Privacy and storage

- **One network request**: GitHub's latest-release endpoint for this repository, at most once a day and on demand. Impl: `UpdateCheck.latest`. Verified: Manual.
- **Settings stay in the app's own preferences** (`UserDefaults`): `vietnameseOn`, `soundOn`, `allowsZFWJ`, `ignoresOtherApps`, `remembersPerApp`, `hotkeyModifiers`, `hotkeyKeyCode`, `appModes` and `nextUpdateCheck`. They are written on a background queue, never on the thread the key hook runs on. Impl: `AppModel.save`. Verified: Manual.

## Distribution

- **One universal `.dmg`** for Apple Silicon and Intel, macOS 13 or newer, with the app and an Applications shortcut laid out in the window. Impl: `scripts/bundle.sh`, `.github/workflows/release.yml`. Verified: the release workflow builds it.
- **The same signer on every build and release**, so the Accessibility permission carries over an update. Impl: `scripts/bundle.sh`. Verified: the workflow's "Check the signer" step refuses any other certificate.
- **A checksum file and a build-provenance attestation** on every release. Impl: `.github/workflows/release.yml`. Verified: `shasum -c` and `gh attestation verify`, as the README shows.
- **The tag must equal the version in `Info.plist`.** Impl: `scripts/release.sh`. Verified: the workflow's first step.

## Not included, and known limits

- **Telex only.** No VNI, no legacy encodings, no text macros.
- **English words are not restored automatically.** With Vietnamese on, `test` becomes `tét` and `expect` becomes `ẽpect`; switch with the hotkey.
- **Traditional tone placement only**, with no modern style.
- **No editing inside a finished word**, other than picking up the word Space has just ended.
- **Keyboard layouts other than ABC and U.S.** are not supported.
- **No automatic update.** Agares only says a newer version exists.
- **Not notarized.** A downloaded copy meets the Gatekeeper warning on first launch; the README's Install section walks through it.
- **Removing Agares from the Accessibility list while it runs** can stall keyboard input until it quits.

## Manual checks (no automated coverage)

Run these by hand after touching the key hook, the text replacement, the menu bar item or the panel.

| Where | Check |
| --- | --- |
| TextEdit | `tieengs vieejt`, `dduowngf`, `DDaij`; Backspace in the middle of a word; `tieeng`, Space, Backspace, `s` |
| Safari and Chrome address bars | `vieejt` while a history suggestion is highlighted: no duplicated or eaten letters |
| Spotlight | `tieengs vieejt` |
| Finder search, VS Code search | Results update on every keystroke |
| Terminal prompt | `tieengs` |
| A password field | Typing is untouched, the lock shows in the menu bar, and the menu names the app |
| A password manager's auto-type | Its text arrives unconverted, and one `[tap] passing keys from` line appears |
| Hotkey | ⌃⇧Space toggles and ⌃⇧⌘4 does not; holding it toggles once; a recorded hotkey works; Esc and a click cancel a recording |
| Per-app mode | Switch in two apps, go back and forth: each mode returns without a sound |
| Menu bar | `V` and `E`, the warning triangle with Accessibility off, the update dot |
| Panel | Opens at launch without the permission; ⌘Q, ⌘W and the Dock's Quit only close it; Quit Agares quits |
| Permission | Granting starts typing with no relaunch; Reset Permission clears a stale grant |
| Updates | Check for Updates… in each of its three outcomes |
| Diagnostics | The page updates live; Copy puts the report on the clipboard |
