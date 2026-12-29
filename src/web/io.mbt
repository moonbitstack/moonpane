// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open seam for file selection across browser File System Access and headless tests.
pub(open) trait FilePicker {
  fn pick_open(Self, accept : String) -> String?
  fn pick_save(Self, name : String, content : String) -> Bool
}

///|
/// In-memory `FilePicker` stub for deterministic unit tests.
pub struct MemoryPicker {
  mut next_open : String?
  saved : Array[(String, String)]
}

///|
/// Create a `MemoryPicker` preloaded with an optional file name.
pub fn MemoryPicker::new(next_open~ : String? = None) -> MemoryPicker {
  { next_open, saved: [], }
}

///|
/// Files saved through this picker.
pub fn MemoryPicker::saved(self : MemoryPicker) -> Array[(String, String)] {
  self.saved.copy()
}

///|
pub impl FilePicker for MemoryPicker with fn pick_open(self, _accept) {
  let out = self.next_open
  self.next_open = None
  out
}

///|
pub impl FilePicker for MemoryPicker with fn pick_save(self, name, content) {
  self.saved.push((name, content))
  true
}

///|
/// Map a `@spec.Cursor` to its CSS cursor keyword.
pub fn cursor_css(cursor : @spec.Cursor) -> String {
  match cursor {
    @spec.Default => "default"
    @spec.Pointer => "pointer"
    @spec.Text => "text"
    @spec.Crosshair => "crosshair"
    @spec.Move => "move"
    @spec.Grab => "grab"
    @spec.ResizeH => "ew-resize"
    @spec.ResizeV => "ns-resize"
    @spec.NotAllowed => "not-allowed"
    @spec.Hidden => "none"
  }
}

///|
/// Execute a `@spec.HostCmd` on the browser host. Returns `true` if handled.
pub fn exec_host_cmd(cmd : @spec.HostCmd) -> Bool {
  match cmd {
    @spec.SetTitle(title) => {
      js_set_title(title)
      true
    }
    @spec.SetCursor(cursor) => {
      js_set_cursor(cursor_css(cursor))
      true
    }
    @spec.CopyText(text) => {
      js_copy_text(text)
      true
    }
    @spec.OpenUrl(url) => {
      js_open_url(url)
      true
    }
    @spec.SetFullscreen(on) => {
      js_set_fullscreen(on)
      true
    }
    _ => false
  }
}

///|
extern "js" fn js_set_title(title : String) -> Unit =
  #| (title) => {
  #|   if (typeof document !== "undefined") document.title = title;
  #| }

///|
extern "js" fn js_set_cursor(cursor : String) -> Unit =
  #| (cursor) => {
  #|   if (typeof document !== "undefined" && document.body) {
  #|     document.body.style.cursor = cursor;
  #|   }
  #| }

///|
extern "js" fn js_copy_text(text : String) -> Unit =
  #| (text) => {
  #|   if (typeof navigator !== "undefined" && navigator.clipboard && navigator.clipboard.writeText) {
  #|     navigator.clipboard.writeText(text).catch(() => {});
  #|   }
  #| }

///|
extern "js" fn js_open_url(url : String) -> Unit =
  #| (url) => {
  #|   if (typeof globalThis.open === "function") {
  #|     globalThis.open(url, "_blank", "noopener,noreferrer");
  #|   }
  #| }

///|
extern "js" fn js_set_fullscreen(on : Bool) -> Unit =
  #| (on) => {
  #|   if (typeof document === "undefined") return;
  #|   if (on && document.documentElement && document.documentElement.requestFullscreen) {
  #|     document.documentElement.requestFullscreen().catch(() => {});
  #|   } else if (!on && document.fullscreenElement && document.exitFullscreen) {
  #|     document.exitFullscreen().catch(() => {});
  #|   }
  #| }
