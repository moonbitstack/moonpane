// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
fn render_children(
  children : Array[@spec.SemanticNode],
  a11y : @spec.A11yTree,
  sb : StringBuilder,
) -> Unit {
  for child in children {
    render_sem_node(child, a11y, sb)
  }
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
    @spec.Slider =>
      sb.write_string(
        "<input type=\"range\" id=\"\{id_attr}\" value=\"\{val_esc}\"\{aria_attr}\{style_attr}\{disabled_attr} />",
      )
    @spec.ColorPicker =>
      sb.write_string(
        "<input type=\"color\" id=\"\{id_attr}\" value=\"\{val_esc}\"\{aria_attr}\{style_attr}\{disabled_attr} />",
      )
    @spec.Link =>
      sb.write_string(
        "<a id=\"\{id_attr}\" href=\"\{val_esc}\"\{aria_attr}\{style_attr}>\{label_esc}</a>",
      )
    @spec.Image =>
      sb.write_string(
        "<img id=\"\{id_attr}\" src=\"\{val_esc}\" alt=\"\{label_esc}\" draggable=\"false\"\{aria_attr}\{style_attr} />",
      )
    @spec.Progress =>
      sb.write_string(
        "<progress id=\"\{id_attr}\" value=\"\{val_esc}\" max=\"1\"\{aria_attr}\{style_attr}>\{label_esc}</progress>",
      )
    @spec.Spinner =>
      sb.write_string(
        "<div id=\"\{id_attr}\" class=\"spinner\"\{aria_attr}\{style_attr}>\{label_esc}</div>",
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
    @spec.List => {
      sb.write_string("<ul id=\"\{id_attr}\"\{aria_attr}\{style_attr}>")
      render_children(node.children, a11y, sb)
      sb.write_string("</ul>")
    }
    @spec.ListItem =>
      sb.write_string(
        "<li id=\"\{id_attr}\"\{aria_attr}\{style_attr}>\{label_esc}</li>",
      )
    @spec.Table => {
      sb.write_string("<table id=\"\{id_attr}\"\{aria_attr}\{style_attr}>")
      render_children(node.children, a11y, sb)
      sb.write_string("</table>")
    }
    @spec.Tabs => {
      sb.write_string(
        "<div id=\"\{id_attr}\" class=\"tabs\"\{aria_attr}\{style_attr}>",
      )
      render_children(node.children, a11y, sb)
      sb.write_string("</div>")
    }
    @spec.Badge =>
      sb.write_string(
        "<span id=\"\{id_attr}\" class=\"badge\"\{aria_attr}\{style_attr}>\{label_esc}</span>",
      )
    @spec.CanvasSlot =>
      sb.write_string(
        "<canvas id=\"\{id_attr}\"\{aria_attr}\{style_attr}></canvas>",
      )
    @spec.Panel => {
      sb.write_string("<section id=\"\{id_attr}\"\{aria_attr}\{style_attr}>")
      if !label_esc.is_empty() {
        sb.write_string("<h3>\{label_esc}</h3>")
      }
      render_children(node.children, a11y, sb)
      sb.write_string("</section>")
    }
    @spec.Modal => {
      sb.write_string(
        "<dialog id=\"\{id_attr}\" open\{aria_attr}\{style_attr}>",
      )
      if !label_esc.is_empty() {
        sb.write_string("<h3>\{label_esc}</h3>")
      }
      render_children(node.children, a11y, sb)
      sb.write_string("</dialog>")
    }
    _ => {
      sb.write_string("<div id=\"\{id_attr}\"\{aria_attr}\{style_attr}>")
      if !label_esc.is_empty() {
        sb.write_string("<span>\{label_esc}</span>")
      }
      render_children(node.children, a11y, sb)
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
