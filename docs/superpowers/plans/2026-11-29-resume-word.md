# Agares Resume Word Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Keep the word that Space ended, so that Backspace over the space makes it the current word again and a mark or tone key reaches it.

**Architecture:** The engine keeps one finished word beside the current one, with a count of the spaces typed since. `Engine.space()` fills it, `Engine.backspace()` counts back down and restores it, and `Engine.reset()` forgets it. `Engine.press` calls `space()` for the Space key where it called `reset()`. The key hook, the typist and the panel do not change. Spec: `docs/superpowers/specs/2026-11-29-resume-word-design.md`.

**Tech Stack:** Swift 6 toolchain (language mode 5), SwiftPM, Swift Testing. No third-party dependencies.

**Verified while planning (2026-11-29):** the three patches below were applied to a scratch copy of the repo. With only the test patch, `bash scripts/test.sh` ended with 62 tests and 7 issues; with all three, `swift build` ended with `Build complete!` and the 62 tests passed. `git apply --check` accepted the patches against the repo. The edits to `scripts/sync-plans.py`, the README and the first design spec were made in the same scratch copy, where the sync check listed thirteen `EXPECTED` lines and markdownlint found 0 issues. The app itself has not been run with this code.

## Global Constraints

- Minimum macOS 13. Bundle id `com.quyennguyenvu.agares`. Signing certificate name `Agares Dev`.
- No third-party dependencies. `Sources/AgaresEngine` imports nothing: no Foundation, no AppKit.
- Only Space keeps the word. Every other event that ends a word today calls `reset()`, and `reset()` must forget the kept word too.
- Space and Backspace reach the app unchanged: `press` answers `.pass` for Space, and `backspace()` returns `nil` while it counts down the spaces. No edit is made until a later key would make one anyway.
- Always on. No option, no setting, no change to the panel.
- Never run `git commit`. Each task ends with a commit checkpoint: stop and ask the user to run `/grimoire:seal`, offering the suggested message. On an auto run, leave the checkpoints unticked, carry on, and ask for one `/grimoire:seal` at the end.
- Run `swift build`, `bash scripts/test.sh` and `bash scripts/bundle.sh` one at a time, from the main session only, never inside parallel subagents. This Mac has 16 GB of RAM.
- The test command is `bash scripts/test.sh`.
- Never delete, skip or weaken a test to make a change pass.
- Comments explain why, in one line. No comments that restate the code.
- Any Markdown you touch must pass `npx --yes markdownlint-cli2 "docs/**/*.md" README.md`. Prose is never hard-wrapped.
- Each patch is against the file as it stands at `v0.3.1`. Save a patch to a file and run `git apply <file>` from the repo root, or make the same edits by hand.

## File Structure

| File | Responsibility |
| --- | --- |
| `Tests/AgaresEngineTests/KeyActionTests.swift` | Patched. A helper that plays keys through `press`, the rows of the spec's section 3, and the two ways of forgetting |
| `Sources/AgaresEngine/Engine.swift` | Patched. The kept word, `space()`, the two branches of `backspace()`, and `endWord()` |
| `Sources/AgaresEngine/KeyAction.swift` | Patched. `press` calls `space()` for the Space key |
| `scripts/sync-plans.py` | The v1 plan's copy of `Engine.swift` becomes an expected difference |
| `README.md` | The exception under "Good to know", and the line count |
| `docs/superpowers/specs/2026-11-23-agares-design.md` | An Amendments row, the engine's summary, word tracking (4.6) and the out-of-scope line |
| `docs/superpowers/specs/2026-11-29-resume-word-design.md` | Its status line and risks 1 and 2, once the hand checks have run |

---

### Task 1: The engine keeps the word that Space ended

**Files:**

- Modify: `Tests/AgaresEngineTests/KeyActionTests.swift`, `Sources/AgaresEngine/Engine.swift`, `Sources/AgaresEngine/KeyAction.swift`, `scripts/sync-plans.py`, `README.md`, `docs/superpowers/specs/2026-11-23-agares-design.md`

