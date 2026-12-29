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
    style=@spec.SemStyle::new(bg=@moonrgba.Color::rgb(37, 99, 235)),
  )
  let frame = @spec.Frame::new(vp, title="Pane", semantic=[sem])

  let html_b = @surf.SurfHtmlBackend::new(vp)
  try! @spec.Backend::present(html_b, frame)
  assert_true(html_b.last_html().contains("role=\"application\""))
  assert_true(html_b.last_html().contains("aria-label=\"Pane\""))
  assert_true(
    html_b
    .last_html()
    .contains("<button id=\"go\" role=\"button\" aria-label=\"Run\""),
  )
  assert_true(html_b.last_html().contains(">Run</button>"))
  assert_true(html_b.last_a11y() is Some(_))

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
    markup.contains(
      "<a id=\"lk\" href=\"https://mooncakes.io\" role=\"link\" aria-label=\"Docs\">Docs</a>",
    ),
  )
  assert_true(markup.contains("<progress id=\"pg\" value=\"0.5\""))
  assert_true(
    markup.contains(
      "<span id=\"bd\" class=\"badge\" role=\"status\" aria-label=\"LTS\" aria-live=\"polite\">LTS</span>",
    ),
  )
  assert_true(markup.contains("<hr id=\"sp\" role=\"separator\" />"))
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

///|
test "render_frame_html emits WAI-ARIA attributes and live announcements" {
  let vp = @spec.Viewport::new(320.0, 200.0)
  let rect = @moonmath.Rect::new(
    @moonmath.Vec2::new(0.0, 0.0),
    @moonmath.Vec2::new(100.0, 24.0),
  )
  let frame = @spec.Frame::new(
    vp,
    semantic=[
      @spec.SemanticNode::new("h", @spec.Heading(2), rect, label="Title"),
      @spec.SemanticNode::new(
        "cb",
        @spec.Checkbox,
        rect,
        label="Agree",
        checked=true,
      ),
      @spec.SemanticNode::new(
        "off",
        @spec.Button,
        rect,
        label="Disabled",
        disabled=true,
      ),
      @spec.SemanticNode::new(
        "pg",
        @spec.Progress,
        rect,
        label="Upload",
        value="0.75",
      ),
      @spec.SemanticNode::new("bd", @spec.Badge, rect, label="Live"),
    ],
    host_cmds=[@spec.HostCmd::Announce("Saved!")],
  )
  let html = @surf.render_frame_html(frame)
  assert_true(
    html.contains("role=\"heading\" aria-label=\"Title\" aria-level=\"2\""),
  )
  assert_true(
    html.contains(
      "role=\"checkbox\" aria-label=\"Agree\" aria-checked=\"true\"",
    ),
  )
  assert_true(html.contains("aria-disabled=\"true\""))
  assert_true(
    html.contains(
      "role=\"progressbar\" aria-label=\"Upload\" aria-valuenow=\"0.75\"",
    ),
  )
  assert_true(html.contains("aria-live=\"polite\""))
  assert_true(
    html.contains(
      "class=\"moonsurf-live\" role=\"status\" aria-live=\"polite\">Saved!</div>",
    ),
  )
}

