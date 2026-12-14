///|
fn esc_html(text : String) -> String {
  let sb = StringBuilder()
  for i in 0..<text.length() {
    let ch = text[i].to_int().unsafe_to_char()
    match ch {
      '&' => sb.write_string("&amp;")
      '<' => sb.write_string("&lt;")
      '>' => sb.write_string("&gt;")
      '"' => sb.write_string("&quot;")
      _ => sb.write_char(ch)
    }
  }
  sb.to_string()
}

///|
fn css_color(c : @moonrgba.Color) -> String {
  let (r, g, b) = c.rgb8()
  "rgba(\{r},\{g},\{b},\{c.alpha})"
}

///|
/// Render WAI-ARIA attributes for a single `@spec.A11yNode`.
pub fn render_a11y_attrs(
  node : @spec.A11yNode,
  heading_level~ : Int32 = 0,
) -> String {
  let sb = StringBuilder()
  sb.write_string("role=\"\{esc_html(node.role)}\"")
  if !node.name.is_empty() {
    sb.write_string(" aria-label=\"\{esc_html(node.name)}\"")
  }
  if heading_level > 0 {
    sb.write_string(" aria-level=\"\{heading_level}\"")
  }
  if node.state.disabled {
    sb.write_string(" aria-disabled=\"true\"")
  }
  match node.state.checked {
    Some(true) => sb.write_string(" aria-checked=\"true\"")
    Some(false) => sb.write_string(" aria-checked=\"false\"")
    None => ()
  }
  match node.state.expanded {
    Some(true) => sb.write_string(" aria-expanded=\"true\"")
    Some(false) => sb.write_string(" aria-expanded=\"false\"")
    None => ()
  }
  if (node.role == "progressbar" || node.role == "slider") &&
    !node.value.is_empty() {
    sb.write_string(" aria-valuenow=\"\{esc_html(node.value)}\"")
  }
  if node.state.live_polite {
    sb.write_string(" aria-live=\"polite\"")
  }
  sb.to_string()
}

