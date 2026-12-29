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

  assert_eq(@laws.dpr_backing_extent(100, 100), 100)
  assert_eq(@laws.dpr_backing_extent(100, 150), 150)
  assert_eq(@laws.dpr_backing_extent(100, 200), 200)

  assert_eq(@laws.lis_index_bound(-3, 5), 0)
  assert_eq(@laws.lis_index_bound(9, 5), 4)
  assert_eq(@laws.lis_index_bound(2, 5), 2)

  assert_eq(@laws.surrogate_split_safe(4, 0xDC00), 3)
  assert_eq(@laws.surrogate_split_safe(4, 0xDFFF), 3)
  assert_eq(@laws.surrogate_split_safe(4, 0x0041), 4)

  assert_eq(@laws.clip_inset_edge(-12), 0)
  assert_eq(@laws.clip_inset_edge(8), 8)

  assert_eq(@laws.clamp_pressure_x1000(-5), 0)
  assert_eq(@laws.clamp_pressure_x1000(1500), 1000)
  assert_eq(@laws.clamp_pressure_x1000(512), 512)

  assert_eq(@laws.history_cursor_bound(-1, 3), 0)
  assert_eq(@laws.history_cursor_bound(5, 3), 2)
  assert_eq(@laws.history_cursor_bound(1, 3), 1)

  assert_eq(@laws.ime_range_end(2, 1, 5), 2)
  assert_eq(@laws.ime_range_end(2, 9, 5), 5)
  assert_eq(@laws.ime_range_end(2, 4, 5), 4)

  assert_eq(@laws.patch_move_count(10, 4), 6)
  assert_eq(@laws.patch_move_count(5, 5), 0)
}
