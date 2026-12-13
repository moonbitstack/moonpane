// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A backend that draws a frame as elements in the document.
pub struct Html {
  id : String
}

///|
/// Take over the element with this id and draw into it.
pub fn Html::new(id~ : String = "moonegui") -> Html {
  @web.attach(id)
  js_html_init()
  { id, }
}

///|
/// Which element this backend draws into.
pub fn Html::id(self : Html) -> String {
  self.id
}

///|
/// Zero-FFI surface descriptor identifying this browser DOM container.
pub fn Html::surface_handle(self : Html) -> @spec.SurfaceHandle {
  @spec.SurfaceHandle::WebCanvas(selector="#" + self.id)
}

///|
/// How large the surface is, in logical pixels.
pub fn Html::size(_self : Html) -> @moonmath.Rect {
  @web.size()
}

///|
fn rgba8(c : @moonrgba.Color) -> (Int32, Int32, Int32, Int32) {
  let (r, g, b) = c.rgb8()
  let a = (c.alpha * 255.0 + 0.5).to_int()
  let a_clamped = if a < 0 { 0 } else if a > 255 { 255 } else { a }
  (r, g, b, a_clamped)
}

///|
fn fill_color(fill : @spec.Fill) -> @moonrgba.Color? {
  match fill {
    @spec.Solid(c) => Some(c)
    @spec.LinearGradient(stops~, ..) =>
      if stops.length() > 0 {
        Some(stops[0].color)
      } else {
        None
      }
  }
}

///|
/// Start a frame: every element from the frame before is offered for reuse.
pub fn Html::begin(_self : Html, color : @moonrgba.Color) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_begin(r, g, b, a)
}

///|
/// Finish a frame: whatever was not reused is taken out of the document.
pub fn Html::end(_self : Html) -> Unit {
  js_end()
}

///|
/// Start listening for input.
pub fn Html::listen(_self : Html) -> Unit {
  @web.listen()
}

///|
/// Stop listening.
pub fn Html::unlisten(_self : Html) -> Unit {
  @web.unlisten()
}

///|
/// Everything that happened since the last frame.
pub fn Html::raw(
  _self : Html,
  time : Double,
  dt : Double,
  theme~ : @spec.ThemeMode = Dark,
) -> @spec.RawInput {
  @web.raw(time, dt, theme~)
}

///|
/// How many elements the last frame left in the document.
pub fn Html::count(_self : Html) -> Int32 {
  js_count()
}

///|
/// How much room a string takes in this font size.
pub fn Html::measure(
  _self : Html,
  text : String,
  size : Double,
  mono~ : Bool = false,
) -> @moonmath.Vec2 {
  @web.measure(text, size, mono~)
}

///|
/// The distance between the tops of two consecutive lines.
pub fn Html::line_height(_self : Html, size : Double) -> Double {
  @web.line_height(size)
}

///|
/// The longest prefix of a string that fits in this width.
pub fn Html::measure_prefix(
  _self : Html,
  text : String,
  size : Double,
  room : Double,
  mono~ : Bool = false,
) -> Int32 {
  @web.prefix(text, size, room, mono~)
}

///|
/// Clip subsequent elements to this rectangle.
pub fn Html::push_clip(_self : Html, rect : @moonmath.Rect) -> Unit {
  js_push_clip(
    rect.min().x.to_double(),
    rect.min().y.to_double(),
    rect.max().x.to_double(),
    rect.max().y.to_double(),
  )
}

///|
/// Undo the innermost clip.
pub fn Html::pop_clip(_self : Html) -> Unit {
  js_pop_clip()
}

///|
/// A rectangle as one div, with optional corner radius.
pub fn Html::fill_rect(
  _self : Html,
  rect : @moonmath.Rect,
  color : @moonrgba.Color,
  radius~ : Double = 0.0,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_rect(
    rect.min().x.to_double(),
    rect.min().y.to_double(),
    rect.width().to_double(),
    rect.height().to_double(),
    radius,
    radius,
    radius,
    radius,
    0.0,
    r,
    g,
    b,
    a,
  )
}

///|
/// A rectangle outlined inside its own box.
pub fn Html::stroke_rect(
  _self : Html,
  rect : @moonmath.Rect,
  width : Double,
  color : @moonrgba.Color,
  radius~ : Double = 0.0,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_rect(
    rect.min().x.to_double(),
    rect.min().y.to_double(),
    rect.width().to_double(),
    rect.height().to_double(),
    radius,
    radius,
    radius,
    radius,
    width,
    r,
    g,
    b,
    a,
  )
}