///|
fn render_sem_node(
  node : @spec.SemanticNode,
  a11y : @spec.A11yTree,
  sb : StringBuilder,
) -> Unit {
  let id_attr = esc_html(node.id)
  let label_esc = esc_html(node.label)
  let val_esc = esc_html(node.value)
  let heading_level = match node.role {
    @spec.Heading(level) =>
      if level < 1 {
        1
      } else if level > 6 {
        6
      } else {
        level
      }
    _ => 0
  }
  let aria_attr = match a11y.find(node.id) {
    Some(an) => " " + render_a11y_attrs(an, heading_level~)
    None => ""
  }
  let style_parts : Array[String] = []
  match node.style.bg {
    Some(c) => style_parts.push("background:" + css_color(c))
    None => ()
  }
  match node.style.fg {
    Some(c) => style_parts.push("color:" + css_color(c))
    None => ()
  }
  match node.style.border {
    Some(c) =>
      style_parts.push(
        "border:\{node.style.border_width}px solid " + css_color(c),
      )
    None => ()
  }
  if node.style.radius > 0.0 {
    style_parts.push("border-radius:\{node.style.radius}px")
  }
  let style_attr = if style_parts.is_empty() {
    ""
  } else {
    " style=\"" + style_parts.join(";") + "\""
  }
  let disabled_attr = if node.disabled { " disabled" } else { "" }
  match node.role {
    @spec.Button =>
      sb.write_string(
        "<button id=\"\{id_attr}\"\{aria_attr}\{style_attr}\{disabled_attr}>\{label_esc}</button>",
      )
    @spec.TextInput =>
      sb.write_string(
        "<input id=\"\{id_attr}\" value=\"\{val_esc}\" placeholder=\"\{label_esc}\"\{aria_attr}\{style_attr}\{disabled_attr} />",
      )
    @spec.Checkbox => {
      let checked_attr = if node.checked { " checked" } else { "" }
      sb.write_string(
        "<label id=\"\{id_attr}\"\{aria_attr}\{style_attr}><input type=\"checkbox\"\{checked_attr}\{disabled_attr} />\{label_esc}</label>",
      )
    }
    @spec.Heading(_) =>
      sb.write_string(
        "<h\{heading_level} id=\"\{id_attr}\"\{aria_attr}\{style_attr}>\{label_esc}</h\{heading_level}>",
      )
    @spec.Text =>
      sb.write_string(
        "<span id=\"\{id_attr}\"\{aria_attr}\{style_attr}>\{label_esc}</span>",
      )
    @spec.Separator | @spec.Custom("separator") =>
      sb.write_string("<hr id=\"\{id_attr}\"\{aria_attr} />")
    @spec.Switch | @spec.Radio => {
      let checked_attr = if node.checked { " checked" } else { "" }
      let kind = match node.role {
        @spec.Radio => "radio"
        _ => "checkbox"
      }
      sb.write_string(
        "<label id=\"\{id_attr}\"\{aria_attr}\{style_attr}><input type=\"\{kind}\"\{checked_attr}\{disabled_attr} />\{label_esc}</label>",
      )
    }
    @spec.Link =>
      sb.write_string(
        "<a id=\"\{id_attr}\" href=\"\{val_esc}\"\{aria_attr}\{style_attr}>\{label_esc}</a>",
      )
    @spec.Progress =>
      sb.write_string(
        "<progress id=\"\{id_attr}\" value=\"\{val_esc}\" max=\"1\"\{aria_attr}\{style_attr}>\{label_esc}</progress>",
      )
    @spec.TextArea =>
      sb.write_string(
        "<textarea id=\"\{id_attr}\" placeholder=\"\{label_esc}\"\{aria_attr}\{style_attr}\{disabled_attr}>\{val_esc}</textarea>",
      )
    @spec.Select => {
      sb.write_string(
        "<select id=\"\{id_attr}\"\{aria_attr}\{style_attr}\{disabled_attr}>",
      )
      if !val_esc.is_empty() {
        sb.write_string("<option selected>\{val_esc}</option>")
      }
      sb.write_string("</select>")
    }
    @spec.Badge =>
      sb.write_string(
        "<span id=\"\{id_attr}\" class=\"badge\"\{aria_attr}\{style_attr}>\{label_esc}</span>",
      )
    @spec.Panel => {
      sb.write_string("<section id=\"\{id_attr}\"\{aria_attr}\{style_attr}>")
      if !label_esc.is_empty() {
        sb.write_string("<h3>\{label_esc}</h3>")
      }
      for child in node.children {
        render_sem_node(child, a11y, sb)
      }
      sb.write_string("</section>")
    }
    @spec.Modal => {
      sb.write_string(
        "<dialog id=\"\{id_attr}\" open\{aria_attr}\{style_attr}>",
      )
      if !label_esc.is_empty() {
        sb.write_string("<h3>\{label_esc}</h3>")
      }
      for child in node.children {
        render_sem_node(child, a11y, sb)
      }
      sb.write_string("</dialog>")
    }
    _ => {
      sb.write_string("<div id=\"\{id_attr}\"\{aria_attr}\{style_attr}>")
      if !label_esc.is_empty() {
        sb.write_string("<span>\{label_esc}</span>")
      }
      for child in node.children {
        render_sem_node(child, a11y, sb)
      }
      sb.write_string("</div>")
    }
  }
}

