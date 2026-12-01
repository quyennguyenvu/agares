# Developing Agares

Everything needed to build, test, sign and release Agares, and how it works inside. Install and usage instructions for users live in the [README](../README.md). The inventory of every feature, with where it lives and how it is checked, is [FEATURES.md](FEATURES.md).

## Where each kind of writing goes

- **`README.md` is the showcase.** What Agares does, why someone would want it, how to install it and how to use it, in the user's words. No file names, no build steps, no explanation of how anything works inside.
- **`docs/FEATURES.md` is the inventory.** Every feature, the file it lives in and the test or hand check that covers it. A change that adds, removes or alters a feature updates it, and updates the README too when a user can see the difference.
- **`docs/DEVELOPING.md` is this file.** Building, signing, releasing, the architecture and the rules that keep it right.
- **`docs/superpowers/` holds the design specs and implementation plans**, the record of why each decision was made.
- **The README's Install section and `.github/release-body.md` say the same thing.** The second is put on top of every release's notes, so change them together.

All Markdown must pass `npx --yes markdownlint-cli2 "docs/**/*.md" README.md`. Prose is never hard-wrapped.

## Build from source

You need macOS 13 or newer and a Swift 6 toolchain (the Command Line Tools are enough, no Xcode). Building the disk image also needs `create-dmg` (`brew install create-dmg`).

```sh
bash scripts/test.sh             # run the tests
bash scripts/make-cert.sh        # once: create the local "Agares Dev" signing certificate
bash scripts/bundle.sh install   # build, sign, copy to /Applications and launch
bash scripts/bundle.sh dmg       # build, sign and write build/Agares-<version>.dmg
python3 scripts/sync-plans.py    # list source printed in the plans that no longer matches the repo
```

`scripts/test.sh` exists because of the Command Line Tools: without Xcode, the first test build after a clean leaves out the test macro plugin path and fails with `plugin for module 'TestingMacros' not found`, so the script passes the path explicitly.

If `swift build` fails with `Invalid manifest` and `Undefined symbols … swiftLanguageVersions`, the Command Line Tools contain leftover files from an older Swift. Remove them with `sudo find /Library/Developer/CommandLineTools/usr/lib/swift/pm -name '*.private.swiftinterface' -delete`.

## Signing

Builds are signed with the self-signed "Agares Dev" certificate so the Accessibility permission survives every rebuild: macOS ties that permission to the signer, not to the build. Releases use that same certificate. A certificate you create yourself with `scripts/make-cert.sh` is a different signer, so your builds and the released ones do not share a permission.

The certificate is not Apple's, so a downloaded copy still meets the Gatekeeper warning on first launch. A locally built copy is not quarantined and opens with no warning.

## Reading the diagnostics log

Every diagnostics line also goes to the macOS unified log, so the history outlives a crash or a restart of the app:

```sh
/usr/bin/log show --predicate 'subsystem == "com.quyennguyenvu.agares"' --last 1d --style compact
```

## Releasing

```sh
scripts/release.sh 0.2.0            # test, bump Resources/Info.plist, commit, tag, push
scripts/release.sh 0.2.0 --dry-run  # show what it would do
```

Pushing the `v0.2.0` tag starts `.github/workflows/release.yml`, which re-runs the tests, builds a universal app, signs it with the "Agares Dev" certificate, packages `Agares-0.2.0.dmg`, attaches a provenance attestation and `SHA256SUMS.txt`, and publishes the GitHub release with `.github/release-body.md` on top of the generated notes. Tags are always `v` plus three numbers; the in-app update check ignores anything else.

The workflow reads the certificate from two repository secrets, set once under **Settings → Secrets and variables → Actions**:

| Secret | Value |
| --- | --- |
| `SIGNING_P12_BASE64` | The certificate and its private key, exported and base64-encoded (below) |
| `SIGNING_P12_PASSWORD` | The passphrase you chose for that export |

```sh
# macOS asks for a passphrase to protect the file, then for your login password
security export -k ~/Library/Keychains/login.keychain-db -t identities -f pkcs12 -o agares-dev.p12
base64 -i agares-dev.p12 | pbcopy   # paste as SIGNING_P12_BASE64
rm agares-dev.p12
```

That command exports every signing identity in the login keychain, so run it while "Agares Dev" is the only one. The workflow refuses to publish a build whose signer is not that exact certificate, because a different signer would cost every user their Accessibility permission. Whoever holds these secrets can sign an app that macOS treats as Agares, so keep them to this repository.

## Layout

| Path | What lives there |
| --- | --- |
| `Sources/AgaresEngine` | Pure logic with no imports: the Telex engine, the hotkey rules, version comparison, the diagnostics log |
| `Sources/Agares` | The app: key hook, text replacement, menu bar item, panel, update check, diagnostics |
| `Tests/AgaresEngineTests` | Unit tests for everything in the engine |
| `Resources` | `Info.plist`, the icon and the disk image background, both as SVG |
| `scripts` | Test, certificate, bundle and release scripts, and the check that keeps the plans in step with the code |
| `docs/media` | The README's screenshots |
| `docs/superpowers` | Design specs and implementation plans |

