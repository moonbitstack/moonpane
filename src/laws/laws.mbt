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

///|
/// Compute a positive physical canvas backing extent from logical size and
/// DPR scaled by 100 (`scale_x100 >= 100` represents `dpr >= 1.0`).
pub fn dpr_backing_extent(
  logical : Int32,
  scale_x100 : Int32,
) -> Int32 where {
  proof_require: logical >= 1 &&
  logical <= 16384 &&
  scale_x100 >= 100 &&
  scale_x100 <= 800,
  proof_ensure: r => r >= logical,
} {
  let prod = logical * scale_x100
  let rounded = (prod + 50) / 100
  if rounded < logical {
    logical
  } else {
    rounded
  }
}

///|
/// Clamp an LIS reconciliation index into `[0, len - 1]` for non-empty lists.
pub fn lis_index_bound(
  idx : Int32,
  len : Int32,
) -> Int32 where {
  proof_require: len > 0,
  proof_ensure: r => r >= 0 && r < len,
} {
  if idx < 0 {
    0
  } else if idx >= len {
    len - 1
  } else {
    idx
  }
}

///|
/// Adjust a UTF-16 split offset so it never lands inside a low surrogate
/// (`0xDC00..0xDFFF`).
pub fn surrogate_split_safe(
  mid : Int32,
  code_unit : Int32,
) -> Int32 where {
  proof_require: mid >= 1 && code_unit >= 0 && code_unit <= 65535,
  proof_ensure: r => r >= 0 && r <= mid,
} {
  if code_unit >= 56320 && code_unit <= 57343 {
    mid - 1
  } else {
    mid
  }
}

///|
/// Compute a non-negative CSS `inset()` edge offset.
pub fn clip_inset_edge(
  edge : Int32,
) -> Int32 where {
  proof_ensure: r => r >= 0,
} {
  if edge < 0 {
    0
  } else {
    edge
  }
}

///|
/// Clamp PointerEvent pressure quantized to `[0, 1000]`.
pub fn clamp_pressure_x1000(
  pressure : Int32,
) -> Int32 where {
  proof_ensure: r => r >= 0 && r <= 1000,
} {
  if pressure < 0 {
    0
  } else if pressure > 1000 {
    1000
  } else {
    pressure
  }
}

///|
/// Clamp a browser history stack cursor into `[0, len - 1]` for non-empty stacks.
pub fn history_cursor_bound(
  cursor : Int32,
  len : Int32,
) -> Int32 where {
  proof_require: len > 0,
  proof_ensure: r => r >= 0 && r < len,
} {
  if cursor < 0 {
    0
  } else if cursor >= len {
    len - 1
  } else {
    cursor
  }
}

///|
/// Normalize an IME preedit range stop so that `start <= stop <= len`.
pub fn ime_range_end(
  start : Int32,
  stop : Int32,
  len : Int32,
) -> Int32 where {
  proof_require: len >= 0 && start >= 0 && start <= len,
  proof_ensure: r => r >= start && r <= len,
} {
  let clamped = if stop < start { start } else { stop }
  if clamped > len {
    len
  } else {
    clamped
  }
}

///|
/// Compute the bounded count of DOM moves when `kept` nodes stay in LIS order.
pub fn patch_move_count(
  total : Int32,
  kept : Int32,
) -> Int32 where {
  proof_require: total >= 0 && kept >= 0 && kept <= total,
  proof_ensure: r => r >= 0 && r <= total,
} {
  total - kept
}
