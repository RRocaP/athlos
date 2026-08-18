//  AdherencePanel.swift — Chassis · Features/Progress
//  Did he turn up, and did he finish what he started?
//
//  Two different questions, and the panel keeps them apart. Turning up is measured in weeks,
//  because the programme has no weekdays and a rest day is compliance rather than failure.
//  Finishing is measured inside the sessions he sealed: the share of prescribed sets he
//  actually logged, and which movement patterns are quietly being dropped.
//
//  Both readings stay silent until they have enough behind them — three sealed sessions for
//  completion, twelve prescribed sets for a pattern. A coverage figure off one session is
//  gossip, not data.

import SwiftUI

struct AdherencePanel: View {
    let derived: DerivedMetrics
    let load: LoadRead

    private var sessionsByWeek: [Int] {
        var out = Array(repeating: 0, count: 12)
        for roll in derived.sessions where roll.isSealed {
            let w = roll.week - 1
            if out.indices.contains(w) { out[w] += 1 }
        }
        return out
    }

    private var currentWeekIndex: Int {
        let lastSealed = derived.sessions.last(where: { $0.isSealed })?.week ?? 1
        return max(0, min(11, lastSealed - 1))
    }

    var body: some View {
        PathCard(title: "Adherence", systemImage: "calendar") {
            ConsistencyRibbon(sessionsByWeek: sessionsByWeek,
                              currentWeekIndex: currentWeekIndex)

            WeekStreakLine(current: load.weekStreak, longest: load.longestWeekStreak)

            PathNote("One cell per programme week, filled by the sessions sealed in it. "
                     + "A week counts if it had a session in it — that is the only streak "
                     + "this app keeps.")

            completion
            coverage
        }
    }

    @ViewBuilder
    private var completion: some View {
        let read = derived.completion()
        if read.ok {
            Divider().overlay(CH.separator).padding(.vertical, Space.xs)
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text("\(Int((read.rate * 100).rounded()))%")
                    .font(.chassisStat)
                    .foregroundStyle(read.warn ? CH.warning : CH.textPrimary)
                Text("of prescribed sets finished, last five sealed sessions")
                    .font(.chassisCallout)
                    .foregroundStyle(CH.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            if read.warn {
                PathNote("A short session beats a skipped one — but a fifth of the work is "
                         + "going missing. Main lifts first, then leave.")
            }
        }
    }

    @ViewBuilder
    private var coverage: some View {
        let gaps = derived.patternGaps
        if !gaps.isEmpty {
            Divider().overlay(CH.separator).padding(.vertical, Space.xs)
            VStack(alignment: .leading, spacing: Space.s) {
                Text("Being dropped")
                    .chassisLabelStyle()
                    .foregroundStyle(CH.warning)
                ForEach(gaps, id: \.pattern) { gap in
                    HStack(spacing: Space.m) {
                        Text(sentenceCased(gap.pattern.coachNoun))
                            .font(.chassisBody)
                            .foregroundStyle(CH.textPrimary)
                        Spacer(minLength: Space.s)
                        Text("\(Int((gap.rate * 100).rounded()))%")
                            .font(.chassisNumberSmall)
                            .foregroundStyle(CH.warning)
                    }
                    .frame(minHeight: 32)
                    .accessibilityElement(children: .combine)
                }
                PathNote("Counted only inside sessions you sealed, so this is work you were "
                         + "there for and did not do.")
            }
        }
    }
}

/// Sentence case for a coach noun that was written to sit mid-sentence. Deliberately a
/// file-scoped function rather than a `String` extension — the copy deck is shared, and a
/// stray extension on `String` is the kind of thing two features silently redefine.
private func sentenceCased(_ s: String) -> String {
    guard let first = s.first else { return s }
    return String(first).uppercased() + s.dropFirst()
}