///|
/// Render a `@spec.Frame` into semantic HTML5 markup with WAI-ARIA attributes.
pub fn render_frame_html(frame : @spec.Frame) -> String {
  let sb = StringBuilder()
  let a11y = @spec.A11yTree::from_frame(frame)
  let bg = css_color(frame.background)
  let root_label = match frame.title {
    Some(t) => if t.is_empty() { "" } else { " aria-label=\"\{esc_html(t)}\"" }
    None => ""
  }
  sb.write_string(
    "<div class=\"moonsurf-root\" role=\"application\"\{root_label} style=\"background:\{bg}\">",
  )
  for node in frame.semantic {
    render_sem_node(node, a11y, sb)
  }
  match frame.cells {
    Some(grid) => {
      sb.write_string("<pre class=\"moonsurf-cells\">")
      for r in 0..<grid.rows {
        for c in 0..<grid.cols {
          match grid.get(c, r) {
            Some(cell) =>
              if cell.width > 0 {
                sb.write_string(esc_html(cell.glyph))
              }
            None => ()
          }
        }
        sb.write_char('\n')
      }
      sb.write_string("</pre>")
    }
    None => ()
  }
  if !a11y.announcements.is_empty() {
    let joined = esc_html(a11y.announcements.join(" "))
    sb.write_string(
      "<div class=\"moonsurf-live\" role=\"status\" aria-live=\"polite\">\{joined}</div>",
    )
  }
  sb.write_string("</div>")
  sb.to_string()
}

///|
/// Browser HTML5 DOM backend adapter implementing `@moonsurf.Backend`.
pub struct SurfHtmlBackend {
  vp : @spec.Viewport
  mut html : String
  mut a11y : @spec.A11yTree?
}

///|
/// A markup backend for a viewport of this size.
pub fn SurfHtmlBackend::new(vp : @spec.Viewport) -> SurfHtmlBackend {
  { vp, html: "", a11y: None, }
}

///|
/// Zero-FFI surface descriptor for this HTML backend.
pub fn SurfHtmlBackend::surface_handle(
  _self : SurfHtmlBackend,
  selector~ : String = "#moonsurf",
) -> @spec.SurfaceHandle {
  @spec.SurfaceHandle::WebCanvas(selector~)
}

///|
/// The markup written by the last frame presented.
pub fn SurfHtmlBackend::last_html(self : SurfHtmlBackend) -> String {
  self.html
}

///|
/// The accessibility tree extracted from the last frame presented.
pub fn SurfHtmlBackend::last_a11y(self : SurfHtmlBackend) -> @spec.A11yTree? {
  self.a11y
}

///|
/// Which backend this is, for a frame that reports its host.
pub impl @spec.Backend for SurfHtmlBackend with fn name(_self) {
  "moonpane/surf-html"
}

///|
/// The viewport frames are laid out against.
pub impl @spec.Backend for SurfHtmlBackend with fn viewport(self) {
  self.vp
}

///|
/// Take the frame and write it out as markup.
pub impl @spec.Backend for SurfHtmlBackend with fn present(self, frame) {
  self.a11y = Some(@spec.A11yTree::from_frame(frame))
  self.html = render_frame_html(frame)
}

///|
/// Normalized Canvas2D draw operation lowered from `@spec.Frame`.
#derive(Eq, Debug)
pub(all) enum CanvasOp {
  FillRect(x~ : Double, y~ : Double, w~ : Double, h~ : Double, color~ : String)
  StrokeRect(
    x~ : Double,
    y~ : Double,
    w~ : Double,
    h~ : Double,
    width~ : Double,
    color~ : String,
  )
  FillCircle(cx~ : Double, cy~ : Double, r~ : Double, color~ : String)
  DrawText(
    x~ : Double,
    y~ : Double,
    text~ : String,
    size~ : Double,
    color~ : String,
  )
  FillSelectionRect(
    x~ : Double,
    y~ : Double,
    w~ : Double,
    h~ : Double,
    rtl~ : Bool,
    color~ : String,
  )
  DrawCaret(x~ : Double, y~ : Double, h~ : Double, rtl~ : Bool, color~ : String)
}

///|
/// Browser Canvas2D backend adapter implementing `@moonsurf.Backend`.
pub struct SurfCanvasBackend {
  vp : @spec.Viewport
  mut ops : Array[CanvasOp]
}

