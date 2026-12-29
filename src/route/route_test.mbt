// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "parse_route and to_url round-trip path, query, and hash" {
  let r = @route.parse_route("/docs/guide?lang=zh#top")
  assert_eq(r.path, "/docs/guide")
  assert_eq(r.query, "lang=zh")
  assert_eq(r.hash, "top")
  assert_eq(r.to_url(), "/docs/guide?lang=zh#top")
  assert_eq(@route.parse_route("").path, "/")
}

///|
test "should_intercept_link respects modifiers, middle click, and external origins" {
  let origin = "https://moonpane.local"
  assert_true(@route.should_intercept_link("/guide", origin))
  assert_true(@route.should_intercept_link("#intro", origin))
  assert_true(
    @route.should_intercept_link("https://moonpane.local/api", origin),
  )
  assert_false(@route.should_intercept_link("/guide", origin, ctrl=true))
  assert_false(@route.should_intercept_link("/guide", origin, meta=true))
  assert_false(@route.should_intercept_link("/guide", origin, button=1))
  assert_false(@route.should_intercept_link("//cdn.example.com/a", origin))
  assert_false(@route.should_intercept_link("https://other.example/x", origin))
}

///|
test "MemoryRouter implements RouteHost push, replace, back, and forward" {
  let r = @route.MemoryRouter::new(initial=@route.Route::new("/"))
  assert_eq(@route.RouteHost::current(r).path, "/")
  @route.RouteHost::push(r, @route.Route::new("/a"))
  @route.RouteHost::push(r, @route.Route::new("/b"))
  assert_eq(r.len(), 3)
  assert_true(@route.RouteHost::back(r))
  assert_eq(@route.RouteHost::current(r).path, "/a")
  @route.RouteHost::replace(r, @route.Route::new("/a2"))
  assert_eq(@route.RouteHost::current(r).path, "/a2")
  assert_true(@route.RouteHost::forward(r))
  assert_eq(@route.RouteHost::current(r).path, "/b")
  assert_false(@route.RouteHost::forward(r))
  assert_true(@route.RouteHost::back(r))
  @route.RouteHost::push(r, @route.Route::new("/c"))
  assert_eq(r.len(), 3)
  assert_eq(@route.RouteHost::current(r).path, "/c")
}
