import Foundation

enum PantryReportEngine {
    static func buildReport(records: [ScanRecord], periodDays: Int = 7, referenceDate: Date = Date()) -> PantryWeeklyReport {
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .day, value: -(periodDays - 1), to: calendar.startOfDay(for: referenceDate)) ?? referenceDate
        let filtered = records.filter { $0.scannedAt >= startDate }

        let total = filtered.count
        let avg = total == 0 ? 0 : Int((Double(filtered.map(\.score).reduce(0, +)) / Double(total)).rounded())
        let clean = filtered.filter { $0.score >= 70 }.count
        let poor = filtered.filter { $0.score < 50 }.count

        let foods = filtered.filter { !$0.isCosmetic }
        let cosmetics = filtered.filter { $0.isCosmetic }
        let foodAvg = foods.isEmpty ? 0 : Int((Double(foods.map(\.score).reduce(0, +)) / Double(foods.count)).rounded())
        let cosAvg = cosmetics.isEmpty ? 0 : Int((Double(cosmetics.map(\.score).reduce(0, +)) / Double(cosmetics.count)).rounded())

        // Count recurring flagged trigger rows across period
        var triggerCounts: [String: Int] = [:]
        for r in filtered {
            if let verdict = r.decodedVerdict {
                for neg in verdict.negatives where neg.level == .bad || neg.level == .moderate {
                    let key = neg.id.replacingOccurrences(of: "_", with: " ").capitalized
                    triggerCounts[key, default: 0] += 1
                }
            }
        }
        let topTriggers = triggerCounts
            .sorted { $0.value > $1.value }
            .prefix(5)
            .map { TriggerSummary(name: $0.key, count: $0.value) }

        // Daily trend buckets
        let formatter = DateFormatter()
        formatter.dateFormat = periodDays <= 7 ? "EEE" : "MM/dd"

        var points: [TrendPoint] = []
        let bucketStep = periodDays <= 7 ? 1 : max(1, periodDays / 10)
        var offset = 0
        while offset < periodDays {
            let dayStart = calendar.date(byAdding: .day, value: offset, to: startDate) ?? startDate
            let dayEnd = calendar.date(byAdding: .day, value: bucketStep, to: dayStart) ?? dayStart
            let slice = filtered.filter { $0.scannedAt >= dayStart && $0.scannedAt < dayEnd }
            let sliceAvg = slice.isEmpty ? avg : Int((Double(slice.map(\.score).reduce(0, +)) / Double(slice.count)).rounded())
            points.append(TrendPoint(
                dayLabel: formatter.string(from: dayStart),
                date: dayStart,
                averageScore: sliceAvg,
                scanCount: slice.count
            ))
            offset += bucketStep
        }

        return PantryWeeklyReport(
            periodDays: periodDays,
            totalScans: total,
            averageScore: avg,
            cleanCount: clean,
            poorCount: poor,
            foodAverage: foodAvg,
            cosmeticAverage: cosAvg,
            topAvoidedTriggers: Array(topTriggers),
            trendPoints: points
        )
    }
}