///|
/// A backend that lowers a frame to draw operations.
pub fn SurfCanvasBackend::new(vp : @spec.Viewport) -> SurfCanvasBackend {
  { vp, ops: [], }
}

///|
/// Zero-FFI surface descriptor for this Canvas2D backend.
pub fn SurfCanvasBackend::surface_handle(
  _self : SurfCanvasBackend,
  selector~ : String = "#moonsurf",
) -> @spec.SurfaceHandle {
  @spec.SurfaceHandle::WebCanvas(selector~)
}

///|
/// The operations lowered from the last frame presented.
pub fn SurfCanvasBackend::last_ops(self : SurfCanvasBackend) -> Array[CanvasOp] {
  self.ops.copy()
}

///|
/// Which backend this is, for a frame that reports its host.
pub impl @spec.Backend for SurfCanvasBackend with fn name(_self) {
  "moonpane/surf-canvas"
}

///|
/// The viewport frames are laid out against.
pub impl @spec.Backend for SurfCanvasBackend with fn viewport(self) {
  self.vp
}

///|
/// Take the frame and lower it to the operations a 2D context runs.
pub impl @spec.Backend for SurfCanvasBackend with fn present(self, frame) {
  let cmds = @lower.flatten(frame)
  let out : Array[CanvasOp] = []
  for cmd in cmds {
    match cmd {
      @spec.Rect(rect~, fill~, stroke~, ..) => {
        let x = rect.min().x.to_double()
        let y = rect.min().y.to_double()
        let w = rect.width().to_double()
        let h = rect.height().to_double()
        match fill {
          Some(@spec.Solid(c)) =>
            out.push(FillRect(x~, y~, w~, h~, color=css_color(c)))
          _ => ()
        }
        match stroke {
          Some(st) =>
            out.push(
              StrokeRect(
                x~,
                y~,
                w~,
                h~,
                width=st.width,
                color=css_color(st.color),
              ),
            )
          None => ()
        }
      }
      @spec.Circle(cx~, cy~, r~, fill~, ..) =>
        match fill {
          Some(@spec.Solid(c)) =>
            out.push(FillCircle(cx~, cy~, r~, color=css_color(c)))
          _ => ()
        }
      @spec.TextRun(x~, y~, text~, size~, color~, ..) =>
        out.push(DrawText(x~, y~, text~, size~, color=css_color(color)))
      _ => ()
    }
  }
  match frame.ime_cursor_rect {
    Some(rect) =>
      out.push(
        DrawCaret(
          x=rect.min().x.to_double(),
          y=rect.min().y.to_double(),
          h=rect.height().to_double(),
          rtl=false,
          color="rgba(248,250,252,1)",
        ),
      )
    None => ()
  }
  self.ops = out
}