**Interfaces:**

- Consumes: `Engine` as it stands: `type(_ key: Character) -> Edit?`, `backspace() -> Edit?`, `reset()`, and `press(_ keyCode: UInt16, letter: Character?, held: Modifiers, vietnameseOn: Bool) -> KeyAction`. Key code 49 is Space, 51 is Backspace and 36 is Return.
- Produces: `public mutating func space()` on `Engine`. `backspace()`, `reset()` and `press` keep their signatures.

- [x] **Step 1: Write the failing tests**

Patch `Tests/AgaresEngineTests/KeyActionTests.swift`:

```diff
--- a/Tests/AgaresEngineTests/KeyActionTests.swift
+++ b/Tests/AgaresEngineTests/KeyActionTests.swift
@@ -48,3 +48,59 @@
     #expect(engine.press(0, letter: "a", held: [], vietnameseOn: false) == .passMaybeSpotlight)
     #expect(engine.press(1, letter: "s", held: [], vietnameseOn: false) == .passMaybeSpotlight)
 }
+
+/// Plays keys through `press` and returns what a text field would show. "⌫" is Backspace, "␣" Space, "⏎" Return.
+private func pressed(_ keys: String) -> String {
+    var engine = Engine()
+    var field = ""
+    for key in keys {
+        let code: UInt16 = key == "⌫" ? backspace : key == "␣" ? space : key == "⏎" ? returnKey : 0
+        let letter: Character? = key.isASCII && key.isLetter ? key : nil
+        if case .edit(let edit) = engine.press(code, letter: letter, held: [], vietnameseOn: true) {
+            field.removeLast(edit.backspaces)
+            field += edit.text
+        } else if key == "⌫" {
+            field = String(field.dropLast())
+        } else {
+            field.append(key == "␣" ? " " : key == "⏎" ? "\n" : key)
+        }
+    }
+    return field
+}
+
+// Resume spec, section 3: Space keeps the word, and Backspace over the spaces picks it up again.
+@Test(arguments: [
+    ("tieeng␣⌫s", "tiếng"), ("tieeng␣␣⌫⌫s", "tiếng"), ("tieeng␣a⌫⌫s", "tiếng"),
+    ("tieng␣⌫es", "tiếng"), ("tieengs␣⌫z", "tiêng"), ("hoafn␣⌫⌫", "hòa"),
+    // The word is as if Space had never been pressed: tiengs gives tiéng too.
+    ("tieng␣⌫s", "tiéng"),
+    // One space is still there, so the s starts a new word.
+    ("tieeng␣␣⌫s", "tiêng s"),
+    // Only the last word is kept.
+    ("tieeng␣viet␣⌫⌫⌫⌫⌫⌫s", "tiêngs"),
+    // Any key but Space ends the word for good.
+    ("tieeng⏎⌫s", "tiêngs"), ("tieeng␣⏎⌫⌫s", "tiêngs"),
+    ("a␣⌫⌫s", "s"), ("␣⌫s", "s"),
+])
+func backspaceOverTheSpacePicksTheWordUp(keys: String, expected: String) {
+    #expect(pressed(keys) == expected)
+}
+
+@Test func aShortcutAfterTheSpaceForgetsTheWord() {
+    var engine = Engine()
+    for key in "tieng" { _ = engine.type(key) }
+    _ = engine.press(space, letter: nil, held: [], vietnameseOn: true)
+    _ = engine.press(0, letter: "a", held: .command, vietnameseOn: true)
+    #expect(engine.press(backspace, letter: nil, held: [], vietnameseOn: true) == .pass)
+    #expect(engine.press(1, letter: "s", held: [], vietnameseOn: true) == .pass)
+}
+
+// A click, an app switch and a change of mode all reach the engine as reset().
+@Test func aResetAfterTheSpaceForgetsTheWord() {
+    var engine = Engine()
+    for key in "tieng" { _ = engine.type(key) }
+    _ = engine.press(space, letter: nil, held: [], vietnameseOn: true)
+    engine.reset()
+    #expect(engine.press(backspace, letter: nil, held: [], vietnameseOn: true) == .pass)
+    #expect(engine.press(1, letter: "s", held: [], vietnameseOn: true) == .pass)
+}
```

