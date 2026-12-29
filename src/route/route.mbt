// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Parsed browser URL route.
#derive(Eq, Debug)
pub struct Route {
  path : String
  query : String
  hash : String
}

///|
/// Construct a `Route`.
pub fn Route::new(
  path : String,
  query~ : String = "",
  hash~ : String = "",
) -> Route {
  let clean_path = if path.is_empty() { "/" } else { path }
  { path: clean_path, query, hash, }
}

///|
/// Parse a relative URL path (`path?query#hash`) into a `Route`.
pub fn parse_route(url : String) -> Route {
  let mut hash_idx = -1
  let mut query_idx = -1
  for i in 0..<url.length() {
    let ch = url[i].to_int()
    if ch == 35 && hash_idx < 0 {
      hash_idx = i
    } else if ch == 63 && query_idx < 0 && hash_idx < 0 {
      query_idx = i
    }
  }
  let before_hash = if hash_idx >= 0 { url[:hash_idx].to_owned() } else { url }
  let hash = if hash_idx >= 0 && hash_idx + 1 < url.length() {
    url[hash_idx + 1:].to_owned()
  } else {
    ""
  }
  let path = if query_idx >= 0 {
    before_hash[:query_idx].to_owned()
  } else {
    before_hash
  }
  let query = if query_idx >= 0 && query_idx + 1 < before_hash.length() {
    before_hash[query_idx + 1:].to_owned()
  } else {
    ""
  }
  Route::new(path, query~, hash~)
}

///|
/// Serialize a `Route` back into `path?query#hash`.
pub fn Route::to_url(self : Route) -> String {
  let sb = StringBuilder()
  sb.write_string(self.path)
  if !self.query.is_empty() {
    sb.write_char('?')
    sb.write_string(self.query)
  }
  if !self.hash.is_empty() {
    sb.write_char('#')
    sb.write_string(self.hash)
  }
  sb.to_string()
}

///|
/// Determine whether an anchor click should be intercepted for SPA navigation.
/// Preserves modifier clicks, middle clicks, and external links.
pub fn should_intercept_link(
  href : String,
  origin : String,
  ctrl~ : Bool = false,
  meta~ : Bool = false,
  shift~ : Bool = false,
  alt~ : Bool = false,
  button~ : Int32 = 0,
) -> Bool {
  if ctrl || meta || shift || alt || button != 0 || href.is_empty() {
    return false
  }
  if href.has_prefix("/") && !href.has_prefix("//") {
    return true
  }
  if href.has_prefix("#") || href.has_prefix("?") {
    return true
  }
  !origin.is_empty() && href.has_prefix(origin)
}

///|
/// Open seam unifying real History API routing and headless test routers.
pub(open) trait RouteHost {
  fn current(Self) -> Route
  fn push(Self, Route) -> Unit
  fn replace(Self, Route) -> Unit
  fn back(Self) -> Bool
  fn forward(Self) -> Bool
}

///|
/// Pure in-memory `RouteHost` implementation for unit tests and SSR.
pub struct MemoryRouter {
  mut stack : Array[Route]
  mut cursor : Int32
}

///|
/// Create a `MemoryRouter` initialized at `initial`.
pub fn MemoryRouter::new(initial~ : Route = Route::new("/")) -> MemoryRouter {
  { stack: [initial], cursor: 0, }
}

///|
/// Number of entries currently in the history stack.
pub fn MemoryRouter::len(self : MemoryRouter) -> Int32 {
  self.stack.length()
}

///|
pub impl RouteHost for MemoryRouter with fn current(self) {
  self.stack[self.cursor]
}

///|
pub impl RouteHost for MemoryRouter with fn push(self, route) {
  let next : Array[Route] = []
  for i in 0..<=self.cursor {
    next.push(self.stack[i])
  }
  next.push(route)
  self.stack = next
  self.cursor = next.length() - 1
}

///|
pub impl RouteHost for MemoryRouter with fn replace(self, route) {
  self.stack[self.cursor] = route
}

///|
pub impl RouteHost for MemoryRouter with fn back(self) {
  if self.cursor > 0 {
    self.cursor -= 1
    true
  } else {
    false
  }
}

///|
pub impl RouteHost for MemoryRouter with fn forward(self) {
  if self.cursor + 1 < self.stack.length() {
    self.cursor += 1
    true
  } else {
    false
  }
}

///|
/// Browser History API `RouteHost` implementation.
pub struct BrowserRouter {}

///|
/// Construct a `BrowserRouter` handle.
pub fn BrowserRouter::new() -> BrowserRouter {
  BrowserRouter::{ }
}

///|
pub impl RouteHost for BrowserRouter with fn current(_self) {
  parse_route(js_location_url())
}

///|
pub impl RouteHost for BrowserRouter with fn push(_self, route) {
  js_history_push(route.to_url())
}

///|
pub impl RouteHost for BrowserRouter with fn replace(_self, route) {
  js_history_replace(route.to_url())
}

///|
pub impl RouteHost for BrowserRouter with fn back(_self) {
  js_history_go(-1)
  true
}

///|
pub impl RouteHost for BrowserRouter with fn forward(_self) {
  js_history_go(1)
  true
}

///|
extern "js" fn js_location_url() -> String =
  #| () => {
  #|   if (typeof globalThis.location === "undefined") return "/";
  #|   const l = globalThis.location;
  #|   return (l.pathname || "/") + (l.search || "") + (l.hash || "");
  #| }

///|
extern "js" fn js_history_push(url : String) -> Unit =
  #| (url) => {
  #|   if (typeof globalThis.history !== "undefined" && globalThis.history.pushState) {
  #|     globalThis.history.pushState(null, "", url);
  #|   }
  #| }

///|
extern "js" fn js_history_replace(url : String) -> Unit =
  #| (url) => {
  #|   if (typeof globalThis.history !== "undefined" && globalThis.history.replaceState) {
  #|     globalThis.history.replaceState(null, "", url);
  #|   }
  #| }

///|
extern "js" fn js_history_go(delta : Int32) -> Unit =
  #| (delta) => {
  #|   if (typeof globalThis.history !== "undefined" && globalThis.history.go) {
  #|     globalThis.history.go(delta);
  #|   }
  #| }
