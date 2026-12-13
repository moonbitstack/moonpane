// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv struct Demo {
  mut ticked : Bool
  mut wrapped : Bool
  mut size : Double
  mut name : String
  mut clicks : Int32
  mut theme : Bool
}

///|
let demo : Demo = {
  ticked: true,
  wrapped: true,
  size: 0.25,
  name: "",
  clicks: 0,
  theme: true,
}

///|
priv enum DemoMsg {
  Inc
  Reset
  ToggleTicked(Bool)
  ToggleWrapped(Bool)
  SetTheme(Bool)
  SetSize(Double)
  SetName(String)
}

///|
fn demo_theme(dark : Bool) -> @ui.Theme {
  let base = @ui.Theme::default(
    mode=if dark { @spec.Dark } else { @spec.Light },
  )
  {
    mode: base.mode,
    light: base.light,
    dark: { ..base.dark, bg: @moonrgba.Color::rgb(24, 24, 27), },
  }
}

///|
fn build_demo(_state : Demo) -> @ui.Node[DemoMsg] {
  let u : @ui.Ui[DemoMsg] = @ui.Ui::new(id="root")
  u.panel("page", "moonpane", fn(page) {
    page.heading("title", "moonsurf on moonpane")
    page.text("sub", "Canvas or DOM: one frame.")
    page.separator("sep")
    page.row("actions", fn(r) {
      r.button("press", "Press me", Inc)
      r.button("reset", "Reset", Reset)
      r.text("count", "clicked " + demo.clicks.to_string() + " times")
    })
    page.row("toggles", fn(r) {
      r.checkbox("ticked", "Ticked", demo.ticked, fn(v) { ToggleTicked(v) })
      r.checkbox("wrapped", "Wrap paragraph", demo.wrapped, fn(v) {
        ToggleWrapped(v)
      })
    })
    page.row("themes", fn(r) {
      r.button("dark-btn", "Dark", SetTheme(true))
      r.button("light-btn", "Light", SetTheme(false))
    })
    page.slider("size", demo.size, fn(v) { SetSize(v) }, low=0.0, high=1.0)
    page.input("name", demo.name, fn(s) { SetName(s) }, placeholder="type here")
    let greeting = if demo.name == "" {
      "Nobody has been greeted yet."
    } else {
      "Hello, " + demo.name + "."
    }
    page.text("greeting", greeting)
    if demo.ticked {
      page.text(
        "para", "One moonsurf frame painted on a 2D canvas or mounted as HTML5 elements.",
      )
    }
  })
  u.finish()
}

///|
fn update_demo(_state : Demo, msg : DemoMsg) -> Demo {
  match msg {
    Inc => demo.clicks = demo.clicks + 1
    Reset => demo.clicks = 0
    ToggleTicked(v) => demo.ticked = v
    ToggleWrapped(v) => demo.wrapped = v
    SetTheme(v) => demo.theme = v
    SetSize(v) => demo.size = clamp(v)
    SetName(s) => demo.name = s
  }
  demo
}

///|
fn make_demo_runtime() -> @ui.Runtime[Demo, DemoMsg] {
  let line_h = 16.0 + demo.size * 8.0
  @ui.Runtime::new(
    demo,
    update_demo,
    build_demo,
    engine=@ui.PixelEngine::new(line_height=line_h),
    theme=demo_theme(demo.theme),
  )
}

///|
/// Hand the host a frame at a time, drawing on a 2D canvas.
#export_name("start")
pub fn start() -> Unit {
  let canvas : @canvas.Canvas = @canvas.Canvas::new()
  let rt = make_demo_runtime()
  canvas.listen()
  let mut last = @web.now()
  frames(fn() {
    let now = @web.now()
    let dt = now - last
    last = now
    rt.set_theme_mode(if demo.theme { @spec.Dark } else { @spec.Light })
    let mode = if demo.theme { @spec.Dark } else { @spec.Light }
    let frame = @spec.App::step(rt, canvas.raw(now, dt, theme=mode))
    @spec.Backend::present(canvas, frame) catch {
      _ => ()
    }
  })
}

///|
/// The same interface, drawn as elements in the document instead.
#export_name("start_html")
pub fn start_html() -> Unit {
  let page : @html.Html = @html.Html::new()
  let rt = make_demo_runtime()
  page.listen()
  let mut last = @web.now()
  frames(fn() {
    let now = @web.now()
    let dt = now - last
    last = now
    rt.set_theme_mode(if demo.theme { @spec.Dark } else { @spec.Light })
    let mode = if demo.theme { @spec.Dark } else { @spec.Light }
    let frame = @spec.App::step(rt, page.raw(now, dt, theme=mode))
    @spec.Backend::present(page, frame) catch {
      _ => ()
    }
  })
}

