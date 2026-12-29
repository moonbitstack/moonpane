// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Snapshot of CSS Media Queries Level 5 preferences.
#derive(Eq, Debug)
pub struct MediaState {
  dark : Bool
  reduced_motion : Bool
  high_contrast : Bool
}

///|
/// Construct a `MediaState`.
pub fn MediaState::new(
  dark~ : Bool = false,
  reduced_motion~ : Bool = false,
  high_contrast~ : Bool = false,
) -> MediaState {
  { dark, reduced_motion, high_contrast, }
}

///|
/// Resolve a `@spec.ThemeMode` against live media state and local hour.
pub fn resolve_theme_mode(
  mode : @spec.ThemeMode,
  media : MediaState,
  hour~ : Int32 = 12,
) -> @spec.ThemeMode {
  if media.high_contrast {
    return @spec.HighContrast
  }
  if mode.is_dark(system_dark=media.dark, hour~) {
    @spec.Dark
  } else {
    @spec.Light
  }
}

///|
/// Tracks `prefers-color-scheme`, `prefers-reduced-motion`, and `forced-colors`
/// plus `sessionStorage` theme persistence.
pub struct MediaWatcher {
  storage_key : String
  mut mode : @spec.ThemeMode
  mut closed : Bool
}

///|
/// Create a `MediaWatcher` with optional `sessionStorage` key.
pub fn MediaWatcher::new(
  storage_key~ : String = "moonpane-theme",
  mode~ : @spec.ThemeMode = @spec.System,
) -> MediaWatcher {
  { storage_key, mode, closed: false, }
}

///|
/// Read the current browser media query flags.
pub fn MediaWatcher::read(_self : MediaWatcher) -> MediaState {
  MediaState::new(
    dark=js_media_match("(prefers-color-scheme: dark)"),
    reduced_motion=js_media_match("(prefers-reduced-motion: reduce)"),
    high_contrast=js_media_match("(forced-colors: active)"),
  )
}

///|
/// Apply the configured theme mode to `<html data-theme>` and persist choice.
pub fn MediaWatcher::apply(
  self : MediaWatcher,
  mode : @spec.ThemeMode,
  hour~ : Int32 = 12,
) -> @spec.ThemeMode {
  self.mode = mode
  let resolved = resolve_theme_mode(mode, self.read(), hour~)
  let label = match resolved {
    @spec.Dark => "dark"
    @spec.HighContrast => "high-contrast"
    _ => "light"
  }
  js_set_theme(self.storage_key, label)
  resolved
}

///|
/// Current persisted theme preference.
pub fn MediaWatcher::mode(self : MediaWatcher) -> @spec.ThemeMode {
  self.mode
}

///|
/// Whether the watcher has been closed.
pub fn MediaWatcher::is_closed(self : MediaWatcher) -> Bool {
  self.closed
}

///|
pub impl @moonsync.Closable for MediaWatcher with fn close_sync(self) {
  self.closed = true
}

///|
extern "js" fn js_media_match(query : String) -> Bool =
  #| (query) => {
  #|   if (typeof globalThis.matchMedia !== "function") return false;
  #|   return !!globalThis.matchMedia(query).matches;
  #| }

///|
extern "js" fn js_set_theme(key : String, value : String) -> Unit =
  #| (key, value) => {
  #|   if (typeof document !== "undefined" && document.documentElement) {
  #|     document.documentElement.setAttribute("data-theme", value);
  #|   }
  #|   try {
  #|     if (typeof sessionStorage !== "undefined") sessionStorage.setItem(key, value);
  #|   } catch (_e) {}
  #| }
