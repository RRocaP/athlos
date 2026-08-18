//  PRMoment.swift — Chassis · Features/Forge
//  The single most emotionally loaded event in strength training, staged properly.
//
//  The web build fired a 2 s toast. That undersells it. But it happens *mid-session, with a
//  bar to load*, so it cannot be a full-screen takeover either.
//
//    Strava  does a full-screen achievement takeover after the activity: emotionally strong,
//            but retrospective and disconnected from the effort that earned it.
//    Hevy    does a small toast plus confetti during the workout: correctly timed, but
//            undersized and generic — it reads like form validation succeeding.
//
//  Chassis does both halves, each where it belongs: a flourish on the row that did it, a
//  plaque under the top bar while it is still true, and a roll-up at the seal, once the bar
//  is back on the rack.
//
//  THE NUMBER IS THE HERO. The plaque is built around one gold, rounded, tabular figure at
//  32pt — larger than anything else on the workout screen except the working weight itself.
//  The old best sits above it and is *struck out in front of him*: the rule is drawn, left to
//  right, over 220 ms, and only once it has finished does the new number land. That ordering
//  is the whole trick — the record is not "here is a bigger number", it is "the old one is
//  dead, and this replaced it".
//
//  Timings, and they are the contract:
//      0.00  plaque springs down from under the top bar, rigid haptic
//      0.16  strike rule draws across the old value            (0.22 s)
//      0.38  new number lands from 1.28× with a gold shaft behind it, success haptic
//      0.60  one sheen sweep across the plaque                 (0.55 s)
//      0.90  end state — everything is still, nothing loops
//      2.90  exit, 0.22 s, then the caller is told
//
//  End state at 0.9 s, and it is reached instantly under Reduce Motion. The plaque never
//  blocks: it is a sibling of the scroll view, it takes no focus, a swipe up kills it, and
//  the next set can be typed straight through it.
//
//  A lift's first ever entry is **not** a PR and produces nothing — matching the model's own
//  rule. There is no "first ever!" consolation event, because beating nothing is not a
//  record.

import SwiftUI
import Observation

// MARK: - The reading

/// A record with the number it beat. `PersonalRecord` in the model carries the new best;
/// the *previous* best is what makes the moment mean anything, and it is recovered here by
/// replaying the lift's own e1RM trend — the same pass the model used to detect the record,
/// so the two can never disagree.
struct PRReading: Identifiable, Equatable, Sendable {
    let id: String
    let lift: Lift
    let previous: Double
    let current: Double
    let session: Int

    var delta: Double { current - previous }
    var liftName: String { lift.label }

    /// Every record in the log, each paired with the value it beat.
    static func all(from derived: DerivedMetrics) -> [PRReading] {
        var out: [PRReading] = []
        for (lift, points) in derived.trend {
            var best: Double = 0
            for point in points {
                if point.estimated1RM > best + 0.01 {
                    if best > 0 {
                        out.append(PRReading(
                            id: "\(lift.rawValue):\(point.session):\(point.estimated1RM)",
                            lift: lift, previous: best,
                            current: point.estimated1RM, session: point.session))
                    }
                    best = point.estimated1RM
                }
            }
        }
        return out.sorted { $0.session < $1.session }
    }

    /// The records set inside one session.
    static func inSession(_ index: Int, from derived: DerivedMetrics) -> [PRReading] {
        all(from: derived).filter { $0.session == index }
    }
}

// MARK: - The type the moment is built on

private extension Font {
    /// 32/bold rounded, tabular. The PR figure, and nothing else uses it — it sits one step
    /// under `.chassisHero` so it can never be mistaken for the working weight.
    static let prHero = Font.system(size: 32, weight: .bold, design: .rounded).monospacedDigit()
}

// MARK: - In the moment, on the row

