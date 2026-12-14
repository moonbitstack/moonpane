<!-- Copyright 2026 Leo Cheng -->

<div align="center">

<img src="docs/assets/logo.svg" alt="moonpane" width="86" height="66" />

# moonpane

**One frame, cast twice: on a 2D canvas, or into the document as elements.**

<p>
<a href="https://moonbitstack.github.io/moonpane/">Exhibit</a> ·
<a href="https://moonbitstack.github.io/moonpane/guide.html">Atelier</a> ·
<a href="https://moonbitstack.github.io/moonpane/api.html">Catalogue</a> ·
<a href="https://mooncakes.io/docs/moonbitstack/moonpane">mooncakes</a>
</p>

</div>

---

moonpane is the browser host for `moonsurf`. A frame is laid out once, measured
once, and then either painted onto a `<canvas>` or built into the page as
elements. Both surfaces answer the same `@spec.Backend` contract, so moving a
program from one to the other is a line of code.

What the canvas buys is one surface and a repaint. What the document buys is
selectable text, zoom, screen readers and hardware scrolling, at one element
per shape. Which one a program wants depends on the program; moonpane makes the
choice reversible.

The library is JavaScript only: both backends call the browser, and there is
nothing to compile for a target that has no page.

## Install

```bash
moon add moonbitstack/moonpane
```

The page gives the surface one element with an id and a tab index:

```html
<canvas id="moonegui" tabindex="0"></canvas>
```

## On a canvas

Four moves: listen, run one frame, clear, play the shapes back.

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

In a page the four moves repeat inside `requestAnimationFrame`, with the time
and the interval read from `@web.now()`.

## In the document

Only the surface changes. A frame is opened with `begin` and closed with `end`,
and every element from the frame before is offered for reuse: a still interface
leaves the document untouched.

```moonbit
let page : @html.Html = @html.Html::new()
page.listen()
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
try { @spec.Backend::present(page, frame) } catch { _ => () }
```

`page.count()` reports how many elements the last frame left in the document.

## What each surface answers

| | `canvas` | `html` |
|:--|:--|:--|
| A rectangle | one `fillRect` | one `div` |
| A circle | one arc | one `div` with a round border |
| A path | a few `lineTo` | one `svg` |
| A line of text | `fillText` | one `div` the browser lays out |
| Text selection | not offered | the document's own |
| Between frames | the canvas is repainted | elements reused by kind |
| Cost | one surface | one node per shape |

Text is measured through one piece of code, in a canvas kept aside for the
purpose, so a page laid out for one surface is laid out identically for the
other.

## Input

The browser's events are flattened into lines of text before they cross into
MoonBit, because a line needs no marshalling on either side and a queue that
piled up during a long frame is one string.

| Line | Sent when | Carries |
|:--|:--|:--|
| `m 12.5 40` | the pointer moves | position |
| `d 12 40 0 4` | a button goes down | position, button, modifiers |
| `u 12 40 0 0` | a button comes up | the same |
| `s 0 -120` | the wheel turns | distance on each axis |
| `k ArrowLeft 4` | a named key is pressed | key, modifiers |
| `t hello  world` | text is typed | the characters |
| `v one\ntwo` | something is pasted | the text, newlines escaped |
| `f 1` | focus arrives or leaves | held or not |

`@web.raw(time, dt)` reads the queue and turns it into the events a frame is
built from.

## Packages

| Package | What it holds |
|:--:|:--|
| `web` | the surface, its size and pixel ratio, text metrics, and the input queue |
| `canvas` | a frame painted on a 2D context |
| `html` | the same frame as elements in the document |
| `surf` | `@moonsurf` adapters: `SurfHtmlBackend`, `SurfCanvasBackend`, `render_frame_html`, `render_a11y_attrs`, `lower_text_selection`, `parse_surf_events` |
| `laws` | formally verified heading-level, caret-slot, selection-span, and alpha-clamp laws |

## A frame through moonsurf

```moonbit
test "a moonsurf frame reaches both backends" {
  let viewport = @spec.Viewport::new(320.0, 120.0, cols=20, rows=4)
  let frame = @spec.Frame::new(viewport)
  let html = @surf.SurfHtmlBackend::new(viewport)
  try! @spec.Backend::present(html, frame)
  assert_true(html.last_html().contains("moonsurf-root"))
  let canvas = @surf.SurfCanvasBackend::new(viewport)
  try! @spec.Backend::present(canvas, frame)
  assert_eq(canvas.last_ops().length(), 0)
}
```

## Seeing it run

`src/examples/browser` is every widget on one page, drawn both ways. From the
repository root:

```bash
moon build --target js --release src/examples/browser
mkdir -p docs/engine
cp _build/js/release/build/examples/browser/browser.js docs/engine/moonpane.js
python -m http.server 8741
```

Then open `http://127.0.0.1:8741/docs/`: the exhibit runs both surfaces of the
same interface side by side, and `?html` on the demo page picks elements
instead of a canvas.

## Conformance

`moonpane` verifies visual parity, accessibility semantics, and formal invariants across three gates:

- **Canvas-vs-HTML Visual Parity (`scripts/check_browser.py`)**: launches headless Chrome against `src/examples/browser` across all four entry modes (`widgets-canvas`, `widgets-html`, `view-canvas`, `view-html`), verifying ink coverage, colour count, and cell-grid parity between Canvas2D and HTML5 DOM.
- **ARIA & Bidi JS Conformance**: `moonpane/surf` verifies WAI-ARIA emission (`role`, `aria-label`, `aria-level`, `aria-disabled`, `aria-checked`, `aria-valuenow`, `aria-live`, announcement region) from `@spec.A11yTree` and bidirectional `TextSelection` / `DrawCaret` lowering on `js`.
- **Formal Proofs (`moon prove src/laws`)**: `moonpane/laws` proves heading clamping, caret-slot bounds, selection span non-negativity, and alpha clamping via Z3.

## License

Apache-2.0.
