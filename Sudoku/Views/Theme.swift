import CoreText
import SwiftUI
import UIKit

/// Atomic Bronze, the app's look (shared with Overload): basalt and walnut in
/// dark mode, cream and walnut in light mode, with one bronze accent. Every
/// colour has a light and a dark value, so screens follow the system
/// appearance. Screens use these tokens, never raw colours or fonts.
///
/// Bronze `#C9A45C` is too faint for text on cream, so it is a fill only
/// (`bronze`, with `onBronze` content); bronze words, icons and borders use
/// `bronzeText`.
enum Theme {
    // MARK: - Colours

    /// Screen background: cream / basalt.
    static let background = Color(light: 0xF3EBDC, dark: 0x14120F)
    /// Cards, keys and the board: paper / walnut.
    static let card = Color(light: 0xFBF7EF, dark: 0x1F1A15)
    /// The card that matters now, such as the game to resume.
    static let cardRaised = Color(light: 0xF1E3CA, dark: 0x2A1F17)
    /// Borders and dividers.
    static let grain = Color(light: 0xDCCDB4, dark: 0x3D3024)
    /// Idle rings and strong borders; at least 3:1 against the background.
    static let grainStrong = Color(light: 0x957F60, dark: 0x7A6750)

    /// Primary text: walnut / cream.
    static let text = Color(light: 0x2A1F17, dark: 0xEFE6D6)
    /// Secondary text.
    static let textSecondary = Color(light: 0x6B5A44, dark: 0xADA08C)
    /// Small spaced capitals: a shade darker than `textSecondary` in light
    /// mode, since thin 12-point letters read lighter than their colour.
    static let eyebrowText = Color(light: 0x5A4A36, dark: 0xADA08C)

    /// Bronze fill for the one primary action and the selected cell.
    static let bronze = Color(light: 0xC9A45C, dark: 0xC9A45C)
    /// Bronze fill while pressed.
    static let bronzePressed = Color(light: 0xA8873F, dark: 0xA8873F)
    /// Text and icons on a bronze fill.
    static let onBronze = Color(light: 0x1A160F, dark: 0x1A160F)
    /// The edge that keeps a bronze fill visible on cream; none in dark mode.
    static let bronzeEdge = Color(light: 0x7E5F24, dark: 0x7E5F24, darkAlpha: 0)
    /// Bronze words, icons and borders.
    static let bronzeText = Color(light: 0x7E5F24, dark: 0xC9A45C)

    /// Help: hinted digits, the hint banner and the easy difficulty.
    static let olive = Color(light: 0x5E6B2E, dark: 0x9FAE6A)
    /// Mistakes, lives and destructive actions.
    static let terracotta = Color(light: 0xB04A2E, dark: 0xD9694A)

    // MARK: Board

    /// Cells in the selected cell's row, column and box.
    static let cellPeer = Color(light: 0xF1E3CA, dark: 0x30251B)
    /// Cells holding the same digit as the selected cell: a bronze wash.
    static let cellSameValue = Color(light: 0xE9D3A4, dark: 0x4A3A22)
    /// Lines between cells.
    static let gridCell = Color(light: 0xD3C2A5, dark: 0x45372A)
    /// Lines around each 3×3 box and the board.
    static let gridBox = Color(light: 0x4A3A2A, dark: 0x9C8B72)

    // MARK: - Shape

    /// The atomic card: round corners with one tight corner, bottom leading.
    static let cardShape = UnevenRoundedRectangle(
        topLeadingRadius: 28, bottomLeadingRadius: 8,
        bottomTrailingRadius: 28, topTrailingRadius: 28,
        style: .continuous
    )
    /// The board's outline: the atomic card, scaled down for a grid.
    static let boardShape = UnevenRoundedRectangle(
        topLeadingRadius: 18, bottomLeadingRadius: 5,
        bottomTrailingRadius: 18, topTrailingRadius: 18,
        style: .continuous
    )
    static let tileRadius: CGFloat = 18
    /// How much of the background shows through the hint spotlight's dimming,
    /// and how faded the bar items are under it.
    static let spotlightDim = 0.8
    static let spotlightDimmedOpacity = 0.3
    static let keyRadius: CGFloat = 14

    // MARK: - Type

    enum Weight: String, CaseIterable {
        case medium = "Jost-Medium"
        case semibold = "Jost-SemiBold"
        case bold = "Jost-Bold"
    }

    /// Jost at a size that scales with Dynamic Type like `style`. Used for
    /// titles, labels, buttons and numbers; body text stays San Francisco.
    static func jost(_ size: CGFloat, _ weight: Weight, relativeTo style: Font.TextStyle) -> Font {
        _ = fontsRegistered
        return .custom(weight.rawValue, size: size, relativeTo: style)
    }

