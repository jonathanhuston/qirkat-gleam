import gleam/dict
import gleam/float
import gleam/int
import gleam/list
import lustre/attribute.{attribute}
import lustre/element.{type Element}
import lustre/element/svg
import lustre/event
import qirkat/board.{type Board, Piece}
import qirkat/move.{type Move}
import qirkat/player.{Dark, Light}
import qirkat/position.{type Position, Position}

// Board layout constants
const padding = 40.0

const grid_size = 80.0

const board_size = 320.0

const piece_radius = 14.0

const dot_radius = 6.0

fn pos_to_xy(pos: Position) -> #(Float, Float) {
  let x = padding +. int.to_float(pos.col) *. grid_size
  let y = padding +. int.to_float(pos.row) *. grid_size
  #(x, y)
}

pub fn render_board(
  board: Board,
  selected: Result(Position, Nil),
  valid_moves: List(Move),
  on_click: fn(Position) -> msg,
) -> Element(msg) {
  let total = board_size +. padding *. 2.0
  svg.svg(
    [
      attribute("viewBox", "0 0 " <> ftoa(total) <> " " <> ftoa(total)),
      attribute("width", "400"),
      attribute("height", "400"),
      attribute(
        "style",
        "display: block; margin: 0 auto; background-color: #000;",
      ),
    ],
    list.flatten([
      [render_border()],
      render_grid_lines(),
      render_valid_move_indicators(selected, valid_moves),
      render_pieces(board),
      render_click_targets(on_click),
    ]),
  )
}

fn render_border() -> Element(msg) {
  svg.rect([
    attribute("x", ftoa(padding -. 5.0)),
    attribute("y", ftoa(padding -. 5.0)),
    attribute("width", ftoa(board_size +. 10.0)),
    attribute("height", ftoa(board_size +. 10.0)),
    attribute("fill", "none"),
    attribute("stroke", "#555"),
    attribute("stroke-width", "2"),
  ])
}

fn render_grid_lines() -> List(Element(msg)) {
  let horizontal =
    list.map([0, 1, 2, 3, 4], fn(r) {
      let y = padding +. int.to_float(r) *. grid_size
      svg.line([
        attribute("x1", ftoa(padding)),
        attribute("y1", ftoa(y)),
        attribute("x2", ftoa(padding +. board_size)),
        attribute("y2", ftoa(y)),
        attribute("stroke", "#666"),
        attribute("stroke-width", "1"),
      ])
    })

  let vertical =
    list.map([0, 1, 2, 3, 4], fn(c) {
      let x = padding +. int.to_float(c) *. grid_size
      svg.line([
        attribute("x1", ftoa(x)),
        attribute("y1", ftoa(padding)),
        attribute("x2", ftoa(x)),
        attribute("y2", ftoa(padding +. board_size)),
        attribute("stroke", "#666"),
        attribute("stroke-width", "1"),
      ])
    })

  // Diagonals in every cell
  let diagonals =
    list.flat_map([0, 1, 2, 3], fn(r) {
      list.flat_map([0, 1, 2, 3], fn(c) {
        let x1 = padding +. int.to_float(c) *. grid_size
        let y1 = padding +. int.to_float(r) *. grid_size
        let x2 = x1 +. grid_size
        let y2 = y1 +. grid_size
        [
          // Top-left to bottom-right
          svg.line([
            attribute("x1", ftoa(x1)),
            attribute("y1", ftoa(y1)),
            attribute("x2", ftoa(x2)),
            attribute("y2", ftoa(y2)),
            attribute("stroke", "#666"),
            attribute("stroke-width", "1"),
          ]),
          // Top-right to bottom-left
          svg.line([
            attribute("x1", ftoa(x2)),
            attribute("y1", ftoa(y1)),
            attribute("x2", ftoa(x1)),
            attribute("y2", ftoa(y2)),
            attribute("stroke", "#666"),
            attribute("stroke-width", "1"),
          ]),
        ]
      })
    })

  list.flatten([horizontal, vertical, diagonals])
}

