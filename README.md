<h1 align="center">
  <img src="media/icon.svg" alt="" width="128"><br>
  Agares
</h1>

<p align="center">
  <a href="https://github.com/quyennguyenvu/agares/releases"><img src="https://img.shields.io/github/v/release/quyennguyenvu/agares?label=release&color=E8590C" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2013%2B-1A1F28" alt="Platform: macOS 13 and newer">
  <img src="https://img.shields.io/badge/telemetry-none-2F9E44" alt="No telemetry">
</p>

Vietnamese Telex typing for macOS, in any app, with **no underlined composing text**. Every keystroke lands as real text the moment you press it, so search boxes and live filters react as you type — the way OpenKey and GoTiengViet work. Swift, no dependencies, local only: no account, no telemetry.

<p align="center">
  <img src="media/panel-on.png" alt="The Agares panel with Vietnamese on" width="320">
  <img src="media/panel-off.png" alt="The Agares panel with Vietnamese off" width="320">
</p>

## Why Agares

**Nothing to confirm.** The built-in macOS Telex holds your word in an underlined box until you press Space. Agares never does: type `tieengs` and `tiếng` is already in the field, so a search starts on the first letter.

**It works in the awkward places.** Spotlight, and a browser address bar with a suggestion highlighted, are where typing tools double or eat letters. Agares types cleanly in both, and in Finder search, editor search and the Terminal prompt.

**Keys in any order.** A tone or mark key can come anywhere after its letter: `tieengs`, `tieesng` and `tiengse` all give `tiếng`. Every vowel group Vietnamese has is tested in every key order, in lower case and in capitals.

**It knows what Vietnamese looks like.** Marks land only where they make a real Vietnamese syllable, so `class` and `css` come out untouched while Vietnamese is on, and place names such as `Krông` and `Đắk Lắk` still work.

**One hotkey, and it cannot fire by accident.** ⌃⇧Space (Control + Shift + Space) by default. It triggers only on that exact key press, never when a bigger chord such as ⌃⇧⌘4 happens to pass through it. Pick ⌃⌥Z or a bare ⌃⌥ instead, or record your own in the panel, which also names the hotkey in words.

**You always know which mode you are in.** `V` or `E` in the menu bar, the new mode shown in the middle of the screen when you switch with the hotkey, an optional tick or pop sound on every switch, and a seal in the panel that glows while Vietnamese is on.

<p align="center">
  <img src="media/menubar.png" alt="The menu bar with Agares showing V while Vietnamese is on" width="160">
</p>

**Each app can keep its own mode.** Vietnamese in your chat app, English in your editor: tick one box, switch once in each, and Agares brings that mode back whenever you return.

<p align="center">
  <img src="media/remembered-apps.png" alt="Agares's Remembered apps page: each app with the mode Agares brings back there, V or E, and a Forget button" width="320">
</p>

**It stays out of the way.** A password manager's auto-type and a text expander's output pass through unconverted, shortcuts such as ⌘S reach the app as they are, and password fields are never touched.

**It tells you when it cannot type, and why.** A small yellow sign on the menu bar letter means the Accessibility permission is missing, or a password field has locked the keyboard, and the menu says which. Grant the permission and Agares starts within two seconds, with no relaunch. If macOS ever switches its key hook off, Agares switches it back on by itself.

<p align="center">
  <img src="media/warning-icon.png" alt="Agares's menu bar letter with a small yellow warning sign" width="45">
  <img src="media/warning-menu.png" alt="The Agares menu with Accessibility missing: its first item opens the Accessibility settings" width="300">
</p>

**A problem report you can read before you send it.** One page shows what went wrong and what is true right now, and copies as plain text. It never holds a key, a letter or a word you typed.

<p align="center">
  <img src="media/diagnostics.png" alt="Agares's Diagnostics page: the key hook, Secure Input, input source and other typing tools, then the log" width="320">
</p>

**Small and local.** About 2,000 lines of Swift with no third-party code. On its own, Agares makes one network request: it asks GitHub for the latest release number, at most once a day and when you choose Check for Updates. It downloads an update only when you click to install one. Nothing about you or your typing is sent.

In the Ars Goetia, Agares is the duke who "teaches all languages or tongues".

## Install

