// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "lis_indices finds longest increasing subsequence skipping negatives" {
  assert_eq(@html.lis_indices([]), [])
  assert_eq(@html.lis_indices([-1, -1]), [])
  assert_eq(@html.lis_indices([0, 1, 2, 3]), [0, 1, 2, 3])
  assert_eq(@html.lis_indices([2, 0, 1, -1, 3]), [1, 2, 4])
  assert_eq(@html.lis_indices([3, 2, 1, 0]).length(), 1)
}

///|
test "diff_children emits minimal LIS patches for reorder, update, mount, remove" {
  let prev = [
    @html.DomNode::new("a", "button", text="A"),
    @html.DomNode::new("b", "button", text="B"),
    @html.DomNode::new("c", "button", text="C"),
  ]
  let next = [
    @html.DomNode::new("c", "button", text="C!"),
    @html.DomNode::new("a", "button", text="A"),
    @html.DomNode::new("d", "span", text="D"),
  ]
  let patches = @html.diff_children(prev, next)
  assert_true(patches.contains(@html.Remove("b")))
  assert_true(patches.contains(@html.Mount(next[2])))
  assert_true(patches.contains(@html.Update(next[0])))
  assert_true(patches.contains(@html.Move(key="c", before="a")))
  assert_eq(
    patches
    .filter(fn(p) {
      match p {
        @html.Move(..) => true
        _ => false
      }
    })
    .length(),
    1,
  )
}

///|
test "Reconciler hydrate adopts SSR nodes with zero diff on identical frame" {
  let rec = @html.Reconciler::new()
  let nodes = [
    @html.DomNode::new("h1", "h1", text="Title", aria_label="Title"),
    @html.DomNode::new("go", "button", text="Go", aria_label="Go"),
  ]
  assert_eq(rec.hydrate(nodes), 2)
  assert_true(rec.is_hydrated())
  assert_eq(rec.reconcile(nodes), [])
  let next = [
    @html.DomNode::new("h1", "h1", text="Title", aria_label="Title"),
    @html.DomNode::new("go", "button", text="Run", aria_label="Run"),
  ]
  let patches = rec.reconcile(next)
  assert_eq(patches, [@html.Update(next[1])])
}

///|
test "guard_css includes user-select whitelist, drag guard, and @supports scrollbar" {
  let css = @html.guard_css("#app")
  assert_true(css.contains("user-select:none"))
  assert_true(css.contains("#app pre,#app code,#app input,#app textarea"))
  assert_true(css.contains("-webkit-user-drag:none"))
  assert_true(css.contains("font-variant-ligatures:no-contextual"))
  assert_true(css.contains("@supports not selector(::-webkit-scrollbar)"))
}