The helper `pressed` plays a string of keys through `press` and returns what a text field would show, the way `typed` does for `type` in `EngineTests.swift`. Letters are sent with key code 0, which `press` never looks at once it has a letter.

- [x] **Step 2: Run the tests to verify they fail**

Run: `bash scripts/test.sh 2>&1 | grep -E "error:|Test run with"`

Expected: one line, `Test run with 62 tests in 0 suites failed` with `7 issues` at its end. The seven are the rows in which the word is picked up. The rows in which the word ends for good, and the two tests of forgetting, already pass: they describe what the engine does today and must keep doing.

- [x] **Step 3: Keep the word in the engine**

Patch `Sources/AgaresEngine/Engine.swift`:

```diff
--- a/Sources/AgaresEngine/Engine.swift
+++ b/Sources/AgaresEngine/Engine.swift
@@ -5,6 +5,9 @@
     /// Mark keys undone in this word. They stay plain letters until the word ends.
     private var spent: Set<Character> = []
     private var shown = ""
+    /// The word that Space ended, and the spaces typed since. Backspace over the last of them
+    /// makes it the current word again.
+    private var kept: (letters: [Letter], tone: Tone?, spent: Set<Character>, shown: String, spaces: Int)?
     private let allowsZFWJ: Bool
 
     /// `allowsZFWJ` accepts z, f, w and j as initial consonants, so words such as zô and jì take marks.
@@ -27,13 +30,24 @@
 
     /// Returns nil when Backspace should reach the app unchanged.
     public mutating func backspace() -> Edit? {
-        guard !letters.isEmpty else { return nil }
+        guard !letters.isEmpty else {
+            // This Backspace deletes a space after the kept word.
+            if let word = kept {
+                if word.spaces > 1 {
+                    kept?.spaces -= 1
+                } else {
+                    (letters, tone, spent, shown) = (word.letters, word.tone, word.spent, word.shown)
+                    kept = nil
+                }
+            }
+            return nil
+        }
         // Deleting the vowel that carries the tone deletes the tone with it.
         if parse(letters).toneIndex == letters.count - 1 { tone = nil }
         // Deleting the plain letter that an accidental repeat left behind makes that key a mark key again.
         spent.remove(letters.removeLast().base)
         guard !letters.isEmpty else {
-            reset()
+            endWord()
             return nil
         }
         let old = shown
@@ -41,11 +55,26 @@
         return shown == String(old.dropLast()) ? nil : Edit(from: old, to: shown)
     }
 
-    /// The word has ended.
+    /// Space ends the word but keeps it, for a Backspace that comes back over the space.
+    public mutating func space() {
+        if letters.isEmpty {
+            kept?.spaces += 1
+        } else {
+            kept = (letters, tone, spent, shown, 1)
+            endWord()
+        }
+    }
+
+    /// The word has ended, and the kept word is forgotten with it.
     public mutating func reset() {
         self = Engine(allowsZFWJ: allowsZFWJ)
     }
 
+    /// Clears the word being typed and leaves the kept one alone.
+    private mutating func endWord() {
+        (letters, tone, spent, shown) = ([], nil, [], "")
+    }
+
     private func parse(_ letters: [Letter]) -> Shape {
         Shape(letters, allowsZFWJ: allowsZFWJ)
     }
```

Patch `Sources/AgaresEngine/KeyAction.swift`:

```diff
--- a/Sources/AgaresEngine/KeyAction.swift
+++ b/Sources/AgaresEngine/KeyAction.swift
@@ -22,9 +22,13 @@
         if let letter {
             return type(letter).map(KeyAction.edit) ?? .pass
         }
-        reset()
         // Space is typed constantly and cannot open or close Spotlight. Any other key might
         // (Return, Escape, a function key).
-        return keyCode == 49 ? .pass : .passMaybeSpotlight
+        if keyCode == 49 {
+            space()
+            return .pass
+        }
+        reset()
+        return .passMaybeSpotlight
     }
 }
```

