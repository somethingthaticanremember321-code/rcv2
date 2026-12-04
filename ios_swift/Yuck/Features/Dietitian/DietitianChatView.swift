import SwiftUI
import SwiftData

struct DietitianChatView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.emeraldTheme) private var theme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ChatMessageRecord.createdAt, order: .forward) private var messages: [ChatMessageRecord]
    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var scans: [ScanRecord]
    @Query(sort: \UpgradeChecklistItem.createdAt, order: .reverse) private var upgrades: [UpgradeChecklistItem]

    @State private var draftMessage: String = ""
    @State private var isThinking: Bool = false
    @State private var addedSwapBanner: String? = nil

    private let quickPrompts = [
        "Fix my worst pantry item",
        "Why is my Pantry Grade this score?",
        "Seed-oil free snack swaps",
        "Audit my skincare triggers"
    ]

    private var pantrySummary: PantryGradeSummary {
        let snaps = scans.map {
            ScanSnapshot(id: $0.id, barcode: $0.barcode, productName: $0.productName, brand: $0.brand, categoryBucket: $0.categoryBucket, isCosmetic: $0.isCosmetic, score: $0.score, scannedAt: $0.scannedAt)
        }
        let completed = upgrades.filter(\.isCompleted)
        return BetterScansEngine.computePantryGrade(
            scans: snaps,
            completedUpgrades: completed.count,
            pendingUpgrades: upgrades.count - completed.count,
            pointsGained: completed.reduce(0) { $0 + $1.scoreDelta }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            EditorialBand(background: theme.softBand, verticalPadding: 16) {
                HStack(spacing: 12) {
                    EditorialSpotArt(name: "art_ai_dietitian_emblem", size: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("DEEPSEEK FUNCTIONAL DIETITIAN")
                            .editorialEyebrow(EmeraldPalette.vibrant)
                        Text("Pantry-aware food & skincare guidance")
                            .font(YuckTypography.subheadline)
                            .foregroundStyle(theme.ink)
                    }
                    Spacer()
                }
            }

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if messages.isEmpty {
                            EditorialBand(background: theme.canvas, verticalPadding: 26) {
                                Text("Ask anything about an ingredient label, your current Pantry Grade (\(pantrySummary.letterGrade)), or personalized swaps matching your \(appState.profile.activeShields.count) Toxin Shields.")
                                    .font(YuckTypography.prose)
                                    .foregroundStyle(theme.subtleInk)

                                Spacer().frame(height: 18)
                                Text("SUGGESTED QUESTIONS")
                                    .editorialEyebrow(EmeraldPalette.vibrant)
                                Spacer().frame(height: 8)
                                ForEach(quickPrompts, id: \.self) { q in
                                    Button {
                                        sendPrompt(q)
                                    } label: {
                                        AccentRailRow(railColor: EmeraldPalette.vibrant, eyebrow: nil, title: q, subtitle: nil) {
                                            YuckIconView(icon: .arrowRight, size: 15, color: EmeraldPalette.vibrant)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        } else {
                            ForEach(messages) { msg in
                                dialogueBand(msg)
                                    .id(msg.id)
                            }
                        }

                        if isThinking {
                            EditorialBand(background: theme.softBand, verticalPadding: 16) {
                                HStack(spacing: 10) {
                                    ProgressView().tint(EmeraldPalette.vibrant)
                                    Text("Analyzing pantry context & formulation science...")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)
                                }
                            }
                        }
                    }
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            if let addedSwapBanner {
                Text(addedSwapBanner)
                    .font(YuckTypography.proseSmall)
                    .foregroundStyle(EmeraldPalette.vibrant)
                    .padding(.vertical, 6)
            }

            HairlineRule()
            HStack(spacing: 12) {
                TextField("Ask your AI Dietitian or Cosmetic Chemist...", text: $draftMessage)
                    .font(YuckTypography.prose)
                    .padding(.vertical, 12)
                    .submitLabel(.send)
                    .onSubmit {
                        let q = draftMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !q.isEmpty { sendPrompt(q) }
                    }

                Button {
                    let q = draftMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !q.isEmpty { sendPrompt(q) }
                } label: {
                    YuckIconView(icon: .arrowRight, size: 18, color: .white)
                        .frame(width: 40, height: 40)
                        .background(EmeraldPalette.deepForest)
                        .clipShape(Circle())
                }
                .disabled(isThinking || draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background(theme.canvas)
        }
        .background(theme.canvas)
    }

    private func dialogueBand(_ msg: ChatMessageRecord) -> some View {
        let isAssistant = msg.role == "assistant"
        return EditorialBand(background: isAssistant ? theme.softBand : theme.canvas, verticalPadding: 16) {
            HStack(alignment: .top, spacing: 12) {
                Rectangle()
                    .fill(isAssistant ? EmeraldPalette.vibrant : theme.hairline)
                    .frame(width: 3)

                VStack(alignment: .leading, spacing: 6) {
                    Text(isAssistant ? "YUCK DIETITIAN" : "YOU")
                        .editorialEyebrow(isAssistant ? EmeraldPalette.vibrant : theme.subtleInk)

                    Text(msg.content)
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.ink)

                    if isAssistant, let swapName = msg.suggestedSwapName, !swapName.isEmpty {
                        Button {
                            let upg = UpgradeChecklistItem(
                                poorScanId: scans.first?.id ?? UUID(),
                                poorProductName: scans.first?.productName ?? "Pantry Item",
                                poorBrand: scans.first?.brand ?? "",
                                poorScore: min(45, scans.first?.score ?? 40),
                                cleanSwapName: swapName,
                                cleanSwapBrand: msg.suggestedSwapBrand ?? "",
                                cleanSwapScore: msg.suggestedSwapScore ?? 90,
                                swapReason: "Recommended by Yuck AI Dietitian",
                                categoryBucket: "Pantry"
                            )
                            modelContext.insert(upg)
                            try? modelContext.save()
                            addedSwapBanner = "Added \(swapName) to Better-Scans Checklist ✓"
                        } label: {
                            HStack(spacing: 6) {
                                YuckIconView(icon: .checklistSprout, size: 14, color: .white)
                                Text("Add \"\(swapName)\" (\(msg.suggestedSwapScore ?? 90)) to Checklist")
                                    .font(YuckTypography.nunito(13, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(EmeraldPalette.deepForest)
                            .clipShape(Capsule())
                        }
                        .padding(.top, 6)
                    }
                }
            }
            HairlineRule()
                .padding(.top, 12)
        }
    }

    private func sendPrompt(_ text: String) {
        draftMessage = ""
        let priorHistory = messages
        let userMsg = ChatMessageRecord(role: "user", content: text)
        modelContext.insert(userMsg)
        try? modelContext.save()

        isThinking = true
        Task {
            let pending = upgrades.filter { !$0.isCompleted }
            let result = await DeepSeekAnalyzerService.askDietitian(
                userMessage: text,
                history: priorHistory,
                recentScans: scans,
                pendingUpgrades: pending,
                pantryGrade: pantrySummary,
                profile: appState.profile
            )
            let replyRecord = ChatMessageRecord(
                role: "assistant",
                content: result.reply,
                suggestedSwapName: result.swapName,
                suggestedSwapBrand: result.swapBrand,
                suggestedSwapScore: result.swapScore
            )
            modelContext.insert(replyRecord)
            try? modelContext.save()
            isThinking = false
        }
    }
}
