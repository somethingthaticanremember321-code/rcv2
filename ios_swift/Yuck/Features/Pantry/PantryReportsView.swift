import SwiftUI
import SwiftData
import Charts

struct PantryReportsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]
    @State private var periodDays: Int = 7

    var body: some View {
        let report = PantryReportEngine.buildReport(records: scans, periodDays: periodDays)

        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    // Hero Report Card
                    HStack(spacing: 14) {
                        AnimatedScoreRing(
                            score: report.averageScore,
                            size: 82,
                            lineWidth: 8,
                            trackColor: .white.opacity(0.2),
                            textColor: .white,
                            ringColorOverride: EmeraldPalette.mintWhisper
                        )
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Pantry Report")
                                .font(YuckTypography.caption)
                                .foregroundStyle(EmeraldPalette.mintWhisper)
                            Text("\(report.averageScore)/100 average")
                                .font(YuckTypography.sectionHeadline)
                                .foregroundStyle(.white)
                            Text("\(report.totalScans) scans · \(report.cleanCount) clean · \(report.poorCount) flagged")
                                .font(YuckTypography.proseSmall)
                                .foregroundStyle(.white.opacity(0.84))
                        }
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(.white.opacity(0.18))
                                .frame(width: 46, height: 46)
                            Image(systemName: "chart.bar.fill")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(20)
                    .background(EmeraldPalette.vibrant)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                    if !appState.isPro {
                        YuckCard(padding: 18) {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Unlock 7-Day & 30-Day Pantry Reports")
                                    .font(YuckTypography.sectionHeadline)
                                    .foregroundStyle(theme.ink)
                                Text("Track your score progress, food vs beauty split, and recurring flagged additives.")
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.subtleInk)
                                YuckPrimaryButton(title: "Try 3 Days Free", sfSymbol: "arrow.right") {
                                    dismiss()
                                    appState.presentPaywall()
                                }
                            }
                        }
                    } else {
                        SlidingSegmentControl(
                            options: [(7, "7 Days"), (30, "30 Days")],
                            selection: $periodDays
                        )

                        YuckCard(padding: 18) {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Score progress")
                                    .font(YuckTypography.subheadline)
                                    .foregroundStyle(theme.ink)

                                Chart(report.trendPoints) { pt in
                                    AreaMark(
                                        x: .value("Day", pt.dayLabel),
                                        y: .value("Score", pt.averageScore)
                                    )
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [EmeraldPalette.vibrant.opacity(0.35), EmeraldPalette.mintWhisper.opacity(0.04)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    LineMark(
                                        x: .value("Day", pt.dayLabel),
                                        y: .value("Score", pt.averageScore)
                                    )
                                    .foregroundStyle(EmeraldPalette.vibrant)
                                    .lineStyle(StrokeStyle(lineWidth: 2.8, lineCap: .round))
                                }
                                .chartYScale(domain: 0...100)
                                .frame(height: 170)
                            }
                        }

                        YuckCard(padding: 16) {
                            VStack(spacing: 0) {
                                YuckListRow(
                                    icon: .appleWhole,
                                    iconTint: EmeraldPalette.vibrant,
                                    title: "Food & Drinks"
                                ) {
                                    YuckScoreBadge(score: report.foodAverage)
                                }
                                YuckListRow(
                                    icon: .cosmeticDrop,
                                    iconTint: EmeraldPalette.deepForest,
                                    title: "Skincare & Beauty",
                                    showDivider: false
                                ) {
                                    YuckScoreBadge(score: report.cosmeticAverage)
                                }
                            }
                        }

                        if !report.topAvoidedTriggers.isEmpty {
                            YuckCard(padding: 16) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Most common red flags")
                                        .font(YuckTypography.subheadline)
                                        .foregroundStyle(theme.ink)
                                    ForEach(Array(report.topAvoidedTriggers.enumerated()), id: \.element.id) { idx, trigger in
                                        YuckListRow(
                                            leadingDotColor: theme.badInk,
                                            title: trigger.name,
                                            showDivider: idx < report.topAvoidedTriggers.count - 1
                                        ) {
                                            Text("\(trigger.count)×")
                                                .font(YuckTypography.proseStrong)
                                                .foregroundStyle(theme.badInk)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(theme.canvas)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        ZStack {
                            Circle().fill(theme.card).frame(width: 34, height: 34)
                            YuckIconView(icon: .closeCross, size: 14, color: theme.ink)
                        }
                    }
                }
            }
        }
    }
}
