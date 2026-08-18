//  LiftHistoryView.swift — Chassis · Features/Progress
//  One lift, all of it. The only genuine drill-down in the app.
//
//  A push is reserved for going *deeper into the same thing*; every decision in Chassis is a
//  sheet. This is a destination, not a decision, so it pushes.
//
//  The chart is the estimated 1RM of every working set on this lift, in the order they were
//  logged, with records marked. Back-off sets and the week-12 top single are excluded
//  upstream — they would drag the line down and up for reasons that have nothing to do with
//  strength.

import SwiftUI

struct LiftHistoryView: View {
    let lift: Lift
    let derived: DerivedMetrics
    let log: TrainingLog

    private var points: [TrendPoint] { derived.trend[lift] ?? [] }
    private var records: [PRReading] {
        Array(PRReading.all(from: derived).filter { $0.lift == lift }.reversed())
    }

    private var chartPoints: [TrendPointValue] {
        let recordSessions = Set(derived.personalRecords.filter { $0.lift == lift }.map(\.session))
        return points.enumerated().map { i, p in
            TrendPointValue(id: i, value: p.estimated1RM, isRecord: recordSessions.contains(p.session))
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.gap) {
                headline
                chart
                if !records.isEmpty { recordList }
                blockRecord

                Text("Estimated 1RM uses Epley. A true single is not inflated: "
                     + "one rep passes through at its own weight.")
                    .font(.chassisCaption)
                    .foregroundStyle(CH.textTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, Space.xxl)
            }
            .padding(.horizontal, Metrics.gutter)
        }
        .background(CH.bgBase.ignoresSafeArea())
        .navigationTitle(lift.label)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Parts

    private var headline: some View {
        let best = derived.bestEstimated1RM[lift] ?? 0
        let tm = log.trainingMax(lift)
        return PathCard(title: "Best", systemImage: "arrow.up.right") {
            HStack(alignment: .top, spacing: Space.l) {
                PathStat(value: best > 0 ? LoadMath.trim(best) : "—", unit: "kg", label: "best e1RM")
                PathStat(value: tm.map(LoadMath.trim) ?? "—", unit: "kg", label: "training max")
                PathStat(value: "\(points.count)", label: "sets counted")
            }
        }
    }

    @ViewBuilder
    private var chart: some View {
        PathCard(title: "Every working set", systemImage: "chart.xyaxis.line") {
            if points.isEmpty {
                PathNote(Copy.Empty.noPR)
            } else {
                let line = TrendLine(points: chartPoints, tint: CH.accent, height: 140)
                line
                HStack {
                    Text("\(line.bounds.lo) kg")
                    Spacer()
                    Text("\(line.bounds.hi) kg")
                }
                .font(.chassisCaption)
                .foregroundStyle(CH.textTertiary)

                PathNote("The vertical axis spans only the range these sets actually cover, "
                         + "so a 2.5 kg move is visible. It does not start at zero.")
            }
        }
    }

    private var recordList: some View {
        PathCard(title: "Records", systemImage: "sparkles") {
            VStack(spacing: 0) {
                ForEach(records) { r in
                    HStack(spacing: Space.m) {
                        Text("Session \(r.session + 1)")
                            .font(.chassisCallout)
                            .foregroundStyle(CH.textSecondary)
                        Spacer(minLength: Space.s)
                        Text(LoadMath.trim(r.previous))
                            .strikethrough(true, color: CH.textTertiary)
                            .foregroundStyle(CH.textTertiary)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(CH.textQuaternary)
                        Text("\(LoadMath.trim(r.current)) kg")
                            .foregroundStyle(CH.textPrimary)
                        Text("+\(LoadMath.trim(r.delta))")
                            .foregroundStyle(CH.rarityLegendary)
                            .frame(width: 48, alignment: .trailing)
                    }
                    .font(.chassisNumberSmall)
                    .padding(.vertical, Space.m)
                    .frame(minHeight: Metrics.hitTarget)
                    .overlay(alignment: .top) {
                        if r.id != records.first?.id {
                            Rectangle().fill(CH.separator).frame(height: Metrics.hairline)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    /// The programme's own doctrine, stated where it applies: miss reps twice on a lift
    /// inside one block and the max comes down 5%. Nothing is salvaged by grinding.
    @ViewBuilder
    private var blockRecord: some View {
        let blocks = derived.blockLift.enumerated().compactMap { i, table -> (Int, LiftBlockRecord)? in
            guard let rec = table[lift], rec.sets > 0 else { return nil }
            return (i, rec)
        }
        if !blocks.isEmpty {
            PathCard(title: "By block", systemImage: "square.stack.3d.up") {
                VStack(spacing: 0) {
                    ForEach(blocks, id: \.0) { index, rec in
                        HStack(spacing: Space.m) {
                            Text("Block \(index + 1)")
                                .font(.chassisBody)
                                .foregroundStyle(CH.textPrimary)
                            Spacer(minLength: Space.s)
                            Text("\(rec.sets) sets")
                                .font(.chassisNumberSmall)
                                .foregroundStyle(CH.textSecondary)
                            Text(rec.short == 0 ? "all reps made" : "\(rec.short) short")
                                .font(.chassisCaption)
                                .foregroundStyle(rec.triggersCut ? CH.warning : CH.textTertiary)
                                .frame(width: 96, alignment: .trailing)
                        }
                        .padding(.vertical, Space.m)
                        .frame(minHeight: Metrics.hitTarget)
                        .accessibilityElement(children: .combine)
                    }
                }
                if blocks.contains(where: { $0.1.triggersCut }) {
                    PathNote("Reps were missed twice in a block. The programme's answer is to "
                             + "cut this max 5% and carry on — not to try harder next time.")
                }
            }
        }
    }
}
