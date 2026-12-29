// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A backend that draws a frame as elements in a per-instance DOM container.
pub struct Html {
  id : String
  reconciler : Reconciler
}

///|
/// Take over the element with this id and draw into it.
pub fn Html::new(id~ : String = "moonpane") -> Html {
  @web.attach(id)
  js_html_init(id)
  { id, reconciler: Reconciler::new(), }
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
pub fn Html::size(self : Html) -> @moonmath.Rect {
  @web.slot_size(self.id)
}

///|
fn rgba8(c : @moonrgba.Color) -> (Int32, Int32, Int32, Int32) {
  let (r, g, b) = c.rgb8()
  let a = (c.alpha * 255.0 + 0.5).to_int()
  let a_clamped = if a < 0 { 0 } else if a > 255 { 255 } else { a }
  (r, g, b, a_clamped)
}

///|
/// Start a frame: every element from the frame before is offered for reuse.
pub fn Html::begin(self : Html, color : @moonrgba.Color) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_begin(self.id, r, g, b, a)
}

///|
/// Finish a frame: whatever was not reused is taken out of the document.
pub fn Html::end(self : Html) -> Unit {
  js_end(self.id)
}

///|
/// Start listening for input.
pub fn Html::listen(self : Html) -> Unit {
  @web.slot_listen(self.id)
}

///|
/// Stop listening.
pub fn Html::unlisten(self : Html) -> Unit {
  @web.slot_unlisten(self.id)
}

///|
/// Detach listeners, observers, and guards for this container slot.
pub fn Html::dispose(self : Html) -> Unit {
  @web.detach(self.id)
}

///|
/// Everything that happened since the last frame.
pub fn Html::raw(
  self : Html,
  time : Double,
  dt : Double,
  theme~ : @spec.ThemeMode = Dark,
) -> @spec.RawInput {
  @web.slot_raw(self.id, time, dt, theme~)
}

///|
/// How many elements the last frame left in the document.
pub fn Html::count(self : Html) -> Int32 {
  js_count(self.id)
}

///|
/// How much room a string takes in this font size.
pub fn Html::measure(
  self : Html,
  text : String,
  size : Double,
  mono~ : Bool = false,
) -> @moonmath.Vec2 {
  @web.slot_measure(self.id, text, size, mono~)
}

///|
/// The distance between the tops of two consecutive lines.
pub fn Html::line_height(_self : Html, size : Double) -> Double {
  @web.line_height(size)
}

///|
/// The longest prefix of a string that fits in this width.
pub fn Html::measure_prefix(
  self : Html,
  text : String,
  size : Double,
  room : Double,
  mono~ : Bool = false,
) -> Int32 {
  @web.slot_prefix(self.id, text, size, room, mono~)
}

///|
/// Clip subsequent elements to this rectangle.
pub fn Html::push_clip(self : Html, rect : @moonmath.Rect) -> Unit {
  js_push_clip(
    self.id,
    rect.min().x.to_double(),
    rect.min().y.to_double(),
    rect.max().x.to_double(),
    rect.max().y.to_double(),
  )
}

///|
/// Undo the innermost clip.
pub fn Html::pop_clip(self : Html) -> Unit {
  js_pop_clip(self.id)
}

///|
/// A rectangle as one div, with optional corner radius.
pub fn Html::fill_rect(
  self : Html,
  rect : @moonmath.Rect,
  color : @moonrgba.Color,
  radius~ : Double = 0.0,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_rect(
    self.id,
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
  self : Html,
  rect : @moonmath.Rect,
  width : Double,
  color : @moonrgba.Color,
  radius~ : Double = 0.0,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_rect(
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
/// A circle as one div with a round border.
pub fn Html::fill_circle(
  self : Html,
  cx : Double,
  cy : Double,
  radius : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_circle(self.id, cx, cy, radius, 0.0, r, g, b, a)
}

///|
/// A circle outlined inside its own box.
pub fn Html::stroke_circle(
  self : Html,
  cx : Double,
  cy : Double,
  radius : Double,
  width : Double,
  color : @moonrgba.Color,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_circle(self.id, cx, cy, radius, width, r, g, b, a)
}

///|
/// A path as one svg laid over the page.
pub fn Html::stroke_path(
  self : Html,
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
/// A path filled as one svg polygon.
pub fn Html::fill_path(
  self : Html,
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
/// A line of text as one div the browser lays out itself.
pub fn Html::fill_text(
  self : Html,
  x : Double,
  y : Double,
  text : String,
  size : Double,
  color : @moonrgba.Color,
  mono~ : Bool = false,
) -> Unit {
  let (r, g, b, a) = rgba8(color)
  js_text(self.id, x, y, text, size, if mono { 1 } else { 0 }, r, g, b, a)
}

///|
/// Incrementally reconcile semantic nodes into the live DOM using LIS moves.
pub fn Html::reconcile(
  self : Html,
  nodes : Array[@spec.SemanticNode],
) -> Array[DomPatch] {
  let patches = self.reconciler.reconcile_semantic(nodes)
  for p in patches {
    match p {
      Mount(node) | Update(node) =>
        js_patch_upsert(
          self.id,
          node.key,
          node.tag,
          node.text,
          node.value,
          node.aria_label,
        )
      Remove(key) => js_patch_remove(self.id, key)
      Move(key~, before~) => js_patch_move(self.id, key, before)
    }
  }
  patches
}

///|
/// Adopt an existing SSR semantic tree without replacing live DOM nodes.
pub fn Html::hydrate(self : Html, nodes : Array[@spec.SemanticNode]) -> Int32 {
  self.reconciler.hydrate_semantic(nodes)
}

///|
/// Install interaction guard CSS and drag/select handlers on this container.
pub fn Html::install_guard(
  self : Html,
  policy~ : GuardPolicy = GuardPolicy::default(),
) -> Unit {
  install_guard(self.id, policy~)
}

///|
pub impl @spec.Backend for Html with fn name(_self) {
  "moonpane/html"
}

///|
pub impl @spec.Backend for Html with fn viewport(self) {
  @web.slot_viewport(self.id)
}

///|
pub impl @spec.Backend for Html with fn present(self, frame) {
  self.begin(frame.background)
  self.play(@lower.flatten(frame))
  self.end()
}

///|
pub extend Html with @spec.Backend::{name, viewport, present}