What each part is for:

- `kept` is the word that Space ended, with the number of spaces typed since.
- `space()` moves the current word into `kept`. With no current word it adds a space to the count, and `kept?.spaces += 1` does nothing when no word is kept.
- The first branch of `backspace()` runs when no word is being typed: the Backspace is deleting a space, so the count goes down, and at the last space the kept word becomes the current word. It returns `nil` either way, so the key reaches the app unchanged.
- `endWord()` replaces `reset()` where the last letter of a word is deleted, so that a new word begun and then deleted does not cost the kept one.
- `reset()` rebuilds the engine, which forgets `kept` as well. No caller changes.

- [x] **Step 4: Build and run the tests**

Run: `swift build 2>&1 | grep -E "error|Build complete"`

Expected: one line, `Build complete!` with a time after it.

Run: `bash scripts/test.sh 2>&1 | grep -E "error:|Test run with"`

Expected: one line, `Test run with 62 tests in 0 suites passed`.

- [x] **Step 5: Bring the plans back in step**

The v1 plan prints `Sources/AgaresEngine/Engine.swift`, which this task changed, and `scripts/release.sh` refuses to release while `scripts/sync-plans.py` finds a copy that differs. That copy stays as its plan built it.

Run: `python3 scripts/sync-plans.py | grep -v EXPECTED`

Expected: one line, `DIFFERS   2026-11-24-agares-v1.md::Sources/AgaresEngine/Engine.swift#1 (35 changed lines)`.

In `scripts/sync-plans.py`, the v1 plan's entry in `EXPECTED` holds these two lines:

```python
            "Sources/Agares/main.swift",
            "Resources/Info.plist",
```

Add this line between them:

```python
            "Sources/AgaresEngine/Engine.swift",
```

Run: `python3 scripts/sync-plans.py; echo "exit $?"`

Expected: thirteen lines that each start with `EXPECTED`, none that starts with `DIFFERS`, then `exit 0`.

- [x] **Step 6: Update the README**

In the "Small and local" paragraph, replace `About 1,900 lines of Swift` with `About 2,000 lines of Swift`. The sources come to 1,984 lines with this task.

Under "Good to know", add this to the end of the bullet that starts `- **Going back into a finished word**`, after `so the mark does not reach the old letters.`:

```markdown
The one exception is the word you have just typed: press Backspace over the space after it and it takes marks again, so `tieeng`, Space, Backspace, `s` gives `tiếng`.
```

- [x] **Step 7: Update the first design spec**

In `docs/superpowers/specs/2026-11-23-agares-design.md`:

Add this row at the end of the Amendments table, after the row that starts `| Per-app mode |`:

```markdown
| Word tracking | The word that Space ended is kept, and Backspace over the spaces after it makes it the current word again | `2026-11-29-resume-word-design.md` |
```

In section 3.1, replace `It tracks only the word under the cursor.` with:

```markdown
It tracks only the word under the cursor and, since 2026-11-29, the word that Space has just ended (resume spec).
```

In section 4.6, replace the bullet that starts `- A finished word is never re-entered.` with:

```markdown
- A finished word is not re-entered, with one exception added on 2026-11-29: the word that Space ended is kept, and Backspace over the spaces typed after it makes it the current word again (resume spec). Moving the cursor back into an old word and typing there still starts a new word.
```

In section 9, replace the line `- Editing inside a finished word` with:

```markdown
- Editing inside a finished word, other than picking up the word that Space has just ended (added on 2026-11-29; see the resume spec)
```

- [x] **Step 8: Lint the Markdown**

Run: `npx --yes markdownlint-cli2 "docs/**/*.md" README.md 2>&1 | tail -1`

Expected: `Summary: 0 issues in 0 files`.

- [x] **Step 9: Install and confirm the app is live**

Run: `bash scripts/bundle.sh install`

