//  Components.swift
//  Chassis — the shared view vocabulary.
//
//  Authority: scratchpad/swift/design.md §4 and §6. These are the only card, chip, well,
//  button and rail treatments in the app. A feature that needs a new surface asks for one
//  here rather than hand-rolling a RoundedRectangle.

import SwiftUI

// MARK: - Card

/// The standard card: `bgCard`, radius 14, 1pt `separator` hairline, no shadow, padding 16.
/// Selected/active swaps to `bgRaised` with a 1.5pt accent stroke.
struct ChassisCard<Content: View>: View {
    var isActive: Bool = false
    var padding: CGFloat = Metrics.cardPadding
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .fill(isActive ? CH.bgRaised : CH.bgCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(isActive ? CH.accent.opacity(0.45) : CH.separator,
                                  lineWidth: isActive ? 1.5 : Metrics.hairline)
            )
    }
}

extension View {
    /// Wrap any view in the standard card surface.
    func chassisCard(isActive: Bool = false,
                     padding: CGFloat = Metrics.cardPadding) -> some View {
        ChassisCard(isActive: isActive, padding: padding) { self }
    }
}

// MARK: - Section header

/// A sentence-case section label, optionally with a trailing value or control.
/// Sentence case — the uppercase tier is reserved for chips, feel words and the seal.
struct ChassisSectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(title)
                .chassisLabelStyle()
                .foregroundStyle(CH.textTertiary)
            Spacer(minLength: Space.s)
            trailing
        }
        .accessibilityAddTraits(.isHeader)
    }
}

extension ChassisSectionHeader where Trailing == EmptyView {
    init(_ title: String) {
        self.init(title: title) { EmptyView() }
    }
}

// MARK: - Chip

/// A small uppercase marker: readiness state, block tag, rarity word.
/// The label is capped at the 12-character uppercase rule by the caller.
struct ChassisChip: View {
    let text: String
    var symbol: String? = nil
    var tint: Color = CH.textSecondary
    /// Filled chips carry `onAccent` ink; outlined chips carry the tint.
    var filled: Bool = false

    var body: some View {
        HStack(spacing: Space.xs) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
            }
            Text(text)
        }
        .chassisLabelCapsStyle()
        .foregroundStyle(filled ? CH.onAccent : tint)
        .padding(.horizontal, Space.m)
        .padding(.vertical, Space.s)
        .background(
            Capsule(style: .continuous)
                .fill(filled ? tint : tint.opacity(0.12))
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(filled ? .clear : tint.opacity(0.45),
                              lineWidth: Metrics.strokeWidth)
        )
    }
}

// MARK: - Stat tile

/// One earned number with its label. The number is tabular and rolls when it changes.
/// `value` is a `String?` on purpose: a metric with nothing behind it renders an em dash,
/// never a zero.
struct ChassisStatTile: View {
    let label: String
    let value: String?
    var unit: String? = nil
    var symbol: String? = nil
    var tint: Color = CH.textPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.xs) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 12, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(CH.textTertiary)
                }
                Text(label)
                    .chassisLabelStyle()
                    .foregroundStyle(CH.textTertiary)
            }
            HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
                ChassisValue(value, font: .chassisStat, tint: tint)
                if let unit, value != nil {
                    Text(unit)
                        .font(.chassisCaption)
                        .foregroundStyle(CH.textTertiary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Earned value

/// Renders a number that came from the log, or an em dash if it did not exist.
/// **Never display a number that was not earned** — this is the one place that rule is
/// implemented, so use it rather than `?? 0` or `?? "0"`.
struct ChassisValue: View {
    let text: String?
    var font: Font = .chassisNumber
    var tint: Color = CH.textPrimary

    init(_ text: String?, font: Font = .chassisNumber, tint: Color = CH.textPrimary) {
        self.text = text
        self.font = font
        self.tint = tint
    }

    var body: some View {
        Text(text ?? "—")
            .font(font)
            .foregroundStyle(text == nil ? CH.textTertiary : tint)
            .contentTransition(.numericText())
    }
}

// MARK: - Entry well

/// The inset field treatment for the weight and reps entry.
/// Focused: the stroke goes accent at 2pt over an `accentWash` fill.
struct ChassisWell: ViewModifier {
    var isFocused: Bool = false
    var width: CGFloat? = nil

    func body(content: Content) -> some View {
        content
            .frame(width: width, height: Metrics.wellHeight)
            .background(
                RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                    .fill(CH.bgWell)
            )
            .background(
                RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                    .fill(isFocused ? CH.accentWash : .clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                    .strokeBorder(isFocused ? CH.accent : CH.stroke,
                                  lineWidth: isFocused ? Metrics.strokeWidthFocused
                                                       : Metrics.strokeWidth)
            )
            .animation(Motion.state, value: isFocused)
    }
}

extension View {
    func chassisWell(isFocused: Bool = false, width: CGFloat? = nil) -> some View {
        modifier(ChassisWell(isFocused: isFocused, width: width))
    }
}

// MARK: - Buttons

/// The primary action: accent fill, `onAccent` ink at 14.98:1, capsule, 56 tall, full width.
/// Disabled falls to `bgRaised` with tertiary ink.
struct ChassisPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .chassisLabelCapsStyle()
            .foregroundStyle(isEnabled ? CH.onAccent : CH.textTertiary)
            .frame(maxWidth: .infinity)
            .frame(height: Metrics.primaryButtonHeight)
            .background(
                Capsule(style: .continuous)
                    .fill(fill(pressed: configuration.isPressed))
            )
            .contentShape(Capsule(style: .continuous))
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(Motion.state, value: configuration.isPressed)
    }

    private func fill(pressed: Bool) -> Color {
        guard isEnabled else { return CH.bgRaised }
        return pressed ? CH.accentDeep : CH.accent
    }
}

/// The secondary action: 1pt interactive stroke, no fill, secondary ink.
struct ChassisSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .chassisLabelCapsStyle()
            .foregroundStyle(isEnabled ? CH.textSecondary : CH.textTertiary)
            .frame(maxWidth: .infinity)
            .frame(height: Metrics.hitTarget)
            .background(
                Capsule(style: .continuous)
                    .fill(configuration.isPressed ? CH.bgRaised : .clear)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(CH.stroke, lineWidth: Metrics.strokeWidth)
            )
            .contentShape(Capsule(style: .continuous))
            .animation(Motion.state, value: configuration.isPressed)
    }
}

