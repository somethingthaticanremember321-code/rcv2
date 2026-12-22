import Foundation

/// Full-Quality DeepSeek Analyzer & AI Dietitian (ZERO cost-cutting).
/// Enriches deterministic ScoringEngine verdicts with rich functional nutritionist /
/// cosmetic chemist analysis, witty personalized roasts, and live pantry-aware coaching.
enum DeepSeekAnalyzerService {
    static func languageName(for code: String) -> String {
        switch code {
        case "ar": return "Arabic"
        case "es": return "Spanish"
        case "tr": return "Turkish"
        default:   return "English"
        }
    }

    static func analyzeProduct(
        barcode: String = "",
        productName: String,
        brand: String = "",
        existingFacts: ProductFacts? = nil,
        ocrIngredients: String? = nil,
        profile: UserProfile
    ) async -> (facts: ProductFacts, verdict: ProductVerdict) {
        let verifiedIngredients: String
        if let ocr = ocrIngredients?.trimmingCharacters(in: .whitespacesAndNewlines), !ocr.isEmpty {
            verifiedIngredients = ocr
        } else if let ing = existingFacts?.ingredientsText, !ing.isEmpty {
            verifiedIngredients = ing
        } else {
            verifiedIngredients = ""
        }

        let prompt = buildAnalysisPrompt(
            productName: productName,
            brand: brand,
            verifiedIngredients: verifiedIngredients,
            profile: profile
        )

        let rawContent = await SupabaseAIGateway.shared.complete(
            kind: "analyze",
            messages: [
                ["role": "system", "content": "You are a helpful elite nutritionist and cosmetic chemist. Output ONLY raw valid JSON matching the exact schema requested. No markdown fences."],
                ["role": "user", "content": prompt]
            ],
            timeout: 24
        )

        var resolvedFacts = existingFacts ?? ProductFacts(
            barcode: barcode.isEmpty ? nil : barcode,
            name: productName,
            brand: brand,
            category: ProductLookupService.isLikelyCosmetic(productName) ? .cosmetic : .food,
            ingredientsText: verifiedIngredients,
            additives: AdditiveDatabase.extractAdditives(from: verifiedIngredients),
            cosmeticIngredients: ProductLookupService.isLikelyCosmetic(productName) ? CosmeticDatabase.extractIngredients(from: verifiedIngredients) : [],
            isDataIncomplete: verifiedIngredients.isEmpty,
            imageURL: existingFacts?.imageURL,
            sources: verifiedIngredients.isEmpty ? ["ai": .aiEstimate] : ["label": .label]
        )
        if resolvedFacts.imageURL == nil, let existingImg = existingFacts?.imageURL {
            resolvedFacts.imageURL = existingImg
        }

        var aiOverview = ""
        var aiRoast: String? = nil
        var aiTakeaways: [String] = []
        var aiAlternatives: [Alternative] = []
        var aiEstimated = false

        if let parsed = extractJSON(from: rawContent) {
            if let pType = parsed["product_type"] as? String {
                if pType == "cosmetic" { resolvedFacts.category = .cosmetic }
                else if pType == "beverage" { resolvedFacts.category = .beverage }
                else if pType == "food" { resolvedFacts.category = .food }
            }
            if resolvedFacts.brand.isEmpty, let b = parsed["brand"] as? String, !b.isEmpty {
                resolvedFacts.brand = b
            }

            if resolvedFacts.nutrition == nil, let nut = parsed["nutrition_per_100"] as? [String: Any] {
                resolvedFacts.nutrition = NutritionPer100(
                    kcal: num(nut["kcal"]),
                    carbsG: num(nut["carbs_g"]),
                    sugarG: num(nut["sugar_g"]),
                    fatG: num(nut["fat_g"]),
                    satFatG: num(nut["sat_fat_g"]),
                    saltG: num(nut["salt_g"]),
                    fiberG: num(nut["fiber_g"]),
                    proteinG: num(nut["protein_g"])
                )
                resolvedFacts.isDataIncomplete = false
            }

            if resolvedFacts.novaGroup == nil, let nova = parsed["nova_group"] as? NSNumber {
                resolvedFacts.novaGroup = nova.intValue
            }

            if resolvedFacts.additives.isEmpty, let rawAdds = parsed["additives"] as? [[String: Any]] {
                resolvedFacts.additives = rawAdds.compactMap { item in
                    let code = (item["code"] as? String) ?? ""
                    let name = (item["name"] as? String) ?? ""
                    guard !code.isEmpty || !name.isEmpty else { return nil }
                    let risk = AdditiveDatabase.evaluate("\(code) \(name)")
                    return AdditiveFact(code: code, name: name.isEmpty ? code : name, risk: risk, explanation: AdditiveDatabase.getMetadata(for: "\(code) \(name)")?.concern)
                }
            }

            if resolvedFacts.cosmeticIngredients.isEmpty,
               resolvedFacts.category == .cosmetic,
               let rawCos = parsed["cosmetic_ingredients"] as? [[String: Any]] {
                resolvedFacts.cosmeticIngredients = rawCos.compactMap { item in
                    guard let name = item["name"] as? String, !name.isEmpty else { return nil }
                    return CosmeticDatabase.evaluateIngredient(name)
                }
            }

            aiOverview = (parsed["overview"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            aiRoast = (parsed["roast"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            aiTakeaways = ((parsed["key_takeaways"] as? [String]) ?? []).prefix(3).map { $0 }
            aiEstimated = (parsed["nutrition_is_estimate"] as? Bool) ?? false

            if let rawAlts = parsed["alternatives"] as? [[String: Any]] {
                aiAlternatives = rawAlts.compactMap { item in
                    let name = (item["name"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    let brand = (item["brand"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    let reason = (item["reason"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty, !name.lowercased().contains("alternative name") else { return nil }
                    return Alternative(name: name, brand: brand, score: (item["score"] as? NSNumber)?.intValue ?? 88, verdict: .excellent, reason: reason)
                }
            }
        }

        var verdict = ScoringEngine.scoreProduct(resolvedFacts, profile: profile)
        if !aiOverview.isEmpty { verdict.overview = aiOverview }
        if let aiRoast, !aiRoast.isEmpty { verdict.roast = aiRoast }
        if !aiTakeaways.isEmpty { verdict.keyTakeaways = aiTakeaways }
        if !aiAlternatives.isEmpty { verdict.alternatives = aiAlternatives }
        if aiEstimated { verdict.hasEstimates = true }

        verdict = ScoreReconciler.reconcile(verdict: verdict, facts: resolvedFacts)
        return (resolvedFacts, verdict)
    }

    static func askDietitian(
        userMessage: String,
        history: [ChatMessageRecord],
        recentScans: [ScanRecord],
        pendingUpgrades: [UpgradeChecklistItem],
        pantryGrade: PantryGradeSummary,
        profile: UserProfile
    ) async -> (reply: String, swapName: String?, swapBrand: String?, swapScore: Int?) {
        let lang = languageName(for: profile.languageCode)
        let recentSummary = recentScans.prefix(8).map {
            "- \($0.productName) (\($0.brand)) | Category: \($0.categoryBucket) | Score: \($0.score)/100"
        }.joined(separator: "\n")

        let pendingSummary = pendingUpgrades.prefix(5).map {
            "- Replace \($0.poorProductName) (\($0.poorScore)) -> \($0.cleanSwapName) by \($0.cleanSwapBrand) (\($0.cleanSwapScore))"
        }.joined(separator: "\n")

        let systemPrompt = """
        You are Yuck! AI Dietitian & Cosmetic Chemist — a warm, incisive, science-first functional health specialist.
        Reply in \(lang). Never give generic fluff; cite real ingredients, real thresholds, and concrete healthier swaps.
        Keep answers concise (90-170 words) with clear bullet rhythm.

        USER PROFILE:
        - Daily Living & Work: \(profile.dailyRoutine.rawValue) (\(profile.dailyRoutine.plainSubtitle))
        - Shopping Habit: \(profile.shoppingCadence.rawValue)
        - Lifestyle Focus: \(profile.livingFocus.isEmpty ? "Balanced clean living" : profile.livingFocus.joined(separator: ", "))
        - Goals: \(profile.primaryGoalString)
        - Diet: \(profile.diet.rawValue)
        - Skin Type: \(profile.skinProfile.rawValue)
        - Active Toxin Shields: \(profile.activeShields.map(\.rawValue).joined(separator: ", "))
        - Personal Blacklist: \(profile.personalBlacklist.joined(separator: ", "))
        - Current Pantry Grade: \(pantryGrade.letterGrade) (\(pantryGrade.averageScore)/100 avg, \(pantryGrade.completedUpgrades) upgrades done)

        RECENT SCANS:
        \(recentSummary.isEmpty ? "None yet" : recentSummary)

        PENDING BETTER-SCANS UPGRADES:
        \(pendingSummary.isEmpty ? "None yet" : pendingSummary)

        If you recommend a specific real clean commercial replacement product, include at the very end on its own line:
        [SWAP: Product Name | Brand | 90]
        """

        var messages: [[String: String]] = [["role": "system", "content": systemPrompt]]
        for item in history.suffix(6) {
            messages.append(["role": item.role, "content": item.content])
        }
        messages.append(["role": "user", "content": userMessage])

        let rawReply = await SupabaseAIGateway.shared.complete(kind: "chat", messages: messages, timeout: 24)
        let fallback = "Focus first on swapping any item below 50 with a single-ingredient or avocado-oil alternative from your Better-Scans Checklist. Removing seed oils and synthetic dyes makes the fastest dent in your Pantry Grade."
        let text = rawReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : rawReply.trimmingCharacters(in: .whitespacesAndNewlines)

        // Extract optional [SWAP: Name | Brand | Score] tag
        var cleanText = text
        var swapName: String? = nil
        var swapBrand: String? = nil
        var swapScore: Int? = nil

        if let range = text.range(of: #"\[SWAP:\s*([^\|\]]+)\|\s*([^\|\]]+)\|\s*(\d+)\]"#, options: .regularExpression) {
            let tag = String(text[range])
            let inner = tag.replacingOccurrences(of: "[SWAP:", with: "").replacingOccurrences(of: "]", with: "")
            let parts = inner.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            if parts.count >= 3 {
                swapName = parts[0]
                swapBrand = parts[1]
                swapScore = Int(parts[2])
            }
            cleanText = text.replacingCharacters(in: range, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }

        return (cleanText, swapName, swapBrand, swapScore)
    }

    static func findCleanSwaps(
        for query: String,
        isCosmetic: Bool,
        profile: UserProfile
    ) async -> [Alternative] {
        let lang = languageName(for: profile.languageCode)
        let prompt = """
        You are an independent ingredient safety & clean-product expert.
        The user wants healthier, cleaner alternatives to: "\(query)"
        Category hint: \(isCosmetic ? "Cosmetic / Skincare / Personal Care" : "Food or Beverage")
        User preferences:
        - Daily Living: \(profile.dailyRoutine.rawValue) · \(profile.shoppingCadence.rawValue)
        - Lifestyle Focus: \(profile.livingFocus.isEmpty ? "General" : profile.livingFocus.joined(separator: ", "))
        - Goals: \(profile.primaryGoalString)
        - Diet: \(profile.diet.rawValue)
        - Skin profile: \(profile.skinProfile.rawValue)
        - Avoid list: \(profile.personalBlacklist.joined(separator: ", "))

        Suggest 3 REAL, commercially available clean alternatives (never invent brands).
        Write concise reasons in \(lang).
        Output RAW JSON ONLY:
        {
          "swaps": [
            {
              "name": "Real Product Name",
              "brand": "Real Brand Name",
              "score": 92,
              "reason": "Clean short reason why it wins",
              "highlights": ["Fragrance-free", "Seed-oil free"]
            }
          ]
        }
        """

        let raw = await SupabaseAIGateway.shared.complete(
            kind: "swaps",
            messages: [
                ["role": "system", "content": "Output raw valid JSON only. No markdown fences."],
                ["role": "user", "content": prompt]
            ],
            timeout: 20
        )

        if let parsed = extractJSON(from: raw), let items = parsed["swaps"] as? [[String: Any]] {
            let results: [Alternative] = items.compactMap { item in
                let name = (item["name"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let brand = (item["brand"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let reason = (item["reason"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let score = (item["score"] as? NSNumber)?.intValue ?? 88
                let highlights = (item["highlights"] as? [String]) ?? []
                guard !name.isEmpty else { return nil }
                return Alternative(
                    name: name,
                    brand: brand,
                    score: max(75, min(99, score)),
                    verdict: score >= 75 ? .excellent : .good,
                    reason: reason,
                    cleanHighlights: highlights
                )
            }
            if !results.isEmpty { return results }
        }

        return VerifiedSwapsDatabase
            .findSwaps(for: query, isCosmetic: isCosmetic)
            .map { $0.toAlternative() }
    }

    private static func buildAnalysisPrompt(
        productName: String,
        brand: String,
        verifiedIngredients: String,
        profile: UserProfile
    ) -> String {
        let lang = languageName(for: profile.languageCode)
        let capped = verifiedIngredients.count > 3000 ? String(verifiedIngredients.prefix(3000)) + "..." : verifiedIngredients
        return """
        You are an elite product safety, functional nutrition, and cosmetic chemistry expert.
        TARGET PRODUCT: "\(productName)"
        BRAND: "\(brand)"
        USER HEALTH GOALS: "\(profile.primaryGoalString)"
        USER DAILY LIVING: "\(profile.dailyRoutine.rawValue) · \(profile.shoppingCadence.rawValue)"
        USER LIFESTYLE FOCUS: "\(profile.livingFocus.isEmpty ? "General clean living" : profile.livingFocus.joined(separator: ", "))"
        USER DIET: "\(profile.diet.rawValue)"
        USER SKIN PROFILE: "\(profile.skinProfile.rawValue)"
        ACTIVE TOXIN SHIELDS: "\(profile.activeShields.map(\.rawValue).joined(separator: ", "))"
        PERSONAL BLACKLIST TRIGGERS: "\(profile.personalBlacklist.joined(separator: ", "))"
        \(capped.isEmpty ? "NO VERIFIED INGREDIENTS PROVIDED. Use your accurate formulation knowledge." : "VERIFIED INGREDIENTS:\n\(capped)")

        RULES:
        1. Classify "product_type" as "cosmetic" (skin/hair/body/makeup), "beverage", or "food".
        2. Analyze ONLY "\(productName)" inside "overview" and "roast". Never compare brand names inside prose — put cleaner swaps ONLY inside "alternatives".
        3. Write "overview" in \(lang) as one authoritative 100-150 word functional analysis reviewing macros/INCI, NOVA processing, seed oils, additives, and alignment with the user's goals & skin type.
        4. Write "roast" as ONE sharp witty sentence (<=20 words) in persona: \(profile.aiPersonality.rawValue).
        5. Provide 2-3 crisp "key_takeaways" (<=10 words each) in \(lang).
        6. Provide 2 real commercially available cleaner "alternatives" (never invent brands/products) with scores 82-98.
        7. If USER DIET is "Halal", name any pork, gelatin, carmine, E471 or alcohol in the overview and say what to check. Never state that a product is halal or certified.
        8. Output RAW JSON ONLY:
        {
          "product_type": "food",
          "brand": "\(brand)",
          "nutrition_per_100": {"kcal": 250, "carbs_g": 30.0, "sugar_g": 12.0, "fat_g": 10.0, "sat_fat_g": 3.0, "salt_g": 0.5, "fiber_g": 2.0, "protein_g": 5.0},
          "nutrition_is_estimate": \(capped.isEmpty ? "true" : "false"),
          "serving_size_g": 40,
          "nova_group": 3,
          "additives": [{"code": "E330", "name": "Citric acid"}],
          "cosmetic_ingredients": [{"name": "Glycerin", "concerns": ["helper"], "risk": "none"}],
          "overview": "...",
          "roast": "...",
          "key_takeaways": ["..."],
          "alternatives": [{"name": "Real Clean Alternative", "brand": "Real Brand", "score": 90, "reason": "Why it wins"}]
        }
        """
    }

    private static func extractJSON(from text: String) -> [String: Any]? {
        guard !text.isEmpty else { return nil }
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```") {
            cleaned = cleaned
                .replacingOccurrences(of: #"^```[a-zA-Z]*\n?"#, with: "", options: .regularExpression)
                .replacingOccurrences(of: #"\n?```$"#, with: "", options: .regularExpression)
        }
        if let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}") {
            let slice = String(cleaned[start...end])
            if let data = slice.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                return json
            }
        }
        return nil
    }

    private static func num(_ raw: Any?) -> Double? {
        if let n = raw as? NSNumber { return n.doubleValue }
        if let s = raw as? String { return Double(s) }
        return nil
    }
}
