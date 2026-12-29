// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn expect(line : String) -> @spec.Event {
  match event_of(line) {
    Some(event) => event
    None => abort("no event from \"" + line + "\"")
  }
}

///|
test "the queue is split into lines, and the blank ones are not events" {
  assert_eq(lines(""), [])
  assert_eq(lines("m 1 2"), ["m 1 2"])
  assert_eq(lines("m 1 2\nd 3 4 0 0"), ["m 1 2", "d 3 4 0 0"])
  assert_eq(lines("m 1 2\n\nd 3 4 0 0\n"), ["m 1 2", "d 3 4 0 0"])
  assert_eq(lines("\n\n"), [])
}

///|
test "a move carries the pointer position, fractions and all" {
  match expect("m 10.5 -3") {
    @spec.Pointer(kind=@spec.Move, x~, y~, button=None, ..) => {
      assert_eq(x, 10.5)
      assert_eq(y, -3.0)
    }
    _ => abort("a move is a move")
  }
}

///|
test "a position no longer has to be a whole number of pixels" {
  match expect("d 0.25 12.75 0 0") {
    @spec.Pointer(x~, y~, ..) => {
      assert_eq(x, 0.25)
      assert_eq(y, 12.75)
    }
    _ => abort("a press is a press")
  }
}

///|
test "a press and a release say which button and which modifiers" {
  match expect("d 4 5 0 7") {
    @spec.Pointer(kind=@spec.Down, button=Some(btn), mods~, ..) => {
      assert_eq(btn, @spec.Primary)
      assert_eq(mods, @spec.Modifiers::new(ctrl=true, alt=true, shift=true))
    }
    _ => abort("a press is a press")
  }
  match expect("u 4 5 1 0") {
    @spec.Pointer(kind=@spec.Up, button=Some(btn), mods~, ..) => {
      assert_eq(btn, @spec.Secondary)
      assert_eq(mods, @spec.Modifiers::none())
    }
    _ => abort("a release is a release")
  }
}

///|
test "a button index names a button, and anything past the middle is the middle" {
  assert_eq(button(0), @spec.Primary)
  assert_eq(button(1), @spec.Secondary)
  assert_eq(button(2), @spec.Middle)
  assert_eq(button(9), @spec.Middle)
}

///|
test "modifier bits are ctrl, then alt, then shift" {
  assert_eq(mods(0), @spec.Modifiers::none())
  assert_eq(mods(1), @spec.Modifiers::new(ctrl=true))
  assert_eq(mods(2), @spec.Modifiers::new(alt=true))
  assert_eq(mods(4), @spec.Modifiers::new(shift=true))
  assert_eq(mods(5), @spec.Modifiers::new(ctrl=true, shift=true))
}

///|
test "the pointer leaving the surface becomes Pointer(Cancel)" {
  match expect("g") {
    @spec.Pointer(kind=@spec.Cancel, ..) => ()
    _ => abort("a pointer that has gone has gone")
  }
}

///|
test "scrolling carries both axes, negative being up and left" {
  match expect("s -0.5 -120") {
    @spec.Wheel(dx~, dy~, ..) => {
      assert_eq(dx, -0.5)
      assert_eq(dy, -120.0)
    }
    _ => abort("a scroll is a scroll")
  }
}

///|
test "every named key is understood" {
  let names : Array[(String, @spec.Key)] = [
    ("Enter", @spec.Enter),
    ("Tab", @spec.Tab),
    ("Backspace", @spec.Backspace),
    ("Delete", @spec.Delete),
    ("Escape", @spec.Escape),
    ("Space", @spec.Space),
    ("ArrowLeft", @spec.Left),
    ("ArrowRight", @spec.Right),
    ("ArrowUp", @spec.Up),
    ("ArrowDown", @spec.Down),
    ("Home", @spec.Home),
    ("End", @spec.End),
    ("PageUp", @spec.PageUp),
    ("PageDown", @spec.PageDown),
  ]
  for entry in names {
    let (name, key) = entry
    assert_eq(key_of(name), Some(key))
  }
}