/// The row that did it gets a single edge-light: a gold band travelling once across the row,
/// plus a gold rule left behind on its bottom edge. Nothing covers the next input field and
/// nothing steals focus from the weight or reps keyboard — this is the only animation the
/// reward layer is allowed on a set row.
struct PRRowFlourish: ViewModifier {
    let record: PRReading?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sweep: CGFloat = -1
    @State private var settled = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if record != nil, !reduceMotion, sweep < 1.2 {
                    GeometryReader { geo in
                        LinearGradient(
                            colors: [.clear,
                                     CH.rarityLegendary.opacity(0.10),
                                     CH.rarityLegendary.opacity(0.30),
                                     CH.rarityLegendary.opacity(0.10),
                                     .clear],
                            startPoint: .leading, endPoint: .trailing)
                        .frame(width: geo.size.width * 0.42)
                        .offset(x: geo.size.width * sweep)
                        .blendMode(.plusLighter)
                    }
                    .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .bottom) {
                if record != nil {
                    Rectangle()
                        .fill(CH.legendarySheen)
                        .frame(height: 1.5)
                        .opacity(settled ? 0.85 : 0)
                        .allowsHitTesting(false)
                }
            }
            .onChange(of: record) { _, new in
                guard new != nil else {
                    settled = false
                    sweep = 2
                    return
                }
                sweep = -1
                settled = false
                withAnimation(.easeInOut(duration: 0.55)) { sweep = 1.3 }
                withAnimation(reduceMotion ? .none : .easeOut(duration: 0.30).delay(0.10)) {
                    settled = true
                }
            }
            .onAppear { settled = record != nil }
    }
}

extension View {
    /// Applied to the set row that set a record. Pass `nil` on every other row.
    func prFlourish(_ record: PRReading?) -> some View {
        modifier(PRRowFlourish(record: record))
    }
}

/// A number that rolls to its new value rather than swapping to it. Tabular, so the roll
/// does not reflow the row it lives in.
struct RollingKilos: View {
    let value: Double

    var body: some View {
        Text("\(LoadMath.trim(value)) kg")
            .font(.chassisNumberSmall)
            .contentTransition(.numericText())
            .animation(.snappy(duration: 0.4), value: value)
    }
}

// MARK: - The struck-out old best

/// The number that just stopped being true, with the rule drawn across it rather than
/// switched on. `progress` is animated by the caller; at 0 the old value is simply the old
/// value, at 1 it is finished.
private struct StruckValue: View {
    let value: Double
    let progress: CGFloat

    var body: some View {
        Text(LoadMath.trim(value))
            .font(.chassisNumberSmall)
            .foregroundStyle(CH.textTertiary)
            .opacity(1 - Double(progress) * 0.35)
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Rectangle()
                        .fill(CH.textTertiary)
                        .frame(width: geo.size.width * progress, height: 1.4)
                        .position(x: geo.size.width * progress / 2, y: geo.size.height / 2)
                }
                .allowsHitTesting(false)
            }
            .accessibilityHidden(true)
    }
}

/// The gold shaft the figure lands on. One gradient, drawn once, gone in half a second —
/// this is the ARPG beam, sized down to something that belongs under a top bar.
private struct RecordShaft: View {
    let progress: CGFloat   // 0 → 1 across the beat

    var body: some View {
        LinearGradient(
            colors: [.clear,
                     CH.rarityLegendary.opacity(0.34),
                     CH.rarityLegendary.opacity(0.06),
                     .clear],
            startPoint: .bottom, endPoint: .top)
        .frame(width: 96)
        .scaleEffect(x: 0.35 + progress * 0.65, y: 0.30 + progress * 0.70, anchor: .bottom)
        .opacity(Double(1 - progress) * 0.9)
        .blendMode(.plusLighter)
        .allowsHitTesting(false)
    }
}

// MARK: - The plaque

/// Not a toast. A plaque: it springs down from under the top bar, kills the old number,
/// lands the new one, holds, and can be swiped up or tapped through to the history.
/// Several records in one session coalesce into one plaque with a counter — they never
/// stack, because four toasts in a row is a queue, not a celebration.
struct PRPlaque: View {
    let records: [PRReading]
    let onOpen: () -> Void
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var shown = false
    @State private var strike: CGFloat = 0
    @State private var landed = false
    @State private var shaft: CGFloat = 0
    @State private var sheen: CGFloat = -1.4

    private var lead: PRReading? { records.last }
    private let shape = RoundedRectangle(cornerRadius: Radius.loot, style: .continuous)

