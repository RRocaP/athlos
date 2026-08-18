//  RestTimerBar.swift — Chassis · Features/Workout
//
//  A floating capsule docked above the safe area. It never blocks: the list scrolls under it
//  and any row can be logged while it runs. This is shadow #1 of the two the design system
//  permits.

import SwiftUI

struct RestTimerBar: View {

    let timer: RestTimer

    var body: some View {
        HStack(spacing: 12) {
            ring

            VStack(alignment: .leading, spacing: 0) {
                Text(timer.clock)
                    .font(.chassisStat)
                    .foregroundStyle(CH.textPrimary)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy(duration: 0.22), value: timer.remaining)
                Text(timer.label.isEmpty ? "REST" : timer.label)
                    .font(.chassisCaption)
                    .foregroundStyle(CH.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            control("+30", label: "Add thirty seconds", tint: CH.textPrimary) {
                Feedback.notch()
                timer.extend(by: 30)
            }
            control("Skip", label: "Skip the rest", tint: CH.textSecondary) {
                Feedback.edge()
                timer.skip()
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .background {
            Capsule(style: .continuous)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.55), radius: 18, y: 8)
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(CH.stroke.opacity(0.6), lineWidth: 1)
        }
        .padding(.horizontal, 16)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Rest timer, \(timer.remaining) seconds left")
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(CH.separator, lineWidth: 3)
            Circle()
                .trim(from: 0, to: timer.fraction)
                .stroke(CH.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.25), value: timer.fraction)
            Image(systemName: "timer")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(CH.textTertiary)
        }
        .frame(width: 30, height: 30)
        .accessibilityHidden(true)
    }

    private func control(_ text: String, label: String, tint: Color,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.chassisLabel)
                .monospacedDigit()
                .foregroundStyle(tint)
                .frame(width: 62, height: 44)
                .background {
                    Capsule(style: .continuous).fill(CH.bgRaised)
                }
        }
        .buttonStyle(LoopPressStyle())
        .accessibilityLabel(label)
    }
}
