// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn parse_key_name(name : String) -> @spec.Key {
  match name {
    "Enter" => @spec.Enter
    "Escape" => @spec.Escape
    "Tab" => @spec.Tab
    "Backspace" => @spec.Backspace
    "Delete" => @spec.Delete
    "ArrowUp" => @spec.Up
    "ArrowDown" => @spec.Down
    "ArrowLeft" => @spec.Left
    "ArrowRight" => @spec.Right
    "Home" => @spec.Home
    "End" => @spec.End
    "PageUp" => @spec.PageUp
    "PageDown" => @spec.PageDown
    "Insert" => @spec.Insert
    " " | "Space" => @spec.Space
    _ =>
      if name.length() == 1 {
        @spec.Key::Char(name[0].to_int().unsafe_to_char())
      } else {
        @spec.Key::Unknown(name)
      }
  }
}

///|
fn parse_device(name : String) -> @spec.PointerDevice {
  match name {
    "pen" => @spec.PointerDevice::Pen
    "touch" => @spec.PointerDevice::Touch
    _ => @spec.PointerDevice::Mouse
  }
}

///|
fn parse_pointer_kind(name : String) -> @spec.PointerKind {
  match name {
    "up" => @spec.PointerKind::Up
    "move" => @spec.PointerKind::Move
    "cancel" => @spec.PointerKind::Cancel
    _ => @spec.PointerKind::Down
  }
}

///|
fn parse_num_d(s : String) -> Double {
  let mut neg = false
  let mut i = 0
  if s.is_empty() {
    return 0.0
  }
  if s[0].to_int() == 45 {
    neg = true
    i = 1
  }
  let mut whole = 0.0
  let mut frac = 0.0
  let mut scale = 1.0
  let mut dot = false
  while i < s.length() {
    let ch = s[i].to_int()
    if ch >= 48 && ch <= 57 {
      let d = (ch - 48).to_double()
      if dot {
        scale = scale * 10.0
        frac = frac + d / scale
      } else {
        whole = whole * 10.0 + d
      }
    } else if ch == 46 {
      dot = true
    }
    i = i + 1
  }
  let v = whole + frac
  if neg {
    -v
  } else {
    v
  }
}

///|
/// Parse browser wire event lines into unified `@spec.Event`s.
pub fn parse_surf_events(lines : String) -> Array[@spec.Event] {
  let out : Array[@spec.Event] = []
  let mods = @spec.Modifiers::none()
  for raw in lines.split("\n") {
    let line = raw.trim().to_owned()
    if line.is_empty() {
      continue
    }
    let parts : Array[String] = []
    for p in line.split(" ") {
      parts.push(p.to_owned())
    }
    if parts.is_empty() {
      continue
    }
    match parts[0] {
      "key" =>
        if parts.length() >= 2 {
          out.push(
            @spec.KeyDown(key=parse_key_name(parts[1]), mods~, repeat=false),
          )
        }
      "keyup" =>
        if parts.length() >= 2 {
          out.push(@spec.KeyUp(key=parse_key_name(parts[1]), mods~))
        }
      "text" => if parts.length() >= 2 { out.push(@spec.Text(parts[1])) }
      "down" =>
        if parts.length() >= 3 {
          out.push(
            @spec.Pointer(
              kind=@spec.Down,
              x=parse_num_d(parts[1]),
              y=parse_num_d(parts[2]),
              button=Some(@spec.Primary),
              mods~,
            ),
          )
        }
      "up" =>
        if parts.length() >= 3 {
          out.push(
            @spec.Pointer(
              kind=@spec.Up,
              x=parse_num_d(parts[1]),
              y=parse_num_d(parts[2]),
              button=Some(@spec.Primary),
              mods~,
            ),
          )
        }
      "move" =>
        if parts.length() >= 3 {
          out.push(
            @spec.Pointer(
              kind=@spec.Move,
              x=parse_num_d(parts[1]),
              y=parse_num_d(parts[2]),
              button=None,
              mods~,
            ),
          )
        }
      "pointer" =>
        if parts.length() >= 6 {
          let pointer_id = parse_num_d(parts[1]).to_int()
          let device = parse_device(parts[2])
          let kind = parse_pointer_kind(parts[3])
          let x = parse_num_d(parts[4])
          let y = parse_num_d(parts[5])
          let pressure = if parts.length() >= 7 {
            parse_num_d(parts[6])
          } else {
            1.0
          }
          let tilt_x = if parts.length() >= 8 {
            parse_num_d(parts[7])
          } else {
            0.0
          }
          let tilt_y = if parts.length() >= 9 {
            parse_num_d(parts[8])
          } else {
            0.0
          }
          out.push(
            @spec.PointerInput(
              pointer_id~,
              device~,
              kind~,
              x~,
              y~,
              pressure~,
              tilt_x~,
              tilt_y~,
              button=Some(@spec.Primary),
              mods~,
            ),
          )
        }
      "wheel" =>
        if parts.length() >= 3 {
          out.push(
            @spec.Wheel(
              dx=parse_num_d(parts[1]),
              dy=parse_num_d(parts[2]),
              x=0.0,
              y=0.0,
              mods~,
            ),
          )
        }
      "focus" =>
        if parts.length() >= 2 {
          out.push(@spec.Focus(parts[1] == "1" || parts[1] == "true"))
        }
      "theme" =>
        if parts.length() >= 2 {
          let mode = match parts[1] {
            "dark" => @spec.Dark
            "high_contrast" => @spec.HighContrast
            _ => @spec.Light
          }
          out.push(@spec.ThemeChanged(mode))
        }
      "preedit" =>
        if parts.length() >= 4 {
          out.push(
            @spec.ImePreedit(
              text=parts[3],
              cursor_start=parse_num_d(parts[1]).to_int(),
              cursor_end=parse_num_d(parts[2]).to_int(),
            ),
          )
        }
      "commit" => if parts.length() >= 2 { out.push(@spec.ImeCommit(parts[1])) }
      "touch" =>
        if parts.length() >= 4 {
          let kind = parse_pointer_kind(parts[2])
          let y = if parts.length() >= 5 { parse_num_d(parts[4]) } else { 0.0 }
          out.push(
            @spec.Touch(
              id=parse_num_d(parts[1]).to_int(),
              kind~,
              x=parse_num_d(parts[3]),
              y~,
              pressure=1.0,
              mods~,
            ),
          )
        }
      "drop" =>
        if parts.length() >= 4 {
          out.push(
            @spec.FileDrop(
              paths=[parts[3]],
              x=parse_num_d(parts[1]),
              y=parse_num_d(parts[2]),
            ),
          )
        }
      _ => ()
    }
  }
  out
}
