import Foundation

struct ScanSnapshot: Sendable, Identifiable, Equatable {
    let id: UUID
    let barcode: String
    let productName: String
    let brand: String
    let categoryBucket: String
    let isCosmetic: Bool
    let score: Int
    let scannedAt: Date
}

struct RankedCategoryEntry: Sendable, Identifiable, Equatable {
    let id: UUID
    let productName: String
    let brand: String
    let score: Int
    let pointsBehindBest: Int
    let isBestInCategory: Bool
}

struct CategoryLadder: Sendable, Identifiable, Equatable {
    var id: String { categoryBucket }
    let categoryBucket: String
    let artworkName: String
    let bestScan: RankedCategoryEntry
    let rankedEntries: [RankedCategoryEntry]
}

struct PantryGradeSummary: Sendable, Equatable {
    let letterGrade: String // A+, A, B+, B, C, D, F
    let averageScore: Int
    let cleanRatio: Double
    let completedUpgrades: Int
    let pendingUpgrades: Int
    let totalPointsGained: Int
}

struct TriggerSummary: Sendable, Identifiable, Equatable {
    var id: String { name }
    let name: String
    let count: Int
}

struct PantryWeeklyReport: Sendable, Equatable {
    let periodDays: Int
    let totalScans: Int
    let averageScore: Int
    let cleanCount: Int
    let poorCount: Int
    let foodAverage: Int
    let cosmeticAverage: Int
    let topAvoidedTriggers: [TriggerSummary]
    let trendPoints: [TrendPoint]
}

struct TrendPoint: Sendable, Identifiable, Equatable {
    let id = UUID()
    let dayLabel: String
    let date: Date
    let averageScore: Int
    let scanCount: Int
}
