# Agares — Picking a Word Back Up after Space: Design Spec

**Date:** 2026-11-29 **Status:** Implemented 2026-11-29, hand checklist run the same day **Author:** quyennv + Claude

## 1. Summary

Today a word ends for good when Space is pressed. Type `tieeng`, press Space, notice the missing tone, press Backspace and then `s`, and the result is `tiêngs`: the `s` starts a new word.

With this change the engine keeps the word that Space ended. Backspace over the space makes it the current word again, so the same keys give `tiếng`. The word behaves as if Space had never been pressed: whatever the keys would have given without the Space and the Backspace, they give now.

It is always on, with no option (user decision, 2026-11-29). It changes no text by itself: Space and Backspace reach the app untouched, as they do today, and the word changes only when a mark or tone key is pressed afterwards.

This spec changes section 4.6 of `2026-11-23-agares-design.md`, which says a finished word is never re-entered.

## 2. Decisions & alternatives considered

| Decision | Chosen | Rejected alternatives |
| --- | --- | --- |
| What is kept | **The one word that Space ended.** | A history of several words: Backspace across two words is rare, and every extra word kept is one more that can be out of step with the screen. |
| Which key keeps the word | **Space only.** | Punctuation as well (`tieeng,` then Backspace): the same idea, but a comma or a full stop is where an app is most likely to substitute text, and nobody has asked for it. |
| How Agares knows the cursor is back at the word | **It counts the spaces typed after the word** and the Backspaces that delete them. Any other key, a click or an app switch forgets the word. | Reading the text before the cursor through Accessibility: slow inside the key hook, and it differs from app to app. |
| On or off | **Always on** (user decision, 2026-11-29). It acts only where today's result is wrong. | A checkbox: its one use would be to switch off the risk of section 9, which is not known to happen. |
| Where it lives | **In the engine**, as state beside the current word, with unit tests. | In the key hook: no tests, and the hook would have to copy the engine's private state. |

## 3. Behaviour

1. **Space ends the word and keeps it**, with a count of one space. A Space pressed with Shift is a Space; one pressed with Command, Control or Option is a shortcut and forgets the word.
2. **More spaces add to the count.** A new word typed after the spaces leaves the kept word in place, and ending that new word with Space replaces it.
3. **Backspace with no word being typed takes one from the count.** When the count reaches zero the kept word is the current word again, exactly as it was: its letters, its tone and the mark keys already undone in it.
4. **Everything else that ends a word forgets the kept word too:** any other key that is not a letter, a key pressed with Command, Control or Option, a mouse click, an app switch, turning Vietnamese off, a key typed by another app, and the key hook being switched off.
5. **No text changes by itself.** Space and Backspace pass through untouched. An edit comes only from a later key that would make one anyway.

| Keys | Today | With this |
| --- | --- | --- |
| `tieeng` Space Backspace `s` | `tiêngs` | `tiếng` |
| `tieeng` Space Space Backspace Backspace `s` | `tiêngs` | `tiếng` |
| `tieeng` Space Space Backspace `s` | `tiêng s` | `tiêng s`: one space is still there |
| `tieeng` Space `a` Backspace Backspace `s` | `tiêngs` | `tiếng` |
| `tieng` Space Backspace `e` `s` | `tiengé` | `tiếng` |
| `tieengs` Space Backspace `z` | `tiếngz` | `tiêng` |
| `hoafn` Space Backspace Backspace | `hoà` | `hòa`: the tone moves, as it does inside a word |
| `tieng` Space Backspace `s` | `tiengs` | `tiéng`, as `tiengs` gives without the Space |
| `tieeng` Space `viet` Space, six Backspaces, `s` | `tiêngs` | `tiêngs`: only the last word is kept |
| `tieeng` Return Backspace `s` | `tiêngs` | `tiêngs`: Return is not Space |

## 4. The engine

`Engine` gains one piece of state and one public function.

```swift
struct Engine {
    mutating func space()   // the word has ended, and is kept for a Backspace over the space
}
```

- **The kept word** holds the letters, the tone, the undone mark keys, the text as last rendered, and the number of spaces typed since.
- **`space()`** moves the current word into the kept word with a count of one. With no current word it adds one to the count of a kept word, if there is one.
- **`backspace()`** with no current word takes one from the count, and at zero makes the kept word the current word. It still returns `nil`, so the Backspace reaches the app unchanged.
- **Deleting the last letter of a word** clears the current word and leaves the kept word alone. Until now it called `reset()`.
- **`reset()`** forgets everything, the kept word included. Every caller of `reset()` today is one of the events of rule 4, so none of them changes.
- **`press`** calls `space()` for the Space key where it called `reset()`, and still answers `.pass`, so the cached Spotlight answer is kept as before.

