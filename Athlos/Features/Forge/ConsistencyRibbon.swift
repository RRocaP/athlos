//  ConsistencyRibbon.swift — Chassis · Features/Forge
//  Consistency, honestly.
//
//  The programme has no weekdays. A daily streak would therefore be a lie, and worse, it
//  would punish the rest days the programme *prescribes*. The honest unit is already in the
//  model: a week counts if it contains at least one sealed session — which is exactly what
//  the Kusazuri ranks on, so the mechanic and the reward agree instead of competing.
//
//  Twelve cells, one per programme week, each filled in fifths by the sessions sealed in it.
//  Full weeks are solid and take a bright cap along their top edge — the cap is the only
//  reward in the ribbon, and it is binary: a week is complete or it is not. The current week
//  is outlined in primary ink. Past empty weeks are hollow — recorded, not scolded. No red
//  anywhere.
//
//  The fills rise from the floor on appear, 25 ms apart left to right, and then they are
//  still. Nothing here pulses, breathes or loops: this is a record, and a record that keeps
//  moving is asking to be watched rather than read.
//
//  Refused, and this is the list in full: daily streaks; loss-aversion notifications ("don't
//  lose your 47-day streak"); streak freezes, repairs or insurance; a guilt mascot; leagues
//  and leaderboards; variable-ratio rewards and lootboxes; XP gambling; and the 9 pm "you're
//  10 XP short" push. The app is silent unless it is opened. What *is* borrowed from Duolingo
//  is the ribbon as a single glanceable row, and the discipline of one screen state that
//  answers "am I on track" without being read.

import SwiftUI

struct ConsistencyRibbon: View {
    /// Sealed sessions per programme week, 12 entries. Anything short is treated as zero.
    let sessionsByWeek: [Int]
    /// 0…11.
    let currentWeekIndex: Int
    var height: CGFloat = 26

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rise: CGFloat = 0

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<12, id: \.self) { cell($0) }
        }
        .frame(height: height)
        .task(id: signature) {
            guard !reduceMotion else { rise = 1; return }
            rise = 0
            try? await Task.sleep(nanoseconds: 40_000_000)
            guard !Task.isCancelled else { return }
            rise = 1
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var signature: String {
        (0..<12).map { String(sessions($0)) }.joined(separator: ",") + "@\(currentWeekIndex)"
    }

    private func sessions(_ week: Int) -> Int {
        sessionsByWeek.indices.contains(week) ? max(0, sessionsByWeek[week]) : 0
    }

    private func cell(_ week: Int) -> some View {
        let n = sessions(week)
        let fraction = min(1, Double(n) / Double(sessionsPerWeek))
        let isCurrent = week == currentWeekIndex
        let isPast = week < currentWeekIndex
        let full = n >= sessionsPerWeek
        let shape = RoundedRectangle(cornerRadius: Radius.bar, style: .continuous)

        return GeometryReader { geo in
            ZStack(alignment: .bottom) {
                shape.fill(isPast && n == 0 ? Color.clear : CH.bgWell)

                shape
                    .fill(full ? CH.accent : CH.accentDeep.opacity(0.55))
                    .frame(height: geo.size.height * fraction * rise)

                // The cap. A completed week gets one bright line and nothing else; it is the
                // difference between "trained" and "trained as written", and it is the only
                // thing in the ribbon that reads at arm's length.
                if full {
                    shape
                        .fill(CH.textPrimary)
                        .frame(height: 2)
                        .offset(y: -(geo.size.height * fraction * rise) + 2)
                        .opacity(Double(rise))
                }
            }
            .clipShape(shape)
            .overlay(
                shape.strokeBorder(isCurrent ? CH.textPrimary : CH.separator,
                                   lineWidth: isCurrent ? 1.5 : Metrics.hairline)
            )
            .shadow(color: full ? CH.accent.opacity(0.22 * Double(rise)) : .clear, radius: 6)
        }
        .animation(reduceMotion ? nil
                   : .smooth(duration: 0.42).delay(Double(week) * 0.025), value: rise)
    }

    private var label: String {
        let trained = (0..<12).filter { sessions($0) > 0 }.count
        let complete = (0..<12).filter { sessions($0) >= sessionsPerWeek }.count
        return "Twelve programme weeks. \(trained) of them have a sealed session, "
             + "\(complete) are complete. Currently in week \(currentWeekIndex + 1)."
    }
}

/// The one nudge, and it is the whole nudge.
///
/// Stated flat, once, only where the athlete has already opened the app, and only while the
/// current week has nothing sealed in it. It never animates, never counts down, never
/// repeats, and never uses the word "lose". It also stays silent before the first sealed
/// session — nagging someone who has not started yet is just noise.
struct WeekPrompt: View {
    let currentWeekIsEmpty: Bool
    let sealedSessions: Int

    var body: some View {
        if currentWeekIsEmpty && sealedSessions > 0 {
            Text("This week is still empty.")
                .font(.chassisCaption)
                .foregroundStyle(CH.textSecondary)
        }
    }
}

/// The streak, read out as text and nothing else. No flame, no multiplier, no ledger of
/// what it would cost to break it.
struct WeekStreakLine: View {
    let current: Int
    let longest: Int

    var body: some View {
        HStack(spacing: Space.s) {
            Text("\(current) wk")
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textPrimary)
            Text("current run")
                .font(.chassisCaption)
                .foregroundStyle(CH.textSecondary)
            if longest > current {
                Text("· best \(longest)")
                    .font(.chassisCaption)
                    .foregroundStyle(CH.textTertiary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(longest > current
            ? "Current run \(current) weeks. Longest \(longest) weeks."
            : "Current run \(current) weeks.")
    }
}
