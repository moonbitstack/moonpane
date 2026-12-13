// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv struct Board {
  mut tab : Int32
  mut name : String
  mut ticked : Bool
  mut size : Double
  mut chosen : Int32
  mut line : Int32
  mut work : Double
}

///|
let board : Board = {
  tab: 0,
  name: "",
  ticked: true,
  size: 0.35,
  chosen: 0,
  line: 0,
  work: 0.4,
}

///|
priv enum BoardMsg {
  SelectTab(Int32)
  SetName(String)
  ToggleTicked(Bool)
  SetSize(Double)
  SelectList(Int32)
  SelectTable(Int32)
  WorkDelta(Double)
}

///|
fn board_view(state : Board) -> @ui.Node[BoardMsg] {
  @ui.panel("board", "moonpane", [
    @ui.heading("heading", "moonsurf"),
    @ui.text("sub", "One tree, drawn on a canvas or as elements."),
    @ui.separator("sep"),
    @ui.tabs("tabs", ["Form", "List", "About"], active=state.tab).on_select(fn(
      i,
    ) {
      SelectTab(i)
    }),
    match state.tab {
      0 =>
        @ui.col("form", [
          @ui.input("name", state.name, placeholder="type here").on_change(fn(
            s,
          ) {
            SetName(s)
          }),
          @ui.checkbox("ticked", "Ticked", checked=state.ticked).on_toggle(fn(
            v,
          ) {
            ToggleTicked(v)
          }),
          @ui.slider("size", state.size, low=0.0, high=1.0).on_slide(fn(v) {
            SetSize(v)
          }),
          @ui.row("btns", [
            @ui.button("less", "Less").on_click_msg(WorkDelta(-0.1)),
            @ui.button("more", "More").on_click_msg(WorkDelta(0.1)),
          ]),
          @ui.progress("prog", state.work, label="progress"),
        ])
      1 =>
        @ui.col("listing", [
          @ui.list_(
            "list",
            ["alpha", "beta", "gamma", "delta"],
            selected=state.chosen,
          ).on_select(fn(i) { SelectList(i) }),
          @ui.table(
            "tbl",
            ["name", "size"],
            [["alpha", "12"], ["beta", "48"], ["gamma", "7"]],
            selected=state.line,
          ).on_select(fn(i) { SelectTable(i) }),
        ])
      _ =>
        @ui.col("about", [
          @ui.row("badges", [
            @ui.badge("bd", "stable"),
            @ui.spinner("sp", phase=0.25, label="running"),
            @ui.text("about-txt", "something is happening"),
          ]),
        ])
    },
  ])
}

///|
fn update_board(_state : Board, msg : BoardMsg) -> Board {
  match msg {
    SelectTab(i) => board.tab = i
    SetName(s) => board.name = s
    ToggleTicked(v) => board.ticked = v
    SetSize(v) => board.size = v
    SelectList(i) => board.chosen = i
    SelectTable(i) => board.line = i
    WorkDelta(d) => {
      let next = board.work + d
      board.work = if next < 0.0 {
        0.0
      } else if next > 1.0 {
        1.0
      } else {
        next
      }
    }
  }
  board
}

///|
fn make_board_runtime() -> @ui.Runtime[Board, BoardMsg] {
  @ui.Runtime::new(
    board,
    update_board,
    board_view,
    engine=@ui.PixelEngine::new(),
    theme=demo_theme(true),
  )
}

///|
/// The tree, drawn on a canvas.
#export_name("start_view")
pub fn start_view() -> Unit {
  let canvas : @canvas.Canvas = @canvas.Canvas::new()
  let rt = make_board_runtime()
  canvas.listen()
  let mut last = @web.now()
  frames(fn() {
    let now = @web.now()
    let dt = now - last
    last = now
    let frame = @spec.App::step(rt, canvas.raw(now, dt))
    @spec.Backend::present(canvas, frame) catch {
      _ => ()
    }
  })
}

///|
/// The same tree, drawn as elements in the document.
#export_name("start_view_html")
pub fn start_view_html() -> Unit {
  let page : @html.Html = @html.Html::new()
  let rt = make_board_runtime()
  page.listen()
  let mut last = @web.now()
  frames(fn() {
    let now = @web.now()
    let dt = now - last
    last = now
    let frame = @spec.App::step(rt, page.raw(now, dt))
    @spec.Backend::present(page, frame) catch {
      _ => ()
    }
  })
}