    var body: some View {
        if let lead {
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: Space.s) {
                    eyebrow(lead)
                    hero(lead)
                }
                .padding(.horizontal, Metrics.cardPadding)
                .padding(.vertical, Space.m)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(alignment: .bottomLeading) {
                    if !reduceMotion, shaft > 0, shaft < 1 {
                        RecordShaft(progress: shaft)
                            .padding(.leading, Space.s)
                    }
                }
                .background(shape.fill(CH.lacquer))
                .background(shape.fill(CH.bgRaised.opacity(0.92)))
                .overlay {
                    shape.strokeBorder(CH.legendarySheen, lineWidth: 1.5)
                }
                .overlay {
                    if !reduceMotion, sheen < 1.4 {
                        GeometryReader { geo in
                            LinearGradient(
                                colors: [.clear,
                                         CH.rarityLegendary.opacity(0.16),
                                         Color.white.opacity(0.10),
                                         CH.rarityLegendary.opacity(0.16),
                                         .clear],
                                startPoint: .topLeading, endPoint: .bottomTrailing)
                            .frame(width: geo.size.width * 0.55)
                            .offset(x: geo.size.width * sheen)
                            .blendMode(.plusLighter)
                        }
                        .mask(shape)
                        .allowsHitTesting(false)
                    }
                }
                .compositingGroup()
                .shadow(color: CH.rarityLegendary.opacity(landed ? 0.22 : 0), radius: 24)
            }
            .buttonStyle(LootCardPressStyle())
            .padding(.horizontal, Metrics.gutter)
            .offset(y: shown ? 0 : -100)
            .opacity(shown ? 1 : 0)
            .gesture(
                DragGesture(minimumDistance: 12).onEnded { g in
                    if g.translation.height < -10 { onDismiss() }
                }
            )
            .task(id: lead.id) { await run() }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                "Personal record. \(lead.liftName), \(LoadMath.trim(lead.current)) kilos, "
                + "up \(LoadMath.trim(lead.delta)) from \(LoadMath.trim(lead.previous)).")
            .accessibilityAddTraits(.isButton)
        }
    }

    // MARK: Parts

    private func eyebrow(_ lead: PRReading) -> some View {
        HStack(spacing: Space.s) {
            Text("Personal record")
                .chassisLabelCapsStyle()
                .foregroundStyle(CH.rarityLegendary)
            Spacer(minLength: Space.s)
            if records.count > 1 {
                Text("×\(records.count)")
                    .font(.chassisNumberSmall)
                    .foregroundStyle(CH.textSecondary)
            }
        }
    }

    private func hero(_ lead: PRReading) -> some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text(lead.liftName)
                    .font(.chassisBodyEmphasis)
                    .foregroundStyle(CH.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                StruckValue(value: lead.previous, progress: strike)
                Spacer(minLength: 0)
            }

            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text(LoadMath.trim(lead.current))
                    .font(.prHero)
                    .tracking(-0.8)
                    .foregroundStyle(CH.legendarySheen)
                    .scaleEffect(landed ? 1 : 1.28, anchor: .bottomLeading)
                    .opacity(landed ? 1 : 0)
                Text("kg")
                    .font(.chassisNumberSmall)
                    .foregroundStyle(CH.textSecondary)
                    .opacity(landed ? 1 : 0)
                Spacer(minLength: Space.s)
                Text("+\(LoadMath.trim(lead.delta))")
                    .font(.chassisStat)
                    .foregroundStyle(CH.rarityLegendary)
                    .opacity(landed ? 1 : 0)
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }

    // MARK: The sequence

    private func run() async {
        ForgeHaptics.arm()

        guard !reduceMotion else {
            strike = 1; landed = true; shaft = 1; sheen = 1.4
            withAnimation(.easeOut(duration: 0.2)) { shown = true }
            ChassisHaptics.sealed()
            await hold()
            return
        }

        strike = 0; landed = false; shaft = 0; sheen = -1.4

        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) { shown = true }
        ForgeHaptics.strike()

        try? await Task.sleep(nanoseconds: 160_000_000)
        guard !Task.isCancelled else { return }
        withAnimation(.easeInOut(duration: 0.22)) { strike = 1 }

        try? await Task.sleep(nanoseconds: 220_000_000)
        guard !Task.isCancelled else { return }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.68)) { landed = true }
        withAnimation(.easeOut(duration: 0.50)) { shaft = 1 }
        ForgeHaptics.land()

        try? await Task.sleep(nanoseconds: 220_000_000)
        guard !Task.isCancelled else { return }
        withAnimation(.easeInOut(duration: 0.55)) { sheen = 1.4 }

        await hold()
    }

    /// Two seconds of stillness, then out. Nothing loops, nothing pulses.
    private func hold() async {
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        guard !Task.isCancelled else { return }
        withAnimation(.easeIn(duration: 0.22)) { shown = false }
        try? await Task.sleep(nanoseconds: 220_000_000)
        guard !Task.isCancelled else { return }
        onDismiss()
    }
}

