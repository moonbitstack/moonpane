// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn fill_color(fill : @spec.Fill) -> @moonrgba.Color? {
  match fill {
    @spec.Solid(c) => Some(c)
    @spec.LinearGradient(stops~, ..) | @spec.RadialGradient(stops~, ..) =>
      if stops.length() > 0 {
        Some(stops[0].color)
      } else {
        None
      }
  }
}

///|
/// Play a list of `@spec.DrawCmd`s onto the 2D canvas.
pub fn Canvas::play(self : Canvas, cmds : Array[@spec.DrawCmd]) -> Unit {
  for cmd in cmds {
    match cmd {
      @spec.PushClip(rect) => self.push_clip(rect)
      @spec.PopClip => self.pop_clip()
      @spec.PopTransform => self.pop_transform()
      @spec.Rect(rect~, radius~, fill~, stroke~) => {
        match fill {
          Some(f) =>
            match fill_color(f) {
              Some(c) => self.fill_rect(rect, c, radius~)
              None => ()
            }
          None => ()
        }
        match stroke {
          Some(st) => self.stroke_rect(rect, st.width, st.color, radius~)
          None => ()
        }
      }
      @spec.Circle(cx~, cy~, r~, fill~, stroke~) => {
        match fill {
          Some(f) =>
            match fill_color(f) {
              Some(c) => self.fill_circle(cx, cy, r, c)
              None => ()
            }
          None => ()
        }
        match stroke {
          Some(st) => self.stroke_circle(cx, cy, r, st.width, st.color)
          None => ()
        }
      }
      @spec.Path(ops~, fill~, stroke~) => {
        let pts : Array[@moonmath.Vec2] = []
        let mut closed = false
        for op in ops {
          match op {
            @spec.MoveTo(x, y)
            | @spec.LineTo(x, y)
            | @spec.QuadTo(_, _, x, y)
            | @spec.CubicTo(_, _, _, _, x, y) =>
              pts.push(
                @moonmath.Vec2::new(
                  Float::from_double(x),
                  Float::from_double(y),
                ),
              )
            @spec.Close => closed = true
          }
        }
        if pts.length() > 0 {
          match fill {
            Some(f) =>
              match fill_color(f) {
                Some(c) => self.fill_path(pts, c)
                None => ()
              }
            None => ()
          }
          match stroke {
            Some(st) => self.stroke_path(pts, closed, st.width, st.color)
            None => ()
          }
        }
      }
      @spec.TextRun(x~, y~, text~, size~, font~, color~, ..) =>
        self.fill_text(x, y, text, size, color, mono=font.contains("mono"))
      _ => ()
    }
  }
}
