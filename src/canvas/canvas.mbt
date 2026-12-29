// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A backend that draws on a per-instance 2D `<canvas>` in a browser.
pub struct Canvas {
  id : String
}

///|
/// Take over the canvas with this element id.
pub fn Canvas::new(id~ : String = "moonegui") -> Canvas {
  @web.attach(id)
  js_canvas_init(id)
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
pub fn Canvas::size(self : Canvas) -> @moonmath.Rect {
  @web.slot_size(self.id)
}

///|
/// How many device pixels there are to a logical one.
pub fn Canvas::pixels(self : Canvas) -> Double {
  @web.slot_pixels(self.id)
}

///|
fn rgba8(c : @moonrgba.Color) -> (Int32, Int32, Int32, Int32) {
  let (r, g, b) = c.rgb8()
  let a = (c.alpha * 255.0 + 0.5).to_int()
  let a_clamped = if a < 0 { 0 } else if a > 255 { 255 } else { a }
  (r, g, b, a_clamped)
}

///|
/// Paint the whole canvas one colour.
pub fn Canvas::clear(self : Canvas, color : @moonrgba.Color) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_clear(self.id, r, g, b, a)
}

///|
/// Start listening for input on the canvas.
pub fn Canvas::listen(self : Canvas) -> Unit {
  @web.slot_listen(self.id)
}

///|
/// Stop listening.
pub fn Canvas::unlisten(self : Canvas) -> Unit {
  @web.slot_unlisten(self.id)
}

///|
/// Detach listeners and observers for this canvas slot.
pub fn Canvas::dispose(self : Canvas) -> Unit {
  @web.detach(self.id)
}

///|
/// Everything that happened since the last frame.
pub fn Canvas::raw(
  self : Canvas,
  time : Double,
  dt : Double,
  theme~ : @spec.ThemeMode = Dark,
) -> @spec.RawInput {
  @web.slot_raw(self.id, time, dt, theme~)
}

///|
/// The time the page has been open, in seconds.
pub fn now() -> Double {
  @web.now()
}

///|
/// How much room a string takes in this font size.
pub fn Canvas::measure(
  self : Canvas,
  text : String,
  size : Double,
  mono~ : Bool = false,
) -> @moonmath.Vec2 {
  @web.slot_measure(self.id, text, size, mono~)
}

///|
/// The distance between the tops of two consecutive lines.
pub fn Canvas::line_height(_self : Canvas, size : Double) -> Double {
  @web.line_height(size)
}

///|
/// The longest prefix of a string that fits in this width.
pub fn Canvas::measure_prefix(
  self : Canvas,
  text : String,
  size : Double,
  room : Double,
  mono~ : Bool = false,
) -> Int32 {
  @web.slot_prefix(self.id, text, size, room, mono~)
}

///|
/// Cut everything drawn from here on to this rectangle.
pub fn Canvas::push_clip(self : Canvas, rect : @moonmath.Rect) -> Unit {
  js_push_clip(
    self.id,
    rect.min().x.to_double(),
    rect.min().y.to_double(),
    rect.width().to_double(),
    rect.height().to_double(),
  )
}

///|
/// Undo the innermost clip.
pub fn Canvas::pop_clip(self : Canvas) -> Unit {
  js_pop_clip(self.id)
}

///|
/// Push a 2D affine transform onto the canvas context stack.
pub fn Canvas::push_transform(
  self : Canvas,
  a : Double,
  b : Double,
  c : Double,
  d : Double,
  e : Double,
  f : Double,
) -> Unit {
  js_push_transform(self.id, a, b, c, d, e, f)
}

///|
/// Pop the innermost 2D affine transform.
pub fn Canvas::pop_transform(self : Canvas) -> Unit {
  js_pop_transform(self.id)
}

///|
/// A rectangle, filled with optional corner radius.
pub fn Canvas::fill_rect(
  self : Canvas,
  rect : @moonmath.Rect,
  color : @moonrgba.Color,
  radius~ : Double = 0.0,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_fill_rect(
    self.id,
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
  self : Canvas,
  rect : @moonmath.Rect,
  width : Double,
  color : @moonrgba.Color,
  radius~ : Double = 0.0,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_stroke_rect(
    self.id,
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
  self : Canvas,
  cx : Double,
  cy : Double,
  radius : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_circle(self.id, cx, cy, radius, 0.0, r, g, b, a, 1)
}

///|
/// A circle outlined inside its own box.
pub fn Canvas::stroke_circle(
  self : Canvas,
  cx : Double,
  cy : Double,
  radius : Double,
  width : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_circle(self.id, cx, cy, radius, width, r, g, b, a, 0)
}

///|
/// A path drawn between its points, closed or open.
pub fn Canvas::stroke_path(
  self : Canvas,
  points : Array[@moonmath.Vec2],
  closed : Bool,
  width : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_begin_path(self.id)
  for point in points {
    js_point(self.id, point.x.to_double(), point.y.to_double())
  }
  js_end_path(self.id, if closed { 1 } else { 0 }, width, r, g, b, a, 0)
}

///|
/// A path filled as one closed shape.
pub fn Canvas::fill_path(
  self : Canvas,
  points : Array[@moonmath.Vec2],
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_begin_path(self.id)
  for point in points {
    js_point(self.id, point.x.to_double(), point.y.to_double())
  }
  js_end_path(self.id, 1, 0.0, r, g, b, a, 1)
}

///|
/// A line of text with its top-left at a point on the canvas.
pub fn Canvas::fill_text(
  self : Canvas,
  x : Double,
  y : Double,
  text : String,
  size : Double,
  color : @moonrgba.Color,
  mono~ : Bool = false,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_fill_text(self.id, x, y, text, size, if mono { 1 } else { 0 }, r, g, b, a)
}

///|
pub impl @spec.Backend for Canvas with fn name(_self) {
  "moonpane/canvas"
}

///|
pub impl @spec.Backend for Canvas with fn viewport(self) {
  @web.slot_viewport(self.id)
}

///|
pub impl @spec.Backend for Canvas with fn present(self, frame) {
  self.clear(frame.background)
  self.play(@lower.flatten(frame))
}

///|
pub extend Canvas with @spec.Backend::{name, viewport, present}