Grab the `.dmg` from the [Releases page](https://github.com/quyennguyenvu/agares/releases). One file runs on both Apple Silicon and Intel Macs, macOS 13 or newer.

Agares isn't signed with a paid Apple certificate (it's a personal project), so macOS blocks the **first** launch with a warning. The warning only means the developer didn't buy a certificate. Allow it once and it never appears again.

1. Open the `.dmg` and drag **Agares** onto **Applications**.
2. Open **Agares** from Applications. macOS says **"Apple could not verify 'Agares' is free of malware"**.
3. **Click "Done", not "Move to Trash".** Move to Trash is the highlighted button, and it deletes the app.
4. Allow it once, using either method below, then open Agares again.
5. Turn Agares on under **System Settings → Privacy & Security → Accessibility**. Agares opens its panel with a button that takes you there. It needs this permission because it reads your keystrokes to add the Vietnamese marks.

**Without Terminal.** Open **System Settings → Privacy & Security** and scroll to the **Security** section. Click **Open Anyway** and confirm with Touch ID or your password.

**With Terminal.**

```sh
xattr -dr com.apple.quarantine /Applications/Agares.app
```

> Right-click → **Open** used to work here. Apple removed it in macOS 15.

### Before you start typing

Use only one Vietnamese typing tool at a time. If OpenKey, GoTiengViet or the macOS **Vietnamese** input source is also active, your text gets converted twice. Quit the other tool, and keep the macOS input source on **ABC** or **U.S.**

### Updating

Agares tells you when a newer version exists. Once a day it asks GitHub for the latest release; if there is one, a dot appears beside `V` or `E` in the menu bar, the menu gains a **Version … Available…** item, and the panel shows a **Get …** button. Click either, and Agares downloads the release from GitHub while you keep working. A small window shows each step, with a bar for the download. When the new version is ready, the window offers **Install and Relaunch**: Agares restarts only when you click it, and **Later** leaves that for the menu or the panel. If you quit Agares first, the new version is installed anyway and opens the next time. Nothing is downloaded or installed until you click.

<p align="center">
  <img src="media/panel-update.png" alt="The Agares panel when a newer version is available" width="320">
</p>

Before it replaces anything, Agares checks the download against the release's checksum, and checks that the new app is signed like the one you have. If an install fails, Agares keeps running, says why, and offers [lemegeton.app/agares](https://lemegeton.app/agares/), where you can install by hand. A copy you renamed, or one in a folder Agares cannot write to, opens that page instead of installing. Versions up to 0.8.1 only open that page: update those once by hand, by replacing the app in Applications with the newer version.

Every release is signed with the same certificate, so the Accessibility permission carries over. If the menu bar shows a small yellow warning sign on the `V` or `E` after an update anyway, open the panel, press **Reset Permission**, and switch Agares on in the Settings page that opens.

### Checking the download is genuine (optional)

Every release ships a `SHA256SUMS.txt`. In the folder holding both files:

```sh
shasum -a 256 -c SHA256SUMS.txt --ignore-missing
```

## Using it

- **Switch** between Vietnamese and English with the hotkey, the **Vietnamese** item in the menu bar menu, or the seal in the panel. The mode you leave it in is the mode it starts in next time. After the hotkey, the new mode shows in the middle of the screen until you let go of the keys; untick **Show the mode on screen when toggling** in the panel to turn that off.
- **Choose the hotkey** in the panel: ⌃⇧Space, ⌃⌥Z, or ⌃⌥ pressed and released on their own. For anything else press **Record…** and then the shortcut you want: two or more modifier keys alone, or a key with Control or Option. Esc or a click cancels.
- **Let each app keep its own mode** by ticking **Remember Vietnamese or English for each app** in the panel. Coming back to an app then brings back the mode you last used there, without a sound. Agares never guesses: inside one app you still switch with the hotkey, and an app you have never switched in keeps whatever mode is on. It is off by default. **Remembered apps…** under the box lists the apps and their modes, and forgets one or all of them.
- **Open the panel** from the menu bar item, or by opening Agares again from Launchpad or Spotlight. It holds the hotkey, two typing options, the per-app, sound and on-screen mode switches, Launch at login, Check for Updates and Diagnostics, plus a field to try your typing in.
- **Agares lives in the menu bar.** Its Dock icon is there only while the panel is open.
- **Closing the panel does not quit Agares**, and neither do ⌘Q or the Dock's Quit. To quit, click the menu bar item and choose **Quit Agares**.

