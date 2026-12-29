// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Per-instance DOM drawing primitives stored under `globalThis.__moonpane.slots[id]`.
extern "js" fn js_html_init(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.el) return;
  #|   if (s.layer && s.layer.parentNode) s.layer.parentNode.removeChild(s.layer);
  #|   const layer = document.createElement("div");
  #|   layer.style.cssText = "position:relative;width:100%;height:100%;overflow:hidden";
  #|   s.el.appendChild(layer);
  #|   s.layer = layer;
  #|   s.nodes = [];
  #|   s.clips = [];
  #|   s.at = 0;
  #|   s.take = (kind, tag, ns) => {
  #|     const had = s.nodes[s.at];
  #|     if (had && had.kind === kind) { s.at += 1; return had.el; }
  #|     const el = ns ? document.createElementNS(ns, tag) : document.createElement(tag);
  #|     if (had) { layer.replaceChild(el, had.el); s.nodes[s.at] = { kind, el }; }
  #|     else { layer.appendChild(el); s.nodes.push({ kind, el }); }
  #|     s.at += 1;
  #|     return el;
  #|   };
  #|   s.clip = (el, x, y, w, h) => {
  #|     const c = s.clips[s.clips.length - 1];
  #|     if (!c) { el.style.clipPath = ""; return; }
  #|     const top = Math.max(0, c[1] - y), left = Math.max(0, c[0] - x);
  #|     const right = Math.max(0, (x + w) - c[2]), bottom = Math.max(0, (y + h) - c[3]);
  #|     el.style.clipPath = "inset(" + top + "px " + right + "px " + bottom + "px " + left + "px)";
  #|   };
  #| }

///|
extern "js" fn js_begin(
  id : String,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
) -> Unit =
  #| (id, r, g, b, a) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.layer) return;
  #|   s.at = 0;
  #|   s.clips = [];
  #|   s.layer.style.background = reg.rgba(r, g, b, a);
  #| }

///|
extern "js" fn js_end(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.layer) return;
  #|   while (s.nodes.length > s.at) {
  #|     const gone = s.nodes.pop();
  #|     s.layer.removeChild(gone.el);
  #|   }
  #| }

///|
extern "js" fn js_count(id : String) -> Int32 =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   return s && s.nodes ? s.nodes.length : 0;
  #| }

///|
extern "js" fn js_push_clip(
  id : String,
  x1 : Double,
  y1 : Double,
  x2 : Double,
  y2 : Double,
) -> Unit =
  #| (id, x1, y1, x2, y2) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (s && s.clips) s.clips.push([x1, y1, x2, y2]);
  #| }

