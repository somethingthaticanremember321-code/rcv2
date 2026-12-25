import Foundation

struct AdditiveMetadata: Sendable, Equatable {
    let purpose: String
    let concern: String
    let regulatoryStatus: String
}

enum AdditiveDatabase {
    static let riskMap: [String: RiskLevel] = [
        // HIGH RISK
        "e249": .high, "e250": .high, "e251": .high, "e252": .high,
        "e320": .high, "e321": .high, "e171": .high,
        "e102": .high, "e110": .high, "e129": .high, "e123": .high, "e127": .high,
        "e924a": .high, "e927a": .high,
        // MODERATE RISK
        "e407": .moderate, "e407a": .moderate, "e433": .moderate, "e466": .moderate,
        "e211": .moderate, "e212": .moderate, "e220": .moderate, "e221": .moderate,
        "e222": .moderate, "e223": .moderate, "e224": .moderate,
        "e951": .moderate, "e950": .moderate, "e952": .moderate, "e954": .moderate, "e955": .moderate,
        "e621": .moderate, "e133": .moderate, "e132": .moderate, "e150c": .moderate, "e150d": .moderate,
        // LIMITED RISK
        "e322": .limited, "e412": .limited, "e415": .limited, "e410": .limited,
        "e440": .limited, "e471": .limited, "e476": .limited,
        "e330": .limited, "e270": .limited, "e296": .limited, "e300": .limited,
        "e306": .limited, "e500": .limited, "e503": .limited, "e200": .limited,
        "e202": .limited, "e160a": .limited, "e162": .limited, "e140": .limited,
    ]

    static let nameMap: [String: String] = [
        "e120": "Carmine (cochineal)",
        "e250": "Sodium nitrite", "e251": "Sodium nitrate", "e252": "Potassium nitrate",
        "e320": "BHA", "e321": "BHT", "e171": "Titanium dioxide",
        "e102": "Yellow 5 (Tartrazine)", "e110": "Yellow 6 (Sunset Yellow)", "e129": "Red 40 (Allura Red)",
        "e407": "Carrageenan", "e433": "Polysorbate 80", "e466": "Carboxymethylcellulose",
        "e211": "Sodium benzoate", "e223": "Sodium metabisulphite",
        "e951": "Aspartame", "e950": "Acesulfame K", "e954": "Saccharin", "e955": "Sucralose",
        "e621": "Monosodium glutamate", "e476": "Polyglycerol polyricinoleate",
        "e322": "Lecithin", "e330": "Citric acid", "e415": "Xanthan gum",
        "e471": "Mono- and diglycerides of fatty acids",
    ]

    static let metadataMap: [String: AdditiveMetadata] = [
        "e120": AdditiveMetadata(purpose: "Red color made from insects", concern: "Can cause allergic reactions in some people. Not suitable for vegans.", regulatoryStatus: "EU Permitted"),
        "e171": AdditiveMetadata(purpose: "Synthetic white colorant", concern: "May accumulate in tissues and damage DNA (banned as food additive in the EU).", regulatoryStatus: "EU Banned"),
        "e250": AdditiveMetadata(purpose: "Cured meat preservative & color fixer", concern: "May form carcinogenic nitrosamines during digestion or high-heat cooking.", regulatoryStatus: "EU Restricted"),
        "e251": AdditiveMetadata(purpose: "Cured meat preservative", concern: "Converts to nitrite in the body; high intake linked to colorectal concerns.", regulatoryStatus: "EU Restricted"),
        "e252": AdditiveMetadata(purpose: "Preservative", concern: "May convert to nitrites and nitrosamines.", regulatoryStatus: "EU Restricted"),
        "e320": AdditiveMetadata(purpose: "Synthetic antioxidant", concern: "Suspected endocrine disruptor and possible carcinogen (IARC Group 2B).", regulatoryStatus: "Restricted"),
        "e321": AdditiveMetadata(purpose: "Synthetic antioxidant", concern: "Suspected endocrine disruptor and liver/thyroid stress concern.", regulatoryStatus: "Restricted"),
        "e102": AdditiveMetadata(purpose: "Synthetic azo food dye (Yellow 5)", concern: "Linked to hyperactivity in children and hypersensitivity reactions.", regulatoryStatus: "EU Warning Label Required"),
        "e110": AdditiveMetadata(purpose: "Synthetic azo dye (Yellow 6)", concern: "Linked to attention/hyperactivity sensitivity and allergic reactions.", regulatoryStatus: "EU Warning Label Required"),
        "e129": AdditiveMetadata(purpose: "Synthetic petroleum dye (Red 40)", concern: "Linked to neurobehavioral sensitivity in sensitive individuals.", regulatoryStatus: "EU Warning Label Required"),
        "e407": AdditiveMetadata(purpose: "Seaweed thickener", concern: "May trigger intestinal inflammation and disrupt gut barrier integrity.", regulatoryStatus: "Permitted (Watchlist)"),
        "e433": AdditiveMetadata(purpose: "Synthetic emulsifier", concern: "Linked in animal models to microbiome thinning and gut inflammation.", regulatoryStatus: "Permitted (Watchlist)"),
        "e466": AdditiveMetadata(purpose: "Cellulose gum thickener", concern: "Clinical trials show potential gut microbiome diversity reduction.", regulatoryStatus: "Permitted (Watchlist)"),
        "e951": AdditiveMetadata(purpose: "Artificial sweetener", concern: "Classified 'possibly carcinogenic to humans' (IARC 2B); controversial metabolic effects.", regulatoryStatus: "Restricted / ADI"),
        "e955": AdditiveMetadata(purpose: "Chlorinated artificial sweetener", concern: "May alter gut microbiota balance and glucose response when heated.", regulatoryStatus: "Permitted"),
        "e211": AdditiveMetadata(purpose: "Synthetic preservative", concern: "Can react with Vitamin C to form benzene; possible hyperactivity link.", regulatoryStatus: "Restricted"),
        "e322": AdditiveMetadata(purpose: "Natural/soy emulsifier", concern: "Generally safe; check source if avoiding soy or seed oils.", regulatoryStatus: "EU Permitted"),
        "e330": AdditiveMetadata(purpose: "Acidity regulator", concern: "Low risk; manufactured fermentation acid gentle on most diets.", regulatoryStatus: "EU Permitted"),
    ]