Expected: output ends with `build/Agares.app: satisfies its Designated Requirement`, and the menu bar item shows `V` or `E` again within a few seconds.

Run: `sleep 5; /usr/bin/log show --predicate 'subsystem == "com.quyennguyenvu.agares" AND process == "Agares"' --last 1m --style compact | tail -2`

Expected: `[app] started` followed by `[perm] accessibility granted`.

- [ ] **Step 10: Commit checkpoint**

Ask the user to run `/grimoire:seal`. Suggested message: `feat(engine): pick a word back up after Backspace over the space`.

---

### Task 2: Hand checklist

**Files:**

- Modify: `docs/superpowers/specs/2026-11-29-resume-word-design.md` (the status line and risks 1 and 2), and only what a failing check requires.

**Interfaces:**

- Consumes: `/Applications/Agares.app` from Task 1, running with Accessibility granted and Vietnamese on.
- Produces: each row of the spec's section 7 table, seen in the real app.

This task needs the user at the keyboard. "The keys" are `tieeng`, Space, Backspace, `s`. Start each step on an empty line or in an empty field. For each failure, write down the keys pressed and the text that came out, then find the cause with superpowers:systematic-debugging before changing code.

- [x] **Step 1: The case it exists for** — in TextEdit, press the keys. Expected: `tiếng`.
- [x] **Step 2: Two spaces** — in TextEdit, type `tieeng`, Space, Space, Backspace, Backspace, `s`. Expected: `tiếng`.
- [x] **Step 3: A new word begun and deleted** — in TextEdit, type `tieeng`, Space, `a`, Backspace, Backspace, `s`. Expected: `tiếng`.
- [x] **Step 4: A click forgets** — in TextEdit, type `tieeng`, Space, click at the end of the text, then Backspace, `s`. Expected: `tiêngs`.
- [x] **Step 5: An arrow key forgets** — in TextEdit, type `tieeng`, Space, Left arrow, Right arrow, Backspace, `s`. Expected: `tiêngs`.
- [x] **Step 6: An app switch forgets** — in TextEdit, type `tieeng`, Space, press ⌘Tab away and back, then Backspace, `s`. Expected: `tiêngs`.
- [x] **Step 7: Return is not Space** — in TextEdit, type `tieeng`, Return, Backspace, `s`. Expected: `tiêngs`.
- [x] **Step 8: A browser address bar** — in Safari's address bar, press the keys while a suggestion is highlighted. Expected: `tiếng`, with no doubled or eaten letters.
- [x] **Step 9: Spotlight** — open Spotlight and press the keys. Expected: `tiếng`.
- [x] **Step 10: Terminal** — at a Terminal prompt, press the keys. Expected: `tiếng`.
- [x] **Step 11: Autocorrect, to be recorded** — in Notes, with Edit → Spelling and Grammar → Correct Spelling Automatically ticked, type a word that macOS corrects when Space is pressed, then Backspace and a tone key. Nothing is expected: write down the keys and the result. This is risk 1 of the spec.
- [x] **Step 12: A full stop from two spaces, to be recorded** — if System Settings → Keyboard → Text Input has "Add period with double-space" on, type `tieeng`, Space, Space, Backspace, Backspace, `s` in TextEdit. Nothing is expected: write down the result. This is risk 2 of the spec.

- [x] **Step 13: Mark the spec as implemented**

In `docs/superpowers/specs/2026-11-29-resume-word-design.md`, change the status in the second line from `Designed 2026-11-29, not yet implemented` to `Implemented` with the date Task 1 ran, followed by the date the hand checklist was run and which steps, if any, are still to run. Rewrite risks 1 and 2 with what Steps 11 and 12 showed.

Run: `npx --yes markdownlint-cli2 "docs/**/*.md" README.md 2>&1 | tail -1`

Expected: `Summary: 0 issues in 0 files`.

- [ ] **Step 14: Commit checkpoint**

Ask the user to run `/grimoire:seal`. Suggested message: `docs: mark the resume spec as implemented`.
