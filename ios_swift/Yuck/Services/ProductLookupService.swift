import Foundation

struct LookedUpProduct: Sendable {
    let barcode: String
    let name: String
    let brand: String
    let isCosmetic: Bool
    let facts: ProductFacts?
    let imageURL: String?
}

enum ProductLookupService {
    private static let garbagePatterns = [
        "find isbn", "isbn", "barcode lookup", "barcodelookup", "product lookup",
        "search upc", "search ean", "ean search", "upc lookup", "ean lookup", "gtin lookup",
        "search results", "code not found", "not found", "unknown product", "no results",
        "barcode database", "barcode directory", "upc database", "ean database",
        "go-upc", "upcitemdb", "buy online", "price history", "scan barcode",
        "product search", "lookup barcode", "check barcode", "barcode index",
        "barcode spider", "barcode report", "invalid barcode", "error 404",
        "page not found", "access denied", "just a moment", "cloudflare",
    ]

    private static let cosmeticKeywords: Set<String> = [
        "cream", "creme", "crème", "crema", "lotion", "moisturizer", "moisturiser", "moisturizing",
        "hydrating", "balm", "salve", "ointment", "emulsion", "cleanser", "cleansing", "face wash",
        "body wash", "shower gel", "micellar", "scrub", "exfoliant", "peel", "serum", "essence",
        "ampoule", "toner", "retinol", "niacinamide", "hyaluronic", "salicylic", "glycolic",
        "ceramide", "ceramides", "squalane", "azelaic", "sunscreen", "sunblock", "spf",
        "shampoo", "conditioner", "hair oil", "hair mask", "dry shampoo", "deodorant",
        "antiperspirant", "perfume", "parfum", "toothpaste", "mouthwash", "foundation",
        "concealer", "primer", "mascara", "lipstick", "lip balm", "cosmetic", "skincare",
        "كريم", "مرطب", "سيروم", "غسول", "شامبو", "بلسم", "واقي شمس", "عطر", "مكياج"
    ]

    private static let cosmeticBrands: [String] = [
        "cerave", "la roche-posay", "cetaphil", "the ordinary", "neutrogena", "nivea",
        "eucerin", "bioderma", "aveeno", "olay", "dove", "garnier", "paula's choice",
        "clinique", "kiehl", "cosrx", "laneige", "beauty of joseon", "vichy", "avene",
        "vaseline", "aquaphor", "burt's bees", "maybelline", "l'oreal", "loreal",
        "fenty", "rare beauty", "huda beauty", "pantene", "tresemme", "olaplex",
        "drunk elephant", "skinfix", "tatcha", "caudalie", "sephora"
    ]

    private static let foodKeywords: Set<String> = [
        "chips", "crisps", "snack", "popcorn", "pretzel", "crackers", "cookie", "cookies",
        "biscuit", "chocolate", "candy", "cereal", "granola", "oats", "oatmeal", "juice",
        "soda", "cola", "drink", "beverage", "water", "tea", "coffee", "milk", "cheese",
        "yogurt", "yoghurt", "butter", "bread", "pasta", "noodles", "rice", "sauce",
        "ketchup", "mayo", "soup", "beef", "chicken", "pizza", "ice cream",
        "شيبس", "بسكويت", "شوكولاتة", "عصير", "حليب", "جبن", "زبادي", "خبز"
    ]

