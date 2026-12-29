// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Policy controlling browser interaction guards and custom scrollbars.
#derive(Eq, Debug)
pub struct GuardPolicy {
  disable_select : Bool
  disable_drag : Bool
  disable_ligatures : Bool
  custom_scrollbar : Bool
}

///|
/// Default guard policy enforcing non-selectable chrome, non-draggable media,
/// disabled contextual ligatures, and dual-track custom scrollbars.
pub fn GuardPolicy::default() -> GuardPolicy {
  {
    disable_select: true,
    disable_drag: true,
    disable_ligatures: true,
    custom_scrollbar: true,
  }
}

///|
/// Generate scoped CSS implementing the requested `GuardPolicy`.
pub fn guard_css(
  selector : String,
  policy~ : GuardPolicy = GuardPolicy::default(),
) -> String {
  let sb = StringBuilder()
  if policy.disable_select {
    sb.write_string(
      "\{selector}{user-select:none;-webkit-user-select:none}\n" +
      "\{selector} pre,\{selector} code,\{selector} input,\{selector} textarea{user-select:text;-webkit-user-select:text}\n",
    )
  }
  if policy.disable_drag {
    sb.write_string(
      "\{selector} img,\{selector} svg,\{selector} canvas,\{selector} a{-webkit-user-drag:none;user-drag:none}\n",
    )
  }
  if policy.disable_ligatures {
    sb.write_string("\{selector}{font-variant-ligatures:no-contextual}\n")
  }
  if policy.custom_scrollbar {
    sb.write_string(
      "\{selector}::-webkit-scrollbar{width:8px;height:8px}\n" +
      "\{selector}::-webkit-scrollbar-thumb{background:rgba(128,128,128,0.45);border-radius:4px}\n" +
      "@supports not selector(::-webkit-scrollbar){\{selector}{scrollbar-width:thin;scrollbar-color:rgba(128,128,128,0.45) transparent}}\n",
    )
  }
  sb.to_string()
}

///|
/// Install the interaction guard style tag and event interceptors for `id`.
pub fn install_guard(
  id : String,
  policy~ : GuardPolicy = GuardPolicy::default(),
) -> Unit {
  js_install_guard(id, guard_css("#" + id, policy~))
}

///|
/// Remove the interaction guard style tag and event interceptors for `id`.
pub fn uninstall_guard(id : String) -> Unit {
  js_uninstall_guard(id)
}
