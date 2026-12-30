// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Rendering and host surface mode selected when mounting a pane.
#derive(Eq, Debug)
pub(all) enum PaneMode {
  Html
  Canvas2d
  WebGpu
  Offscreen
}

///|
/// Configuration for mounting a browser pane surface.
#derive(Eq, Debug)
pub struct PaneConfig {
  selector : String
  mode : PaneMode
  interaction_guard : Bool
  theme_storage_key : String
  capture_wheel : Bool
}

///|
/// Default pane mounting preset (`#app`, `Html` mode, interaction guard on).
pub let pane_config : PaneConfig = {
  selector: "#app",
  mode: Html,
  interaction_guard: true,
  theme_storage_key: "moonpane-theme",
  capture_wheel: true,
}

///|
/// Build a `PaneConfig` starting from the standard library preset.
pub fn PaneConfig::new(
  selector~ : String = "#app",
  mode~ : PaneMode = Html,
  interaction_guard~ : Bool = true,
  theme_storage_key~ : String = "moonpane-theme",
  capture_wheel~ : Bool = true,
) -> PaneConfig {
  { selector, mode, interaction_guard, theme_storage_key, capture_wheel, }
}

///|
/// Container element id with any leading `#` selector prefix removed.
pub fn PaneConfig::element_id(self : PaneConfig) -> String {
  if self.selector.has_prefix("#") {
    self.selector[1:].to_owned()
  } else {
    self.selector
  }
}

///|
/// Merge a `PaneConfig` record with flat call-site overrides using `@moonknob`
/// three-layer precedence (`pane_config` < `config` < flat arguments).
#callsite(autofill(loc))
pub fn PaneConfig::resolve(
  config~ : PaneConfig = pane_config,
  selector? : String,
  mode? : PaneMode,
  interaction_guard? : Bool,
  theme_storage_key? : String,
  capture_wheel? : Bool,
  wins~ : @moonknob.Wins = Extra,
  clash~ : @moonknob.OnClash[PaneConfig] = Ignore,
  loc~ : SourceLoc,
) -> PaneConfig {
  let merge = @moonknob.Merge::new(wins)
  let merged : PaneConfig = {
    selector: merge.pick("selector", config.selector, selector),
    mode: merge.pick("mode", config.mode, mode),
    interaction_guard: merge.pick(
      "interaction_guard",
      config.interaction_guard,
      interaction_guard,
    ),
    theme_storage_key: merge.pick(
      "theme_storage_key",
      config.theme_storage_key,
      theme_storage_key,
    ),
    capture_wheel: merge.pick(
      "capture_wheel",
      config.capture_wheel,
      capture_wheel,
    ),
  }
  merge.settle(clash, config, merged, "PaneConfig::resolve", loc~)
}