/// A 44×44 circular glyph control — the ± steppers and the per-set log tick.
struct ChassisGlyphButtonStyle: ButtonStyle {
    var isOn: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(isOn ? CH.onAccent : CH.textSecondary)
            .frame(width: Metrics.hitTarget, height: Metrics.hitTarget)
            .background(Circle().fill(isOn ? CH.accent : .clear))
            .overlay(
                Circle().strokeBorder(isOn ? .clear : CH.stroke, lineWidth: 1.5)
            )
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(Motion.state, value: configuration.isPressed)
            .animation(Motion.state, value: isOn)
    }
}

extension ButtonStyle where Self == ChassisPrimaryButtonStyle {
    static var chassisPrimary: ChassisPrimaryButtonStyle { .init() }
}

extension ButtonStyle where Self == ChassisSecondaryButtonStyle {
    static var chassisSecondary: ChassisSecondaryButtonStyle { .init() }
}

// MARK: - Progress rail

/// A horizontal completion rail. `fraction` is clamped, so a bad derive can never draw
/// outside the track.
struct ChassisProgressRail: View {
    let fraction: Double
    var tint: Color = CH.accent
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(CH.separator)
                Capsule(style: .continuous)
                    .fill(tint)
                    .frame(width: geo.size.width * clamped)
            }
        }
        .frame(height: height)
        .animation(Motion.layout, value: clamped)
        .accessibilityHidden(true)
    }

    private var clamped: Double { min(max(fraction, 0), 1) }
}

// MARK: - Divider

/// The 1pt hairline used between set rows. Full-bleed inside its card.
struct ChassisDivider: View {
    var body: some View {
        Rectangle()
            .fill(CH.separator)
            .frame(height: Metrics.hairline)
            .accessibilityHidden(true)
    }
}

// MARK: - Loot card surface

/// The Forge loot surface. Rank escalates on chroma **and material**: flat hairline at
/// Common, a 55%-opacity stroke at Rare, a 1.5pt stroke plus an 18pt glow at Epic, at
/// Legendary a lacquer plate, a gold stroke, a 28pt glow and the gold sheen, and at Mythic
/// the same lacquer under the ember sheen, a 2pt stroke and a 34pt glow. The Mythic plate's
/// *movement* is not here — the Forge lays `MythicEdgeGlow` over this surface itself.
struct ChassisLootSurface: ViewModifier {
    let rarity: Rarity

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.loot, style: .continuous)
        let glow = Shadow.loot(rarity)

        return content
            .background(shape.fill(rarity >= .legendary ? CH.lacquer : CH.bgCard))
            .background(shape.fill(CH.rarityWash(rarity)))
            .overlay(alignment: .top) {
                if rarity >= .legendary {
                    shape
                        .fill(rarity == .mythic ? CH.mythicEmber : CH.legendarySheen)
                        .opacity(0.10)
                        .allowsHitTesting(false)
                }
            }
            .overlay(
                shape.strokeBorder(strokeStyle,
                                   lineWidth: CH.rarityStrokeWidth(rarity))
            )
            // Shadow last: it must fall outside the shape, not be clipped by it.
            .shadow(color: glow.color, radius: glow.radius)
    }

    private var strokeStyle: AnyShapeStyle {
        switch rarity {
        case .mythic:    return AnyShapeStyle(CH.mythicEmber)
        case .legendary: return AnyShapeStyle(CH.legendarySheen)
        case .rare:      return AnyShapeStyle(CH.rarityRare.opacity(0.55))
        case .none:      return AnyShapeStyle(CH.separator)
        default:         return AnyShapeStyle(CH.rarity(rarity))
        }
    }
}

extension View {
    /// Apply the loot surface for a tier. `.none` renders as a plain locked card.
    func chassisLootSurface(_ rarity: Rarity) -> some View {
        modifier(ChassisLootSurface(rarity: rarity))
    }
}

// MARK: - Screen scaffold

/// The page ground plus the 16pt gutter, so no screen re-declares them.
struct ChassisScreen<Content: View>: View {
    var spacing: CGFloat = Metrics.gap
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing) {
                content
            }
            .padding(.horizontal, Metrics.gutter)
            .padding(.bottom, Space.xxl)
        }
        .scrollIndicators(.hidden)
        .background(CH.bgBase.ignoresSafeArea())
    }
}
