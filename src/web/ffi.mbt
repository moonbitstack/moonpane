// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Per-instance browser slot table. Replaces legacy global mutable singletons so
/// multiple panels can coexist on the same page without clobbering state.
extern "js" fn js_attach(id : String) -> Unit =
  #| (id) => {
  #|   const reg = (globalThis.__moonpane ||= {
  #|     slots: Object.create(null),
  #|     active: "",
  #|     face: (size, mono) => size + "px " + (mono
  #|       ? "ui-monospace, SFMono-Regular, Menlo, Consolas, monospace"
  #|       : "system-ui, -apple-system, Segoe UI, Roboto, sans-serif"),
  #|     rgba: (r, g, b, a) => "rgba(" + r + "," + g + "," + b + "," + (a / 255) + ")",
  #|     rect: (c, x, y, w, h, nw, ne, se, sw) => {
  #|       c.beginPath();
  #|       if (c.roundRect && (nw || ne || se || sw)) c.roundRect(x, y, w, h, [nw, ne, se, sw]);
  #|       else c.rect(x, y, w, h);
  #|     },
  #|   });
  #|   const prev = reg.slots[id];
  #|   if (prev && prev.dispose) prev.dispose();
  #|   const el = document.getElementById(id);
  #|   const state = {
  #|     id,
  #|     el,
  #|     meter: document.createElement("canvas").getContext("2d"),
  #|     queue: [],
  #|     focused: true,
  #|     dpr: globalThis.devicePixelRatio || 1,
  #|     width: 1,
  #|     height: 1,
  #|     physWidth: 0,
  #|     physHeight: 0,
  #|     composing: false,
  #|     onResize: [],
  #|   };
  #|   const resize = (entry) => {
  #|     if (!el) return;
  #|     const dpr = globalThis.devicePixelRatio || 1;
  #|     state.dpr = dpr;
  #|     if (entry && entry.devicePixelContentBoxSize && entry.devicePixelContentBoxSize[0]) {
  #|       const dp = entry.devicePixelContentBoxSize[0];
  #|       state.physWidth = Math.max(1, Math.round(dp.inlineSize));
  #|       state.physHeight = Math.max(1, Math.round(dp.blockSize));
  #|     } else {
  #|       state.physWidth = 0;
  #|       state.physHeight = 0;
  #|     }
  #|     const box = entry && entry.contentRect ? entry.contentRect : el.getBoundingClientRect();
  #|     state.width = Math.max(1, Math.round(box.width));
  #|     state.height = Math.max(1, Math.round(box.height));
  #|     state.onResize.forEach((f) => f());
  #|   };
  #|   state.resize = resize;
  #|   resize();
  #|   if (typeof ResizeObserver !== "undefined" && el) {
  #|     const ro = new ResizeObserver((entries) => {
  #|       if (entries[0]) resize(entries[0]);
  #|     });
  #|     try {
  #|       ro.observe(el, { box: "device-pixel-content-box" });
  #|     } catch (_e) {
  #|       ro.observe(el);
  #|     }
  #|     state.observer = ro;
  #|   } else {
  #|     state.winResize = () => resize();
  #|     globalThis.addEventListener("resize", state.winResize);
  #|   }
  #|   state.dispose = () => {
  #|     if (state.observer) { state.observer.disconnect(); state.observer = null; }
  #|     if (state.winResize) { globalThis.removeEventListener("resize", state.winResize); state.winResize = null; }
  #|     if (state.unlisten) state.unlisten();
  #|     if (state.guardEl && state.guardEl.parentNode) state.guardEl.parentNode.removeChild(state.guardEl);
  #|     delete reg.slots[id];
  #|     if (reg.active === id) reg.active = "";
  #|   };
  #|   reg.slots[id] = state;
  #|   reg.active = id;
  #| }

///|
extern "js" fn js_detach(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   if (!reg) return;
  #|   const s = reg.slots[id];
  #|   if (s && s.dispose) s.dispose();
  #| }

///|
extern "js" fn js_slot_count() -> Int32 =
  #| () => {
  #|   const reg = globalThis.__moonpane;
  #|   return reg ? Object.keys(reg.slots).length : 0;
  #| }

///|
extern "js" fn js_dpr(id : String) -> Double =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id || reg.active];
  #|   return s ? s.dpr : 1;
  #| }

