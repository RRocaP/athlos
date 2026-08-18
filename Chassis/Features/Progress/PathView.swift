//  PathView.swift — Chassis · Features/Progress
//  What the log actually says: strength, volume and fatigue, adherence, training maxes.
//
//  The rule that governs every number on this screen is the same one that governs the
//  Forge: it was counted from logged sets, or it is not shown. Where there is not enough
//  history for a reading to mean anything — an acute:chronic ratio on nine days of data, a
//  completion rate on two sessions — the panel says so in a sentence rather than printing a
//  confident number nobody earned.

import SwiftUI

struct PathView: View {
    @Environment(AppStore.self) private var store

    @State private var showingHow = false
    @State private var showingCuts = false
    @State private var confirmingReset = false
    @State private var resetArmed = false
    @State private var exportURL: URL?

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.gap) {
                position
                StrengthPanel(derived: store.derived, log: store.log)
                VolumePanel(derived: store.derived, load: store.loadRead)
                AdherencePanel(derived: store.derived, load: store.loadRead)
                MaxesPanel(log: store.log)
                programme
                data

                Text(Copy.Footer.path)
                    .font(.chassisCaption)
                    .foregroundStyle(CH.textTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.top, Space.s)
                    .padding(.bottom, Space.xxl)
            }
            .padding(.horizontal, Metrics.gutter)
        }
        .contentMargins(.bottom, 96, for: .scrollContent)   // clear the floating tab bar
        .background(CH.bgBase.ignoresSafeArea())
        .navigationTitle("Path")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: Lift.self) { lift in
            LiftHistoryView(lift: lift, derived: store.derived, log: store.log)
        }
        .sheet(isPresented: $showingHow) {
            CopySheet(title: "How to run it", pairs: Copy.howToRun)
        }
        .sheet(isPresented: $showingCuts) {
            CopySheet(title: "What was cut", pairs: Copy.cuts)
        }
        .task { await prepareExport() }
    }

    // MARK: Where he is

    private var position: some View {
        let meta = store.todayMeta
        let stats = store.derived.stats
        return PathCard(title: "Position", systemImage: "flag.checkered") {
            HStack(alignment: .top, spacing: Space.l) {
                PathStat(value: "\(meta.week)", unit: "of 12", label: "week")
                PathStat(value: "\(meta.blockIndex + 1)", unit: "of 3", label: "block")
                PathStat(value: "\(stats.sealed)", unit: "of \(totalSessions)", label: "sealed")
            }
            if let finish = store.loadRead.projectedFinish, stats.sealed > 0 {
                PathNote("At your logged pace, the twelve weeks finish around "
                         + finish.formatted(.dateTime.month(.wide).day()) + ".")
            }
        }
    }

    // MARK: The programme itself

    private var programme: some View {
        PathCard(title: "The programme", systemImage: "book.closed") {
            VStack(spacing: 0) {
                PathRowButton(title: "How to run it",
                              detail: "Sessions A–E, blocks, deloads, the test week",
                              systemImage: "list.bullet") { showingHow = true }
                Divider().overlay(CH.separator)
                PathRowButton(title: "What was cut, and why",
                              detail: "And what was kept instead",
                              systemImage: "scissors") { showingCuts = true }
            }
        }
    }

    // MARK: The log as a file

    private var data: some View {
        PathCard(title: "Your data", systemImage: "externaldrive") {
            PathNote("Everything lives in one file on this phone. Nothing is sent anywhere, "
                     + "and there is no account to lose.")

            if let exportURL {
                ShareLink(item: exportURL) {
                    Label("Export the log", systemImage: "square.and.arrow.up")
                        .font(.chassisBody)
                        .foregroundStyle(CH.accent)
                        .frame(maxWidth: .infinity, minHeight: Metrics.hitTarget,
                               alignment: .leading)
                }
            }

            Button(role: .destructive) {
                if resetArmed { confirmingReset = true } else { resetArmed = true }
            } label: {
                Label(resetArmed ? "Tap again to erase everything" : "Erase everything",
                      systemImage: "trash")
                    .font(.chassisBody)
                    .foregroundStyle(CH.danger)
                    .frame(maxWidth: .infinity, minHeight: Metrics.hitTarget, alignment: .leading)
            }
            .confirmationDialog("Erase every session, set and record?",
                                isPresented: $confirmingReset, titleVisibility: .visible) {
                Button("Erase everything", role: .destructive) {
                    store.resetEverything()
                    resetArmed = false
                }
                Button("Keep it", role: .cancel) { resetArmed = false }
            } message: {
                Text("The armour goes with it. There is no undo and no backup on a server.")
            }
        }
    }

    /// The export file is written once per visit, quietly, so the share sheet is one tap
    /// rather than two. A failure is silent: the row simply does not appear.
    private func prepareExport() async {
        guard exportURL == nil else { return }
        guard let data = try? store.exportData() else { return }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("chassis-log.json")
        guard (try? data.write(to: url, options: .atomic)) != nil else { return }
        exportURL = url
    }
}

// MARK: - Shared furniture

/// A titled panel. The surface is the design system's card; this adds only the section
/// header and the internal rhythm, so Path cannot drift away from the rest of the app.
struct PathCard<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder var content: Content

    var body: some View {
        ChassisCard {
            VStack(alignment: .leading, spacing: Space.m) {
                ChassisSectionHeader(title: title) {
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(CH.textQuaternary)
                }
                content
            }
        }
    }
}

/// A number with its unit and what it counts, in Path's argument order. The rendering is
/// `ChassisStatTile`'s — including its rule that a value with nothing behind it becomes an
/// em dash rather than a zero.
struct PathStat: View {
    let value: String?
    var unit: String? = nil
    let label: String

    var body: some View {
        ChassisStatTile(label: label, value: value, unit: unit)
    }
}

/// A sentence under a panel. This is where a reading admits it does not have enough data,
/// which is a feature: silence would look like zero.
struct PathNote: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.chassisCallout)
            .foregroundStyle(CH.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PathRowButton: View {
    let title: String
    let detail: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.m) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(CH.textSecondary)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text(title)
                        .font(.chassisBody)
                        .foregroundStyle(CH.textPrimary)
                    Text(detail)
                        .font(.chassisCaption)
                        .foregroundStyle(CH.textTertiary)
                }
                Spacer(minLength: Space.s)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(CH.textQuaternary)
            }
            .frame(minHeight: Metrics.hitTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The two reference sheets. The writing is the product — these strings are reused verbatim
/// from the model's copy deck and are not paraphrased here.
struct CopySheet: View {
    let title: String
    let pairs: [CopyPair]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    ForEach(pairs) { pair in
                        VStack(alignment: .leading, spacing: Space.s) {
                            Text(pair.title)
                                .font(.chassisBodyEmphasis)
                                .foregroundStyle(CH.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(pair.body)
                                .chassisProse()
                                .foregroundStyle(CH.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(Metrics.gutter)
                .padding(.bottom, Space.xxl)
            }
            .background(CH.bgSheet.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.chassisBodyEmphasis)
                        .foregroundStyle(CH.accent)
                }
            }
        }
        .presentationDetents([.large])
        .presentationBackground(CH.bgSheet)
        .presentationCornerRadius(Radius.sheet)
        .presentationDragIndicator(.visible)
    }
}
