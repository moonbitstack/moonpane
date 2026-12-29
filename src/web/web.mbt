// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Attach a browser surface slot by container element id.
pub fn attach(id : String) -> Unit {
  js_attach(id)
}

///|
/// Detach and release observers/listeners for the given container id.
pub fn detach(id : String) -> Unit {
  js_detach(id)
}

///|
/// Number of currently mounted browser surface slots.
pub fn slot_count() -> Int32 {
  js_slot_count()
}

///|
/// Logical size of the active surface slot.
pub fn size() -> @moonmath.Rect {
  slot_size("")
}

///|
/// Logical size of the specified surface slot.
pub fn slot_size(id : String) -> @moonmath.Rect {
  @moonmath.Rect::new(
    @moonmath.Vec2::new(0.0, 0.0),
    @moonmath.Vec2::new(
      Float::from_double(js_width(id)),
      Float::from_double(js_height(id)),
    ),
  )
}

///|
/// Device pixel ratio of the active surface slot.
pub fn pixels() -> Double {
  js_dpr("")
}

///|
/// Device pixel ratio of the specified surface slot.
pub fn slot_pixels(id : String) -> Double {
  js_dpr(id)
}

///|
/// Elapsed time since page open, in seconds.
pub fn now() -> Double {
  js_now() / 1000.0
}

///|
/// Whether the active surface slot currently holds keyboard focus.
pub fn focused() -> Bool {
  js_focused("")
}

///|
/// Whether the specified surface slot currently holds keyboard focus.
pub fn slot_focused(id : String) -> Bool {
  js_focused(id)
}

///|
/// Current viewport of the active surface slot described for `@spec.App`.
pub fn viewport(theme~ : @spec.ThemeMode = Dark) -> @spec.Viewport {
  slot_viewport("", theme~)
}

///|
/// Current viewport of the specified surface slot described for `@spec.App`.
pub fn slot_viewport(
  id : String,
  theme~ : @spec.ThemeMode = Dark,
) -> @spec.Viewport {
  let w = js_width(id)
  let h = js_height(id)
  @spec.Viewport::new(
    w,
    h,
    dpr=js_dpr(id),
    cols=(w / 8.0).to_int(),
    rows=(h / 16.0).to_int(),
    theme~,
    focused=js_focused(id),
  )
}

///|
/// Start listening for input on the active surface slot.
pub fn listen() -> Unit {
  js_listen("")
}

///|
/// Start listening for input on the specified surface slot.
pub fn slot_listen(id : String) -> Unit {
  js_listen(id)
}

///|
/// Stop listening on the active surface slot.
pub fn unlisten() -> Unit {
  js_unlisten("")
}

///|
/// Stop listening on the specified surface slot.
pub fn slot_unlisten(id : String) -> Unit {
  js_unlisten(id)
}

///|
/// Drain events from the active surface slot into a `@spec.RawInput`.
pub fn raw(
  time : Double,
  dt : Double,
  theme~ : @spec.ThemeMode = Dark,
) -> @spec.RawInput {
  slot_raw("", time, dt, theme~)
}

///|
/// Drain events from the specified surface slot into a `@spec.RawInput`.
pub fn slot_raw(
  id : String,
  time : Double,
  dt : Double,
  theme~ : @spec.ThemeMode = Dark,
) -> @spec.RawInput {
  let events : Array[@spec.Event] = []
  for line in lines(js_events(id)) {
    match event_of(line) {
      Some(event) => events.push(event)
      None => ()
    }
  }
  @spec.RawInput::new(slot_viewport(id, theme~), now=time, dt~, events~)
}

///|
/// Measure string dimensions on the active surface slot.
pub fn measure(
  text : String,
  size : Double,
  mono~ : Bool = false,
) -> @moonmath.Vec2 {
  slot_measure("", text, size, mono~)
}

///|
/// Measure string dimensions on the specified surface slot.
pub fn slot_measure(
  id : String,
  text : String,
  size : Double,
  mono~ : Bool = false,
) -> @moonmath.Vec2 {
  let flag = if mono { 1 } else { 0 }
  @moonmath.Vec2::new(
    Float::from_double(js_measure(id, text, size, flag)),
    Float::from_double(js_line_height(size)),
  )
}

///|
/// Distance between the tops of two consecutive lines.
pub fn line_height(size : Double) -> Double {
  js_line_height(size)
}

///|
/// Longest fitting prefix of `text` on the active surface slot.
pub fn prefix(
  text : String,
  size : Double,
  room : Double,
  mono~ : Bool = false,
) -> Int32 {
  slot_prefix("", text, size, room, mono~)
}

///|
/// Longest fitting prefix of `text` on the specified surface slot.
pub fn slot_prefix(
  id : String,
  text : String,
  size : Double,
  room : Double,
  mono~ : Bool = false,
) -> Int32 {
  let flag = if mono { 1 } else { 0 }
  js_prefix(id, text, size, flag, room)
}
