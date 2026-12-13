// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// What every browser backend needs before it can draw anything: the surface's
/// size, the text metrics, and the input coming the other way.
pub fn attach(id : String) -> Unit {
  js_attach(id)
}

///|
/// How large the surface is, in the units a frame is laid out in.
pub fn size() -> @moonmath.Rect {
  @moonmath.Rect::new(
    @moonmath.Vec2::new(0.0, 0.0),
    @moonmath.Vec2::new(
      Float::from_double(js_width()),
      Float::from_double(js_height()),
    ),
  )
}

///|
/// How many device pixels there are to a logical one.
pub fn pixels() -> Double {
  js_dpr()
}

///|
/// The time the page has been open, in seconds.
pub fn now() -> Double {
  js_now() / 1000.0
}

///|
/// Whether the attached element currently holds keyboard focus.
pub fn focused() -> Bool {
  js_focused()
}

///|
/// Current browser surface viewport described for `@spec.App`.
pub fn viewport(theme~ : @spec.ThemeMode = Dark) -> @spec.Viewport {
  let w = js_width()
  let h = js_height()
  @spec.Viewport::new(
    w,
    h,
    dpr=js_dpr(),
    cols=(w / 8.0).to_int(),
    rows=(h / 16.0).to_int(),
    theme~,
    focused=js_focused(),
  )
}

///|
/// Start listening for input on the surface.
pub fn listen() -> Unit {
  js_listen()
}

///|
/// Stop listening.
pub fn unlisten() -> Unit {
  js_unlisten()
}

///|
/// Everything that happened since the last frame, as a `@spec.RawInput`.
pub fn raw(
  time : Double,
  dt : Double,
  theme~ : @spec.ThemeMode = Dark,
) -> @spec.RawInput {
  let events : Array[@spec.Event] = []
  for line in lines(js_events()) {
    match event_of(line) {
      Some(event) => events.push(event)
      None => ()
    }
  }
  @spec.RawInput::new(viewport(theme~), now=time, dt~, events~)
}

///|
/// How much room a string takes in this font size.
pub fn measure(
  text : String,
  size : Double,
  mono~ : Bool = false,
) -> @moonmath.Vec2 {
  let flag = if mono { 1 } else { 0 }
  @moonmath.Vec2::new(
    Float::from_double(js_measure(text, size, flag)),
    Float::from_double(js_line_height(size)),
  )
}

///|
/// The distance between the tops of two consecutive lines.
pub fn line_height(size : Double) -> Double {
  js_line_height(size)
}

///|
/// The longest prefix of the string that fits in this width.
pub fn prefix(
  text : String,
  size : Double,
  room : Double,
  mono~ : Bool = false,
) -> Int32 {
  let flag = if mono { 1 } else { 0 }
  js_prefix(text, size, flag, room)
}

///|
/// The lines of the event queue.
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
/// One line of the event queue translated to a unified `@spec.Event`.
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
/// A decimal number, which is all the protocol ever carries.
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
/// The first `most` words of a line.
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
/// Everything after the first space.
fn rest(line : String) -> String {
  rest_after(line, 1)
}

///|
/// Everything after the `spaces`-th space separator, preserving spaces inside payloads.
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
/// Newlines and backslashes come across escaped, since the queue is a line at a time.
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
