// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "pane_config preset defaults and element_id stripping" {
  assert_eq(@moonpane.pane_config.selector, "#app")
  assert_eq(@moonpane.pane_config.mode, Html)
  assert_eq(@moonpane.pane_config.interaction_guard, true)
  assert_eq(@moonpane.pane_config.theme_storage_key, "moonpane-theme")
  assert_eq(@moonpane.pane_config.capture_wheel, true)
  assert_eq(@moonpane.pane_config.element_id(), "app")
  assert_eq(
    @moonpane.PaneConfig::new(selector="viewport").element_id(),
    "viewport",
  )
}

///|
test "PaneConfig::resolve follows moonknob Extra and Base precedence" {
  let base = @moonpane.PaneConfig::new(
    selector="#canvas",
    mode=Canvas2d,
    interaction_guard=false,
    theme_storage_key="custom-theme",
    capture_wheel=false,
  )
  let by_extra = @moonpane.PaneConfig::resolve(
    config=base,
    selector="#gpu",
    mode=WebGpu,
    interaction_guard=true,
  )
  assert_eq(by_extra.selector, "#gpu")
  assert_eq(by_extra.mode, WebGpu)
  assert_eq(by_extra.interaction_guard, true)
  assert_eq(by_extra.theme_storage_key, "custom-theme")
  assert_eq(by_extra.capture_wheel, false)
  let by_base = @moonpane.PaneConfig::resolve(
    config=base,
    selector="#gpu",
    mode=WebGpu,
    wins=Base,
  )
  assert_eq(by_base.selector, "#canvas")
  assert_eq(by_base.mode, Canvas2d)
}

///|
test "PaneConfig::resolve reports clashes via Warn and supports Handle" {
  let base = @moonpane.PaneConfig::new(selector="#app", mode=Html)
  let warnings : Array[String] = []
  let resolved = @moonpane.PaneConfig::resolve(
    config=base,
    selector="#app",
    mode=Offscreen,
    clash=Warn(line => warnings.push(line)),
  )
  assert_eq(resolved.mode, Offscreen)
  assert_eq(warnings.length(), 1)
  assert_eq(warnings[0].contains("mode"), true)
  let kept = @moonpane.PaneConfig::resolve(
    config=base,
    mode=WebGpu,
    clash=Handle(sides => sides.base),
  )
  assert_eq(kept.mode, Html)
}

///|
test "re-exported root facade types work without subpackage imports" {
  let router = @moonpane.MemoryRouter::new(initial=@moonpane.Route::new("/"))
  @moonpane.RouteHost::push(router, @moonpane.Route::new("/docs", hash="api"))
  assert_eq(@moonpane.RouteHost::current(router).to_url(), "/docs#api")
  let bridge = @moonpane.OffscreenBridge::new("gpu")
  assert_eq(bridge.state(), MainThread)
  assert_eq(
    bridge.surface_handle(),
    @spec.SurfaceHandle::WebCanvas(selector="#gpu"),
  )
}
