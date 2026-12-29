// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Capability probe for `OffscreenCanvas` transfer support.
pub fn supports_offscreen() -> Bool {
  js_supports_offscreen()
}

///|
/// Capability probe for WebGPU (`navigator.gpu`) availability.
pub fn supports_webgpu() -> Bool {
  js_supports_webgpu()
}

///|
/// Lifecycle state of an `OffscreenBridge` surface.
#derive(Eq, Debug)
pub(all) enum WorkerState {
  MainThread
  Transferred
  WebGpuReady
  Disposed
}

///|
/// Manages `OffscreenCanvas` transfer and WebGPU `<canvas>` surface handshake
/// for a mounted canvas slot id.
pub struct OffscreenBridge {
  id : String
  mut state : WorkerState
  mut format : String
}

///|
/// Create an `OffscreenBridge` bound to an existing canvas element id.
pub fn OffscreenBridge::new(id : String) -> OffscreenBridge {
  { id, state: MainThread, format: "bgra8unorm", }
}

///|
/// Current lifecycle state of this bridge.
pub fn OffscreenBridge::state(self : OffscreenBridge) -> WorkerState {
  self.state
}

///|
/// Surface descriptor usable by `moonwgpu` / `moongfx` / `moon3d`.
pub fn OffscreenBridge::surface_handle(
  self : OffscreenBridge,
) -> @spec.SurfaceHandle {
  @spec.SurfaceHandle::WebCanvas(selector="#" + self.id)
}

///|
/// Transfer control of the backing `<canvas>` to an `OffscreenCanvas`.
pub fn OffscreenBridge::transfer(self : OffscreenBridge) -> Bool {
  if self.state == Disposed {
    return false
  }
  if js_transfer_offscreen(self.id) {
    self.state = Transferred
    true
  } else {
    false
  }
}

///|
/// Request and record a WebGPU `GPUCanvasContext` on this canvas slot.
pub fn OffscreenBridge::configure_gpu(
  self : OffscreenBridge,
  format~ : String = "bgra8unorm",
) -> Bool {
  if self.state == Disposed {
    return false
  }
  self.format = format
  if js_configure_webgpu(self.id, format) {
    self.state = WebGpuReady
    true
  } else {
    false
  }
}

///|
/// Configured WebGPU texture format.
pub fn OffscreenBridge::gpu_format(self : OffscreenBridge) -> String {
  self.format
}

///|
/// Mark the bridge disposed and detach its backing slot.
pub fn OffscreenBridge::dispose(self : OffscreenBridge) -> Unit {
  if self.state != Disposed {
    self.state = Disposed
    @web.detach(self.id)
  }
}
