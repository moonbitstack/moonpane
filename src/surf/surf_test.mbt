///|
test "surf html and canvas backends render moonsurf frames" {
  let vp = @spec.Viewport::new(320.0, 120.0, cols=20, rows=4)
  let rect = @moonmath.Rect::new(
    @moonmath.Vec2::new(Float::from_double(10.0), Float::from_double(10.0)),
    @moonmath.Vec2::new(Float::from_double(110.0), Float::from_double(40.0)),
  )
  let sem = @spec.SemanticNode::new(
    "go",
    @spec.Button,
    rect,
    label="Run",
    style=@spec.SemStyle::new(bg=Some(@moonrgba.Color::rgb(37, 99, 235))),
  )
  let frame = @spec.Frame::new(vp, semantic=[sem])

  let html_b = @surf.SurfHtmlBackend::new(vp)
  try! @spec.Backend::present(html_b, frame)
  assert_true(html_b.last_html().contains("<button id=\"go\""))
  assert_true(html_b.last_html().contains(">Run</button>"))

  let canvas_b = @surf.SurfCanvasBackend::new(vp)
  try! @spec.Backend::present(canvas_b, frame)
  assert_true(canvas_b.last_ops().length() >= 1)
}

///|
test "parse_surf_events translates browser lines to moonsurf events" {
  let evs = @surf.parse_surf_events("key Tab\ntext a\ndown 12 24\ntheme dark\n")
  assert_eq(evs.length(), 4)
  assert_eq(
    evs[0],
    @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
  )
  assert_eq(evs[1], @spec.Text("a"))
  assert_eq(evs[3], @spec.ThemeChanged(@spec.Dark))
}