    static func getMetadata(for rawCodeOrName: String) -> AdditiveMetadata? {
        let clean = alphanumericLower(rawCodeOrName)
        if let meta = metadataMap[clean] { return meta }
        let lower = rawCodeOrName.lowercased()
        for (code, name) in nameMap where lower.contains(name.lowercased()) {
            if let meta = metadataMap[code] { return meta }
        }
        return nil
    }

    static func riskForCode(_ rawCode: String) -> RiskLevel {
        riskMap[alphanumericLower(rawCode)] ?? .limited
    }

    static func nameForCode(_ rawCode: String) -> String {
        nameMap[alphanumericLower(rawCode)] ?? rawCode.uppercased()
    }

    static func evaluate(_ text: String) -> RiskLevel {
        let lower = text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if lower.isEmpty { return .none }

        if lower.range(of: #"^e\d+"#, options: .regularExpression) != nil {
            return riskForCode(lower)
        }
        for (code, risk) in riskMap where lower.contains(code) {
            return risk
        }
        for (code, name) in nameMap where lower.contains(name.lowercased()) {
            return riskForCode(code)
        }
        let highKeywords = ["nitrite", "nitrate", "bha", "bht", "titanium dioxide", "red 40", "yellow 5", "yellow 6", "allura red", "potassium bromate"]
        if highKeywords.contains(where: { lower.contains($0) }) { return .high }

        let modKeywords = ["benzoate", "aspartame", "acesulfame", "sucralose", "saccharin", "glutamate", "msg", "polysorbate", "carrageenan", "carboxymethyl"]
        if modKeywords.contains(where: { lower.contains($0) }) { return .moderate }

        let limKeywords = ["lecithin", "citric acid", "xanthan", "guar gum", "pectin", "sorbate"]
        if limKeywords.contains(where: { lower.contains($0) }) { return .limited }

        return .none
    }

    static func extractAdditives(from ingredientsText: String?) -> [AdditiveFact] {
        guard let raw = ingredientsText?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return []
        }

        var results: [AdditiveFact] = []
        var seenCodes: Set<String> = []
        var seenNames: Set<String> = []

        for code in eCodes(in: raw) where seenCodes.insert(code).inserted {
            let risk = riskForCode(code)
            let name = nameForCode(code)
            let explanation = getMetadata(for: code)?.concern
            results.append(AdditiveFact(code: code, name: name, risk: risk, explanation: explanation))
        }

        let parts = raw.components(separatedBy: CharacterSet(charactersIn: ",;•()[]\n"))
        for rawPart in parts {
            let part = rawPart.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !part.isEmpty else { continue }
            // Already listed by its E-code, so "emulsifier E471" must not count a second time.
            guard !eCodes(in: part).contains(where: seenCodes.contains) else { continue }
            let risk = evaluate(part)
            guard risk != .none else { continue }
            let lower = part.lowercased()
            if seenNames.insert(lower).inserted {
                let alreadyByCode = results.contains {
                    $0.name.lowercased().contains(lower) || lower.contains($0.name.lowercased())
                }
                if !alreadyByCode {
                    let explanation = getMetadata(for: part)?.concern
                    results.append(AdditiveFact(code: "", name: part, risk: risk, explanation: explanation))
                }
            }
        }
        return results
    }

    /// E-codes in the order they appear, written as "E330" whether the label says E330, E 330 or e-330.
    private static func eCodes(in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: #"\b[eE][\s\-]*(?:[1-9]\d{2,3}[a-zA-Z]?)\b"#) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text)).compactMap { match in
            guard let range = Range(match.range, in: text) else { return nil }
            let digits = text[range].filter { $0.isLetter || $0.isNumber }.dropFirst().uppercased()
            return "E\(digits)"
        }
    }

    private static func alphanumericLower(_ input: String) -> String {
        input.lowercased().filter { $0.isLetter || $0.isNumber }
    }
}
