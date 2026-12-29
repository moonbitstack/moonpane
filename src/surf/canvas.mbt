// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
  DrawPreedit(
    x~ : Double,
    y~ : Double,
    w~ : Double,
    h~ : Double,
    text~ : String,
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
          Some(@spec.LinearGradient(stops~, ..)) =>
            if stops.length() > 0 {
              out.push(
                FillRect(x~, y~, w~, h~, color=css_color(stops[0].color)),
              )
            }
          Some(@spec.RadialGradient(stops~, ..)) =>
            if stops.length() > 0 {
              out.push(
                FillRect(x~, y~, w~, h~, color=css_color(stops[0].color)),
              )
            }
          None => ()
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
          Some(@spec.LinearGradient(stops~, ..)) =>
            if stops.length() > 0 {
              out.push(
                FillCircle(cx~, cy~, r~, color=css_color(stops[0].color)),
              )
            }
          Some(@spec.RadialGradient(stops~, ..)) =>
            if stops.length() > 0 {
              out.push(
                FillCircle(cx~, cy~, r~, color=css_color(stops[0].color)),
              )
            }
          None => ()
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
/// Lower an active CJK IME preedit string into a canvas underline op.
pub fn lower_ime_preedit(
  text : String,
  origin_x~ : Double = 0.0,
  origin_y~ : Double = 0.0,
  cell_width~ : Double = 8.0,
  line_height~ : Double = 16.0,
  color~ : @moonrgba.Color = @moonrgba.Color::rgb(96, 165, 250),
) -> CanvasOp {
  DrawPreedit(
    x=origin_x,
    y=origin_y,
    w=text.length().to_double() * cell_width,
    h=line_height,
    text~,
    color=css_color(color),
  )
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
