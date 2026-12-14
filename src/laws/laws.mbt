// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Clamp an HTML heading level into the valid `[1, 6]` range.
pub fn clamp_heading_level(
  level : Int32,
) -> Int32 where {
  proof_ensure: r => r >= 1 && r <= 6,
} {
  if level < 1 {
    1
  } else if level > 6 {
    6
  } else {
    level
  }
}

///|
/// Clamp a visual caret slot index into `[0, count]`.
pub fn clamp_caret_slot(
  slot : Int32,
  count : Int32,
) -> Int32 where {
  proof_require: count >= 0,
  proof_ensure: r => r >= 0 && r <= count,
} {
  if slot < 0 {
    0
  } else if slot > count {
    count
  } else {
    slot
  }
}

///|
/// Compute the non-negative character span length between `anchor` and `focus`.
pub fn selection_span(
  anchor : Int32,
  focus : Int32,
) -> Int32 where {
  proof_require: anchor >= 0 &&
  focus >= 0 &&
  anchor <= 1073741823 &&
  focus <= 1073741823,
  proof_ensure: r => r >= 0,
} {
  if anchor <= focus {
    focus - anchor
  } else {
    anchor - focus
  }
}

///|
/// Clamp an 8-bit alpha channel into `[0, 255]`.
pub fn clamp_alpha8(
  alpha : Int32,
) -> Int32 where {
  proof_ensure: r => r >= 0 && r <= 255,
} {
  if alpha < 0 {
    0
  } else if alpha > 255 {
    255
  } else {
    alpha
  }
}