    /// Jost at a fixed size, for digits sized to fit a board cell.
    static func jost(fixed size: CGFloat, _ weight: Weight) -> Font {
        _ = fontsRegistered
        return .custom(weight.rawValue, fixedSize: size)
    }

    /// Times and counts: Jost with tabular figures.
    static let number = jost(20, .semibold, relativeTo: .title3).monospacedDigit()
    /// Button titles.
    static let button = jost(17, .bold, relativeTo: .headline)

    /// Jost for the system navigation bar titles. The bars themselves stay
    /// native; only their title font and colour change.
    @MainActor
    static func styleNavigationBars() {
        _ = fontsRegistered
        let titleColor = UIColor.dynamic(light: 0x2A1F17, dark: 0xEFE6D6)
        let bar = UINavigationBar.appearance()
        if let large = UIFont(name: Weight.bold.rawValue, size: 36) {
            bar.largeTitleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: large),
                .foregroundColor: titleColor,
            ]
        }
        if let inline = UIFont(name: Weight.bold.rawValue, size: 19) {
            bar.titleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: inline),
                .foregroundColor: titleColor,
            ]
        }
    }

    /// Registers the bundled Jost files once, on first use, so previews get
    /// them too.
    private static let fontsRegistered: Void = {
        for weight in Weight.allCases {
            guard let url = Bundle.main.url(forResource: weight.rawValue, withExtension: "ttf") else {
                assertionFailure("Missing font \(weight.rawValue).ttf")
                continue
            }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()
}

// MARK: - Components

/// A small spaced capital label above a title, such as "IN PROGRESS · HARD".
struct Eyebrow: View {
    let text: String
    var color: Color = Theme.eyebrowText

    init(_ text: String, color: Color = Theme.eyebrowText) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(Theme.jost(12, .semibold, relativeTo: .caption))
            .textCase(.uppercase)
            .tracking(1.9)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A lowercase Jost word with a bronze period, such as "sudoku." The period
/// is decorative, so VoiceOver reads only the word.
struct BrandTitle: View {
    let word: String
    var size: CGFloat = 22
    var style: Font.TextStyle = .headline

    var body: some View {
        Text("\(Text(word.lowercased()))\(Text(".").foregroundStyle(Theme.bronze))")
            .font(Theme.jost(size, .bold, relativeTo: style))
            .foregroundStyle(Theme.text)
            .lineLimit(1)
            .accessibilityLabel(word)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The atomic starburst: the app's one ornament. Decorative, so hidden from
/// VoiceOver. Drawn in the foreground style.
struct Starburst: View {
    var lineWidth: CGFloat = 2

    var body: some View {
        Canvas { context, size in
            let s = min(size.width, size.height) / 160
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGRect {
                CGRect(x: (x - r) * s, y: (y - r) * s, width: 2 * r * s, height: 2 * r * s)
            }

            var rays = Path()
            let segments: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (80, 18, 80, 62), (80, 98, 80, 142), (18, 80, 62, 80), (98, 80, 142, 80),
                (36, 36, 66, 66), (94, 94, 124, 124), (124, 36, 94, 66), (66, 94, 36, 124),
            ]
            for (x1, y1, x2, y2) in segments {
                rays.move(to: point(x1, y1))
                rays.addLine(to: point(x2, y2))
            }
            rays.addEllipse(in: circle(80, 80, 10))
            context.stroke(rays, with: .foreground, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

            var dots = Path()
            for (x, y) in [(80, 13), (80, 147), (13, 80), (147, 80)] as [(CGFloat, CGFloat)] {
                dots.addEllipse(in: circle(x, y, 4.5))
            }
            for (x, y) in [(32, 32), (128, 128), (128, 32), (32, 128)] as [(CGFloat, CGFloat)] {
                dots.addEllipse(in: circle(x, y, 3))
            }
            context.fill(dots, with: .foreground)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// A small capsule label, such as a difficulty's "Relaxed".
struct Chip: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(Theme.jost(12, .semibold, relativeTo: .caption))
            .textCase(.uppercase)
            .tracking(1.2)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .overlay(Capsule().strokeBorder(color, lineWidth: 1.5))
    }
}

/// A figure with a spaced-capital title, such as the time on the win card.
struct StatTile: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Eyebrow(title)
            Text(value)
                .font(Theme.jost(28, .bold, relativeTo: .title).monospacedDigit())
                .foregroundStyle(Theme.text)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.background, in: .rect(cornerRadius: Theme.tileRadius))
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// The atomic card: fill, a hairline edge and the one tight corner.
    func atomicCard(fill: Color = Theme.card, edge: Color = Theme.grain, lineWidth: CGFloat = 1) -> some View {
        background(fill, in: Theme.cardShape)
            .overlay(Theme.cardShape.strokeBorder(edge, lineWidth: lineWidth))
    }

    /// A screen's title in the navigation bar: lowercase Jost with a bronze
    /// period, centred. `dimmed` fades it while something else has focus.
    func brandNavigationTitle(_ title: String, dimmed: Bool = false) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    BrandTitle(word: title)
                        .opacity(dimmed ? Theme.spotlightDimmedOpacity : 1)
                        .animation(.easeInOut(duration: 0.25), value: dimmed)
                }
            }
    }
}

