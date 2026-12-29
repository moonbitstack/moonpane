// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Per-instance 2D canvas primitives using `globalThis.__moonpane.slots[id]`.
extern "js" fn js_canvas_init(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.el) return;
  #|   s.ctx = s.el.getContext("2d");
  #|   const fit = () => {
  #|     if (!s.ctx) return;
  #|     const pw = s.physWidth > 0 ? s.physWidth : Math.max(1, Math.round(s.width * s.dpr));
  #|     const ph = s.physHeight > 0 ? s.physHeight : Math.max(1, Math.round(s.height * s.dpr));
  #|     s.el.width = pw;
  #|     s.el.height = ph;
  #|     s.ctx.setTransform(pw / s.width, 0, 0, ph / s.height, 0, 0);
  #|   };
  #|   s.onResize.push(fit);
  #|   fit();
  #| }

///|
extern "js" fn js_clear(
  id : String,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
) -> Unit =
  #| (id, r, g, b, a) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.ctx) return;
  #|   const pw = s.el.width || Math.round(s.width * s.dpr);
  #|   const ph = s.el.height || Math.round(s.height * s.dpr);
  #|   s.ctx.setTransform(pw / s.width, 0, 0, ph / s.height, 0, 0);
  #|   s.ctx.fillStyle = reg.rgba(r, g, b, a);
  #|   s.ctx.fillRect(0, 0, s.width, s.height);
  #| }

///|
extern "js" fn js_push_clip(
  id : String,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
) -> Unit =
  #| (id, x, y, w, h) => {
  #|   const reg = globalThis.__moonpane;
  #|   const c = reg && reg.slots[id] && reg.slots[id].ctx;
  #|   if (!c) return;
  #|   c.save();
  #|   c.beginPath();
  #|   c.rect(x, y, w, h);
  #|   c.clip();
  #| }

///|
extern "js" fn js_pop_clip(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const c = reg && reg.slots[id] && reg.slots[id].ctx;
  #|   if (c) c.restore();
  #| }

///|
extern "js" fn js_push_transform(
  id : String,
  a : Double,
  b : Double,
  c : Double,
  d : Double,
  e : Double,
  f : Double,
) -> Unit =
  #| (id, a, b, c, d, e, f) => {
  #|   const reg = globalThis.__moonpane;
  #|   const ctx = reg && reg.slots[id] && reg.slots[id].ctx;
  #|   if (!ctx) return;
  #|   ctx.save();
  #|   ctx.transform(a, b, c, d, e, f);
  #| }

///|
extern "js" fn js_pop_transform(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const ctx = reg && reg.slots[id] && reg.slots[id].ctx;
  #|   if (ctx) ctx.restore();
  #| }

///|
extern "js" fn js_fill_rect(
  id : String,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
  nw : Double,
  ne : Double,
  se : Double,
  sw : Double,
  r : Int32,
  g : Int32,
  b : Int32,
  a : Int32,
) -> Unit =
  #| (id, x, y, w, h, nw, ne, se, sw, r, g, b, a) => {
  #|   const reg = globalThis.__moonpane;
  #|   const c = reg && reg.slots[id] && reg.slots[id].ctx;
  #|   if (!c) return;
  #|   c.fillStyle = reg.rgba(r, g, b, a);
  #|   reg.rect(c, x, y, w, h, nw, ne, se, sw);
  #|   c.fill();
  #| }

///|
extern "js" fn js_stroke_rect(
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
  #|   const c = reg && reg.slots[id] && reg.slots[id].ctx;
  #|   if (!c) return;
  #|   c.strokeStyle = reg.rgba(r, g, b, a);
  #|   c.lineWidth = width;
  #|   const half = width / 2;
  #|   reg.rect(c, x + half, y + half, w - width, h - width, nw, ne, se, sw);
  #|   c.stroke();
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
  filled : Int32,
) -> Unit =
  #| (id, x, y, radius, width, r, g, b, a, filled) => {
  #|   const reg = globalThis.__moonpane;
  #|   const c = reg && reg.slots[id] && reg.slots[id].ctx;
  #|   if (!c) return;
  #|   c.beginPath();
  #|   c.arc(x, y, Math.max(0, radius), 0, Math.PI * 2);
  #|   if (filled) {
  #|     c.fillStyle = reg.rgba(r, g, b, a);
  #|     c.fill();
  #|   } else {
  #|     c.strokeStyle = reg.rgba(r, g, b, a);
  #|     c.lineWidth = width;
  #|     c.stroke();
  #|   }
  #| }

///|
extern "js" fn js_begin_path(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.ctx) return;
  #|   s.ctx.beginPath();
  #|   s.started = false;
  #| }

///|
extern "js" fn js_point(id : String, x : Double, y : Double) -> Unit =
  #| (id, x, y) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.ctx) return;
  #|   if (s.started) s.ctx.lineTo(x, y);
  #|   else { s.ctx.moveTo(x, y); s.started = true; }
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
  #|   const c = reg && reg.slots[id] && reg.slots[id].ctx;
  #|   if (!c) return;
  #|   if (closed) c.closePath();
  #|   if (filled) {
  #|     c.fillStyle = reg.rgba(r, g, b, a);
  #|     c.fill();
  #|   } else {
  #|     c.strokeStyle = reg.rgba(r, g, b, a);
  #|     c.lineWidth = width;
  #|     c.lineJoin = "round";
  #|     c.lineCap = "round";
  #|     c.stroke();
  #|   }
  #| }

///|
extern "js" fn js_fill_text(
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
  #|   const c = reg && reg.slots[id] && reg.slots[id].ctx;
  #|   if (!c) return;
  #|   c.font = reg.face(size, mono);
  #|   c.textBaseline = "top";
  #|   c.fillStyle = reg.rgba(r, g, b, a);
  #|   c.fillText(text, x, y);
  #| }

///|
extern "js" fn js_supports_offscreen() -> Bool =
  #| () => typeof OffscreenCanvas !== "undefined" && typeof HTMLCanvasElement !== "undefined" && "transferControlToOffscreen" in HTMLCanvasElement.prototype

///|
extern "js" fn js_supports_webgpu() -> Bool =
  #| () => typeof navigator !== "undefined" && !!navigator.gpu

///|
extern "js" fn js_transfer_offscreen(id : String) -> Bool =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.el || typeof s.el.transferControlToOffscreen !== "function") return false;
  #|   if (s.offscreen) return true;
  #|   try {
  #|     s.offscreen = s.el.transferControlToOffscreen();
  #|     return true;
  #|   } catch (_e) {
  #|     return false;
  #|   }
  #| }

///|
extern "js" fn js_configure_webgpu(id : String, format : String) -> Bool =
  #| (id, format) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id];
  #|   if (!s || !s.el || typeof s.el.getContext !== "function") return false;
  #|   const gpu = s.el.getContext("webgpu");
  #|   if (!gpu) return false;
  #|   s.gpu = gpu;
  #|   s.gpuFormat = format;
  #|   return true;
  #| }