///|
/// Drive both the HTML element surface and the 2D canvas surface in lockstep.
#export_name("start_twin")
pub fn start_twin(canvas_id : String, html_id : String) -> Unit {
  let canvas : @canvas.Canvas = @canvas.Canvas::new(id=canvas_id)
  let page : @html.Html = @html.Html::new(id=html_id)
  let c_rt = make_demo_runtime()
  let h_rt = make_demo_runtime()
  canvas.listen()
  page.listen()
  let mut last = @web.now()
  frames(fn() {
    let now = @web.now()
    let dt = now - last
    last = now
    let mode = if demo.theme { @spec.Dark } else { @spec.Light }
    h_rt.set_theme_mode(mode)
    let h_frame = @spec.App::step(h_rt, page.raw(now, dt, theme=mode))
    @spec.Backend::present(page, h_frame) catch {
      _ => ()
    }
    c_rt.set_theme_mode(mode)
    let c_frame = @spec.App::step(c_rt, canvas.raw(now, dt, theme=mode))
    @spec.Backend::present(canvas, c_frame) catch {
      _ => ()
    }
  })
}

///|
/// Set the demonstration palette from the host page theme.
#export_name("set_demo_dark")
pub fn set_demo_dark(dark : Bool) -> Unit {
  demo.theme = dark
}

///|
/// The whole state, as one line, so that two surfaces can stay in sync.
#export_name("demo_state")
pub fn demo_state() -> String {
  let line = StringBuilder()
  line.write_string("ticked=" + flag(demo.ticked))
  line.write_string("&wrapped=" + flag(demo.wrapped))
  line.write_string("&size=" + demo.size.to_string())
  line.write_string("&name=" + escape(demo.name))
  line.write_string("&clicks=" + demo.clicks.to_string())
  line.write_string("&theme=" + flag(demo.theme))
  line.to_string()
}

///|
/// Apply a serialized state line from another surface.
#export_name("demo_apply")
pub fn demo_apply(text : String) -> Unit {
  for field in fields(text) {
    let (key, value) = field
    match key {
      "ticked" => demo.ticked = value == "1"
      "wrapped" => demo.wrapped = value == "1"
      "size" => demo.size = clamp(number(value))
      "name" => demo.name = unescape(value)
      "clicks" => demo.clicks = count(value)
      "theme" => demo.theme = value == "1"
      _ => ()
    }
  }
}

///|
fn flag(value : Bool) -> String {
  if value {
    "1"
  } else {
    "0"
  }
}

///|
fn clamp(value : Double) -> Double {
  if value < 0.0 {
    0.0
  } else if value > 1.0 {
    1.0
  } else {
    value
  }
}

///|
fn count(value : String) -> Int32 {
  let number = number(value)
  let whole = number.to_int()
  if whole < 0 {
    0
  } else {
    whole
  }
}

///|
fn number(text : String) -> Double {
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
fn escape(text : String) -> String {
  let line = StringBuilder()
  for i in 0..<text.length() {
    match text[i].to_int() {
      37 => line.write_string("%25")
      38 => line.write_string("%26")
      61 => line.write_string("%3D")
      10 => line.write_string("%0A")
      13 => line.write_string("%0D")
      _ => line.write_string(text[i:i + 1].to_owned())
    }
  }
  line.to_string()
}

///|
fn unescape(text : String) -> String {
  let line = StringBuilder()
  let mut i = 0
  while i < text.length() {
    if text[i].to_int() == 37 && i + 2 < text.length() {
      match escaped(hex(text[i + 1].to_int()), hex(text[i + 2].to_int())) {
        Some(glyph) => {
          line.write_string(glyph)
          i = i + 3
          continue
        }
        None => ()
      }
    }
    line.write_string(text[i:i + 1].to_owned())
    i = i + 1
  }
  line.to_string()
}

///|
fn escaped(high : Int32?, low : Int32?) -> String? {
  match (high, low) {
    (Some(a), Some(b)) =>
      match a * 16 + b {
        0x25 => Some("%")
        0x26 => Some("&")
        0x3D => Some("=")
        0x0A => Some("\n")
        0x0D => Some("\r")
        _ => None
      }
    _ => None
  }
}

///|
fn hex(unit : Int32) -> Int32? {
  if unit >= 48 && unit <= 57 {
    Some(unit - 48)
  } else if unit >= 65 && unit <= 70 {
    Some(unit - 55)
  } else if unit >= 97 && unit <= 102 {
    Some(unit - 87)
  } else {
    None
  }
}

///|
fn fields(line : String) -> Array[(String, String)] {
  let out : Array[(String, String)] = []
  let mut start = 0
  let mut i = 0
  while i <= line.length() {
    if i == line.length() || line[i].to_int() == 38 {
      if i > start {
        out.push(pair(line[start:i].to_owned()))
      }
      start = i + 1
    }
    i = i + 1
  }
  out
}

///|
fn pair(field : String) -> (String, String) {
  for i in 0..<field.length() {
    if field[i].to_int() == 61 {
      return (field[:i].to_owned(), field[i + 1:].to_owned())
    }
  }
  (field, "")
}

///|
extern "js" fn frames(body : () -> Unit) -> Unit =
  #| (body) => {
  #|   const tick = () => { body(); requestAnimationFrame(tick); };
  #|   requestAnimationFrame(tick);
  #| }
