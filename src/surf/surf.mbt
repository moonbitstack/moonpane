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
fn render_sem_node(node : @spec.SemanticNode, sb : StringBuilder) -> Unit {
  let id_attr = esc_html(node.id)
  let label_esc = esc_html(node.label)
  let val_esc = esc_html(node.value)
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
        "<button id=\"\{id_attr}\"\{style_attr}\{disabled_attr}>\{label_esc}</button>",
      )
    @spec.TextInput =>
      sb.write_string(
        "<input id=\"\{id_attr}\" value=\"\{val_esc}\" placeholder=\"\{label_esc}\"\{style_attr}\{disabled_attr} />",
      )
    @spec.Checkbox => {
      let checked_attr = if node.checked { " checked" } else { "" }
      sb.write_string(
        "<label id=\"\{id_attr}\"\{style_attr}><input type=\"checkbox\"\{checked_attr}\{disabled_attr} />\{label_esc}</label>",
      )
    }
    @spec.Heading(level) => {
      let lvl = if level < 1 { 1 } else if level > 6 { 6 } else { level }
      sb.write_string(
        "<h\{lvl} id=\"\{id_attr}\"\{style_attr}>\{label_esc}</h\{lvl}>",
      )
    }
    @spec.Text =>
      sb.write_string(
        "<span id=\"\{id_attr}\"\{style_attr}>\{label_esc}</span>",
      )
    @spec.Separator | @spec.Custom("separator") =>
      sb.write_string("<hr id=\"\{id_attr}\" />")
    @spec.Switch | @spec.Radio => {
      let checked_attr = if node.checked { " checked" } else { "" }
      let kind = match node.role {
        @spec.Radio => "radio"
        _ => "checkbox"
      }
      sb.write_string(
        "<label id=\"\{id_attr}\"\{style_attr}><input type=\"\{kind}\"\{checked_attr}\{disabled_attr} />\{label_esc}</label>",
      )
    }
    @spec.Link =>
      sb.write_string(
        "<a id=\"\{id_attr}\" href=\"\{val_esc}\"\{style_attr}>\{label_esc}</a>",
      )
    @spec.Progress =>
      sb.write_string(
        "<progress id=\"\{id_attr}\" value=\"\{val_esc}\" max=\"1\"\{style_attr}>\{label_esc}</progress>",
      )
    @spec.TextArea =>
      sb.write_string(
        "<textarea id=\"\{id_attr}\" placeholder=\"\{label_esc}\"\{style_attr}\{disabled_attr}>\{val_esc}</textarea>",
      )
    @spec.Select => {
      sb.write_string("<select id=\"\{id_attr}\"\{style_attr}\{disabled_attr}>")
      if !val_esc.is_empty() {
        sb.write_string("<option selected>\{val_esc}</option>")
      }
      sb.write_string("</select>")
    }
    @spec.Badge =>
      sb.write_string(
        "<span id=\"\{id_attr}\" class=\"badge\"\{style_attr}>\{label_esc}</span>",
      )
    @spec.Panel => {
      sb.write_string("<section id=\"\{id_attr}\"\{style_attr}>")
      if !label_esc.is_empty() {
        sb.write_string("<h3>\{label_esc}</h3>")
      }
      for child in node.children {
        render_sem_node(child, sb)
      }
      sb.write_string("</section>")
    }
    @spec.Modal => {
      sb.write_string("<dialog id=\"\{id_attr}\" open\{style_attr}>")
      if !label_esc.is_empty() {
        sb.write_string("<h3>\{label_esc}</h3>")
      }
      for child in node.children {
        render_sem_node(child, sb)
      }
      sb.write_string("</dialog>")
    }
    _ => {
      sb.write_string("<div id=\"\{id_attr}\"\{style_attr}>")
      if !label_esc.is_empty() {
        sb.write_string("<span>\{label_esc}</span>")
      }
      for child in node.children {
        render_sem_node(child, sb)
      }
      sb.write_string("</div>")
    }
  }
}

///|
/// Render a `@spec.Frame` into semantic HTML5 markup.
pub fn render_frame_html(frame : @spec.Frame) -> String {
  let sb = StringBuilder()
  let bg = css_color(frame.background)
  sb.write_string("<div class=\"moonsurf-root\" style=\"background:\{bg}\">")
  for node in frame.semantic {
    render_sem_node(node, sb)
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
  sb.write_string("</div>")
  sb.to_string()
}

///|
/// Browser HTML5 DOM backend adapter implementing `@moonsurf.Backend`.
pub struct SurfHtmlBackend {
  vp : @spec.Viewport
  mut html : String
}

///|
/// A markup backend for a viewport of this size.
pub fn SurfHtmlBackend::new(vp : @spec.Viewport) -> SurfHtmlBackend {
  { vp, html: "", }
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
  self.ops = out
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
