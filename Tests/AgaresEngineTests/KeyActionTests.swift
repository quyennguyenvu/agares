import Testing
@testable import AgaresEngine

private let backspace: UInt16 = 51
private let space: UInt16 = 49
private let returnKey: UInt16 = 36

/// An engine that has seen the word "a", so a following s would make it á.
private func afterA() -> Engine {
    var engine = Engine()
    _ = engine.type("a")
    return engine
}

@Test(arguments: [Modifiers.command, .control, .option])
func aShortcutReachesTheAppAndEndsTheWord(modifier: Modifiers) {
    var engine = afterA()
    #expect(engine.press(1, letter: "s", held: modifier, vietnameseOn: true) == .passMaybeSpotlight)
    #expect(engine.press(1, letter: "s", held: [], vietnameseOn: true) == .pass)
}

@Test func shiftAloneIsTyping() {
    var engine = afterA()
    #expect(engine.press(1, letter: "S", held: .shift, vietnameseOn: true) == .edit(Edit(backspaces: 1, text: "á")))
}

@Test func backspaceGoesToTheEngine() {
    var engine = Engine()
    for key in "hoafn" { _ = engine.type(key) }
    #expect(engine.press(backspace, letter: nil, held: [], vietnameseOn: true) == .edit(Edit(backspaces: 3, text: "òa")))
    #expect(engine.press(backspace, letter: nil, held: .shift, vietnameseOn: true) == .pass)
}

@Test func spaceEndsTheWordAndKeepsTheSpotlightAnswer() {
    var engine = afterA()
    #expect(engine.press(space, letter: nil, held: [], vietnameseOn: true) == .pass)
    #expect(engine.press(1, letter: "s", held: [], vietnameseOn: true) == .pass)
}

@Test func anotherKeyEndsTheWordAndMayMoveSpotlight() {
    var engine = afterA()
    #expect(engine.press(returnKey, letter: nil, held: [], vietnameseOn: true) == .passMaybeSpotlight)
    #expect(engine.press(1, letter: "s", held: [], vietnameseOn: true) == .pass)
}

@Test func englishModeLeavesEveryKeyAlone() {
    var engine = Engine()
    #expect(engine.press(0, letter: "a", held: [], vietnameseOn: false) == .passMaybeSpotlight)
    #expect(engine.press(1, letter: "s", held: [], vietnameseOn: false) == .passMaybeSpotlight)
}

/// Plays keys through `press` and returns what a text field would show. "⌫" is Backspace, "␣" Space, "⏎" Return.
private func pressed(_ keys: String) -> String {
    var engine = Engine()
    var field = ""
    for key in keys {
        let code: UInt16 = key == "⌫" ? backspace : key == "␣" ? space : key == "⏎" ? returnKey : 0
        let letter: Character? = key.isASCII && key.isLetter ? key : nil
        if case .edit(let edit) = engine.press(code, letter: letter, held: [], vietnameseOn: true) {
            field.removeLast(edit.backspaces)
            field += edit.text
        } else if key == "⌫" {
            field = String(field.dropLast())
        } else {
            field.append(key == "␣" ? " " : key == "⏎" ? "\n" : key)
        }
    }
    return field
}

// Resume spec, section 3: Space keeps the word, and Backspace over the spaces picks it up again.
@Test(arguments: [
    ("tieeng␣⌫s", "tiếng"), ("tieeng␣␣⌫⌫s", "tiếng"), ("tieeng␣a⌫⌫s", "tiếng"),
    ("tieng␣⌫es", "tiếng"), ("tieengs␣⌫z", "tiêng"), ("hoafn␣⌫⌫", "hòa"),
    // The word is as if Space had never been pressed: tiengs gives tiéng too.
    ("tieng␣⌫s", "tiéng"),
    // One space is still there, so the s starts a new word.
    ("tieeng␣␣⌫s", "tiêng s"),
    // Only the last word is kept.
    ("tieeng␣viet␣⌫⌫⌫⌫⌫⌫s", "tiêngs"),
    // Any key but Space ends the word for good.
    ("tieeng⏎⌫s", "tiêngs"), ("tieeng␣⏎⌫⌫s", "tiêngs"),
    ("a␣⌫⌫s", "s"), ("␣⌫s", "s"),
])
func backspaceOverTheSpacePicksTheWordUp(keys: String, expected: String) {
    #expect(pressed(keys) == expected)
}

@Test func aShortcutAfterTheSpaceForgetsTheWord() {
    var engine = Engine()
    for key in "tieng" { _ = engine.type(key) }
    _ = engine.press(space, letter: nil, held: [], vietnameseOn: true)
    _ = engine.press(0, letter: "a", held: .command, vietnameseOn: true)
    #expect(engine.press(backspace, letter: nil, held: [], vietnameseOn: true) == .pass)
    #expect(engine.press(1, letter: "s", held: [], vietnameseOn: true) == .pass)
}

// A click, an app switch and a change of mode all reach the engine as reset().
@Test func aResetAfterTheSpaceForgetsTheWord() {
    var engine = Engine()
    for key in "tieng" { _ = engine.type(key) }
    _ = engine.press(space, letter: nil, held: [], vietnameseOn: true)
    engine.reset()
    #expect(engine.press(backspace, letter: nil, held: [], vietnameseOn: true) == .pass)
    #expect(engine.press(1, letter: "s", held: [], vietnameseOn: true) == .pass)
}
