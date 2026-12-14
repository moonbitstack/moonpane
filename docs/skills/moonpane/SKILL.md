---
name: moonpane
description: Use when rendering a moonsurf Frame onto a browser 2D Canvas or HTML5 DOM elements via moonbitstack/moonpane.
---

# moonpane

Browser host for [moonsurf](https://github.com/moonbitstack/moonsurf) (JavaScript target): paints a `@spec.Frame` onto HTML5 `<canvas>` or mounts it as semantic DOM elements.

## Quick Start

```moonbit
let surface : @canvas.Canvas = @canvas.Canvas::new()
surface.listen()
let vp = @web.viewport()
let frame = @spec.Frame::new(vp, semantic=[
  @spec.SemanticNode::new(
    "title",
    @spec.Heading(1),
    @moonmath.Rect::new(
      @moonmath.Vec2::new(16.0, 16.0),
      @moonmath.Vec2::new(240.0, 48.0),
    ),
    label="moonpane",
  ),
])
try { @spec.Backend::present(surface, frame) } catch { _ => () }
```

## Packages

- `moonbitstack/moonpane/web`: shared browser surface, DPI, text metrics, and `@spec.Event` input queue (including IME preedit/commit).
- `moonbitstack/moonpane/canvas`: 2D canvas renderer implementing `@spec.Backend` and `SurfaceHandle`.
- `moonbitstack/moonpane/html`: DOM renderer (`div` / `svg` / selectable text rows) implementing `@spec.Backend` and `SurfaceHandle`.
- `moonbitstack/moonpane/surf`: headless `moonsurf` adapters (`SurfHtmlBackend`, `SurfCanvasBackend`, `render_frame_html` with WAI-ARIA attributes from `@spec.A11yTree`, `lower_text_selection` for bidi selection/caret `CanvasOp`s, and `parse_surf_events`).
- `moonbitstack/moonpane/laws`: formally verified heading-level, caret-slot, selection-span, and alpha-clamp invariants (`moon prove src/laws`).
