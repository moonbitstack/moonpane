///|
fn one(line : String) -> @spec.Event {
  match event_of(line) {
    Some(event) => event
    None => abort("no event from \"" + line + "\"")
  }
}

///|
test "a line may put any number of spaces between its fields" {
  match one("m   12    40") {
    @spec.Pointer(kind=@spec.Move, x~, y~, ..) => {
      assert_eq(x, 12.0)
      assert_eq(y, 40.0)
    }
    _ => abort("a move is a move")
  }
  match one("   d 3 4 0 0") {
    @spec.Pointer(kind=@spec.Down, x~, y~, ..) => {
      assert_eq(x, 3.0)
      assert_eq(y, 4.0)
    }
    _ => abort("a press is a press")
  }
}

///|
test "a field the browser did not send reads as zero, not as a refusal" {
  match one("m") {
    @spec.Pointer(kind=@spec.Move, x~, y~, ..) => {
      assert_eq(x, 0.0)
      assert_eq(y, 0.0)
    }
    _ => abort("a move is a move")
  }
  match one("s") {
    @spec.Wheel(dx~, dy~, ..) => {
      assert_eq(dx, 0.0)
      assert_eq(dy, 0.0)
    }
    _ => abort("a scroll is a scroll")
  }
  match one("t") {
    @spec.Text(text) => assert_eq(text, "")
    _ => abort("typed text is text")
  }
  match one("f") {
    @spec.Focus(yes) => assert_eq(yes, false)
    _ => abort("focus is focus")
  }
}

///|
test "a press names the button it came from, not only the first" {
  match one("d 2 2 1 0") {
    @spec.Pointer(button=Some(btn), ..) => assert_eq(btn, @spec.Secondary)
    _ => abort("a press is a press")
  }
  match one("d 2 2 2 0") {
    @spec.Pointer(button=Some(btn), ..) => assert_eq(btn, @spec.Middle)
    _ => abort("a press is a press")
  }
}

///|
test "modifier bits past the third are not read as modifiers" {
  assert_eq(mods(8), @spec.Modifiers::none())
  assert_eq(mods(9), @spec.Modifiers::new(ctrl=true))
  assert_eq(mods(14), @spec.Modifiers::new(alt=true, shift=true))
}

///|
test "a focus line that carries a number reads it as a truth" {
  match one("f 3") {
    @spec.Focus(yes) => assert_eq(yes, true)
    _ => abort("focus is focus")
  }
  match one("f 0") {
    @spec.Focus(yes) => assert_eq(yes, false)
    _ => abort("focus is focus")
  }
}

///|
test "a key is one of the named ones, and a word is not a key" {
  assert_eq(key_of("Space"), Some(@spec.Space))
  assert_eq(key_of("Spacebar"), None)
  assert_eq(key_of("ENTER"), None)
}
