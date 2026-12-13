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

///|
test "render_frame_html maps expanded semantic roles" {
  let vp = @spec.Viewport::new(320.0, 200.0, cols=40, rows=12)
  let rect = @moonmath.Rect::new(
    @moonmath.Vec2::new(Float::from_double(0.0), Float::from_double(0.0)),
    @moonmath.Vec2::new(Float::from_double(100.0), Float::from_double(24.0)),
  )
  let frame = @spec.Frame::new(vp, semantic=[
    @spec.SemanticNode::new(
      "sw",
      @spec.Switch,
      rect,
      label="Dark",
      checked=true,
    ),
    @spec.SemanticNode::new(
      "lk",
      @spec.Link,
      rect,
      label="Docs",
      value="https://mooncakes.io",
    ),
    @spec.SemanticNode::new(
      "pg",
      @spec.Progress,
      rect,
      label="50%",
      value="0.5",
    ),
    @spec.SemanticNode::new("bd", @spec.Badge, rect, label="LTS"),
    @spec.SemanticNode::new("sp", @spec.Separator, rect),
  ])
  let markup = @surf.render_frame_html(frame)
  assert_true(markup.contains("<label id=\"sw\""))
  assert_true(markup.contains("checked"))
  assert_true(
    markup.contains("<a id=\"lk\" href=\"https://mooncakes.io\">Docs</a>"),
  )
  assert_true(markup.contains("<progress id=\"pg\" value=\"0.5\""))
  assert_true(markup.contains("<span id=\"bd\" class=\"badge\">LTS</span>"))
  assert_true(markup.contains("<hr id=\"sp\" />"))
}

///|
test "surf backends expose WebCanvas SurfaceHandle and parse IME/touch/drop" {
  let vp = @spec.Viewport::new(320.0, 200.0)
  let html_b = @surf.SurfHtmlBackend::new(vp)
  let canvas_b = @surf.SurfCanvasBackend::new(vp)
  assert_eq(html_b.surface_handle(), @spec.WebCanvas(selector="#moonsurf"))
  assert_eq(
    canvas_b.surface_handle(selector="#pane"),
    @spec.WebCanvas(selector="#pane"),
  )
  let evs = @surf.parse_surf_events(
    "preedit 0 2 nihao\ncommit 你好\ntouch 1 down 10 20\ndrop 5 6 /tmp/a.txt\n",
  )
  assert_eq(evs.length(), 4)
  assert_eq(
    evs[0],
    @spec.ImePreedit(text="nihao", cursor_start=0, cursor_end=2),
  )
  assert_eq(evs[1], @spec.ImeCommit("你好"))
  assert_eq(
    evs[2],
    @spec.Touch(
      id=1,
      kind=@spec.Down,
      x=10.0,
      y=20.0,
      pressure=1.0,
      mods=@spec.Modifiers::none(),
    ),
  )
  assert_eq(evs[3], @spec.FileDrop(paths=["/tmp/a.txt"], x=5.0, y=6.0))
}
