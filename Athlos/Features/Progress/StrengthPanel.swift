//  StrengthPanel.swift — Chassis · Features/Progress
//  Is it going up?
//
//  One row per lift that has been loaded at least once. The headline is the best estimated
//  1RM the log has produced, and the movement shown beside it is measured from the first
//  estimate to the best — not from an average, not from a fit, and never from a projection.
//
//  Back-off sets and the week-12 top single are already excluded upstream, so the trend is
//  built only from sets that were genuinely trying.

import SwiftUI

struct StrengthPanel: View {
    let derived: DerivedMetrics
    let log: TrainingLog

    private var lifts: [Lift] {
        Lift.allCases.filter { !(derived.trend[$0] ?? []).isEmpty }
    }

    var body: some View {
        PathCard(title: "Strength", systemImage: "arrow.up.right") {
            if lifts.isEmpty {
                PathNote(Copy.Empty.noLog)
            } else {
                VStack(spacing: 0) {
                    ForEach(lifts) { lift in
                        NavigationLink(value: lift) { row(lift) }
                            .buttonStyle(.plain)
                        if lift != lifts.last {
                            Divider().overlay(CH.separator)
                        }
                    }
                }
                summary
            }
        }
    }

    private func row(_ lift: Lift) -> some View {
        let points = derived.trend[lift] ?? []
        let best = derived.bestEstimated1RM[lift] ?? 0
        let first = points.first?.estimated1RM ?? best
        let gain = best - first
        let records = derived.personalRecords.filter { $0.lift == lift }.count

        return HStack(spacing: Space.m) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(lift.label)
                    .font(.chassisBody)
                    .foregroundStyle(CH.textPrimary)
                HStack(spacing: Space.xs) {
                    Text("\(LoadMath.trim(best)) kg")
                        .font(.chassisNumberSmall)
                        .foregroundStyle(CH.textPrimary)
                    Text("best e1RM")
                        .font(.chassisCaption)
                        .foregroundStyle(CH.textTertiary)
                }
            }

            Spacer(minLength: Space.s)

            TrendLine(points: trendPoints(lift), tint: CH.accent, height: 34)
                .frame(width: 84)

            VStack(alignment: .trailing, spacing: Space.xxs) {
                Text(gain > 0.05 ? "+\(LoadMath.trim(gain))" : "—")
                    .font(.chassisNumberSmall)
                    .foregroundStyle(gain > 0.05 ? CH.accent : CH.textTertiary)
                Text(records == 1 ? "1 PR" : "\(records) PRs")
                    .font(.chassisCaption)
                    .foregroundStyle(CH.textTertiary)
            }
            .frame(width: 56, alignment: .trailing)

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(CH.textQuaternary)
        }
        .padding(.vertical, Space.m)
        .frame(minHeight: Metrics.hitTarget)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(lift.label). Best estimated one rep max "
                            + "\(LoadMath.trim(best)) kilos. \(records) records.")
    }

    private func trendPoints(_ lift: Lift) -> [TrendPointValue] {
        let points = derived.trend[lift] ?? []
        let recordSessions = Set(derived.personalRecords.filter { $0.lift == lift }.map(\.session))
        return points.enumerated().map { i, p in
            TrendPointValue(id: i, value: p.estimated1RM,
                            isRecord: recordSessions.contains(p.session))
        }
    }

    private var summary: some View {
        HStack(alignment: .top, spacing: Space.l) {
            PathStat(value: "\(derived.stats.personalRecords)", label: "records")
            PathStat(value: "\(derived.stats.mainSets)", label: "working sets")
            PathStat(value: "\(derived.stats.blocksCompleted)", unit: "of 3", label: "blocks done")
        }
        .padding(.top, Space.s)
    }
}
