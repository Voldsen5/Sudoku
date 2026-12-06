import SwiftUI

struct NumberPadView: View {
    let vm: GameViewModel
    @ScaledMetric(relativeTo: .title2) private var keyHeight: CGFloat = 58

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 6) {
                ForEach(1...9, id: \.self) { digit in
                    digitKey(digit)
                }
            }

            HStack(spacing: 8) {
                ToolKey(title: "Undo", systemImage: "arrow.uturn.backward", action: vm.undo)
                    .disabled(!vm.canUndo)

                ToolKey(title: "Erase", systemImage: "delete.left", action: vm.erase)

                ToolKey(
                    title: "Notes",
                    systemImage: vm.gameState.isPencilMode ? "pencil.circle.fill" : "pencil.circle",
                    isOn: vm.gameState.isPencilMode,
                    action: vm.togglePencilMode
                )
                .accessibilityValue(vm.gameState.isPencilMode ? "On" : "Off")

                ToolKey(
                    title: "Hint (\(vm.gameState.hintsRemaining))",
                    systemImage: "lightbulb",
                    iconColor: Theme.olive,
                    action: vm.useHint
                )
                .disabled(vm.gameState.hintsRemaining == 0)
                .accessibilityLabel("Hint, \(vm.gameState.hintsRemaining) left")
            }
        }
        .padding(.horizontal)
        // The pad has a fixed nine-across layout; beyond this size the digits
        // would no longer fit, so cap scaling here. Each key shows the large
        // content viewer on a long press instead.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func digitKey(_ digit: Int) -> some View {
        let remaining = vm.remainingCount(of: digit)
        return Button {
            vm.enterValue(digit)
        } label: {
            VStack(spacing: 0) {
                Text("\(digit)")
                    .font(Theme.jost(26, .semibold, relativeTo: .title2))
                Text("\(remaining)")
                    .font(Theme.jost(11, .medium, relativeTo: .caption2).monospacedDigit())
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: keyHeight)
        }
        .buttonStyle(.key)
        .disabled(remaining == 0)
        .opacity(remaining == 0 ? 0.4 : 1)
        .accessibilityLabel(remaining == 0 ? "\(digit), all placed" : "\(digit), \(remaining) left")
        .accessibilityIdentifier("digit-\(digit)")
        .accessibilityShowsLargeContentViewer()
    }
}

/// Undo, Erase, Notes and Hint: an icon over a Jost label on a key.
private struct ToolKey: View {
    let title: String
    let systemImage: String
    var isOn = false
    var iconColor: Color? = nil
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled
    @ScaledMetric(relativeTo: .caption) private var height: CGFloat = 54

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.body.weight(.medium))
                    .foregroundStyle(iconStyle)
                Text(title)
                    .font(Theme.jost(12, .semibold, relativeTo: .caption2))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, minHeight: height)
        }
        .buttonStyle(.key(isOn: isOn))
        .accessibilityShowsLargeContentViewer()
    }

    private var iconStyle: Color {
        guard isEnabled, !isOn, let iconColor else { return isOn ? Theme.onBronze : (isEnabled ? Theme.text : Theme.textSecondary) }
        return iconColor
    }
}