///|
/// A circle as one div with a round border.
pub fn Html::fill_circle(
  _self : Html,
  cx : Double,
  cy : Double,
  radius : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_circle(cx, cy, radius, 0.0, r, g, b, a)
}

///|
/// A circle outlined inside its own box.
pub fn Html::stroke_circle(
  _self : Html,
  cx : Double,
  cy : Double,
  radius : Double,
  width : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_circle(cx, cy, radius, width, r, g, b, a)
}

///|
/// A path as one svg laid over the page.
pub fn Html::stroke_path(
  _self : Html,
  points : Array[@moonmath.Vec2],
  closed : Bool,
  width : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_begin_path()
  for point in points {
    js_point(point.x.to_double(), point.y.to_double())
  }
  js_end_path(if closed { 1 } else { 0 }, width, r, g, b, a, 0)
}

///|
/// A path filled as one svg polygon.
pub fn Html::fill_path(
  _self : Html,
  points : Array[@moonmath.Vec2],
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_begin_path()
  for point in points {
    js_point(point.x.to_double(), point.y.to_double())
  }
  js_end_path(1, 0.0, r, g, b, a, 1)
}

///|
/// A line of text as one div the browser lays out itself.
pub fn Html::fill_text(
  _self : Html,
  x : Double,
  y : Double,
  text : String,
  size : Double,
  color : @moonrgba.Color,
  mono~ : Bool = false,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_text(x, y, text, size, if mono { 1 } else { 0 }, r, g, b, a)
}

///|
/// Play a list of `@spec.DrawCmd`s into the DOM container.
pub fn Html::play(self : Html, cmds : Array[@spec.DrawCmd]) -> Unit {
  for cmd in cmds {
    match cmd {
      @spec.PushClip(rect) => self.push_clip(rect)
      @spec.PopClip => self.pop_clip()
      @spec.Rect(rect~, radius~, fill~, stroke~) => {
        match fill {
          Some(f) =>
            match fill_color(f) {
              Some(c) => self.fill_rect(rect, c, radius~)
              None => ()
            }
          None => ()
        }
        match stroke {
          Some(st) => self.stroke_rect(rect, st.width, st.color, radius~)
          None => ()
        }
      }
      @spec.Circle(cx~, cy~, r~, fill~, stroke~) => {
        match fill {
          Some(f) =>
            match fill_color(f) {
              Some(c) => self.fill_circle(cx, cy, r, c)
              None => ()
            }
          None => ()
        }
        match stroke {
          Some(st) => self.stroke_circle(cx, cy, r, st.width, st.color)
          None => ()
        }
      }
      @spec.Path(ops~, fill~, stroke~) => {
        let pts : Array[@moonmath.Vec2] = []
        let mut closed = false
        for op in ops {
          match op {
            @spec.MoveTo(x, y) | @spec.LineTo(x, y) =>
              pts.push(
                @moonmath.Vec2::new(
                  Float::from_double(x),
                  Float::from_double(y),
                ),
              )
            @spec.QuadTo(_, _, x, y) =>
              pts.push(
                @moonmath.Vec2::new(
                  Float::from_double(x),
                  Float::from_double(y),
                ),
              )
            @spec.CubicTo(_, _, _, _, x, y) =>
              pts.push(
                @moonmath.Vec2::new(
                  Float::from_double(x),
                  Float::from_double(y),
                ),
              )
            @spec.Close => closed = true
          }
        }
        if pts.length() > 0 {
          match fill {
            Some(f) =>
              match fill_color(f) {
                Some(c) => self.fill_path(pts, c)
                None => ()
              }
            None => ()
          }
          match stroke {
            Some(st) => self.stroke_path(pts, closed, st.width, st.color)
            None => ()
          }
        }
      }
      @spec.TextRun(x~, y~, text~, size~, font~, color~, ..) => {
        let mono = font.contains("mono")
        self.fill_text(x, y, text, size, color, mono~)
      }
      _ => ()
    }
  }
}

///|
pub impl @spec.Backend for Html with fn name(_self) {
  "moonpane/html"
}

///|
pub impl @spec.Backend for Html with fn viewport(_self) {
  @web.viewport()
}

///|
pub impl @spec.Backend for Html with fn present(self, frame) {
  self.begin(frame.background)
  self.play(@lower.flatten(frame))
  self.end()
}

///|
pub extend Html with @spec.Backend::{name, viewport, present}