///|
extern "js" fn js_width(id : String) -> Double =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id || reg.active];
  #|   return s ? s.width : 1;
  #| }

///|
extern "js" fn js_height(id : String) -> Double =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id || reg.active];
  #|   return s ? s.height : 1;
  #| }

///|
extern "js" fn js_now() -> Double =
  #| () => performance.now()

///|
extern "js" fn js_focused(id : String) -> Bool =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id || reg.active];
  #|   return s ? s.focused : false;
  #| }

///|
extern "js" fn js_measure(
  id : String,
  text : String,
  size : Double,
  mono : Int32,
) -> Double =
  #| (id, text, size, mono) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id || reg.active];
  #|   if (!s) return 0;
  #|   s.meter.font = reg.face(size, mono);
  #|   return s.meter.measureText(text).width;
  #| }

///|
extern "js" fn js_line_height(size : Double) -> Double =
  #| (size) => Math.round(size * 1.35)

///|
/// Binary search for longest fitting prefix without splitting a UTF-16 surrogate pair.
extern "js" fn js_prefix(
  id : String,
  text : String,
  size : Double,
  mono : Int32,
  room : Double,
) -> Int32 =
  #| (id, text, size, mono, room) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id || reg.active];
  #|   if (!s || room <= 0) return 0;
  #|   s.meter.font = reg.face(size, mono);
  #|   if (s.meter.measureText(text).width <= room) return text.length;
  #|   let low = 0, high = text.length;
  #|   while (low < high) {
  #|     let mid = (low + high + 1) >> 1;
  #|     const code = text.charCodeAt(mid);
  #|     if (code >= 0xDC00 && code <= 0xDFFF) mid -= 1;
  #|     if (mid <= low) break;
  #|     if (s.meter.measureText(text.slice(0, mid)).width <= room) low = mid;
  #|     else high = mid - 1;
  #|   }
  #|   return low;
  #| }

