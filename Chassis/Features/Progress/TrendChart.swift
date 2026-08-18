//  TrendChart.swift — Chassis · Features/Progress
//  Two chart primitives, drawn in `Path`. No charting framework, no dependency.
//
//  Both refuse to draw anything they cannot justify. A single data point is a dot, not a
//  line: two points make a trend and one does not. An empty series draws nothing at all and
//  the caller shows its empty state instead — an axis with no data on it is a promise the
//  log has not kept.

import SwiftUI

// MARK: - Line

struct TrendPointValue: Identifiable, Equatable {
    let id: Int
    let value: Double
    /// Marks a point that beat everything before it.
    let isRecord: Bool
}

/// An e1RM trend. The y-range is the data's own range padded by 4% — never zero-based,
/// because a 2.5 kg move on a 140 kg lift is the entire story and a zero baseline hides it.
/// The baseline is labelled so the compression is stated rather than smuggled.
struct TrendLine: View {
    let points: [TrendPointValue]
    var tint: Color = CH.accent
    var height: CGFloat = 120

    private var values: [Double] { points.map(\.value) }

    private var range: (lo: Double, hi: Double) {
        guard let lo = values.min(), let hi = values.max() else { return (0, 1) }
        if hi - lo < 0.001 { return (lo - 1, hi + 1) }
        let pad = (hi - lo) * 0.04
        return (lo - pad, hi + pad)
    }

    var body: some View {
        GeometryReader { geo in
            let r = range
            let span = max(r.hi - r.lo, 0.001)
            let stepX = points.count > 1 ? geo.size.width / CGFloat(points.count - 1) : 0

            let position: (Int) -> CGPoint = { i in
                let y = 1 - (points[i].value - r.lo) / span
                return CGPoint(x: CGFloat(i) * stepX, y: CGFloat(y) * geo.size.height)
            }

            ZStack {
                if points.count > 1 {
                    // The fill first, so the stroke sits on top of its own shading.
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: geo.size.height))
                        for i in points.indices { p.addLine(to: position(i)) }
                        p.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [tint.opacity(0.18), tint.opacity(0)],
                                         startPoint: .top, endPoint: .bottom))

                    Path { p in
                        p.move(to: position(0))
                        for i in points.indices.dropFirst() { p.addLine(to: position(i)) }
                    }
                    .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }

                // Records get a mark. Nothing else does — a dot on every point turns the
                // line into noise at 60 sessions.
                ForEach(points.indices.filter { points[$0].isRecord }, id: \.self) { i in
                    Circle()
                        .fill(CH.rarityLegendary)
                        .frame(width: 5, height: 5)
                        .position(points.count > 1 ? position(i)
                                                   : CGPoint(x: geo.size.width / 2,
                                                             y: geo.size.height / 2))
                }

                if points.count == 1 {
                    Circle()
                        .fill(tint)
                        .frame(width: 6, height: 6)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }

    /// The two numbers the axis would otherwise carry, for the caller to render as text.
    var bounds: (lo: String, hi: String) {
        guard let lo = values.min(), let hi = values.max() else { return ("—", "—") }
        return (LoadMath.trim(lo), LoadMath.trim(hi))
    }
}

// MARK: - Bars

struct WeekBar: Identifiable, Equatable {
    let id: Int              // week number, 1…12
    let value: Double
    /// Lighter weeks and the test week are drawn differently: a deload is not a shortfall.
    let isLighter: Bool
    let isCurrent: Bool
}

/// Weekly volume. Zero-based, because tonnage genuinely starts at zero and the bar height
/// is the quantity itself.
struct WeekBars: View {
    let bars: [WeekBar]
    var tint: Color = CH.accent
    var height: CGFloat = 96

    private var peak: Double { max(bars.map(\.value).max() ?? 0, 0.001) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(bars) { bar in
                GeometryReader { geo in
                    let h = geo.size.height * CGFloat(min(1, bar.value / peak))
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: Radius.bar, style: .continuous)
                            .fill(CH.bgWell)
                        RoundedRectangle(cornerRadius: Radius.bar, style: .continuous)
                            .fill(bar.isLighter ? CH.info.opacity(0.55) : tint)
                            .frame(height: max(bar.value > 0 ? 2 : 0, h))
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.bar, style: .continuous)
                            .strokeBorder(bar.isCurrent ? CH.textPrimary : .clear, lineWidth: 1.5)
                    )
                }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}