## How a key becomes a letter

1. **`KeyTap` sees the key first.** A session event tap, placed at the head, receives every key press, modifier change and mouse button before the focused app does. It needs the Accessibility permission.
2. **Keys that are not the user's typing pass straight through.** Agares' own synthetic events (tagged in `Typist`), keys sent by another app (the event carries the sender's process id) and anything the tap is unsure about are returned unchanged.
3. **The hotkey is matched next.** `HotkeyMatcher` decides whether this press, or this clean release of modifiers, is the hotkey. If so the key is swallowed and the mode switches.
4. **`Engine.press` decides what the key means.** It holds the word under the cursor as letters, a tone and the marks already undone. A key either changes nothing that the app would not type by itself, in which case it passes, or produces an `Edit`: press Backspace n times, then type this text.
5. **`Typist` replays the `Edit` in the focused app** as synthetic key events posted through the tap, so they stay in order with the keys still queued behind them.

`Typist` sends one of three sequences:

| Situation | Sequence | Why |
| --- | --- | --- |
| Nothing to delete | Type the text | |
| Text to delete | Type U+202F (an invisible character), press Backspace n + 1 times, type the text | In a field with inline autocomplete, such as a browser address bar, a bare Backspace deletes the highlighted suggestion instead of a letter. Typing a character first replaces the suggestion, so the backspaces then hit real text |
| Text to delete, Spotlight open | Press Shift+Left n times, type the text | The invisible-character trick misbehaves in Spotlight. Selecting the old characters and typing over them works there |

Spotlight counts as open when the front app is `com.apple.Spotlight` or a window owned by Spotlight is on screen. On macOS 27 the Siri AI app shows the search bar instead, as a panel above ordinary windows that never becomes the front app, so a Siri-owned window above the ordinary window layer counts too. Text is sent as precomposed Unicode (NFC).

The word being tracked ends, and the engine starts fresh, on any key that is not a letter, Space or Backspace; on a shortcut with Control, Option or Command; on a mouse click; on an app switch; on a mode switch; and when another app types. Space ends the word but keeps it, so Backspace over the space picks it up again.

`AppModel` owns the settings and the state the menu bar item and the panel share. `StatusMenu` is the menu bar item and the app delegate, and `Panel` is the SwiftUI control panel. A two-second timer in `AppModel` re-checks the permission, revives a hook macOS switched off, reads Secure Input, refreshes an open diagnostics page and runs the daily update check when it is due.

## Rules that keep it right

- **Nothing that runs inside the key hook may wait on the system.** A question that costs more than a few microseconds is cached and invalidated by events (the Spotlight check costs about a millisecond, so its answer is kept for up to two seconds and dropped when Spotlight could have opened or closed). Anything that can block is started on another thread: the toggle sound once held the hook for four seconds while a Bluetooth output woke up. The hook notes any run slower than 50 ms in Diagnostics.
- **In any doubt, the original key reaches the app.** A typed key is swallowed only when a complete `Edit` is ready to send. The only other keys swallowed are the hotkey and, while a hotkey is being recorded, the captured shortcut or Esc.
- **`AgaresEngine` stays pure.** No imports, no clock, no system calls, so every rule in it has a test. Whatever needs macOS lives in `Sources/Agares`.
- **Diagnostics never holds a key, a character or a word.** A line is written when something goes wrong or a state changes, never once per keystroke. Text Agares did not write, such as another app's bundle id, goes through `DiagnosticLog.clean` so it cannot forge a line in a report that is meant to be sent.
- **One signer, always.** A build signed by any other certificate silently costs every user their Accessibility permission. `scripts/bundle.sh` always signs with "Agares Dev" and the release workflow checks the certificate's fingerprint before publishing.
- **The release page is never built from the network's answer.** The update check reads only a version from GitHub's response, refuses anything but three plain numbers, and opens a URL built from the hardcoded repository name.
- **Version tags are `v` plus three plain numbers.** The in-app update check refuses any other tag.

## Notes

- Removing Agares from the Accessibility list while it runs can stall keyboard input until it quits. Quit Agares first.
- The key hook and the text replacement have no automated tests, because they need the Accessibility grant and a real text field. The hand checklist is at the bottom of [FEATURES.md](FEATURES.md).
- The replacement sequences mirror OpenKey's default behaviour, learned from reading its source and reimplemented. Its optional Shift+Left variant for Chrome-family browsers is not included.
- The panel uses Goetia's dark palette and is dark in both system appearances.
- The first design spec is `docs/superpowers/specs/2026-11-23-agares-design.md`; its Amendments table lists every later spec that changed it.
