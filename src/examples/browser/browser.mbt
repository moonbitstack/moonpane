// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Everything the interface remembers between frames.
///
/// The state is the caller's, not the library's: a widget takes the old value
/// and gives back the new one, and this is where the new one is kept.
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
/// Draw one frame of the demonstration.
fn ui(root : @ctx.Ui) -> Unit {
  root.panel(fn(page) {
    @widget.heading(page, "moonegui") |> ignore
    @widget.weak(page, "Canvas or DOM: one frame.") |> ignore
    @widget.separator(page) |> ignore
    page.horizontal(fn(row) {
      if @widget.button(row, "Press me").clicked {
        demo.clicks = demo.clicks + 1
      }
      if @widget.accent_button(row, "Reset").clicked {
        demo.clicks = 0
      }
      @widget.label(row, "clicked " + demo.clicks.to_string() + " times")
      |> ignore
    })
    |> ignore
    page.gap(4)
    page.horizontal(fn(row) {
      demo.ticked = @widget.checkbox(row, "Ticked", demo.ticked).0
      demo.wrapped = @widget.checkbox(row, "Wrap the paragraph", demo.wrapped).0
    })
    |> ignore
    page.horizontal(fn(row) {
      // The radio returns the value it now stands for (chosen or clicked), so a
      // press is read from the hit response: otherwise a frame drawn one step
      // behind the state can veto the click and the pair sticks in one light.
      let (_, dark) = @widget.radio(row, "Dark", demo.theme)
      let (_, light) = @widget.radio(row, "Light", !demo.theme)
      if dark.clicked {
        demo.theme = true
      }
      if light.clicked {
        demo.theme = false
      }
    })
    |> ignore
    page.gap(4)
    demo.size = @widget.slider_with_label(page, "Text size", demo.size).0
    page.gap(4)
    @widget.label(page, "Your name") |> ignore
    demo.name = @widget.edit(page, demo.name, hint="type here", width=260).0
    page.gap(4)
    let greeting = if demo.name == "" {
      "Nobody has been greeted yet."
    } else {
      "Hello, " + demo.name + "."
    }
    @widget.label(page, greeting) |> ignore
    if demo.ticked {
      @widget.label(
        page,
        "This paragraph is here to show how a long piece of text is broken into rows when it is wider than the region it is drawn in, and left on one row when it is not.",
        wrap=demo.wrapped,
      )
      |> ignore
    }
  })
  |> ignore
}

///|
/// Hand the host a frame at a time, drawing on a canvas.
///
/// The loop belongs to the browser: `requestAnimationFrame` calls in, the
/// library builds the interface and gives back a list of shapes, and this plays
/// them onto the canvas. Nothing in the library is asynchronous.
#export_name("start")
pub fn start() -> Unit {
  let canvas : @canvas.Canvas = @canvas.Canvas::new()
  let context = @ctx.Ctx::new(canvas)
  canvas.listen()
  let mut last = @web.now()
  frames(fn() {
    let now = @web.now()
    let dt = now - last
    last = now
    dress(context)
    let out = context.run(canvas.raw(now, dt), ui)
    canvas.clear(context.style().background)
    @back.play(out.shapes, canvas)
  })
}

///|
/// The same interface, drawn as elements in the document instead.
///
/// Only the backend changes: the frame, the widgets and the state are the same
/// code, which is the point of keeping a frame a list of shapes.
#export_name("start_html")
pub fn start_html() -> Unit {
  let page : @html.Html = @html.Html::new()
  let context = @ctx.Ctx::new(page)
  page.listen()
  let mut last = @web.now()
  frames(fn() {
    let now = @web.now()
    let dt = now - last
    last = now
    dress(context)
    let out = context.run(page.raw(now, dt), ui)
    page.begin(context.style().background)
    @back.play(out.shapes, page)
    page.end()
  })
}

///|
/// Drive both the HTML element surface and the 2D canvas surface in lockstep
/// from the same state so the documentation vitrine shows both backends live.
#export_name("start_twin")
pub fn start_twin(canvas_id : String, html_id : String) -> Unit {
  let canvas : @canvas.Canvas = @canvas.Canvas::new(id=canvas_id)
  let page : @html.Html = @html.Html::new(id=html_id)
  let c_ctx = @ctx.Ctx::new(canvas)
  let h_ctx = @ctx.Ctx::new(page)
  canvas.listen()
  page.listen()
  let mut last = @web.now()
  frames(fn() {
    let now = @web.now()
    let dt = now - last
    last = now
    dress(h_ctx)
    let h_out = h_ctx.run(page.raw(now, dt), ui)
    page.begin(h_ctx.style().background)
    @back.play(h_out.shapes, page)
    page.end()

    dress(c_ctx)
    let c_out = c_ctx.run(canvas.raw(now, dt), ui)
    canvas.clear(c_ctx.style().background)
    @back.play(c_out.shapes, canvas)
  })
}

///|
/// Set the demonstration palette from the host page theme.
#export_name("set_demo_dark")
pub fn set_demo_dark(dark : Bool) -> Unit {
  demo.theme = dark
}

///|
/// The whole state, as one line, so that two surfaces in two documents can be
/// kept in step by a page that holds both of them.
///
/// Fields are joined by `&`, and the one free-form field is escaped, so a name
/// containing the separators still survives the trip.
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
/// Take the state another surface sent. Fields this build does not know are
/// ignored, and the slider is kept inside the range it was given.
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
/// A decimal number, which is all this protocol carries.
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
/// The five characters the protocol has to hide, and nothing else: an escape
/// this side did not write is left in the text rather than dropped.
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
/// The style this frame is drawn with, which the demonstration itself chooses.
fn dress(context : @ctx.Ctx) -> Unit {
  context.set_style(if demo.theme { @ctx.dark } else { @ctx.light })
  let style = context.style()
  let font : @paint.FontId = {
    ..style.font,
    size: @emath.lerp(11, 22, demo.size),
  }
  context.set_style({ ..style, font, })
}

///|
extern "js" fn frames(body : () -> Unit) -> Unit =
  #| (body) => {
  #|   const tick = () => { body(); requestAnimationFrame(tick); };
  #|   requestAnimationFrame(tick);
  #| }
