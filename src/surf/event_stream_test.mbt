///|
/// A viewport wide enough to place anything the tests put in a frame.
fn viewport() -> @spec.Viewport {
  @spec.Viewport::new(320.0, 200.0, cols=40, rows=12)
}

///|
/// A rectangle at a fixed place, so a node is only about its role and label.
fn box() -> @moonmath.Rect {
  @moonmath.Rect::new(
    @moonmath.Vec2::new(Float::from_double(0.0), Float::from_double(0.0)),
    @moonmath.Vec2::new(Float::from_double(100.0), Float::from_double(24.0)),
  )
}

///|
test "blank lines and verbs this side does not know are skipped" {
  assert_eq(@surf.parse_surf_events("").length(), 0)
  assert_eq(@surf.parse_surf_events("\n \n\t\n").length(), 0)
  assert_eq(
    @surf.parse_surf_events("drag 1 2\npinch 3 4\nnonsense\n").length(),
    0,
  )
  assert_eq(@surf.parse_surf_events("key\nmove 1\nwheel 2\n").length(), 0)
}

///|
test "a pointer line carries its kind and its coordinates" {
  let events = @surf.parse_surf_events(
    "down 12.5 -4\nup 13 -5\nmove 20 30\nwheel -0.5 120\n",
  )
  assert_eq(events.length(), 4)
  match events[0] {
    @spec.Pointer(kind~, x~, y~, button~, ..) => {
      assert_eq(kind, @spec.Down)
      assert_eq(x, 12.5)
      assert_eq(y, -4)
      assert_eq(button, Some(@spec.Primary))
    }
    _ => abort("a press is a pointer")
  }
  match events[2] {
    @spec.Pointer(kind~, button~, ..) => {
      assert_eq(kind, @spec.Move)
      assert_eq(button, None)
    }
    _ => abort("a move is a pointer")
  }
  match events[3] {
    @spec.Wheel(dx~, dy~, ..) => {
      assert_eq(dx, -0.5)
      assert_eq(dy, 120)
    }
    _ => abort("a wheel is a wheel")
  }
}

///|
test "the theme line has two named readings and a fallback to light" {
  let events = @surf.parse_surf_events(
    "theme dark\ntheme high_contrast\ntheme nope\n",
  )
  assert_eq(events.length(), 3)
  assert_eq(events[0], @spec.ThemeChanged(@spec.Dark))
  assert_eq(events[1], @spec.ThemeChanged(@spec.HighContrast))
  assert_eq(events[2], @spec.ThemeChanged(@spec.Light))
}

///|
test "focus accepts both spellings of yes" {
  let events = @surf.parse_surf_events("focus 1\nfocus true\nfocus 0\n")
  assert_eq(events.length(), 3)
  assert_eq(events[0], @spec.Focus(true))
  assert_eq(events[1], @spec.Focus(true))
  assert_eq(events[2], @spec.Focus(false))
}

///|
test "a key name becomes a key, a letter becomes itself, a word stays unknown" {
  let events = @surf.parse_surf_events("key Tab\nkey j\nkey F13\n")
  assert_eq(events.length(), 3)
  assert_eq(
    events[0],
    @spec.KeyDown(key=@spec.Tab, mods=@spec.Modifiers::none(), repeat=false),
  )
  match events[1] {
    @spec.KeyDown(key~, ..) => assert_eq(key, @spec.Key::Char('j'))
    _ => abort("a key down is a key down")
  }
  match events[2] {
    @spec.KeyDown(key~, ..) => assert_eq(key, @spec.Key::Unknown("F13"))
    _ => abort("a key down is a key down")
  }
}

///|
test "a heading keeps its level inside the six the document has" {
  let frame = @spec.Frame::new(viewport(), semantic=[
    @spec.SemanticNode::new("h9", @spec.Heading(9), box(), label="Deep"),
    @spec.SemanticNode::new("h0", @spec.Heading(0), box(), label="Shallow"),
  ])
  let markup = @surf.render_frame_html(frame)
  assert_true(markup.contains("<h6 id=\"h9\""))
  assert_true(markup.contains("<h1 id=\"h0\""))
}

///|
test "markup written from a frame escapes what a label contains" {
  let frame = @spec.Frame::new(viewport(), semantic=[
    @spec.SemanticNode::new("t", @spec.Text, box(), label="<b>&\"quoted\"</b>"),
  ])
  let markup = @surf.render_frame_html(frame)
  assert_true(markup.contains("&lt;b&gt;&amp;&quot;quoted&quot;&lt;/b&gt;"))
  assert_true(!markup.contains("<b>"))
}

///|
test "a disabled control says so, and an enabled one does not" {
  let frame = @spec.Frame::new(viewport(), semantic=[
    @spec.SemanticNode::new(
      "off",
      @spec.Button,
      box(),
      label="Stop",
      disabled=true,
    ),
    @spec.SemanticNode::new("on", @spec.Button, box(), label="Go"),
  ])
  let markup = @surf.render_frame_html(frame)
  assert_true(
    markup.contains(
      "<button id=\"off\" role=\"button\" aria-label=\"Stop\" aria-disabled=\"true\" disabled>Stop</button>",
    ),
  )
  assert_true(
    markup.contains(
      "<button id=\"on\" role=\"button\" aria-label=\"Go\">Go</button>",
    ),
  )
}
