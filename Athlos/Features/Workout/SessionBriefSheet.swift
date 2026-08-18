//  SessionBriefSheet.swift — Chassis · Features/Workout
//
//  The prose the workout screen refuses to carry. It is good writing and it belongs in the
//  app — it just does not belong above the first set. One sheet, opened deliberately, closed
//  in one tap.

import SwiftUI

struct SessionBriefSheet: View {

    let meta: SessionMeta
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(meta.template.tagline)
                        .font(.chassisTitle)
                        .foregroundStyle(CH.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    paragraph("Rest and effort", meta.template.meta)
                    paragraph("Where it sits in the week", meta.template.placement)
                    paragraph("Block \(meta.blockIndex + 1) · \(meta.block.name)", meta.block.note)

                    HStack(spacing: 8) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(CH.textTertiary)
                        Text(meta.template.duration)
                            .font(.chassisNumberSmall)
                            .foregroundStyle(CH.textTertiary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            .background(CH.bgSheet)
            .navigationTitle("\(meta.letter.rawValue) · \(meta.template.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.tint(CH.accent)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(CH.bgSheet)
        .presentationCornerRadius(28)
        .presentationDragIndicator(.visible)
    }

    private func paragraph(_ label: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.chassisLabel)
                .tracking(0.4)
                .foregroundStyle(CH.textTertiary)
            Text(body)
                .font(.chassisBody)
                .lineSpacing(3)
                .foregroundStyle(CH.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
