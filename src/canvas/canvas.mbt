// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A backend that draws on a 2D `<canvas>` in a browser.
pub struct Canvas {
  id : String
}

///|
/// Take over the canvas with this element id.
pub fn Canvas::new(id~ : String = "moonegui") -> Canvas {
  @web.attach(id)
  js_canvas_init()
  { id, }
}

///|
/// Which element this backend draws on.
pub fn Canvas::id(self : Canvas) -> String {
  self.id
}

///|
/// Zero-FFI surface descriptor identifying this browser canvas.
pub fn Canvas::surface_handle(self : Canvas) -> @spec.SurfaceHandle {
  @spec.SurfaceHandle::WebCanvas(selector="#" + self.id)
}

///|
/// How large the canvas is, in logical pixels.
pub fn Canvas::size(_self : Canvas) -> @moonmath.Rect {
  @web.size()
}

///|
/// How many device pixels there are to a logical one.
pub fn Canvas::pixels(_self : Canvas) -> Double {
  @web.pixels()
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
/// Paint the whole canvas one colour.
pub fn Canvas::clear(_self : Canvas, color : @moonrgba.Color) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_clear(r, g, b, a)
}

///|
/// Start listening for input on the canvas.
pub fn Canvas::listen(_self : Canvas) -> Unit {
  @web.listen()
}

///|
/// Stop listening.
pub fn Canvas::unlisten(_self : Canvas) -> Unit {
  @web.unlisten()
}

///|
/// Everything that happened since the last frame.
pub fn Canvas::raw(
  _self : Canvas,
  time : Double,
  dt : Double,
  theme~ : @spec.ThemeMode = Dark,
) -> @spec.RawInput {
  @web.raw(time, dt, theme~)
}

///|
/// The time the page has been open, in seconds.
pub fn now() -> Double {
  @web.now()
}

///|
/// How much room a string takes in this font size.
pub fn Canvas::measure(
  _self : Canvas,
  text : String,
  size : Double,
  mono~ : Bool = false,
) -> @moonmath.Vec2 {
  @web.measure(text, size, mono~)
}

///|
/// The distance between the tops of two consecutive lines.
pub fn Canvas::line_height(_self : Canvas, size : Double) -> Double {
  @web.line_height(size)
}

///|
/// The longest prefix of a string that fits in this width.
pub fn Canvas::measure_prefix(
  _self : Canvas,
  text : String,
  size : Double,
  room : Double,
  mono~ : Bool = false,
) -> Int32 {
  @web.prefix(text, size, room, mono~)
}

///|
/// Cut everything drawn from here on to this rectangle.
pub fn Canvas::push_clip(_self : Canvas, rect : @moonmath.Rect) -> Unit {
  js_push_clip(
    rect.min().x.to_double(),
    rect.min().y.to_double(),
    rect.width().to_double(),
    rect.height().to_double(),
  )
}

///|
/// Undo the innermost clip.
pub fn Canvas::pop_clip(_self : Canvas) -> Unit {
  js_pop_clip()
}

///|
/// A rectangle, filled with optional corner radius.
pub fn Canvas::fill_rect(
  _self : Canvas,
  rect : @moonmath.Rect,
  color : @moonrgba.Color,
  radius~ : Double = 0.0,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_fill_rect(
    rect.min().x.to_double(),
    rect.min().y.to_double(),
    rect.width().to_double(),
    rect.height().to_double(),
    radius,
    radius,
    radius,
    radius,
    r,
    g,
    b,
    a,
  )
}

///|
/// A rectangle outlined inside its own box.
pub fn Canvas::stroke_rect(
  _self : Canvas,
  rect : @moonmath.Rect,
  width : Double,
  color : @moonrgba.Color,
  radius~ : Double = 0.0,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_stroke_rect(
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
/// A circle, filled.
pub fn Canvas::fill_circle(
  _self : Canvas,
  cx : Double,
  cy : Double,
  radius : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_circle(cx, cy, radius, 0.0, r, g, b, a, 1)
}

///|
/// A circle outlined inside its own box.
pub fn Canvas::stroke_circle(
  _self : Canvas,
  cx : Double,
  cy : Double,
  radius : Double,
  width : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_circle(cx, cy, radius, width, r, g, b, a, 0)
}

///|
/// A path drawn between its points, closed or open.
pub fn Canvas::stroke_path(
  _self : Canvas,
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
/// A path filled as one closed shape.
pub fn Canvas::fill_path(
  _self : Canvas,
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
/// A line of text with its top-left at a point on the canvas.
pub fn Canvas::fill_text(
  _self : Canvas,
  x : Double,
  y : Double,
  text : String,
  size : Double,
  color : @moonrgba.Color,
  mono~ : Bool = false,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_fill_text(x, y, text, size, if mono { 1 } else { 0 }, r, g, b, a)
}

///|
/// Play a list of `@spec.DrawCmd`s onto the 2D canvas.
pub fn Canvas::play(self : Canvas, cmds : Array[@spec.DrawCmd]) -> Unit {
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
pub impl @spec.Backend for Canvas with fn name(_self) {
  "moonpane/canvas"
}

///|
pub impl @spec.Backend for Canvas with fn viewport(_self) {
  @web.viewport()
}

///|
pub impl @spec.Backend for Canvas with fn present(self, frame) {
  self.clear(frame.background)
  self.play(@lower.flatten(frame))
}

///|
pub extend Canvas with @spec.Backend::{name, viewport, present}