///|
test "lower_text_selection and SurfCanvasBackend::present_selection handle LTR, RTL, and IME caret" {
  let ltr_ops = @surf.lower_text_selection(
    "hello",
    @spec.TextSelection::range(1, 3),
    origin_x=10.0,
    origin_y=20.0,
    cell_width=8.0,
    line_height=16.0,
  )
  assert_eq(ltr_ops.length(), 2)
  match ltr_ops[0] {
    @surf.FillSelectionRect(x~, y~, w~, h~, rtl~, ..) => {
      assert_eq(x, 18.0)
      assert_eq(y, 20.0)
      assert_eq(w, 16.0)
      assert_eq(h, 16.0)
      assert_eq(rtl, false)
    }
    _ => abort("expected FillSelectionRect")
  }
  match ltr_ops[1] {
    @surf.DrawCaret(x~, y~, h~, rtl~, ..) => {
      assert_eq(x, 34.0)
      assert_eq(y, 20.0)
      assert_eq(h, 16.0)
      assert_eq(rtl, false)
    }
    _ => abort("expected DrawCaret")
  }

  let rtl_ops = @surf.lower_text_selection(
    "שלום",
    @spec.TextSelection::range(0, 2),
    origin_x=0.0,
    origin_y=0.0,
    cell_width=10.0,
    line_height=20.0,
    rtl_base=true,
  )
  assert_eq(rtl_ops.length(), 2)
  match rtl_ops[0] {
    @surf.FillSelectionRect(x~, w~, rtl~, ..) => {
      assert_eq(x, 20.0)
      assert_eq(w, 20.0)
      assert_eq(rtl, true)
    }
    _ => abort("expected RTL FillSelectionRect")
  }
  match rtl_ops[1] {
    @surf.DrawCaret(x~, rtl~, ..) => {
      assert_eq(x, 20.0)
      assert_eq(rtl, true)
    }
    _ => abort("expected RTL DrawCaret")
  }

  let vp = @spec.Viewport::new(320.0, 200.0)
  let ime_rect = @moonmath.Rect::new(
    @moonmath.Vec2::new(24.0, 40.0),
    @moonmath.Vec2::new(2.0, 18.0),
  )
  let frame = @spec.Frame::new(vp, ime_cursor_rect=ime_rect)
  let canvas = @surf.SurfCanvasBackend::new(vp)
  try! @spec.Backend::present(canvas, frame)
  canvas.present_selection("ab", @spec.TextSelection::collapsed(1))
  assert_eq(canvas.last_ops().length(), 2)
}

///|
test "surf parses PointerInput and KeyUp, lowers IME preedit, and renders expanded roles" {
  let evs = @surf.parse_surf_events(
    "pointer 7 pen down 12.5 34.5 0.65 10 -5\nkeyup Enter\n",
  )
  assert_eq(evs.length(), 2)
  match evs[0] {
    @spec.PointerInput(
      pointer_id~,
      device~,
      kind~,
      x~,
      y~,
      pressure~,
      tilt_x~,
      tilt_y~,
      ..
    ) => {
      assert_eq(pointer_id, 7)
      assert_eq(device, @spec.Pen)
      assert_eq(kind, @spec.Down)
      assert_eq(x, 12.5)
      assert_eq(y, 34.5)
      assert_eq(pressure, 0.65)
      assert_eq(tilt_x, 10.0)
      assert_eq(tilt_y, -5.0)
    }
    _ => abort("expected PointerInput")
  }
  assert_eq(evs[1], @spec.KeyUp(key=@spec.Enter, mods=@spec.Modifiers::none()))

  let preedit = @surf.lower_ime_preedit("你好", origin_x=4.0, origin_y=8.0)
  match preedit {
    @surf.DrawPreedit(x~, y~, w~, text~, ..) => {
      assert_eq(x, 4.0)
      assert_eq(y, 8.0)
      assert_eq(w, 16.0)
      assert_eq(text, "你好")
    }
    _ => abort("expected DrawPreedit")
  }

  let vp = @spec.Viewport::new(320.0, 200.0)
  let rect = @moonmath.Rect::new(
    @moonmath.Vec2::new(0.0, 0.0),
    @moonmath.Vec2::new(80.0, 24.0),
  )
  let frame = @spec.Frame::new(vp, semantic=[
    @spec.SemanticNode::new("sl", @spec.Slider, rect, label="Vol", value="0.5"),
    @spec.SemanticNode::new(
      "cp",
      @spec.ColorPicker,
      rect,
      label="Ink",
      value="#ff0000",
    ),
    @spec.SemanticNode::new("tb", @spec.Table, rect),
    @spec.SemanticNode::new("ls", @spec.List, rect, children=[
      @spec.SemanticNode::new("li", @spec.ListItem, rect, label="One"),
    ]),
    @spec.SemanticNode::new("cv", @spec.CanvasSlot, rect),
    @spec.SemanticNode::new(
      "im",
      @spec.Image,
      rect,
      label="Logo",
      value="/logo.png",
    ),
  ])
  let html = @surf.render_frame_html(frame)
  assert_true(html.contains("<input type=\"range\" id=\"sl\""))
  assert_true(html.contains("<input type=\"color\" id=\"cp\""))
  assert_true(html.contains("<table id=\"tb\""))
  assert_true(html.contains("<ul id=\"ls\""))
  assert_true(html.contains("<li id=\"li\""))
  assert_true(html.contains("<canvas id=\"cv\""))
  assert_true(html.contains("draggable=\"false\""))
}