// MARK: - The roll-up

/// The retrospective half, on the seal screen. Every record set in the session, with the
/// number it beat still visible and struck. This is the Strava beat, placed where the bar is
/// already racked — so it may stage itself, one row at a time, 60 ms apart.
struct PRSessionRollup: View {
    let records: [PRReading]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = 0

    var body: some View {
        if !records.isEmpty {
            VStack(alignment: .leading, spacing: Space.m) {
                HStack(spacing: Space.s) {
                    Text(records.count == 1 ? "One record this session"
                                            : "\(records.count) records this session")
                        .chassisLabelStyle()
                        .foregroundStyle(CH.rarityLegendary)
                    Spacer(minLength: 0)
                }

                ForEach(Array(records.enumerated()), id: \.element.id) { pair in
                    row(pair.element, shown: reduceMotion || pair.offset < revealed)
                }
            }
            .padding(Metrics.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .fill(CH.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                            .strokeBorder(CH.rarityLegendary.opacity(0.30),
                                          lineWidth: Metrics.strokeWidth)
                    )
            )
            .task {
                guard !reduceMotion else { revealed = records.count; return }
                revealed = 0
                for _ in records.indices {
                    try? await Task.sleep(nanoseconds: 60_000_000)
                    guard !Task.isCancelled else { return }
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                        revealed += 1
                    }
                }
            }
        }
    }

    private func row(_ r: PRReading, shown: Bool) -> some View {
        HStack(spacing: Space.m) {
            Text(r.liftName)
                .font(.chassisBody)
                .foregroundStyle(CH.textPrimary)
            StruckValue(value: r.previous, progress: shown ? 1 : 0)
            Spacer(minLength: Space.s)
            Text("\(LoadMath.trim(r.current)) kg")
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textPrimary)
            Text("+\(LoadMath.trim(r.delta))")
                .font(.chassisCaption)
                .foregroundStyle(CH.rarityLegendary)
                .frame(width: 48, alignment: .trailing)
        }
        .padding(.vertical, Space.s)
        .overlay(alignment: .top) {
            Rectangle().fill(CH.separator).frame(height: Metrics.hairline)
        }
        .opacity(shown ? 1 : 0)
        .offset(y: shown ? 0 : 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(r.liftName), \(LoadMath.trim(r.current)) kilos, "
                            + "up \(LoadMath.trim(r.delta)) from \(LoadMath.trim(r.previous)).")
    }
}

// MARK: - The announcer

/// Records are announced by identity, never by counting.
///
/// Un-logging a set removes its record from the log; re-logging the same set must not
/// announce it a second time. Diffing a count would do exactly that, so this holds the set
/// of ids it has already shown.
@MainActor
@Observable
final class PRAnnouncer {
    private var announced: Set<String> = []
    private(set) var live: [PRReading] = []
    private(set) var sessionRecords: [PRReading] = []

    /// Adopt what is already in the log without announcing any of it — at launch, and after
    /// any wholesale replacement of state. Nobody wants six plaques on app open.
    func prime(with records: [PRReading]) {
        announced = Set(records.map(\.id))
        live = []
    }

    /// Call after each commit. Returns only what is genuinely new.
    @discardableResult
    func ingest(_ records: [PRReading]) -> [PRReading] {
        let fresh = records.filter { !announced.contains($0.id) }
        guard !fresh.isEmpty else { return [] }
        announced.formUnion(fresh.map(\.id))
        live.append(contentsOf: fresh)
        sessionRecords.append(contentsOf: fresh)
        return fresh
    }

    func dismissPlaque() { live = [] }

    /// Called when a session is opened, so the seal-screen roll-up covers this session only.
    func beginSession() { sessionRecords = [] }
}
