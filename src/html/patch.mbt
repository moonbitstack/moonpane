// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Lightweight keyed DOM node descriptor used for LIS diffing and SSR hydration.
#derive(Eq, Debug)
pub struct DomNode {
  key : String
  tag : String
  text : String
  value : String
  aria_label : String
  disabled : Bool
  checked : Bool
  focused : Bool
}

///|
/// Construct a `DomNode`.
pub fn DomNode::new(
  key : String,
  tag : String,
  text~ : String = "",
  value~ : String = "",
  aria_label~ : String = "",
  disabled~ : Bool = false,
  checked~ : Bool = false,
  focused~ : Bool = false,
) -> DomNode {
  { key, tag, text, value, aria_label, disabled, checked, focused, }
}

///|
/// Minimal DOM mutation emitted by keyed LIS reconciliation.
#derive(Eq, Debug)
pub(all) enum DomPatch {
  Mount(DomNode)
  Update(DomNode)
  Remove(String)
  Move(key~ : String, before~ : String)
}

///|
fn role_tag(role : @spec.Role) -> String {
  match role {
    @spec.Button => "button"
    @spec.TextInput => "input"
    @spec.TextArea => "textarea"
    @spec.Checkbox | @spec.Switch | @spec.Radio => "label"
    @spec.Slider | @spec.ColorPicker => "input"
    @spec.Select => "select"
    @spec.Link => "a"
    @spec.Image => "img"
    @spec.Progress => "progress"
    @spec.List => "ul"
    @spec.ListItem => "li"
    @spec.Table => "table"
    @spec.Panel => "section"
    @spec.Modal => "dialog"
    @spec.Separator => "hr"
    @spec.Text | @spec.Badge => "span"
    @spec.CanvasSlot => "canvas"
    @spec.Heading(level) => {
      let lv = if level < 1 { 1 } else if level > 6 { 6 } else { level }
      "h" + lv.to_string()
    }
    _ => "div"
  }
}

///|
/// Project a `@spec.SemanticNode` slice into flat keyed `DomNode` descriptors.
pub fn from_semantic(nodes : Array[@spec.SemanticNode]) -> Array[DomNode] {
  let out : Array[DomNode] = []
  for n in nodes {
    out.push(
      DomNode::new(
        n.id,
        role_tag(n.role),
        text=n.label,
        value=n.value,
        aria_label=n.label,
        disabled=n.disabled,
        checked=n.checked,
        focused=n.focused,
      ),
    )
  }
  out
}

///|
/// Compute the Longest Increasing Subsequence indices of `seq` in O(N log N).
/// Negative entries are ignored as newly mounted nodes.
pub fn lis_indices(seq : Array[Int32]) -> Array[Int32] {
  let n = seq.length()
  if n == 0 {
    return []
  }
  let tails : Array[Int32] = []
  let prev : Array[Int32] = Array::make(n, -1)
  for i in 0..<n {
    let val = seq[i]
    if val < 0 {
      continue
    }
    let mut lo = 0
    let mut hi = tails.length()
    while lo < hi {
      let mid = (lo + hi) / 2
      if seq[tails[mid]] < val {
        lo = mid + 1
      } else {
        hi = mid
      }
    }
    if lo > 0 {
      prev[i] = tails[lo - 1]
    }
    if lo == tails.length() {
      tails.push(i)
    } else {
      tails[lo] = i
    }
  }
  if tails.is_empty() {
    return []
  }
  let res : Array[Int32] = []
  let mut k = tails[tails.length() - 1]
  while k >= 0 {
    res.push(k)
    k = prev[k]
  }
  res.rev()
}

///|
fn find_key(nodes : Array[DomNode], key : String) -> Int32 {
  for i in 0..<nodes.length() {
    if nodes[i].key == key {
      return i
    }
  }
  -1
}

///|
/// Compute minimal keyed DOM patches from `prev` to `next` using LIS ordering.
pub fn diff_children(
  prev : Array[DomNode],
  next : Array[DomNode],
) -> Array[DomPatch] {
  let patches : Array[DomPatch] = []
  for p in prev {
    if find_key(next, p.key) < 0 {
      patches.push(Remove(p.key))
    }
  }
  let mapping : Array[Int32] = []
  for node in next {
    let old_idx = find_key(prev, node.key)
    mapping.push(old_idx)
    if old_idx < 0 {
      patches.push(Mount(node))
    } else if prev[old_idx] != node {
      patches.push(Update(node))
    }
  }
  let kept = lis_indices(mapping)
  let in_lis : Array[Bool] = Array::make(next.length(), false)
  for idx in kept {
    in_lis[idx] = true
  }
  let mut i = next.length() - 1
  while i >= 0 {
    if mapping[i] >= 0 && !in_lis[i] {
      let before = if i + 1 < next.length() { next[i + 1].key } else { "" }
      patches.push(Move(key=next[i].key, before~))
    }
    i -= 1
  }
  patches
}

///|
/// Stateful keyed DOM reconciler supporting incremental patching and SSR hydration.
pub struct Reconciler {
  mut current : Array[DomNode]
  mut hydrated : Bool
}

///|
/// Create an empty `Reconciler`.
pub fn Reconciler::new() -> Reconciler {
  { current: [], hydrated: false, }
}

///|
/// Hydrate from an existing SSR node list without emitting mounts or removals.
pub fn Reconciler::hydrate(self : Reconciler, nodes : Array[DomNode]) -> Int32 {
  self.current = nodes.copy()
  self.hydrated = true
  nodes.length()
}

///|
/// Hydrate from `@spec.SemanticNode` descriptors.
pub fn Reconciler::hydrate_semantic(
  self : Reconciler,
  nodes : Array[@spec.SemanticNode],
) -> Int32 {
  self.hydrate(from_semantic(nodes))
}

///|
/// Whether the reconciler has been hydrated from SSR markup.
pub fn Reconciler::is_hydrated(self : Reconciler) -> Bool {
  self.hydrated
}

///|
/// Reconcile to a new `DomNode` list and return the minimal patch sequence.
pub fn Reconciler::reconcile(
  self : Reconciler,
  next : Array[DomNode],
) -> Array[DomPatch] {
  let patches = diff_children(self.current, next)
  self.current = next.copy()
  patches
}

///|
/// Reconcile directly from `@spec.SemanticNode` descriptors.
pub fn Reconciler::reconcile_semantic(
  self : Reconciler,
  nodes : Array[@spec.SemanticNode],
) -> Array[DomPatch] {
  self.reconcile(from_semantic(nodes))
}
