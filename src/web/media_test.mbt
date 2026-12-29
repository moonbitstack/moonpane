// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "resolve_theme_mode handles system, scheduled, and forced high contrast" {
  assert_eq(
    @web.resolve_theme_mode(@spec.System, @web.MediaState::new(dark=true)),
    @spec.Dark,
  )
  assert_eq(
    @web.resolve_theme_mode(@spec.System, @web.MediaState::new(dark=false)),
    @spec.Light,
  )
  assert_eq(
    @web.resolve_theme_mode(
      @spec.Light,
      @web.MediaState::new(high_contrast=true),
    ),
    @spec.HighContrast,
  )
  let sched = @spec.Scheduled(light_hour=7, dark_hour=19)
  assert_eq(
    @web.resolve_theme_mode(sched, @web.MediaState::new(), hour=21),
    @spec.Dark,
  )
  assert_eq(
    @web.resolve_theme_mode(sched, @web.MediaState::new(), hour=10),
    @spec.Light,
  )
}

///|
test "MemoryPicker implements FilePicker and MediaWatcher implements Closable" {
  let picker = @web.MemoryPicker::new(next_open=Some("notes.md"))
  assert_eq(@web.FilePicker::pick_open(picker, ".md"), Some("notes.md"))
  assert_eq(@web.FilePicker::pick_open(picker, ".md"), None)
  assert_true(@web.FilePicker::pick_save(picker, "out.txt", "hello"))
  assert_eq(picker.saved(), [("out.txt", "hello")])
  assert_eq(@web.cursor_css(@spec.ResizeH), "ew-resize")
  assert_eq(@web.cursor_css(@spec.Hidden), "none")

  let watcher = @web.MediaWatcher::new()
  assert_false(watcher.is_closed())
  @moonsync.Closable::close_sync(watcher)
  assert_true(watcher.is_closed())
}
