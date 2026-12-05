import AppKit
import SwiftUI

/// Manager's look: quiet surfaces and native controls, indigo like raw denim, brass for what needs you,
/// and serif titles that read like a maker's mark. Colors adapt to light and dark mode.
enum Theme {
    // MARK: Palette

    /// The accent: buttons, selection, links, icons in titles.
    static let indigo = Color(light: 0x2F4B7E, dark: 0x9AB1DE)
    /// Things that need the artist: approvals, due dates, warnings.
    static let brass = Color(light: 0x8E6A22, dark: 0xD9B66F)
    /// Done, working, sent.
    static let moss = Color(light: 0x4A6A3B, dark: 0xA0C08A)
    /// Overdue, broken, failed.
    static let oxblood = Color(light: 0x8F322D, dark: 0xE89A92)
    /// Drafts and in-between states.
    static let slate = Color(light: 0x56627A, dark: 0xAEB8CC)

    /// A raised surface for cards: white on the light window, a step lighter than the dark one.
    static let surface = Color(light: 0xFFFFFF, dark: 0x27282B)
    /// Hairline around surfaces.
    static let hairline = Color(light: 0x000000, lightAlpha: 0.09, dark: 0xFFFFFF, darkAlpha: 0.09)
    /// A quiet fill for rows and wells inside a card.
    static let well = Color(light: 0x2F4B7E, lightAlpha: 0.045, dark: 0xFFFFFF, darkAlpha: 0.05)

    // MARK: Type

    /// Orbit's category colors. Checked for color-blind separation and contrast on both surfaces.
    static func category(_ category: OrbitCategory) -> Color {
        switch category {
        case .production: return Color(light: 0x3D6FB6, dark: 0x5F8FD8)
        case .visibility: return Color(light: 0xC9622B, dark: 0xD9733A)
        case .expansion: return Color(light: 0x13917C, dark: 0x1FA58C)
        }
    }

    /// Text set inside a category fill: white or near-black, whichever reads better on that fill.
    static func categoryInk(_ category: OrbitCategory) -> Color {
        switch category {
        case .production: return Color(light: 0xFFFFFF, dark: 0x1A1A1A)
        case .visibility, .expansion: return Color(light: 0x1A1A1A, dark: 0x1A1A1A)
        }
    }

    /// Serif display type for titles and figures only. Everything else is the system font.
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
    static let pageTitle = display(28)
    static let columnTitle = display(21)
    static let cardTitle = Font.system(size: 13, weight: .semibold)
    static let figure = display(26, weight: .medium).monospacedDigit()
    static let caption = Font.system(size: 11)

    // MARK: Layout

    static let pagePadding: CGFloat = 24
    static let sectionSpacing: CGFloat = 18
    static let cardPadding: CGFloat = 18
    static let cardRadius: CGFloat = 12
    static let rowRadius: CGFloat = 8
    static let readableWidth: CGFloat = 1040
}

extension Color {
    /// A color with separate light- and dark-mode values, given as 0xRRGGBB.
    init(light: UInt32, lightAlpha: Double = 1, dark: UInt32, darkAlpha: Double = 1) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(rgb: isDark ? dark : light, alpha: isDark ? darkAlpha : lightAlpha)
        })
    }
}

extension NSColor {
    convenience init(rgb: UInt32, alpha: Double = 1) {
        self.init(srgbRed: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255,
                  blue: CGFloat(rgb & 0xFF) / 255, alpha: CGFloat(alpha))
    }
}

/// A raised surface with a hairline edge, used by cards and list wells.
struct SurfaceBackground: ViewModifier {
    var radius: CGFloat = Theme.cardRadius
    var fill: Color = Theme.surface

    func body(content: Content) -> some View {
        content
            .background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Theme.hairline))
    }
}

extension View {
    func surface(radius: CGFloat = Theme.cardRadius, fill: Color = Theme.surface) -> some View {
        modifier(SurfaceBackground(radius: radius, fill: fill))
    }

