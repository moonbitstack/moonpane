---
name: moonpane
description: Use when rendering a moonegui Frame or moonsurf display onto a browser 2D Canvas or HTML5 DOM elements via moonbitstack/moonpane.
---

# moonpane

Browser host for [moonegui](https://github.com/moonbitstack/moonegui) (JavaScript target): paints a laid-out frame onto HTML5 `<canvas>` or mounts it as semantic DOM elements.

## Quick Start

```moonbit
let now = 0.0
let dt = 0.016
let surface : @canvas.Canvas = @canvas.Canvas::new()
let context = @ctx.Ctx::new(surface)
surface.listen()
let out = context.run(surface.raw(now, dt), fn(ui) {
  @widget.heading(ui, "moonpane") |> ignore
})
surface.clear(context.style().background)
@back.play(out.shapes, surface)
```

## Packages

- `moonbitstack/moonpane/web`: shared browser surface, DPI, text metrics, and input events.
- `moonbitstack/moonpane/canvas`: 2D canvas renderer.
- `moonbitstack/moonpane/html`: DOM renderer (`div` / `svg` / selectable text rows).
- `moonbitstack/moonpane/surf`: `moonsurf` adapters (`SurfHtmlBackend`, `SurfCanvasBackend`, `parse_surf_events`).
