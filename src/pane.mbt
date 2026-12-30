// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub using @web {
  type EventBus,
  type MediaState,
  type MediaWatcher,
  type MemoryPicker,
  trait FilePicker,
}

///|
pub using @html {
  type DomNode,
  type DomPatch,
  type GuardPolicy,
  type Html,
  type Reconciler,
}

///|
pub using @canvas {type Canvas, type OffscreenBridge, type WorkerState}

///|
pub using @surf {type CanvasOp, type SurfCanvasBackend, type SurfHtmlBackend}

///|
pub using @route {
  type BrowserRouter,
  type MemoryRouter,
  type Route,
  trait RouteHost,
}

///|
/// Active backend surface backing a `MountedPane`.
pub enum PaneSurface {
  Html(@html.Html)
  Canvas(@canvas.Canvas)
  Offscreen(@canvas.OffscreenBridge)
}

///|
/// Handle returned by `mount` owning a configured browser surface and media
/// watcher. Call `dispose()` to detach listeners, observers, and guards.
pub struct MountedPane {
  config : PaneConfig
  surface : PaneSurface
  media : @web.MediaWatcher
  mut last_time : Double
  mut disposed : Bool
}

///|
/// Resolved configuration used when mounting this pane.
pub fn MountedPane::config(self : MountedPane) -> PaneConfig {
  self.config
}

///|
/// Underlying backend surface owned by this pane.
pub fn MountedPane::surface(self : MountedPane) -> PaneSurface {
  self.surface
}

///|
/// Zero-FFI surface descriptor identifying this mounted pane.
pub fn MountedPane::surface_handle(self : MountedPane) -> @spec.SurfaceHandle {
  match self.surface {
    Html(h) => h.surface_handle()
    Canvas(c) => c.surface_handle()
    Offscreen(b) => b.surface_handle()
  }
}

///|
/// Current logical viewport snapshot of this mounted pane.
pub fn MountedPane::viewport(self : MountedPane) -> @spec.Viewport {
  let theme = self.media.mode()
  match self.surface {
    Html(h) => @web.slot_viewport(h.id(), theme~)
    Canvas(c) => @web.slot_viewport(c.id(), theme~)
    Offscreen(_) => @spec.Viewport::new(1.0, 1.0, theme~)
  }
}

///|
/// Whether `dispose()` has already been called on this pane.
pub fn MountedPane::is_disposed(self : MountedPane) -> Bool {
  self.disposed
}

///|
/// Advance `app` by one frame and present it on the mounted surface.
pub fn MountedPane::step_with(
  self : MountedPane,
  app : &@spec.App,
  now~ : Double,
  dt~ : Double,
) -> Unit raise @spec.Refused {
  if self.disposed {
    return
  }
  self.last_time = now
  let theme = self.media.mode()
  match self.surface {
    Html(h) => {
      let frame = app.step(h.raw(now, dt, theme~))
      @spec.Backend::present(h, frame)
    }
    Canvas(c) => {
      let frame = app.step(c.raw(now, dt, theme~))
      @spec.Backend::present(c, frame)
    }
    Offscreen(_) => {
      let input = @spec.RawInput::new(self.viewport(), now~, dt~)
      let _ = app.step(input)
    }
  }
}

///|
/// Unlisten, disconnect observers, and mark this pane disposed.
pub fn MountedPane::dispose(self : MountedPane) -> Unit {
  if self.disposed {
    return
  }
  self.disposed = true
  match self.surface {
    Html(h) => {
      h.unlisten()
      h.dispose()
    }
    Canvas(c) => {
      c.unlisten()
      c.dispose()
    }
    Offscreen(b) => b.dispose()
  }
}

///|
/// Mount a `@spec.App` onto a browser container using `config` (defaults to
/// `pane_config`: `#app` in `Html` mode with interaction guard enabled).
pub fn mount(app : &@spec.App, config? : PaneConfig) -> MountedPane {
  let cfg = config.unwrap_or(pane_config)
  let id = cfg.element_id()
  let media = @web.MediaWatcher::new(storage_key=cfg.theme_storage_key)
  let t0 = @web.now()
  let theme = media.mode()
  let surface : PaneSurface = match cfg.mode {
    Html => {
      let h = @html.Html::new(id~)
      if cfg.interaction_guard {
        h.install_guard()
      }
      h.listen()
      let frame = app.step(h.raw(t0, 0.0, theme~))
      @spec.Backend::present(h, frame) catch {
        _ => ()
      }
      Html(h)
    }
    Canvas2d => {
      let c = @canvas.Canvas::new(id~)
      c.listen()
      let frame = app.step(c.raw(t0, 0.0, theme~))
      @spec.Backend::present(c, frame) catch {
        _ => ()
      }
      Canvas(c)
    }
    WebGpu => {
      let b = @canvas.OffscreenBridge::new(id)
      let _ = b.configure_gpu()
      Offscreen(b)
    }
    Offscreen => {
      let b = @canvas.OffscreenBridge::new(id)
      let _ = b.transfer()
      Offscreen(b)
    }
  }
  { config: cfg, surface, media, last_time: t0, disposed: false, }
}