    /// The list column of a master-detail page: a plain surface shared by its header and list.
    func listColumn(width: CGFloat) -> some View {
        self
            .frame(width: width)
            .scrollContentBackground(.hidden)
            .background(Theme.surface)
    }

    /// The standard page frame: generous margins, content held to a readable width on wide windows.
    func pageFrame(maxWidth: CGFloat = Theme.readableWidth) -> some View {
        self
            .padding(.horizontal, Theme.pagePadding)
            .padding(.vertical, 24)
            .frame(maxWidth: maxWidth, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

/// The title block at the top of a list column in master-detail pages (Contacts, Coverage, Targets…).
struct ColumnHeader<Trailing: View>: View {
    var title: String
    var count: Int?
    @ViewBuilder var trailing: () -> Trailing

    init(_ title: String, count: Int? = nil, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.title = title
        self.count = count
        self.trailing = trailing
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title).font(Theme.columnTitle).accessibilityAddTraits(.isHeader)
            if let count, count > 0 {
                Text("\(count)").font(.callout.monospacedDigit()).foregroundStyle(.secondary)
            }
            Spacer()
            trailing()
        }
    }
}

/// Two columns side by side when there's room, one above the other when the window is narrow.
struct AdaptiveColumns<Leading: View, Trailing: View>: View {
    var leadingWidth: CGFloat = 340
    var trailingWidth: CGFloat = 260
    var spacing: CGFloat = 16
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: spacing) {
                leading().frame(minWidth: leadingWidth, idealWidth: leadingWidth, maxWidth: .infinity, alignment: .top)
                trailing().frame(minWidth: trailingWidth, idealWidth: trailingWidth, maxWidth: .infinity, alignment: .top)
            }
            VStack(alignment: .leading, spacing: spacing) {
                leading()
                trailing()
            }
        }
    }
}

/// A detail-page header: who or what it is, then its actions — beside it when there's room, below it when there isn't.
struct DetailHeader<Identity: View, Actions: View>: View {
    @ViewBuilder var identity: () -> Identity
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 16) {
                identity()
                Spacer(minLength: 0)
                HStack(spacing: 8) { actions() }.fixedSize()
            }
            VStack(alignment: .leading, spacing: 12) {
                identity()
                HStack(spacing: 8) { actions() }.fixedSize()
            }
        }
    }
}

/// Initials in a soft disc, for people.
struct Avatar: View {
    var name: String
    var size: CGFloat = 30

    private var initials: String {
        let words = name.split(whereSeparator: { $0.isWhitespace || $0 == "-" }).filter { $0.first?.isLetter == true }
        let letters = words.count >= 2 ? [words.first!, words.last!].compactMap(\.first) : Array(words.first?.prefix(2) ?? "")
        return String(letters).uppercased()
    }

    var body: some View {
        Text(initials.isEmpty ? "?" : initials)
            .font(.system(size: size * 0.38, weight: .semibold))
            .foregroundStyle(Theme.indigo)
            .frame(width: size, height: size)
            .background(Theme.indigo.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
    }
}

/// A stand-in for cover art: the release's initial on a tile whose color is steady for each title.
struct CoverMark: View {
    var title: String
    var size: CGFloat = 36

    private var tint: Color {
        // Fixed deep tones (not the lighter dark-mode variants) so the white initial stays legible.
        let palette: [Color] = [0x2F4B7E, 0x4A6A3B, 0x8E6A22, 0x56627A, 0x8F322D].map { Color(light: $0, dark: $0) }
        let sum = title.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0x7FFFFFFF }
        return palette[sum % palette.count]
    }

    var body: some View {
        Text(String(title.trimmingCharacters(in: .whitespaces).first ?? "♪").uppercased())
            .font(Theme.display(size * 0.5, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [tint.opacity(0.85), tint], startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: size * 0.18, style: .continuous))
            .accessibilityHidden(true)
    }
}
