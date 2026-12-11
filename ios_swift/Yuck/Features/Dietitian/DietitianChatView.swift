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
        "What's the worst thing I scanned?",
        "Suggest healthy snack swaps without seed oils",
        "Check my skincare ingredients",
        "How can I boost my pantry score?"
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
            // Clean Specialist Header
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(theme.softBand)
                        .frame(width: 44, height: 44)
                    Image(systemName: "sparkles")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(EmeraldPalette.vibrant)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ask Specialist")
                        .font(YuckTypography.screenTitle)
                        .foregroundStyle(theme.ink)
                    Text("Ask about labels, allergies & clean swaps")
                        .font(YuckTypography.proseSmall)
                        .foregroundStyle(theme.subtleInk)
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if !appState.isPro {
                            YuckCard(padding: 18) {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack(spacing: 8) {
                                        Image(systemName: "lock.fill")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(EmeraldPalette.vibrant)
                                        Text("Yuck! Pro Feature")
                                            .font(YuckTypography.caption)
                                            .foregroundStyle(EmeraldPalette.vibrant)
                                    }
                                    Text("Ask Specialist about any ingredient")
                                        .font(YuckTypography.sectionHeadline)
                                        .foregroundStyle(theme.ink)
                                    Text("Get personalized food & skincare safety answers, allergen checks, and instant clean swaps.")
                                        .font(YuckTypography.proseSmall)
                                        .foregroundStyle(theme.subtleInk)
                                    YuckPrimaryButton(title: "Try 3 Days Free", sfSymbol: "sparkles") {
                                        appState.presentPaywall()
                                    }
                                }
                            }
                        } else if messages.isEmpty {
                            YuckCard(padding: 18) {
                                VStack(alignment: .leading, spacing: 14) {
                                    Text("I know your dietary rules, avoided ingredients, and recent scans (Pantry Grade \(pantrySummary.letterGrade)). Ask me anything!")
                                        .font(YuckTypography.prose)
                                        .foregroundStyle(theme.ink)

                                    YuckDivider()

                                    Text("Quick questions")
                                        .font(YuckTypography.caption)
                                        .foregroundStyle(EmeraldPalette.vibrant)

                                    ForEach(quickPrompts, id: \.self) { q in
                                        Button {
                                            sendPrompt(q)
                                        } label: {
                                            HStack {
                                                Text(q)
                                                    .font(YuckTypography.proseSmall)
                                                    .foregroundStyle(theme.ink)
                                                    .multilineTextAlignment(.leading)
                                                Spacer()
                                                YuckIconView(icon: .arrowRight, size: 13, color: EmeraldPalette.vibrant)
                                            }
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 11)
                                            .background(theme.softBand)
                                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        }
                                        .buttonStyle(TactilePressStyle())
                                    }
                                }
                            }
                        } else {
                            ForEach(messages) { msg in
                                chatBubble(msg)
                                    .id(msg.id)
                            }
                        }

                        if isThinking {
                            HStack(spacing: 10) {
                                TypingDotsWave()
                                Text("Checking ingredients...")
                                    .font(YuckTypography.proseSmall)
                                    .foregroundStyle(theme.subtleInk)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(theme.hairline, lineWidth: 1)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 10)
                }
                .onAppear {
                    if let pending = appState.pendingDietitianPrompt, !pending.isEmpty {
                        appState.pendingDietitianPrompt = nil
                        sendPrompt(pending)
                    }
                }
                .onChange(of: appState.pendingDietitianPrompt) { _, next in
                    if let pending = next, !pending.isEmpty {
                        appState.pendingDietitianPrompt = nil
                        sendPrompt(pending)
                    }
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation(YuckMotion.snappy) { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            if let addedSwapBanner {
                Text(addedSwapBanner)
                    .font(YuckTypography.caption)
                    .foregroundStyle(EmeraldPalette.deepForest)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(EmeraldPalette.mintWhisper.opacity(0.45))
                    .clipShape(Capsule())
                    .padding(.bottom, 4)
            }

            // Floating Capsule Input Composer (Pro)
            if appState.isPro {
                HStack(spacing: 10) {
                    TextField("Ask about a food or skincare label...", text: $draftMessage)
                        .font(YuckTypography.prose)
                        .foregroundStyle(theme.ink)
                        .submitLabel(.send)
                        .onSubmit {
                            let q = draftMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !q.isEmpty { sendPrompt(q) }
                        }

                    Button {
                        let q = draftMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !q.isEmpty { sendPrompt(q) }
                    } label: {
                        YuckIconView(icon: .arrowRight, size: 17, color: .white)
                            .frame(width: 38, height: 38)
                            .background(EmeraldPalette.deepForest)
                            .clipShape(Circle())
                    }
                    .buttonStyle(TactilePressStyle())
                    .disabled(isThinking || draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(.leading, 16)
                .padding(.trailing, 8)
                .frame(height: 50)
                .background(theme.card)
                .clipShape(Capsule())
                .overlay {
                    Capsule().stroke(theme.hairline, lineWidth: 1)
                }
                .shadow(color: theme.cardShadow, radius: 10, y: 4)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            }
        }
        .background(theme.canvas)
    }

    private func chatBubble(_ msg: ChatMessageRecord) -> some View {
        let isAssistant = msg.role == "assistant"
        return HStack {
            if !isAssistant { Spacer(minLength: 42) }

            VStack(alignment: .leading, spacing: 8) {
                Text(msg.content)
                    .font(YuckTypography.prose)
                    .foregroundStyle(isAssistant ? theme.ink : .white)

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
                            swapReason: "Recommended by Yuck AI",
                            categoryBucket: "Pantry"
                        )
                        modelContext.insert(upg)
                        try? modelContext.save()
                        addedSwapBanner = "Saved \(swapName) to Clean Swaps ✓"
                    } label: {
                        HStack(spacing: 6) {
                            YuckIconView(icon: .checklistSprout, size: 13, color: .white)
                            Text("Save \(swapName) · \(msg.suggestedSwapScore ?? 86)/100")
                                .font(YuckTypography.caption)
                                .lineLimit(1)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(EmeraldPalette.deepForest)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(TactilePressStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(isAssistant ? theme.card : EmeraldPalette.deepForest)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                if isAssistant {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(theme.hairline, lineWidth: 1)
                }
            }
            .shadow(color: theme.cardShadow, radius: 6, y: 2)

            if isAssistant { Spacer(minLength: 32) }
        }
    }

    private func sendPrompt(_ text: String) {
        guard appState.isPro else {
            appState.presentPaywall()
            return
        }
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