extension ToolbarContent {
    /// Drops the glass bubble iOS 26 draws behind bar buttons: its shine and
    /// shadow clash with the flat cards. Earlier versions don't draw one.
    @ToolbarContentBuilder
    func withoutGlassBubble() -> some ToolbarContent {
        if #available(iOS 26.0, *) {
            sharedBackgroundVisibility(.hidden)
        } else {
            self
        }
    }
}

/// The primary action: a bronze pill. Use one per screen.
struct BronzeButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.button)
            .foregroundStyle(isEnabled ? Theme.onBronze : Theme.textSecondary)
            .padding(.horizontal, 22)
            .frame(minHeight: 50)
            .background(
                isEnabled ? (configuration.isPressed ? Theme.bronzePressed : Theme.bronze) : Theme.grain,
                in: .capsule
            )
            .overlay(Capsule().strokeBorder(isEnabled ? Theme.bronzeEdge : .clear, lineWidth: 1.5))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
            .contentShape(.capsule)
    }
}

/// A secondary action: an outlined pill.
struct OutlineButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.jost(17, .semibold, relativeTo: .headline))
            .foregroundStyle(isEnabled ? Theme.text : Theme.grainStrong)
            .padding(.horizontal, 22)
            .frame(minHeight: 50)
            .background(configuration.isPressed ? Theme.cardRaised : Theme.card, in: .capsule)
            .overlay(
                Capsule().strokeBorder(
                    configuration.isPressed ? Theme.bronzeText : (isEnabled ? Theme.grainStrong : Theme.grain),
                    lineWidth: 1.5
                )
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
            .contentShape(.capsule)
    }
}

/// A number pad or tool key: paper with a grain edge; bronze when `isOn`.
struct KeyButtonStyle: ButtonStyle {
    var isOn = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.keyRadius, style: .continuous)
        configuration.label
            .foregroundStyle(isOn ? Theme.onBronze : (isEnabled ? Theme.text : Theme.textSecondary))
            .background(fill(pressed: configuration.isPressed), in: shape)
            .overlay(shape.strokeBorder(edge(pressed: configuration.isPressed), lineWidth: isOn ? 1.5 : 1))
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
            .contentShape(shape)
    }

    private func fill(pressed: Bool) -> Color {
        if isOn { return pressed ? Theme.bronzePressed : Theme.bronze }
        return pressed ? Theme.cardRaised : Theme.card
    }

    private func edge(pressed: Bool) -> Color {
        if isOn { return Theme.bronzeEdge }
        return pressed ? Theme.bronzeText : Theme.grain
    }
}

extension ButtonStyle where Self == BronzeButtonStyle {
    static var bronze: BronzeButtonStyle { BronzeButtonStyle() }
}

extension ButtonStyle where Self == OutlineButtonStyle {
    static var outline: OutlineButtonStyle { OutlineButtonStyle() }
}

extension ButtonStyle where Self == KeyButtonStyle {
    static var key: KeyButtonStyle { KeyButtonStyle() }
    static func key(isOn: Bool) -> KeyButtonStyle { KeyButtonStyle(isOn: isOn) }
}

// MARK: - Colour helpers

extension Color {
    /// A colour with separate light and dark mode values, given as 0xRRGGBB.
    ///
    /// Nonisolated, with a `@Sendable` provider: UIKit resolves dynamic
    /// colours off the main thread (for example in a ticking timer text), and
    /// a main-actor provider traps there.
    nonisolated init(light: UInt32, dark: UInt32, darkAlpha: CGFloat = 1) {
        self.init(uiColor: .dynamic(light: light, dark: dark, darkAlpha: darkAlpha))
    }
}

private extension UIColor {
    nonisolated static func dynamic(light: UInt32, dark: UInt32, darkAlpha: CGFloat = 1) -> UIColor {
        let lightColor = UIColor(rgb: light, alpha: 1)
        let darkColor = UIColor(rgb: dark, alpha: darkAlpha)
        return UIColor { @Sendable traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        }
    }

    nonisolated convenience init(rgb: UInt32, alpha: CGFloat) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: alpha
        )
    }
}
