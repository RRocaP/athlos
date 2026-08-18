//  AdaptiveNudgeCard.swift — Chassis · Features/Workout
//
//  The offer, rendered inline under the exercise that earned it.
//
//  Three rules this view exists to enforce:
//   1. It always says why, in one sentence, in the app's own voice. No score, no percentage,
//      no abbreviation, and no number that was not either lifted or written.
//   2. Both answers are one tap and equally weighted. "Keep" is not a cancel — it is the other
//      answer, and once given the offer does not come back for that exercise this session.
//   3. The complete input is one tap away under "why". The rule is four comparisons on numbers
//      the athlete typed in, so that panel is the whole truth rather than a summary of it.

import SwiftUI

struct AdaptiveNudgeCard: View {

    let offer: AdaptiveNudgeOffer
    var onApply: () -> Void
    var onKeep: () -> Void

    @State private var showWhy = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var tint: Color { offer.isIncrease ? CH.accent : CH.warning }
    private var symbol: String { offer.isIncrease ? "arrow.up.circle.fill" : "arrow.down.circle.fill" }
    private var stacked: Bool { typeSize >= Metrics.stackThreshold }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            headline
            weights
            answers
            why
        }
        .padding(Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(CH.bgCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(tint.opacity(0.45), lineWidth: Metrics.strokeWidthFocused)
        }
        .animation(.snappy(duration: 0.22), value: showWhy)
    }

    // MARK: The sentence

    private var headline: some View {
        HStack(alignment: .top, spacing: Space.s) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(offer.reason)
                .font(.chassisBody)
                .lineSpacing(3)
                .foregroundStyle(CH.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: What would change

    private var weights: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(LoadMath.trim(offer.fromKg))
                .font(.chassisNumber)
                .foregroundStyle(CH.textTertiary)
                .strikethrough(true, color: CH.textQuaternary)
            Image(systemName: "arrow.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(CH.textQuaternary)
                .accessibilityHidden(true)
            Text(LoadMath.trim(offer.toKg))
                .font(.chassisNumber)
                .foregroundStyle(tint)
            Text("kg")
                .font(.chassisCaption)
                .foregroundStyle(CH.textTertiary)
            Spacer(minLength: 0)
            Text("set \(offer.firstSetNumber)")
                .font(.chassisLabelCaps)
                .tracking(0.7)
                .textCase(.uppercase)
                .foregroundStyle(CH.textTertiary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("From set \(offer.firstSetNumber): \(LoadMath.trim(offer.fromKg)) kilos becomes \(LoadMath.trim(offer.toKg))")
    }

    // MARK: Both answers, one tap each

    @ViewBuilder
    private var answers: some View {
        if stacked {
            VStack(spacing: Space.s) { applyButton; keepButton }
        } else {
            HStack(spacing: Space.s) { applyButton; keepButton }
        }
    }

    private var applyButton: some View {
        Button {
            Feedback.logged()
            onApply()
        } label: {
            Text("Use \(LoadMath.trim(offer.toKg)) kg")
                .font(.chassisLabelCaps)
                .tracking(0.7)
                .textCase(.uppercase)
                .foregroundStyle(CH.onAccent)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: Metrics.hitTarget)
                .background { Capsule(style: .continuous).fill(tint) }
        }
        .buttonStyle(LoopPressStyle())
        .accessibilityLabel("Use \(LoadMath.trim(offer.toKg)) kilos from set \(offer.firstSetNumber)")

    }

    private var keepButton: some View {
        Button {
            Feedback.undone()
            onKeep()
        } label: {
            Text("Keep \(LoadMath.trim(offer.fromKg))")
                .font(.chassisLabelCaps)
                .tracking(0.7)
                .textCase(.uppercase)
                .foregroundStyle(CH.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: Metrics.hitTarget)
                .background { Capsule(style: .continuous).fill(CH.bgRaised) }
                .overlay { Capsule(style: .continuous).strokeBorder(CH.stroke, lineWidth: Metrics.strokeWidth) }
        }
        .buttonStyle(LoopPressStyle())
        .accessibilityLabel("Keep \(LoadMath.trim(offer.fromKg)) kilos as written")
    }

    // MARK: The disclosure

    private var why: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Button {
                Feedback.warm()
                showWhy.toggle()
            } label: {
                HStack(spacing: Space.xs) {
                    Text(showWhy ? "hide the working" : "why")
                        .font(.chassisLabel)
                        .foregroundStyle(CH.textTertiary)
                    Image(systemName: showWhy ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(CH.textQuaternary)
                }
                .frame(minHeight: Metrics.hitTarget, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(showWhy ? "Hide the working" : "Show what this is based on")

            if showWhy { workingPanel.transition(.opacity.combined(with: .move(edge: .top))) }
        }
    }

    private var workingPanel: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            ForEach(offer.facts) { fact in
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    Text(fact.label)
                        .font(.chassisCaption)
                        .foregroundStyle(CH.textQuaternary)
                        .frame(width: 92, alignment: .leading)
                    Text(fact.value)
                        .font(.chassisNumberSmall)
                        .foregroundStyle(CH.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }

            Text(offer.basis)
                .font(.chassisCaption)
                .lineSpacing(2)
                .foregroundStyle(CH.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.xxs)
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: Radius.well, style: .continuous).fill(CH.bgWell)
        }
    }
}

// MARK: - Previews

private extension AdaptiveNudgeOffer {
    static func sample(up: Bool) -> AdaptiveNudgeOffer {
        AdaptiveNudgeOffer(
            exerciseID: "m0",
            fromKg: up ? 80 : 140,
            toKg: up ? 82.5 : 137.5,
            firstSetNumber: up ? 2 : 4,
            setIndices: up ? [1, 2, 3, 4] : [3, 4],
            reason: up ? "7 reps at 80 and it moved smooth. Next set at 82.5?"
                       : "3 of 5 and it ground. Next set at 137.5?",
            facts: [
                AdaptiveFact("that set", up ? "80 kg × 7 · smooth" : "140 kg × 3 · grind"),
                AdaptiveFact("written", up ? "80 kg × 5" : "140 kg × 5"),
                AdaptiveFact("rule", up ? "two or more reps past target, and it felt smooth"
                                        : "short of target, and it felt like a grind"),
                AdaptiveFact("limit", "2.5 kg either side of the written weight"),
                AdaptiveFact("applies to", up ? "sets 2–5, today only" : "sets 4–5, today only"),
                AdaptiveFact("training max", "unchanged")
            ],
            basis: AdaptiveNudgeOffer.basisLine)
    }
}

#Preview("Heavier") {
    ZStack {
        CH.bgBase.ignoresSafeArea()
        AdaptiveNudgeCard(offer: .sample(up: true), onApply: {}, onKeep: {}).padding()
    }
}

#Preview("Lighter") {
    ZStack {
        CH.bgBase.ignoresSafeArea()
        AdaptiveNudgeCard(offer: .sample(up: false), onApply: {}, onKeep: {}).padding()
    }
}