///|
/// Lower a bidirectional `@spec.TextSelection` and caret into `CanvasOp`s.
pub fn lower_text_selection(
  text : StringView,
  sel : @spec.TextSelection,
  origin_x~ : Double = 0.0,
  origin_y~ : Double = 0.0,
  cell_width~ : Double = 8.0,
  line_height~ : Double = 16.0,
  rtl_base~ : Bool = false,
  selection_color~ : @moonrgba.Color = @moonrgba.Color::rgb(
    59,
    130,
    246,
    alpha=0.35,
  ),
  caret_color~ : @moonrgba.Color = @moonrgba.Color::rgb(248, 250, 252),
) -> Array[CanvasOp] {
  let ops : Array[CanvasOp] = []
  let sel_css = css_color(selection_color)
  let rects = @spec.selection_rects(
    text,
    sel,
    origin_x~,
    origin_y~,
    cell_width~,
    line_height~,
    rtl_base~,
  )
  for r in rects {
    ops.push(
      FillSelectionRect(
        x=r.x,
        y=r.y,
        w=r.width,
        h=r.height,
        rtl=r.rtl,
        color=sel_css,
      ),
    )
  }
  let order = @spec.logical_to_visual_order(text, rtl_base~)
  let spans = @spec.bidi_spans(text, rtl_base~)
  let is_rtl_char = fn(logical_idx : Int32) -> Bool {
    for sp in spans {
      if logical_idx >= sp.start && logical_idx < sp.stop {
        return sp.rtl
      }
    }
    rtl_base
  }
  let n = order.length()
  let (caret_x, caret_rtl) = if n == 0 || cell_width <= 0.0 {
    (origin_x, rtl_base)
  } else {
    let off = sel.focus.offset
    if off <= 0 {
      let mut vis = 0
      for i in 0..<n {
        if order[i] == 0 {
          vis = i
          break
        }
      }
      let rtl = is_rtl_char(0)
      let slot = if rtl { vis + 1 } else { vis }
      (origin_x + slot.to_double() * cell_width, rtl)
    } else if off >= n {
      let mut vis = n - 1
      for i in 0..<n {
        if order[i] == n - 1 {
          vis = i
          break
        }
      }
      let rtl = is_rtl_char(n - 1)
      let slot = if rtl { vis } else { vis + 1 }
      (origin_x + slot.to_double() * cell_width, rtl)
    } else {
      let mut vis = 0
      for i in 0..<n {
        if order[i] == off {
          vis = i
          break
        }
      }
      let rtl = is_rtl_char(off)
      let slot = match (rtl, sel.focus.affinity) {
        (false, @spec.Downstream) => vis
        (false, @spec.Upstream) => vis + 1
        (true, @spec.Downstream) => vis + 1
        (true, @spec.Upstream) => vis
      }
      (origin_x + slot.to_double() * cell_width, rtl)
    }
  }
  ops.push(
    DrawCaret(
      x=caret_x,
      y=origin_y,
      h=line_height,
      rtl=caret_rtl,
      color=css_color(caret_color),
    ),
  )
  ops
}

///|
/// Lower and append bidi text selection highlights and caret onto this backend's op list.
pub fn SurfCanvasBackend::present_selection(
  self : SurfCanvasBackend,
  text : StringView,
  sel : @spec.TextSelection,
  origin_x~ : Double = 0.0,
  origin_y~ : Double = 0.0,
  cell_width~ : Double = 8.0,
  line_height~ : Double = 16.0,
  rtl_base~ : Bool = false,
  selection_color~ : @moonrgba.Color = @moonrgba.Color::rgb(
    59,
    130,
    246,
    alpha=0.35,
  ),
  caret_color~ : @moonrgba.Color = @moonrgba.Color::rgb(248, 250, 252),
) -> Unit {
  let extra = lower_text_selection(
    text,
    sel,
    origin_x~,
    origin_y~,
    cell_width~,
    line_height~,
    rtl_base~,
    selection_color~,
    caret_color~,
  )
  for op in extra {
    self.ops.push(op)
  }
}

///|
fn parse_key_name(name : String) -> @spec.Key {
  match name {
    "Enter" => @spec.Enter
    "Escape" => @spec.Escape
    "Tab" => @spec.Tab
    "Backspace" => @spec.Backspace
    "Delete" => @spec.Delete
    "ArrowUp" => @spec.Up
    "ArrowDown" => @spec.Down
    "ArrowLeft" => @spec.Left
    "ArrowRight" => @spec.Right
    " " | "Space" => @spec.Space
    _ =>
      if name.length() == 1 {
        @spec.Key::Char(name[0].to_int().unsafe_to_char())
      } else {
        @spec.Key::Unknown(name)
      }
  }
}

///|
fn parse_num_d(s : String) -> Double {
  let mut neg = false
  let mut i = 0
  if s.is_empty() {
    return 0.0
  }
  if s[0].to_int() == 45 {
    neg = true
    i = 1
  }
  let mut whole = 0.0
  let mut frac = 0.0
  let mut scale = 1.0
  let mut dot = false
  while i < s.length() {
    let ch = s[i].to_int()
    if ch >= 48 && ch <= 57 {
      let d = (ch - 48).to_double()
      if dot {
        scale = scale * 10.0
        frac = frac + d / scale
      } else {
        whole = whole * 10.0 + d
      }
    } else if ch == 46 {
      dot = true
    }
    i = i + 1
  }
  let v = whole + frac
  if neg {
    -v
  } else {
    v
  }
}