### Telex in one table

The panel shows these keys too: press **Telex keys…** under the try field.

| Type | Get | | Type | Get |
| --- | --- | --- | --- | --- |
| `aa` | â | | `s` | sắc: á |
| `aw` | ă | | `f` | huyền: à |
| `ee` | ê | | `r` | hỏi: ả |
| `oo` | ô | | `x` | ngã: ã |
| `ow` | ơ | | `j` | nặng: ạ |
| `uw` or `w` | ư | | `z` | remove the tone |
| `dd` | đ | | repeat a key | undo: `aaa` gives `aa` |

Tone and mark keys can come anywhere after the letter they belong to: `laays`, `layas` and `lasya` all give `lấy`, and `tieengs`, `tieesng` and `tiengse` all give `tiếng`. Tones follow the traditional placement (`hòa`, `thủy`).

- **One `w` is enough for `ươ`:** `nguowif` gives `người` and `dduowngf` gives `đường`.
- **Capitals keep their marks**, with Shift or Caps Lock: `DDaij` gives `Đại` and `VIEEJT` gives `VIỆT`.
- **Backspace takes off one letter**, and the tone moves to where it now belongs: `hoàn`, Backspace, gives `hòa`.

### Good to know

- **English words while Vietnamese is on** can pick up marks: `test` becomes `tét`. Switch to English with the hotkey first. Words that cannot be Vietnamese, such as `class` or `css`, are left alone.
- **Words that start with z, w, j or f**, such as `zô`, `jì` or `fải`, need **Allow z, w, j, f as consonants** ticked in the panel. It is off by default, because English words starting with those letters would then pick up marks too.
- **Auto-type and text expanders** are left alone. Keys typed by another app, such as a password manager's auto-type, pass through unconverted whichever mode you are in, and they cannot trigger the hotkey. An on-screen keyboard types the same way, so if you use one, untick **Leave text typed by other apps alone** in the panel.
- **Shortcuts** such as ⌘S or ⌃C reach the app unchanged.
- **Password fields** are never touched; macOS keeps keystrokes there away from every app. While one has the keyboard, a small yellow lock sits on the letter in the menu bar, and the hotkey waits until you leave the field.
- **Place names from the highlands** work: `Kroong` gives `Krông` and `Ddawsk Lawsk` gives `Đắk Lắk`.
- **The text is standard Unicode**, so it searches, sorts and pastes like any other Vietnamese text.
- **Going back into a finished word** and typing a mark key starts a new word, so the mark does not reach the old letters. The one exception is the word you have just typed: press Backspace over the space after it and it takes marks again, so `tieeng`, Space, Backspace, `s` gives `tiếng`.
- **A keyboard layout other than ABC or U.S.** is not supported.

### If something looks off

- **A small yellow warning sign on the letter in the menu bar:** Agares does not have the Accessibility permission. Open the panel and press **Grant Accessibility…**. If Agares is already switched on there, macOS is holding a permission from an older build: press **Reset Permission** instead, then switch it on again.
- **A small yellow lock on the letter that stays after you leave a password field:** an app is still holding the keyboard locked (macOS calls this Secure Input), so neither typing nor the hotkey reaches Agares. Click the menu bar item: the first line says so, and names the app when macOS knows it. Leave that app's password field, or quit it.
- **Nothing happens after an update:** see [Updating](#updating).
- **Letters doubled or garbled:** another Vietnamese typing tool is running at the same time.

### Reporting a problem

Click the menu bar item and choose **Diagnostics…**, or press the small pulse button in the panel's top corner. The panel shows what Agares noticed going wrong and what is true right now, with an amber dot beside anything that would explain typing that does not convert. To send it to someone, press **Copy** and paste the text into an [issue](https://github.com/quyennguyenvu/agares/issues). It holds three things:

- **What went wrong since Agares started:** the key hook switched off by macOS, the permission withdrawn, an update check or an install that failed, and the like.
- **Your settings:** the hotkey and the checkboxes.
- **What is true right now:** the keyboard input source, whether macOS Secure Input is on, other typing tools that are running, and the last app you were in.

It never holds a key, a letter or a word you typed. It does name apps: the last one in front, one holding Secure Input, other typing tools, and any app whose own typing Agares left alone. Nothing is sent anywhere. The report leaves your Mac only when you paste it.
