///|
/// One event from one line, for the cases below that are about what a short or
/// over-spaced line means.
fn one(line : String) -> @input.Event {
  match event_of(line) {
    Some(event) => event
    None => abort("no event from \"" + line + "\"")
  }
}

///|
test "a line may put any number of spaces between its fields" {
  match one("m   12    40") {
    PointerMoved(at) => {
      assert_eq(at.x, 12)
      assert_eq(at.y, 40)
    }
    _ => abort("a move is a move")
  }
  match one("   d 3 4 0 0") {
    PointerButton(at~, down~, ..) => {
      assert_eq(at.x, 3)
      assert_eq(at.y, 4)
      assert_eq(down, true)
    }
    _ => abort("a press is a press")
  }
}

///|
test "a field the browser did not send reads as zero, not as a refusal" {
  match one("m") {
    PointerMoved(at) => {
      assert_eq(at.x, 0)
      assert_eq(at.y, 0)
    }
    _ => abort("a move is a move")
  }
  match one("s") {
    Scroll(by) => {
      assert_eq(by.x, 0)
      assert_eq(by.y, 0)
    }
    _ => abort("a scroll is a scroll")
  }
  match one("t") {
    Text(text) => assert_eq(text, "")
    _ => abort("typed text is text")
  }
  match one("f") {
    Focus(yes) => assert_eq(yes, false)
    _ => abort("focus is focus")
  }
}

///|
test "a press names the button it came from, not only the first" {
  match one("d 2 2 1 0") {
    PointerButton(btn~, ..) => assert_eq(btn, Secondary)
    _ => abort("a press is a press")
  }
  match one("d 2 2 2 0") {
    PointerButton(btn~, ..) => assert_eq(btn, Middle)
    _ => abort("a press is a press")
  }
}

///|
test "modifier bits past the third are not read as modifiers" {
  assert_eq(mods(8), @input.none)
  assert_eq(mods(9), { ctrl: true, alt: false, shift: false, })
  assert_eq(mods(14), { ctrl: false, alt: true, shift: true, })
}

///|
test "a focus line that carries a number reads it as a truth" {
  match one("f 3") {
    Focus(yes) => assert_eq(yes, true)
    _ => abort("focus is focus")
  }
  match one("f 0") {
    Focus(yes) => assert_eq(yes, false)
    _ => abort("focus is focus")
  }
}

///|
test "a key is one of the named ones, and a word is not a key" {
  assert_eq(key_of("Space"), Some(Space))
  assert_eq(key_of("Spacebar"), None)
  assert_eq(key_of("ENTER"), None)
}
