// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn lines(text : String) -> Array[String] {
  let out : Array[String] = []
  let mut start = 0
  for i in 0..<text.length() {
    if text[i].to_int() == 10 {
      if i > start {
        out.push(text[start:i].to_owned())
      }
      start = i + 1
    }
  }
  if text.length() > start {
    out.push(text[start:].to_owned())
  }
  out
}

///|
fn event_of(line : String) -> @spec.Event? {
  let parts = words(line, 5)
  if parts.length() == 0 {
    return None
  }
  match parts[0] {
    "m" =>
      Some(
        @spec.Pointer(
          kind=@spec.Move,
          x=number(parts, 1),
          y=number(parts, 2),
          button=None,
          mods=@spec.Modifiers::none(),
        ),
      )
    "d" =>
      Some(
        @spec.Pointer(
          kind=@spec.Down,
          x=number(parts, 1),
          y=number(parts, 2),
          button=Some(button(number(parts, 3))),
          mods=mods(number(parts, 4).to_int()),
        ),
      )
    "u" =>
      Some(
        @spec.Pointer(
          kind=@spec.Up,
          x=number(parts, 1),
          y=number(parts, 2),
          button=Some(button(number(parts, 3))),
          mods=mods(number(parts, 4).to_int()),
        ),
      )
    "g" =>
      Some(
        @spec.Pointer(
          kind=@spec.Cancel,
          x=0.0,
          y=0.0,
          button=None,
          mods=@spec.Modifiers::none(),
        ),
      )
    "s" =>
      Some(
        @spec.Wheel(
          dx=number(parts, 1),
          dy=number(parts, 2),
          x=0.0,
          y=0.0,
          mods=@spec.Modifiers::none(),
        ),
      )
    "k" =>
      match key_of(word(parts, 1)) {
        Some(key) =>
          Some(
            @spec.KeyDown(
              key~,
              mods=mods(number(parts, 2).to_int()),
              repeat=false,
            ),
          )
        None => None
      }
    "r" =>
      match key_of(word(parts, 1)) {
        Some(key) =>
          Some(@spec.KeyUp(key~, mods=mods(number(parts, 2).to_int())))
        None => None
      }
    "t" => Some(@spec.Text(unescape(rest(line))))
    "v" => Some(@spec.Paste(unescape(rest(line))))
    "f" => Some(@spec.Focus(number(parts, 1) != 0))
    "p" =>
      Some(
        @spec.ImePreedit(
          text=unescape(rest_after(line, 3)),
          cursor_start=number(parts, 1).to_int(),
          cursor_end=number(parts, 2).to_int(),
        ),
      )
    "c" => Some(@spec.ImeCommit(unescape(rest(line))))
    "o" =>
      Some(
        @spec.FileDrop(
          paths=[unescape(rest_after(line, 3))],
          x=number(parts, 1),
          y=number(parts, 2),
        ),
      )
    _ => None
  }
}

///|
fn key_of(name : String) -> @spec.Key? {
  match name {
    "Enter" => Some(@spec.Enter)
    "Tab" => Some(@spec.Tab)
    "Backspace" => Some(@spec.Backspace)
    "Delete" => Some(@spec.Delete)
    "Escape" => Some(@spec.Escape)
    "Space" => Some(@spec.Space)
    "ArrowLeft" => Some(@spec.Left)
    "ArrowRight" => Some(@spec.Right)
    "ArrowUp" => Some(@spec.Up)
    "ArrowDown" => Some(@spec.Down)
    "Home" => Some(@spec.Home)
    "End" => Some(@spec.End)
    "PageUp" => Some(@spec.PageUp)
    "PageDown" => Some(@spec.PageDown)
    _ => None
  }
}

///|
fn button(index : Double) -> @spec.PointerButton {
  if index >= 2 {
    @spec.Middle
  } else if index >= 1 {
    @spec.Secondary
  } else {
    @spec.Primary
  }
}

///|
fn mods(bits : Int32) -> @spec.Modifiers {
  @spec.Modifiers::new(
    ctrl=bits % 2 == 1,
    alt=bits / 2 % 2 == 1,
    shift=bits / 4 % 2 == 1,
  )
}

///|
fn word(parts : Array[String], at : Int32) -> String {
  if at < parts.length() {
    parts[at]
  } else {
    ""
  }
}

///|
fn number(parts : Array[String], at : Int32) -> Double {
  parse(word(parts, at))
}

///|
fn parse(text : String) -> Double {
  let mut digits = 0.0
  let mut scale = 1.0
  let mut sign = 1.0
  let mut after = false
  for i in 0..<text.length() {
    let unit = text[i].to_int()
    if i == 0 && unit == 45 {
      sign = -1
      continue
    }
    if unit == 46 {
      after = true
      continue
    }
    if unit < 48 || unit > 57 {
      continue
    }
    digits = digits * 10 + (unit - 48).to_double()
    if after {
      scale = scale * 10
    }
  }
  sign * digits / scale
}

///|
fn words(line : String, most : Int32) -> Array[String] {
  let out : Array[String] = []
  let mut start = 0
  for i in 0..<line.length() {
    if line[i].to_int() == 32 && out.length() < most {
      if i > start {
        out.push(line[start:i].to_owned())
      }
      start = i + 1
    }
  }
  if line.length() > start {
    out.push(line[start:].to_owned())
  }
  out
}

///|
fn rest(line : String) -> String {
  rest_after(line, 1)
}

///|
fn rest_after(line : String, spaces : Int32) -> String {
  let mut seen = 0
  let mut i = 0
  while i < line.length() {
    if line[i].to_int() == 32 {
      seen += 1
      if seen == spaces {
        return line[i + 1:].to_owned()
      }
      while i + 1 < line.length() && line[i + 1].to_int() == 32 {
        i += 1
      }
    }
    i += 1
  }
  ""
}

///|
fn unescape(text : String) -> String {
  let out = StringBuilder()
  let mut i = 0
  while i < text.length() {
    let unit = text[i].to_int()
    if unit == 92 && i + 1 < text.length() {
      let next = text[i + 1].to_int()
      if next == 110 {
        out.write_string("\n")
        i = i + 2
        continue
      }
      if next == 92 {
        out.write_string("\\")
        i = i + 2
        continue
      }
    }
    out.write_string(text[i:i + 1].to_owned())
    i = i + 1
  }
  out.to_string()
}
