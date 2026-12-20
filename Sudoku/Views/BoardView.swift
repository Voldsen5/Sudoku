import SwiftUI

struct BoardView: View {
    let vm: GameViewModel

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let cellSize = size / 9
            let selRow = vm.gameState.selectedRow
            let selCol = vm.gameState.selectedCol
            let selectedValue = selRow.flatMap { r in selCol.flatMap { c in vm.board[r, c].value } }

            ZStack {
                // Cell grid. Highlights are derived from the selection here rather
                // than stored on every cell, so a tap only redraws cells that change.
                VStack(spacing: 0) {
                    ForEach(0..<9, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<9, id: \.self) { col in
                                let cell = vm.board[row, col]
                                let isSelected = row == selRow && col == selCol
                                let sharesUnit = selRow.map { sr in selCol.map { sc in
                                    row == sr || col == sc || (row / 3 == sr / 3 && col / 3 == sc / 3)
                                } ?? false } ?? false
                                CellView(
                                    cell: cell,
                                    row: row,
                                    col: col,
                                    isSelected: isSelected,
                                    isHighlighted: sharesUnit && !isSelected,
                                    isSameValue: !isSelected && selectedValue != nil && cell.value == selectedValue,
                                    size: cellSize
                                ) {
                                    vm.selectCell(row: row, col: col)
                                }
                                .equatable()
                                // Under the spotlight VoiceOver reaches only the hinted cell.
                                .accessibilityHidden(vm.isHintSpotlit && !isSelected)
                            }
                        }
                    }
                }

                // Inner grid lines; the outline is the board shape's own edge.
                Canvas { ctx, size in
                    drawGrid(ctx: ctx, size: size)
                }
                .frame(width: size, height: size)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .frame(width: size, height: size)
            .anchorPreference(key: SpotlightHoles.self, value: .bounds) { anchor in
                guard vm.isHintSpotlit, let selRow, let selCol else { return [] }
                return [SpotlightHole(anchor: anchor) { board in
                    Self.spotlightPath(row: selRow, col: selCol, in: board)
                }]
            }
            .background(Theme.card)
            .clipShape(Theme.boardShape)
            .overlay(Theme.boardShape.strokeBorder(Theme.gridBox, lineWidth: Self.outline))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    /// The hinted cell's own square, without the grid lines around it, cut to
    /// the inside of the board's outline at the edges.
    static func spotlightPath(row: Int, col: Int, in board: CGRect) -> Path {
        let cell = board.width / 9
        // Grid lines are centred on cell edges, so half of each lies inside.
        func half(_ line: Int) -> CGFloat { line % 3 == 0 ? boxLine / 2 : cellLine / 2 }
        let left = board.minX + CGFloat(col) * cell + half(col)
        let top = board.minY + CGFloat(row) * cell + half(row)
        let rect = CGRect(
            x: left, y: top,
            width: cell - half(col) - half(col + 1),
            height: cell - half(row) - half(row + 1)
        )
        let inside = Theme.boardShape.inset(by: outline).path(in: board)
        return Path(rect).intersection(inside)
    }

    private static let cellLine: CGFloat = 0.75
    private static let boxLine: CGFloat = 2
    private static let outline: CGFloat = 2.5

    private func drawGrid(ctx: GraphicsContext, size: CGSize) {
        let cell = size.width / 9

        // Cell lines first, so the box lines sit on top where they cross.
        for isBox in [false, true] {
            var path = Path()
            for i in 1...8 where (i % 3 == 0) == isBox {
                let offset = CGFloat(i) * cell
                path.move(to: CGPoint(x: offset, y: 0))
                path.addLine(to: CGPoint(x: offset, y: size.height))
                path.move(to: CGPoint(x: 0, y: offset))
                path.addLine(to: CGPoint(x: size.width, y: offset))
            }
            ctx.stroke(
                path,
                with: .color(isBox ? Theme.gridBox : Theme.gridCell),
                lineWidth: isBox ? Self.boxLine : Self.cellLine
            )
        }
    }
}
