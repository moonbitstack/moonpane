// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "OffscreenBridge tracks lifecycle and WebCanvas handle" {
  let bridge = @canvas.OffscreenBridge::new("viewport-3d")
  assert_eq(bridge.state(), @canvas.MainThread)
  assert_eq(bridge.surface_handle(), @spec.WebCanvas(selector="#viewport-3d"))
  assert_eq(bridge.gpu_format(), "bgra8unorm")
  bridge.dispose()
  assert_eq(bridge.state(), @canvas.Disposed)
  assert_false(bridge.transfer())
  assert_false(bridge.configure_gpu())
}