///|
/// Parse browser wire event lines into unified `@spec.Event`s.
pub fn parse_surf_events(lines : String) -> Array[@spec.Event] {
  let out : Array[@spec.Event] = []
  let mods = @spec.Modifiers::none()
  for raw in lines.split("\n") {
    let line = raw.trim().to_owned()
    if line.is_empty() {
      continue
    }
    let parts : Array[String] = []
    for p in line.split(" ") {
      parts.push(p.to_owned())
    }
    if parts.is_empty() {
      continue
    }
    match parts[0] {
      "key" =>
        if parts.length() >= 2 {
          out.push(
            @spec.KeyDown(key=parse_key_name(parts[1]), mods~, repeat=false),
          )
        }
      "text" => if parts.length() >= 2 { out.push(@spec.Text(parts[1])) }
      "down" =>
        if parts.length() >= 3 {
          out.push(
            @spec.Pointer(
              kind=@spec.Down,
              x=parse_num_d(parts[1]),
              y=parse_num_d(parts[2]),
              button=Some(@spec.Primary),
              mods~,
            ),
          )
        }
      "up" =>
        if parts.length() >= 3 {
          out.push(
            @spec.Pointer(
              kind=@spec.Up,
              x=parse_num_d(parts[1]),
              y=parse_num_d(parts[2]),
              button=Some(@spec.Primary),
              mods~,
            ),
          )
        }
      "move" =>
        if parts.length() >= 3 {
          out.push(
            @spec.Pointer(
              kind=@spec.Move,
              x=parse_num_d(parts[1]),
              y=parse_num_d(parts[2]),
              button=None,
              mods~,
            ),
          )
        }
      "wheel" =>
        if parts.length() >= 3 {
          out.push(
            @spec.Wheel(
              dx=parse_num_d(parts[1]),
              dy=parse_num_d(parts[2]),
              x=0.0,
              y=0.0,
              mods~,
            ),
          )
        }
      "focus" =>
        if parts.length() >= 2 {
          out.push(@spec.Focus(parts[1] == "1" || parts[1] == "true"))
        }
      "theme" =>
        if parts.length() >= 2 {
          let mode = match parts[1] {
            "dark" => @spec.Dark
            "high_contrast" => @spec.HighContrast
            _ => @spec.Light
          }
          out.push(@spec.ThemeChanged(mode))
        }
      "preedit" =>
        if parts.length() >= 4 {
          out.push(
            @spec.ImePreedit(
              text=parts[3],
              cursor_start=parse_num_d(parts[1]).to_int(),
              cursor_end=parse_num_d(parts[2]).to_int(),
            ),
          )
        }
      "commit" => if parts.length() >= 2 { out.push(@spec.ImeCommit(parts[1])) }
      "touch" =>
        if parts.length() >= 4 {
          let kind = match parts[2] {
            "up" => @spec.PointerKind::Up
            "move" => @spec.PointerKind::Move
            "cancel" => @spec.PointerKind::Cancel
            _ => @spec.PointerKind::Down
          }
          let y = if parts.length() >= 5 { parse_num_d(parts[4]) } else { 0.0 }
          out.push(
            @spec.Touch(
              id=parse_num_d(parts[1]).to_int(),
              kind~,
              x=parse_num_d(parts[3]),
              y~,
              pressure=1.0,
              mods~,
            ),
          )
        }
      "drop" =>
        if parts.length() >= 4 {
          out.push(
            @spec.FileDrop(
              paths=[parts[3]],
              x=parse_num_d(parts[1]),
              y=parse_num_d(parts[2]),
            ),
          )
        }
      _ => ()
    }
  }
  out
}