fn render_valid_move_indicators(
  selected: Result(Position, Nil),
  valid_moves: List(Move),
) -> List(Element(msg)) {
  case selected {
    Error(_) -> []
    Ok(sel_pos) -> {
      let #(sx, sy) = pos_to_xy(sel_pos)
      list.flat_map(valid_moves, fn(m) {
        let dest = move.move_to(m)
        let #(dx, dy) = pos_to_xy(dest)
        [
          svg.line([
            attribute("x1", ftoa(sx)),
            attribute("y1", ftoa(sy)),
            attribute("x2", ftoa(dx)),
            attribute("y2", ftoa(dy)),
            attribute("stroke", "#4488ff"),
            attribute("stroke-width", "2"),
            attribute("opacity", "0.6"),
          ]),
          svg.circle([
            attribute("cx", ftoa(dx)),
            attribute("cy", ftoa(dy)),
            attribute("r", ftoa(dot_radius)),
            attribute("fill", "#4488ff"),
            attribute("opacity", "0.8"),
          ]),
        ]
      })
    }
  }
}

fn render_pieces(board: Board) -> List(Element(msg)) {
  dict.fold(board, [], fn(acc, pos, piece) {
    let #(x, y) = pos_to_xy(pos)
    let Piece(owner) = piece
    let circle = case owner {
      Dark ->
        svg.circle([
          attribute("cx", ftoa(x)),
          attribute("cy", ftoa(y)),
          attribute("r", ftoa(piece_radius)),
          attribute("fill", "#A0522D"),
          attribute("stroke", "#5C3317"),
          attribute("stroke-width", "2"),
        ])
      Light ->
        svg.circle([
          attribute("cx", ftoa(x)),
          attribute("cy", ftoa(y)),
          attribute("r", ftoa(piece_radius)),
          attribute("fill", "#000"),
          attribute("stroke", "#D2B48C"),
          attribute("stroke-width", "2"),
        ])
    }
    [circle, ..acc]
  })
}

fn render_click_targets(on_click: fn(Position) -> msg) -> List(Element(msg)) {
  list.flat_map([0, 1, 2, 3, 4], fn(r) {
    list.map([0, 1, 2, 3, 4], fn(c) {
      let pos = Position(r, c)
      let #(x, y) = pos_to_xy(pos)
      svg.circle([
        attribute("cx", ftoa(x)),
        attribute("cy", ftoa(y)),
        attribute("r", ftoa(piece_radius +. 4.0)),
        attribute("fill", "transparent"),
        attribute("cursor", "pointer"),
        event.on_click(on_click(pos)),
      ])
    })
  })
}

/// Render for MidJump: show the jumping piece and available landing dots
pub fn render_midjump_indicators(
  pos: Position,
  destinations: List(Position),
) -> List(Element(msg)) {
  let #(sx, sy) = pos_to_xy(pos)

  // Highlight the jumping piece
  let highlight =
    svg.circle([
      attribute("cx", ftoa(sx)),
      attribute("cy", ftoa(sy)),
      attribute("r", ftoa(piece_radius +. 4.0)),
      attribute("fill", "none"),
      attribute("stroke", "#4488ff"),
      attribute("stroke-width", "2"),
      attribute("opacity", "0.8"),
    ])

  let dots =
    list.flat_map(destinations, fn(dest) {
      let #(dx, dy) = pos_to_xy(dest)
      [
        svg.line([
          attribute("x1", ftoa(sx)),
          attribute("y1", ftoa(sy)),
          attribute("x2", ftoa(dx)),
          attribute("y2", ftoa(dy)),
          attribute("stroke", "#4488ff"),
          attribute("stroke-width", "2"),
          attribute("opacity", "0.6"),
        ]),
        svg.circle([
          attribute("cx", ftoa(dx)),
          attribute("cy", ftoa(dy)),
          attribute("r", ftoa(dot_radius)),
          attribute("fill", "#4488ff"),
          attribute("opacity", "0.8"),
        ]),
      ]
    })

  [highlight, ..dots]
}

fn ftoa(f: Float) -> String {
  float.to_string(f)
}