    static func cleanProductName(_ rawName: String, barcode: String = "") -> String {
        var cleaned = rawName
            .replacingOccurrences(of: #"<[^>]*>"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if !barcode.isEmpty {
            cleaned = cleaned.replacingOccurrences(of: barcode, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        cleaned = cleaned
            .replacingOccurrences(
                of: #"\s*[\|\-–—:]\s*(Barcode Lookup|Go-UPC|UPCitemdb|Open Food Facts|Open Beauty Facts|EAN-Search).*$"#,
                with: "",
                options: [.regularExpression, .caseInsensitive]
            )
            .replacingOccurrences(of: #"^(UPC|EAN|GTIN|Barcode)\s*[:#\-]?\s*"#, with: "", options: [.regularExpression, .caseInsensitive])
            .trimmingCharacters(in: CharacterSet(charactersIn: "|-–—:;, "))
        return cleaned
    }

    static func isValidProductName(_ rawName: String?, barcode: String = "") -> Bool {
        guard let rawName else { return false }
        let cleaned = cleanProductName(rawName, barcode: barcode)
        guard cleaned.count >= 3 && cleaned.count <= 180 else { return false }

        let lower = cleaned.lowercased()
        let genericRejects: Set<String> = ["unknown", "null", "n/a", "none", "product", "item", "cosmetic", "makeup", "skincare"]
        if genericRejects.contains(lower) { return false }

        let noSpaces = cleaned.replacingOccurrences(of: " ", with: "")
        if noSpaces.allSatisfy(\.isNumber) { return false }
        if !barcode.isEmpty && cleaned == barcode.trimmingCharacters(in: .whitespacesAndNewlines) { return false }

        if garbagePatterns.contains(where: { lower.contains($0) }) { return false }
        let alphaCount = cleaned.filter(\.isLetter).count
        return alphaCount >= 2
    }

    static func isLikelyCosmetic(_ rawName: String?) -> Bool {
        guard let rawName else { return false }
        let lower = rawName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !lower.isEmpty else { return false }

        if cosmeticBrands.contains(where: { lower.contains($0) }) { return true }

        let tokens = lower.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        if tokens.contains(where: { cosmeticKeywords.contains($0) }) { return true }

        for phrase in cosmeticKeywords where phrase.contains(" ") {
            if lower.contains(phrase) { return true }
        }
        return false
    }

    static func isLikelyFood(_ rawName: String?) -> Bool {
        guard let rawName, !isLikelyCosmetic(rawName) else { return false }
        let lower = rawName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !lower.isEmpty else { return false }
        let tokens = lower.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        return tokens.contains(where: { foodKeywords.contains($0) })
    }

    static func lookupBarcode(_ barcode: String) async -> LookedUpProduct? {
        let clean = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }

        // Check Food Facts then Beauty Facts then Products Facts
        if let food = await fetchOpenFacts(baseURL: "https://world.openfoodfacts.org/api/v2/product", barcode: clean, defaultCosmetic: false) {
            return food
        }
        if let beauty = await fetchOpenFacts(baseURL: "https://world.openbeautyfacts.org/api/v2/product", barcode: clean, defaultCosmetic: true) {
            return beauty
        }
        if let prod = await fetchOpenFacts(baseURL: "https://world.openproductsfacts.org/api/v2/product", barcode: clean, defaultCosmetic: true) {
            return prod
        }
        return nil
    }

    private static func fetchOpenFacts(baseURL: String, barcode: String, defaultCosmetic: Bool) async -> LookedUpProduct? {
        guard let url = URL(string: "\(baseURL)/\(barcode).json") else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        req.setValue("YuckApp-iOS/4.0 (zyad199911@gmail.com)", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  (root["status"] as? Int) == 1,
                  let product = root["product"] as? [String: Any] else {
                return nil
            }

            let rawName = (product["product_name_en"] as? String)
                ?? (product["product_name"] as? String)
                ?? ""
            let brand = ((product["brands"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard isValidProductName(rawName, barcode: barcode) else { return nil }
            let cleanName = cleanProductName(rawName, barcode: barcode)

            let ingredientsText = ((product["ingredients_text_en"] as? String)
                ?? (product["ingredients_text"] as? String)
                ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            let resolvedCosmetic = isLikelyCosmetic(cleanName) || (defaultCosmetic && !isLikelyFood(cleanName))
            let nova = (product["nova_group"] as? NSNumber)?.intValue
            let nutriments = product["nutriments"] as? [String: Any]

            let nutrition = nutriments.map { n in
                NutritionPer100(
                    kcal: doubleVal(n["energy-kcal_100g"]),
                    carbsG: doubleVal(n["carbohydrates_100g"]),
                    sugarG: doubleVal(n["sugars_100g"]),
                    fatG: doubleVal(n["fat_100g"]),
                    satFatG: doubleVal(n["saturated-fat_100g"]),
                    saltG: doubleVal(n["salt_100g"]) ?? doubleVal(n["sodium_100g"]).map { $0 * 2.5 },
                    fiberG: doubleVal(n["fiber_100g"]),
                    proteinG: doubleVal(n["proteins_100g"])
                )
            }

            let additives = resolvedCosmetic ? [] : AdditiveDatabase.extractAdditives(from: ingredientsText)
            let cosmeticIngredients = resolvedCosmetic ? CosmeticDatabase.extractIngredients(from: ingredientsText) : []
            let labelsTags = (product["labels_tags"] as? [String]) ?? []
            let isOrganic = labelsTags.contains { $0.contains("organic") || $0.contains("bio") }

            let nameLower = cleanName.lowercased()
            let category: ProductCategory
            if resolvedCosmetic {
                category = .cosmetic
            } else if ["cola", "soda", "juice", "drink", "water", "tea", "coffee"].contains(where: { nameLower.contains($0) }) {
                category = .beverage
            } else {
                category = .food
            }

            let isIncomplete = ingredientsText.isEmpty && (nutrition?.sugarG == nil && nutrition?.kcal == nil)

            let resolvedImageURL = (product["image_front_url"] as? String)
                ?? (product["image_front_small_url"] as? String)
                ?? (product["image_url"] as? String)

            let facts = ProductFacts(
                barcode: barcode,
                name: cleanName,
                brand: brand,
                category: category,
                nutrition: nutrition,
                servingSizeG: doubleVal(product["serving_quantity"]),
                ingredientsText: ingredientsText,
                additives: additives,
                cosmeticIngredients: cosmeticIngredients,
                novaGroup: nova,
                isOrganic: isOrganic,
                isDataIncomplete: isIncomplete,
                imageURL: resolvedImageURL,
                sources: ["database": .database]
            )

            return LookedUpProduct(
                barcode: barcode,
                name: cleanName,
                brand: brand,
                isCosmetic: resolvedCosmetic,
                facts: facts,
                imageURL: resolvedImageURL
            )
        } catch {
            return nil
        }
    }

    private static func doubleVal(_ raw: Any?) -> Double? {
        if let n = raw as? NSNumber { return n.doubleValue }
        if let s = raw as? String { return Double(s) }
        return nil
    }
}