## 5. Cost

One copy of the word's state, a few dozen bytes, each time Space ends a word, and one comparison on a Backspace with no current word. Nothing waits, nothing is asked of macOS, and the key hook does not change. Not measured; the engine was measured at about 2 µs per key (v1 spec, 5.1).

## 6. Code layout

| File | Change |
| --- | --- |
| `Sources/AgaresEngine/Engine.swift` | The kept word, `space()`, the two branches of `backspace()`, and a private `endWord()` |
| `Sources/AgaresEngine/KeyAction.swift` | `press` calls `space()` for the Space key |
| `Tests/AgaresEngineTests/KeyActionTests.swift` | The rows of section 3 played through `press`, and the forgetting of rule 4 |

`KeyTap`, `Typist`, the panel and the settings do not change.

## 7. Testing

**Unit tests**, through `press`, because that is where Space is told from other keys:

- Every row of section 3's table.
- A shortcut after the Space forgets the word.
- `reset()` after the Space forgets the word, which stands for a click, an app switch and a change of mode.
- Space with no word, and Backspace down to nothing, do not crash and keep nothing.

**By hand**, with Vietnamese on, where `tieeng` Space Backspace `s` is "the keys":

| Where | Check | Expect |
| --- | --- | --- |
| TextEdit | The keys | `tiếng` |
| TextEdit | `tieeng` Space Space Backspace Backspace `s` | `tiếng` |
| TextEdit | `tieeng` Space `a` Backspace Backspace `s` | `tiếng` |
| TextEdit | `tieeng` Space, click at the end of the text, Backspace `s` | `tiêngs` |
| TextEdit | `tieeng` Space, Left arrow, Right arrow, Backspace `s` | `tiêngs` |
| TextEdit | `tieeng` Space, ⌘Tab away and back, Backspace `s` | `tiêngs` |
| TextEdit | `tieeng` Return Backspace `s` | `tiêngs` |
| Safari address bar | The keys, while a suggestion is highlighted | `tiếng`, with no doubled or eaten letters |
| Spotlight | The keys | `tiếng` |
| Terminal prompt | The keys | `tiếng` |
| Notes, with Correct Spelling Automatically on | A word macOS corrects at Space, then Backspace and a tone key | Not known. What happens is written into risk 1 |
| TextEdit, with "Add period with double-space" on | `tieeng` Space Space Backspace Backspace `s` | Not known. What happens is written into risk 2 |

## 8. Out of scope

- Keeping more than one word
- Keeping the word after punctuation, Return or Tab
- An option to switch this off
- Picking a word up after the cursor was moved into it
- Reading the text in the field to check what is before the cursor

## 9. Risks

1. **An app that rewrites the word at Space leaves the kept word out of step with the screen.** Autocorrect and text replacement do this. A mark key pressed after the Backspace then sends an edit worked out from the letters Agares remembers, not the ones on screen. Before this change it could not happen, because the word was forgotten at Space. Checked by hand on 2026-11-29 in Notes with Correct Spelling Automatically on, where every word came out as predicted. macOS left the Vietnamese words alone, with marks (`đươc`, `ngươi`, `viêt`) and without (`toi`, `mot`, `gio`, `khong`, `chao`), and each took its tone after the Backspace. It rewrote the English misspellings. Those that are not a Vietnamese syllable (`teh`, `adn`, `dont`) took the tone key as a plain letter, which is harmless. `i` became `I` and the tone key gave `í`, losing the capital. `im` became `I'm` and the tone key gave `Iím`. So a wrong edit needs a word that macOS corrects and that is also a valid Vietnamese syllable.
2. **The count assumes each Space adds one character and each Backspace removes one.** "Add period with double-space" turns two spaces into a full stop and a space, which is still two characters. Verified by hand on 2026-11-29 with that setting on: `tieeng`, Space, Space, Backspace, Backspace, `s` gave `tiếng`. Other substitutions an app makes at Space have not been tried.
3. **The kept word is forgotten only by events the key hook sees.** A cursor moved by something the hook cannot see, such as a trackpad gesture inside an app or a script, leaves it in place. The same is already true of the current word.