///|
extern "js" fn js_listen(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id || reg.active];
  #|   if (!s || !s.el || s.onMove) return;
  #|   const el = s.el;
  #|   const push = (line) => s.queue.push(line);
  #|   const bits = (e) => (e.ctrlKey || e.metaKey ? 1 : 0) | (e.altKey ? 2 : 0) | (e.shiftKey ? 4 : 0);
  #|   const spot = (e) => {
  #|     const box = el.getBoundingClientRect();
  #|     return (e.clientX - box.left) + " " + (e.clientY - box.top);
  #|   };
  #|   const escape = (text) => text.split("\\").join("\\\\").split("\n").join("\\n");
  #|   const named = ["Enter","Tab","Backspace","Delete","Escape","ArrowLeft","ArrowRight","ArrowUp","ArrowDown","Home","End","PageUp","PageDown"];
  #|   s.onMove = (e) => push("m " + spot(e));
  #|   s.onDown = (e) => {
  #|     el.focus();
  #|     if (el.setPointerCapture) {
  #|       try { el.setPointerCapture(e.pointerId); } catch (_err) {}
  #|     }
  #|     push("d " + spot(e) + " " + e.button + " " + bits(e));
  #|   };
  #|   s.onUp = (e) => push("u " + spot(e) + " " + e.button + " " + bits(e));
  #|   s.onCancel = () => push("g");
  #|   s.onLeave = () => push("g");
  #|   s.onWheel = (e) => { e.preventDefault(); push("s " + (-e.deltaX) + " " + (-e.deltaY)); };
  #|   s.onKey = (e) => {
  #|     if (e.isComposing || e.keyCode === 229 || s.composing) return;
  #|     if (e.key === " ") {
  #|       e.preventDefault();
  #|       push("k Space " + bits(e));
  #|       push("t  ");
  #|       return;
  #|     }
  #|     if (named.indexOf(e.key) >= 0) {
  #|       if (e.key === "Tab" || e.key.startsWith("Arrow")) e.preventDefault();
  #|       push("k " + e.key + " " + bits(e));
  #|       return;
  #|     }
  #|     if (e.key.length === 1 && !e.ctrlKey && !e.metaKey && !e.altKey) {
  #|       push("t " + escape(e.key));
  #|     }
  #|   };
  #|   s.onKeyUp = (e) => {
  #|     if (e.isComposing || e.keyCode === 229 || s.composing) return;
  #|     const key = e.key === " " ? "Space" : e.key;
  #|     if (named.indexOf(key) >= 0 || key === "Space") push("r " + key + " " + bits(e));
  #|   };
  #|   s.onPaste = (e) => {
  #|     const text = (e.clipboardData || globalThis.clipboardData).getData("text");
  #|     if (text) push("v " + escape(text));
  #|   };
  #|   s.onBlur = () => { s.focused = false; push("f 0"); };
  #|   s.onFocus = () => { s.focused = true; push("f 1"); };
  #|   s.onCompStart = () => { s.composing = true; };
  #|   s.onCompUpdate = (e) => {
  #|     const data = e.data || "";
  #|     push("p 0 " + data.length + " " + escape(data));
  #|   };
  #|   s.onCompEnd = (e) => {
  #|     s.composing = false;
  #|     const data = e.data || "";
  #|     if (data) push("c " + escape(data));
  #|   };
  #|   s.onDragOver = (e) => { e.preventDefault(); };
  #|   s.onDrop = (e) => {
  #|     e.preventDefault();
  #|     const dt = e.dataTransfer;
  #|     if (!dt || !dt.files) return;
  #|     for (let i = 0; i < dt.files.length; i++) {
  #|       push("o " + spot(e) + " " + escape(dt.files[i].name));
  #|     }
  #|   };
  #|   el.addEventListener("pointermove", s.onMove);
  #|   el.addEventListener("pointerdown", s.onDown);
  #|   el.addEventListener("pointerup", s.onUp);
  #|   el.addEventListener("pointercancel", s.onCancel);
  #|   el.addEventListener("pointerleave", s.onLeave);
  #|   el.addEventListener("wheel", s.onWheel, { passive: false });
  #|   el.addEventListener("keydown", s.onKey);
  #|   el.addEventListener("keyup", s.onKeyUp);
  #|   el.addEventListener("paste", s.onPaste);
  #|   el.addEventListener("blur", s.onBlur);
  #|   el.addEventListener("focus", s.onFocus);
  #|   el.addEventListener("compositionstart", s.onCompStart);
  #|   el.addEventListener("compositionupdate", s.onCompUpdate);
  #|   el.addEventListener("compositionend", s.onCompEnd);
  #|   el.addEventListener("dragover", s.onDragOver);
  #|   el.addEventListener("drop", s.onDrop);
  #|   s.unlisten = () => {
  #|     el.removeEventListener("pointermove", s.onMove);
  #|     el.removeEventListener("pointerdown", s.onDown);
  #|     el.removeEventListener("pointerup", s.onUp);
  #|     el.removeEventListener("pointercancel", s.onCancel);
  #|     el.removeEventListener("pointerleave", s.onLeave);
  #|     el.removeEventListener("wheel", s.onWheel);
  #|     el.removeEventListener("keydown", s.onKey);
  #|     el.removeEventListener("keyup", s.onKeyUp);
  #|     el.removeEventListener("paste", s.onPaste);
  #|     el.removeEventListener("blur", s.onBlur);
  #|     el.removeEventListener("focus", s.onFocus);
  #|     el.removeEventListener("compositionstart", s.onCompStart);
  #|     el.removeEventListener("compositionupdate", s.onCompUpdate);
  #|     el.removeEventListener("compositionend", s.onCompEnd);
  #|     el.removeEventListener("dragover", s.onDragOver);
  #|     el.removeEventListener("drop", s.onDrop);
  #|     s.onMove = null;
  #|   };
  #| }

///|
extern "js" fn js_unlisten(id : String) -> Unit =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id || reg.active];
  #|   if (s && s.unlisten) s.unlisten();
  #| }

///|
extern "js" fn js_events(id : String) -> String =
  #| (id) => {
  #|   const reg = globalThis.__moonpane;
  #|   const s = reg && reg.slots[id || reg.active];
  #|   if (!s) return "";
  #|   const out = s.queue.join("\n");
  #|   s.queue = [];
  #|   return out;
  #| }