///|
test "a key this side has no use for is not a key down" {
  assert_eq(key_of("F5"), None)
  assert_eq(key_of("a"), None)
  assert_eq(event_of("k F5 0"), None)
}

///|
test "a key down carries its modifiers and is never a repeat" {
  match expect("k ArrowLeft 4") {
    @spec.KeyDown(key~, mods~, repeat~) => {
      assert_eq(key, @spec.Left)
      assert_eq(mods, @spec.Modifiers::new(shift=true))
      assert_eq(repeat, false)
    }
    _ => abort("a key down is a key down")
  }
}

///|
test "text keeps every space after the first one" {
  match expect("t hello  world ") {
    @spec.Text(text) => assert_eq(text, "hello  world ")
    _ => abort("typed text is text")
  }
}

///|
test "typing a space sends the key and the character it produces" {
  match expect("k Space 0") {
    @spec.KeyDown(key~, ..) => assert_eq(key, @spec.Space)
    _ => abort("a space is a key")
  }
  match expect("t  ") {
    @spec.Text(text) => assert_eq(text, " ")
    _ => abort("a space is text")
  }
}

///|
test "an escape brings back the newline and the backslash it hid" {
  match expect("t one\\ntwo") {
    @spec.Text(text) => assert_eq(text, "one\ntwo")
    _ => abort("typed text is text")
  }
  match expect("t a\\\\b") {
    @spec.Text(text) => assert_eq(text, "a\\b")
    _ => abort("typed text is text")
  }
  assert_eq(unescape("a\\"), "a\\")
}

///|
test "pasting keeps the lines of what was pasted" {
  match expect("v one\\ntwo\\n") {
    @spec.Paste(text) => assert_eq(text, "one\ntwo\n")
    _ => abort("a paste is a paste")
  }
}

///|
test "the surface gaining and losing the keyboard is one event either way" {
  match expect("f 1") {
    @spec.Focus(yes) => assert_eq(yes, true)
    _ => abort("focus is focus")
  }
  match expect("f 0") {
    @spec.Focus(yes) => assert_eq(yes, false)
    _ => abort("focus is focus")
  }
}

///|
test "IME preedit and commit lines decode cleanly" {
  match expect("p 1 3 ni hao") {
    @spec.ImePreedit(text~, cursor_start~, cursor_end~) => {
      assert_eq(text, "ni hao")
      assert_eq(cursor_start, 1)
      assert_eq(cursor_end, 3)
    }
    _ => abort("expected ImePreedit")
  }
  match expect("c 你好") {
    @spec.ImeCommit(text) => assert_eq(text, "你好")
    _ => abort("expected ImeCommit")
  }
}

///|
test "a line this side does not know is not an event" {
  assert_eq(event_of(""), None)
  assert_eq(event_of("z 1 2"), None)
}

///|
test "a number is read without a library, sign and point included" {
  assert_eq(parse(""), 0)
  assert_eq(parse("12"), 12)
  assert_eq(parse("-12"), -12)
  assert_eq(parse("12.5"), 12.5)
  assert_eq(parse("-0.75"), -0.75)
  assert_eq(parse("0.25"), 0.25)
  assert_eq(parse("007"), 7)
}

///|
test "a line is cut into as many words as asked for and no more" {
  assert_eq(words("t a b c", 2), ["t", "a", "b c"])
  assert_eq(words("d 1 2 0 0", 5), ["d", "1", "2", "0", "0"])
  assert_eq(words("", 3), [])
  assert_eq(rest("t "), "")
  assert_eq(rest("t"), "")
}

///|
test "keyup and file drop lines decode cleanly" {
  match expect("r Enter 1") {
    @spec.KeyUp(key~, mods~) => {
      assert_eq(key, @spec.Enter)
      assert_eq(mods, @spec.Modifiers::new(ctrl=true))
    }
    _ => abort("expected KeyUp")
  }
  match expect("o 12 34 my report.pdf") {
    @spec.FileDrop(paths~, x~, y~) => {
      assert_eq(x, 12.0)
      assert_eq(y, 34.0)
      assert_eq(paths, ["my report.pdf"])
    }
    _ => abort("expected FileDrop")
  }
}
