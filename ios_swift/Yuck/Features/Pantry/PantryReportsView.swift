import SwiftUI
import SwiftData
import Charts

struct PantryReportsView: View {
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]
    @State private var periodDays: Int = 7

    var body: some View {
        let report = PantryReportEngine.buildReport(records: scans, periodDays: periodDays)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    EditorialBand(background: EmeraldPalette.deepForest, verticalPadding: 24) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("PANTRY QUALITY REPORT")
                                    .editorialEyebrow(EmeraldPalette.mintWhisper)
                                Text("\(report.averageScore)/100 Avg Score")
                                    .font(YuckTypography.heroGrade)
                                    .foregroundStyle(.white)
                                Text("\(report.totalScans) scans · \(report.cleanCount) clean · \(report.poorCount) flagged")
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(EmeraldPalette.mintWhisper)
                            }
                            Spacer()
                            EditorialSpotArt(name: "art_report_trend_leaf", size: 74, onDarkSurface: true)
                        }
                    }

                    EditorialSegmentedRail(
                        options: [(7, "7 Days"), (30, "30 Days")],
                        selection: $periodDays
                    )
                    .padding(.horizontal, 22)
                    .padding(.top, 8)

                    // Native Swift Charts Trajectory
                    VStack(alignment: .leading, spacing: 10) {
                        Text("SCORE TRAJECTORY")
                            .editorialEyebrow(EmeraldPalette.vibrant)
                            .padding(.top, 20)

                        Chart(report.trendPoints) { pt in
                            AreaMark(
                                x: .value("Day", pt.dayLabel),
                                y: .value("Score", pt.averageScore)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [EmeraldPalette.vibrant.opacity(0.35), EmeraldPalette.mintWhisper.opacity(0.05)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            LineMark(
                                x: .value("Day", pt.dayLabel),
                                y: .value("Score", pt.averageScore)
                            )
                            .foregroundStyle(EmeraldPalette.vibrant)
                            .lineStyle(StrokeStyle(lineWidth: 2.5))
                        }
                        .chartYScale(domain: 0...100)
                        .frame(height: 180)
                    }
                    .padding(.horizontal, 22)

                    // Category Breakdown
                    VStack(alignment: .leading, spacing: 6) {
                        Text("DOMAIN AVERAGES")
                            .editorialEyebrow(theme.subtleInk)
                            .padding(.top, 22)
                        AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: "EDIBLE PANTRY", title: "Food & Beverages", subtitle: nil, icon: .appleWhole) {
                            Text("\(report.foodAverage)")
                                .font(YuckTypography.tabularNumber)
                                .foregroundStyle(theme.verdictColor(for: report.foodAverage))
                        }
                        AccentRailRow(railColor: theme.deep, eyebrow: "TOPICAL CARE", title: "Skincare & Beauty", subtitle: nil, icon: .cosmeticDrop) {
                            Text("\(report.cosmeticAverage)")
                                .font(YuckTypography.tabularNumber)
                                .foregroundStyle(theme.verdictColor(for: report.cosmeticAverage))
                        }
                    }
                    .padding(.horizontal, 22)

                    if !report.topAvoidedTriggers.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("MOST RECURRING TRIGGERS")
                                .editorialEyebrow(theme.badInk)
                                .padding(.top, 22)

                            ForEach(report.topAvoidedTriggers) { trigger in
                                AccentRailRow(railColor: theme.badInk, eyebrow: nil, title: trigger.name, subtitle: nil) {
                                    Text("\(trigger.count)×")
                                        .font(YuckTypography.tabularNumber)
                                        .foregroundStyle(theme.badInk)
                                }
                            }
                        }
                        .padding(.horizontal, 22)
                    }
                }
                .padding(.bottom, 32)
            }
            .background(theme.canvas)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        YuckIconView(icon: .closeCross, size: 17, color: theme.ink)
                    }
                }
            }
        }
    }
}
