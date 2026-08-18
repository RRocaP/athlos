//  WeightPad.swift — Chassis · Features/Workout
//
//  Keypad on demand only, and a custom one: no `TextField`, so the system keyboard never
//  appears, never covers the row he is looking at, and never needs a Done button. Fixed
//  detent — the sheet is a decision, not a destination.

import SwiftUI

struct WeightPad: View {

    let startKg: Double
    let onCommit: (Double) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var buffer: String

    init(startKg: Double, onCommit: @escaping (Double) -> Void) {
        self.startKg = startKg
        self.onCommit = onCommit
        _buffer = State(initialValue: startKg > 0 ? LoadMath.trim(startKg) : "")
    }

    private var typed: Double { Double(buffer) ?? 0 }
    private var snapped: Double { LoadMath.roundToPlate(typed) }
    private var plateLine: String { LoadMath.plates(totalKg: snapped) }

    var body: some View {
        VStack(spacing: 16) {
            readout
            pad
            commit
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(CH.bgSheet)
        .presentationDetents([.height(420)])
        .presentationBackground(CH.bgSheet)
        .presentationCornerRadius(28)
        .presentationDragIndicator(.visible)
    }

    private var readout: some View {
        VStack(spacing: 2) {
            Text(buffer.isEmpty ? "—" : buffer)
                .font(.chassisHero)
                .tracking(-1.5)
                .foregroundStyle(buffer.isEmpty ? CH.textTertiary : CH.textPrimary)
                .contentTransition(.numericText())
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(plateLine.isEmpty ? "on the 2.5 kg grid" : plateLine)
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, minHeight: 84)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(buffer.isEmpty ? "no weight entered" : "\(buffer) kilos")
    }

    private static let rows: [[String]] = [["1", "2", "3"], ["4", "5", "6"],
                                           ["7", "8", "9"], [".", "0", "⌫"]]

    private var pad: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach(Self.rows, id: \.self) { row in
                GridRow {
                    ForEach(row, id: \.self) { key($0) }
                }
            }
        }
    }

    private func key(_ glyph: String) -> some View {
        Button {
            Feedback.notch()
            press(glyph)
        } label: {
            Text(glyph)
                .font(.chassisNumber)
                .foregroundStyle(CH.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(CH.bgCard)
                }
        }
        .buttonStyle(LoopPressStyle())
        .accessibilityLabel(glyph == "⌫" ? "delete" : glyph)
    }

    private func press(_ glyph: String) {
        switch glyph {
        case "⌫":
            if !buffer.isEmpty { buffer.removeLast() }
        case ".":
            if !buffer.contains("."), !buffer.isEmpty { buffer.append(".") }
        default:
            if buffer.count < 5 { buffer.append(glyph) }
        }
    }

    private var commit: some View {
        Button {
            Feedback.logged()
            onCommit(snapped)
            dismiss()
        } label: {
            Text(typed > 0 ? "Set \(LoadMath.trim(snapped)) kg" : "Enter a weight")
                .font(.chassisLabelCaps)
                .tracking(0.7)
                .textCase(.uppercase)
                .foregroundStyle(typed > 0 ? CH.onAccent : CH.textTertiary)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background {
                    Capsule(style: .continuous).fill(typed > 0 ? CH.accent : CH.bgRaised)
                }
        }
        .buttonStyle(LoopPressStyle())
        .disabled(typed <= 0)
    }
}
