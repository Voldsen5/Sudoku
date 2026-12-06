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
            .background(Theme.card)
            .clipShape(Theme.boardShape)
            .overlay(Theme.boardShape.strokeBorder(Theme.gridBox, lineWidth: 2.5))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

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
                lineWidth: isBox ? 2 : 0.75
            )
        }
    }
}
