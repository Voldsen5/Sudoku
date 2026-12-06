import SwiftUI

struct CellView: View, Equatable {
    let cell: Cell
    let row: Int
    let col: Int
    let isSelected: Bool
    let isHighlighted: Bool
    let isSameValue: Bool
    let size: CGFloat
    let onTap: () -> Void

    /// Ignores `onTap` so SwiftUI can skip redrawing cells whose state is unchanged.
    nonisolated static func == (a: CellView, b: CellView) -> Bool {
        a.cell == b.cell && a.row == b.row && a.col == b.col
            && a.isSelected == b.isSelected && a.isHighlighted == b.isHighlighted
            && a.isSameValue == b.isSameValue && a.size == b.size
    }

    var body: some View {
        ZStack {
            Rectangle().fill(backgroundColor)
            content
        }
        .frame(width: size, height: size)
        .overlay {
            // Keeps the selected cell distinct from the bronze wash of
            // same-digit cells on cream; clear in dark mode.
            if isSelected && !cell.isWrong {
                Rectangle().strokeBorder(Theme.bronzeEdge, lineWidth: 1.5)
            }
        }
        .overlay(alignment: .topTrailing) {
            // A shape cue as well as colour, so mistakes don't rely on seeing red.
            if cell.isWrong {
                Image(systemName: "xmark")
                    .font(.system(size: size * 0.2, weight: .bold))
                    .foregroundStyle(Theme.terracotta)
                    .padding(size * 0.08)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityIdentifier("cell-\(row)-\(col)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private var content: some View {
        if let value = cell.value {
            Text("\(value)")
                .font(Theme.jost(fixed: size * 0.6, cell.isGiven ? .semibold : .medium))
                .foregroundStyle(digitColor)
        } else if !cell.pencilMarks.isEmpty {
            PencilMarksView(
                marks: cell.pencilMarks,
                cellSize: size,
                color: isSelected ? Theme.onBronze : Theme.textSecondary
            )
        }
    }

    private var backgroundColor: Color {
        if cell.isWrong { return Theme.terracotta.opacity(isSelected ? 0.3 : 0.14) }
        if isSelected { return Theme.bronze }
        if isSameValue { return Theme.cellSameValue }
        if isHighlighted { return Theme.cellPeer }
        return Theme.card
    }

    private var digitColor: Color {
        if cell.isWrong { return Theme.terracotta }
        if isSelected { return Theme.onBronze }
        if cell.isHint { return Theme.olive }
        if cell.isGiven { return Theme.text }
        return Theme.bronzeText
    }

    private var accessibilityDescription: String {
        let position = "Row \(row + 1), column \(col + 1)"
        if let value = cell.value {
            let kind = cell.isWrong ? ", incorrect" : cell.isHint ? ", hint" : cell.isGiven ? ", given" : ""
            return "\(position). \(value)\(kind)"
        }
        if !cell.pencilMarks.isEmpty {
            let notes = cell.pencilMarks.sorted().map(String.init).joined(separator: ", ")
            return "\(position). Empty, notes \(notes)"
        }
        return "\(position). Empty"
    }
}

private struct PencilMarksView: View {
    let marks: Set<Int>
    let cellSize: CGFloat
    let color: Color

    var body: some View {
        // Fixed slots: Jost's tall line height would otherwise push three
        // rows of notes past the cell's edges.
        let slot = (cellSize - 4) / 3
        VStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { col in
                        let digit = row * 3 + col + 1
                        Text(marks.contains(digit) ? "\(digit)" : " ")
                            .font(Theme.jost(fixed: cellSize * 0.27, .medium))
                            .foregroundStyle(color)
                            .frame(width: slot, height: slot)
                    }
                }
            }
        }
    }
}
