//  VolumePanel.swift — Chassis · Features/Progress
//  How much, and whether it is climbing faster than it can be absorbed.
//
//  Volume is a count: tonnage moved and hard sets logged, per programme week. Fatigue is a
//  ratio, and a ratio is only worth printing once there is enough behind it — the model
//  withholds the acute:chronic read until 28 days have passed with at least six dated
//  sessions in the window. This panel honours that silence instead of filling it: an ACWR
//  computed on nine days is a number with a decimal point and no meaning.

import SwiftUI

struct VolumePanel: View {
    let derived: DerivedMetrics
    let load: LoadRead

    private var bars: [WeekBar] {
        let currentWeek = derived.sessions.last(where: { $0.isSealed })?.week
        return derived.weeks.map { w in
            WeekBar(id: w.week,
                    value: w.tonnage,
                    isLighter: lighterWeek(w.week),
                    isCurrent: w.week == currentWeek)
        }
    }

    /// Deload and test weeks are meant to be small. Drawing them in the same colour as a
    /// missed week would turn compliance into an accusation.
    private func lighterWeek(_ week: Int) -> Bool {
        let meta = SessionMeta(index: (week - 1) * sessionsPerWeek)
        return meta.isEasy || meta.isTest
    }

    private var peakWeek: WeekRoll? { derived.weeks.max { $0.tonnage < $1.tonnage } }

    var body: some View {
        PathCard(title: "Volume", systemImage: "chart.bar.fill") {
            if derived.stats.tonnage <= 0 {
                PathNote(Copy.Empty.noLog)
            } else {
                HStack(alignment: .top, spacing: Space.l) {
                    PathStat(value: LoadMath.trim(derived.stats.tonnage / 1000),
                             unit: "t", label: "moved")
                    PathStat(value: "\(derived.stats.mainSets)", label: "main sets")
                    PathStat(value: "\(derived.stats.accessorySets)", label: "accessory")
                }

                WeekBars(bars: bars)

                HStack {
                    Text("wk 1")
                    Spacer()
                    Text("wk 12")
                }
                .font(.chassisCaption)
                .foregroundStyle(CH.textTertiary)

                if let peak = peakWeek, peak.tonnage > 0 {
                    PathNote("Heaviest week so far is week \(peak.week), at "
                             + "\(LoadMath.trim(peak.tonnage / 1000)) t across "
                             + "\(peak.hardSets) hard sets.")
                }
            }
        }

        PathCard(title: "Fatigue", systemImage: "waveform.path.ecg") {
            fatigue
        }
    }

    // MARK: The load read

    @ViewBuilder
    private var fatigue: some View {
        if load.datedSessions == 0 {
            PathNote("Nothing dated yet. Fatigue is read from when sessions actually "
                     + "happened, so it starts once you have sealed a few.")
        } else {
            HStack(alignment: .top, spacing: Space.l) {
                PathStat(value: "\(load.last7)", label: "last 7 days")
                PathStat(value: "\(load.last28)", label: "last 28 days")
                if let days = load.daysSinceLast {
                    PathStat(value: "\(days)", label: days == 1 ? "day since" : "days since")
                }
            }

            if let ratio = load.ratio, let band = load.band {
                HStack(spacing: Space.s) {
                    Image(systemName: bandSymbol(band))
                        .font(.system(size: 15, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(bandColour(band))
                    Text(bandTitle(band))
                        .font(.chassisBodyEmphasis)
                        .foregroundStyle(CH.textPrimary)
                    Spacer(minLength: Space.s)
                    Text(String(format: "%.2f", ratio))
                        .font(.chassisNumberSmall)
                        .foregroundStyle(bandColour(band))
                }
                .padding(.top, Space.xs)
                .accessibilityElement(children: .combine)

                PathNote(bandNote(band))

                PathNote("This week against your rolling four-week average: "
                         + "\(load.acute) sessions versus \(String(format: "%.1f", load.chronic)).")
            } else {
                PathNote("Not enough history for a load ratio yet. It needs four weeks of "
                         + "dated sessions behind it before it says anything true.")
            }
        }
    }

    private func bandTitle(_ b: LoadRead.Band) -> String {
        switch b {
        case .spiking:  return "Spiking"
        case .climbing: return "Climbing"
        case .steady:   return "Steady"
        case .easing:   return "Easing off"
        }
    }

    private func bandSymbol(_ b: LoadRead.Band) -> String {
        switch b {
        case .spiking:  return "exclamationmark.octagon.fill"
        case .climbing: return "exclamationmark.triangle.fill"
        case .steady:   return "checkmark.circle.fill"
        case .easing:   return "arrow.down.right.circle"
        }
    }

    private func bandColour(_ b: LoadRead.Band) -> Color {
        switch b {
        case .spiking:  return CH.danger
        case .climbing: return CH.warning
        case .steady:   return CH.accent
        case .easing:   return CH.info
        }
    }

    private func bandNote(_ b: LoadRead.Band) -> String {
        switch b {
        case .spiking:
            return "You have added sessions faster than the last four weeks would support. "
                 + "The programme is written to be run at one pace — take the next one as written."
        case .climbing:
            return "More than the recent average, but not far outside it. Worth watching, "
                 + "not worth cutting."
        case .steady:
            return "Doing about what you have been doing. This is the state the programme "
                 + "was written for."
        case .easing:
            return "Below your own recent average. If that was deliberate, it is a deload. "
                 + "If it was not, the fix is turning up, not adding sets."
        }
    }
}
