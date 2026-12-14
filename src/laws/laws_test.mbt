// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "moonpane formal laws hold at runtime" {
  assert_eq(@laws.clamp_heading_level(0), 1)
  assert_eq(@laws.clamp_heading_level(9), 6)
  assert_eq(@laws.clamp_heading_level(3), 3)

  assert_eq(@laws.clamp_caret_slot(-2, 5), 0)
  assert_eq(@laws.clamp_caret_slot(10, 5), 5)
  assert_eq(@laws.clamp_caret_slot(3, 5), 3)

  assert_eq(@laws.selection_span(2, 7), 5)
  assert_eq(@laws.selection_span(7, 2), 5)

  assert_eq(@laws.clamp_alpha8(-1), 0)
  assert_eq(@laws.clamp_alpha8(300), 255)
  assert_eq(@laws.clamp_alpha8(128), 128)
}