///|
extern "js" fn js_pop_clip(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (s && s.clips) s.clips.pop();
  #| }

///|
extern "js" fn js_rect(
  id : String,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
  nw : Double,
  ne : Double,
  se : Double,
  sw : Double,
  width : Double,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
) -> Unit =
  #| (id, x, y, w, h, nw, ne, se, sw, width, r, g, b, a) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.take) return;
  #|   const el = s.take("rect", "div");
  #|   const paint = reg.rgba(r, g, b, a);
  #|   el.style.cssText =
  #|     "position:absolute;box-sizing:border-box;pointer-events:none" +
  #|     ";left:" + x + "px;top:" + y + "px;width:" + w + "px;height:" + h + "px" +
  #|     ";border-radius:" + nw + "px " + ne + "px " + se + "px " + sw + "px" +
  #|     (width > 0
  #|       ? ";border:" + width + "px solid " + paint
  #|       : ";background:" + paint);
  #|   s.clip(el, x, y, w, h);
  #| }

///|
extern "js" fn js_circle(
  id : String,
  x : Double,
  y : Double,
  radius : Double,
  width : Double,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
) -> Unit =
  #| (id, x, y, radius, width, r, g, b, a) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.take) return;
  #|   const el = s.take("circle", "div");
  #|   const paint = reg.rgba(r, g, b, a);
  #|   const side = Math.max(0, radius * 2);
  #|   el.style.cssText =
  #|     "position:absolute;box-sizing:border-box;border-radius:50%;pointer-events:none" +
  #|     ";left:" + (x - radius) + "px;top:" + (y - radius) + "px" +
  #|     ";width:" + side + "px;height:" + side + "px" +
  #|     (width > 0
  #|       ? ";border:" + width + "px solid " + paint
  #|       : ";background:" + paint);
  #|   s.clip(el, x - radius, y - radius, side, side);
  #| }

///|
extern "js" fn js_begin_path(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (s) s.points = [];
  #| }

///|
extern "js" fn js_point(id : String, x : Double, y : Double) -> Unit =
  #| (id, x, y) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (s && s.points) s.points.push([x, y]);
  #| }

///|
extern "js" fn js_end_path(
  id : String,
  closed : Int32,
  width : Double,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
  filled : Int32,
) -> Unit =
  #| (id, closed, width, r, g, b, a, filled) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.take) return;
  #|   const points = s.points || [];
  #|   if (points.length === 0) return;
  #|   const pad = Math.max(1, width);
  #|   let x1 = points[0][0], y1 = points[0][1], x2 = x1, y2 = y1;
  #|   for (const p of points) {
  #|     x1 = Math.min(x1, p[0]); y1 = Math.min(y1, p[1]);
  #|     x2 = Math.max(x2, p[0]); y2 = Math.max(y2, p[1]);
  #|   }
  #|   x1 -= pad; y1 -= pad; x2 += pad; y2 += pad;
  #|   const w = x2 - x1, h = y2 - y1;
  #|   const svg = s.take("path", "svg", "http://www.w3.org/2000/svg");
  #|   svg.setAttribute("xmlns", "http://www.w3.org/2000/svg");
  #|   svg.setAttribute("width", w);
  #|   svg.setAttribute("height", h);
  #|   svg.setAttribute("viewBox", "0 0 " + w + " " + h);
  #|   svg.style.cssText =
  #|     "position:absolute;overflow:visible;pointer-events:none" +
  #|     ";left:" + x1 + "px;top:" + y1 + "px";
  #|   while (svg.firstChild) svg.removeChild(svg.firstChild);
  #|   const shape = document.createElementNS("http://www.w3.org/2000/svg", closed ? "polygon" : "polyline");
  #|   shape.setAttribute("points", points.map((p) => (p[0] - x1) + "," + (p[1] - y1)).join(" "));
  #|   const paint = reg.rgba(r, g, b, a);
  #|   if (filled) {
  #|     shape.setAttribute("fill", paint);
  #|     shape.setAttribute("stroke", "none");
  #|   } else {
  #|     shape.setAttribute("fill", "none");
  #|     shape.setAttribute("stroke", paint);
  #|     shape.setAttribute("stroke-width", width);
  #|     shape.setAttribute("stroke-linecap", "round");
  #|     shape.setAttribute("stroke-linejoin", "round");
  #|   }
  #|   svg.appendChild(shape);
  #|   s.clip(svg, x1, y1, w, h);
  #| }

///|
extern "js" fn js_text(
  id : String,
  x : Double,
  y : Double,
  text : String,
  size : Double,
  mono : Int32,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
) -> Unit =
  #| (id, x, y, text, size, mono, r, g, b, a) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.take) return;
  #|   const el = s.take("text", "div");
  #|   el.style.cssText =
  #|     "position:absolute;white-space:pre;pointer-events:none" +
  #|     ";left:" + x + "px;top:" + y + "px" +
  #|     ";font:" + reg.face(size, mono) +
  #|     ";line-height:1;color:" + reg.rgba(r, g, b, a);
  #|   if (el.textContent !== text) el.textContent = text;
  #|   const box = el.getBoundingClientRect();
  #|   s.clip(el, x, y, box.width, box.height);
  #| }

///|
extern "js" fn js_install_guard(id : String, css : String) -> Unit =
  #| (id, css) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.el || typeof document === "undefined") return;
  #|   if (s.guardEl && s.guardEl.parentNode) s.guardEl.parentNode.removeChild(s.guardEl);
  #|   const style = document.createElement("style");
  #|   style.setAttribute("data-moonpane-guard", id);
  #|   style.textContent = css;
  #|   document.head.appendChild(style);
  #|   s.guardEl = style;
  #|   s.onDragStart = (e) => {
  #|     const tag = e.target && e.target.tagName ? e.target.tagName.toLowerCase() : "";
  #|     if (tag === "img" || tag === "svg" || tag === "canvas" || tag === "a") e.preventDefault();
  #|   };
  #|   s.onSelectAll = (e) => {
  #|     if (!((e.ctrlKey || e.metaKey) && e.key && e.key.toLowerCase() === "a")) return;
  #|     const t = e.target;
  #|     const tag = t && t.tagName ? t.tagName.toLowerCase() : "";
  #|     if (tag === "input" || tag === "textarea") return;
  #|     const code = t && t.closest ? t.closest("pre, code") : null;
  #|     e.preventDefault();
  #|     if (code && globalThis.getSelection) {
  #|       const range = document.createRange();
  #|       range.selectNodeContents(code);
  #|       const sel = globalThis.getSelection();
  #|       sel.removeAllRanges();
  #|       sel.addRange(range);
  #|     }
  #|   };
  #|   s.el.addEventListener("dragstart", s.onDragStart);
  #|   s.el.addEventListener("keydown", s.onSelectAll);
  #| }

///|
extern "js" fn js_uninstall_guard(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s) return;
  #|   if (s.guardEl && s.guardEl.parentNode) {
  #|     s.guardEl.parentNode.removeChild(s.guardEl);
  #|     s.guardEl = null;
  #|   }
  #|   if (s.el && s.onDragStart) s.el.removeEventListener("dragstart", s.onDragStart);
  #|   if (s.el && s.onSelectAll) s.el.removeEventListener("keydown", s.onSelectAll);
  #| }

///|
extern "js" fn js_patch_upsert(
  id : String,
  key : String,
  tag : String,
  text : String,
  value : String,
  aria_label : String,
) -> Unit =
  #| (id, key, tag, text, value, ariaLabel) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.layer) return;
  #|   const map = (s.domMap ||= Object.create(null));
  #|   let el = map[key];
  #|   if (!el || el.tagName.toLowerCase() !== tag.toLowerCase()) {
  #|     const next = document.createElement(tag);
  #|     next.setAttribute("data-mp-key", key);
  #|     if (el && el.parentNode) el.parentNode.replaceChild(next, el);
  #|     else s.layer.appendChild(next);
  #|     el = next;
  #|     map[key] = el;
  #|   }
  #|   if (ariaLabel) el.setAttribute("aria-label", ariaLabel);
  #|   if (tag === "input" || tag === "textarea") {
  #|     if (!s.composing && document.activeElement !== el && el.value !== value) {
  #|       el.value = value;
  #|     }
  #|   } else if (el.textContent !== text) {
  #|     el.textContent = text;
  #|   }
  #| }

///|
extern "js" fn js_patch_remove(id : String, key : String) -> Unit =
  #| (id, key) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.domMap) return;
  #|   const el = s.domMap[key];
  #|   if (el && el.parentNode) el.parentNode.removeChild(el);
  #|   delete s.domMap[key];
  #| }

///|
extern "js" fn js_patch_move(
  id : String,
  key : String,
  before : String,
) -> Unit =
  #| (id, key, before) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.layer || !s.domMap) return;
  #|   const el = s.domMap[key];
  #|   const ref = before ? s.domMap[before] : null;
  #|   if (!el) return;
  #|   if (el === ref) return;
  #|   s.layer.insertBefore(el, ref || null);
  #| }
