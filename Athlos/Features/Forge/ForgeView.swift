//  ForgeView.swift — Chassis · Features/Forge
//  The reward screen: the whole set, the six pieces, and the reveal queue.
//
//  Entering the Forge pumps any queued reveals. That and the seal screen are the only two
//  places a card is ever allowed to appear — nothing in this layer can block, delay or gate
//  logging a set. If the reveal queue threw every event away, the logging loop would still
//  be complete.

import SwiftUI

struct ForgeView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.activeTab) private var activeTab

    @State private var inspecting: ArmourSlot?
    @State private var inspectingSet = false

    private var ranks: [ArmourSlot: Rarity] { store.ranks }
    private var standings: [ArmourStanding] { ArmourSlot.allCases.map { store.standing($0) } }
    private var setRarity: Rarity { store.setRarity }
    private var forged: Int { ForgeReadings.forgedCount(ranks) }

    var body: some View {
        ScrollView {
            VStack(spacing: Space.xl) {
                headline

                ArmourFigureView(ranks: ranks, strokeWidth: 1.7)
                    .frame(height: 300)
                    .padding(.horizontal, Space.xxl)

                if setRarity != .none { setBonus }

                if let goal = ForgeReadings.nearestGoalLine(standings) {
                    nearestLine(goal)
                }

                VStack(spacing: Metrics.gap) {
                    ForEach(standings) { standing in
                        ItemCardView(standing: standing) { inspecting = standing.slot }
                    }
                }

                Text(Copy.Footer.forge)
                    .chassisLabelStyle()
                    .foregroundStyle(CH.textTertiary)
                    .padding(.top, Space.xs)
                    .padding(.bottom, Space.xxl)
            }
            .padding(.horizontal, Metrics.gutter)
        }
        .contentMargins(.bottom, 96, for: .scrollContent)   // clear the floating tab bar
        .background(CH.bgBase.ignoresSafeArea())
        .navigationTitle("Armour")
        .navigationBarTitleDisplayMode(.inline)
        // Only while the Forge is the tab on screen. A TabView keeps unselected tabs alive,
        // so an ungated cover here would present itself over Train or Path.
        .revealQueue(isActive: activeTab == .forge)
        .sheet(item: $inspecting) { slot in
            RevealView(content: RevealCardContent(piece: store.standing(slot), isInspect: true),
                       ranks: ranks, isInspect: true) { inspecting = nil }
                .presentationDetents([.large])
                .presentationBackground(CH.bgSheet)
                .presentationCornerRadius(Radius.sheet)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $inspectingSet) {
            RevealView(content: RevealCardContent(set: setRarity,
                                                  stats: store.derived.stats, isInspect: true),
                       ranks: ranks, isInspect: true) { inspectingSet = false }
                .presentationDetents([.large])
                .presentationBackground(CH.bgSheet)
                .presentationCornerRadius(Radius.sheet)
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: Parts

    private var headline: some View {
        VStack(spacing: Space.xs) {
            Text(setRarity.tierName ?? "Unforged")
                .chassisTitleRoundedStyle()
                .foregroundStyle(CH.textPrimary)
            Text("\(forged) / 6 forged")
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textSecondary)
        }
        .padding(.top, Space.s)
        .accessibilityElement(children: .combine)
    }

    /// The set bonus is a *look*, not a stat. Saying so out loud is the point: nothing in
    /// this app gives the athlete an advantage he did not lift for.
    private var setBonus: some View {
        let waiting = ForgeReadings.slotsAtFloor(ranks)
        let atFloor = waiting.count
        let tier = setRarity.lootLabel?.lowercased() ?? ""

        return Button { inspectingSet = true } label: {
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(spacing: Space.s) {
                    Image(systemName: "diamond.inset.filled")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(CH.rarity(setRarity))
                    Text("Set · \(6 - atFloor) of 6 above \(tier)")
                        .font(.chassisBodyEmphasis)
                        .foregroundStyle(CH.textPrimary)
                }
                Text("The set stands at its weakest piece. "
                     + "Lift the floor and the whole set reforges — it is a look, not a stat.")
                    .font(.chassisCallout)
                    .foregroundStyle(CH.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Metrics.cardPadding)
            .background(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .fill(CH.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                            .strokeBorder(CH.separator, lineWidth: Metrics.strokeWidth)
                    )
            )
        }
        .buttonStyle(LootCardPressStyle())
    }

    /// Exactly one line, exactly one target. Never six progress bars.
    private func nearestLine(_ goal: String) -> some View {
        HStack(spacing: Space.s) {
            Image(systemName: "chevron.up.circle")
                .font(.system(size: 14, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(CH.accent)
            Text(goal)
                .font(.chassisCallout)
                .foregroundStyle(CH.textSecondary)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
