import Foundation

struct LookedUpProduct: Codable, Sendable {
    let barcode: String
    let name: String
    let brand: String
    let isCosmetic: Bool
    let facts: ProductFacts?
    let imageURL: String?
}

struct ProductSearchSuggestion: Identifiable, Sendable {
    let id: String
    let barcode: String
    let name: String
    let brand: String
    let isCosmetic: Bool
    let imageURL: String?
}

enum ProductLookupService {
    private static let lookupSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 3.5
        config.timeoutIntervalForResource = 6.0
        config.waitsForConnectivity = false
        return URLSession(configuration: config)
    }()

    private static func dataWithRetry(for request: URLRequest) async throws -> (Data, URLResponse) {
        var req = request
        req.timeoutInterval = 3.5
        for attempt in 0..<2 {
            do {
                let (data, response) = try await lookupSession.data(for: req)
                if let http = response as? HTTPURLResponse, http.statusCode >= 500, attempt == 0 {
                    try? await Task.sleep(for: .milliseconds(250))
                    continue
                }
                return (data, response)
            } catch {
                if attempt == 0, !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(250))
                    continue
                }
                throw error
            }
        }
        return try await lookupSession.data(for: req)
    }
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
        "hydrating", "hydration", "hydratant", "balm", "salve", "ointment", "emulsion",
        "cleanser", "cleansing", "face wash", "body wash", "shower gel", "micellar",
        "makeup remover", "scrub", "exfoliant", "peel", "serum", "essence",
        "ampoule", "toner", "retinol", "retinoid", "tretinoin", "niacinamide", "hyaluronic",
        "salicylic", "glycolic", "ceramide", "ceramides", "squalane", "azelaic",
        "sunscreen", "sunblock", "spf", "shampoo", "conditioner", "hair oil", "hair mask",
        "hair serum", "dry shampoo", "deodorant", "antiperspirant", "perfume", "parfum",
        "cologne", "fragrance", "toothpaste", "mouthwash", "foundation", "concealer",
        "primer", "mascara", "eyeliner", "lipstick", "lip gloss", "lip balm", "chapstick",
        "cosmetic", "cosmetics", "skincare",
        "كريم", "مرطب", "سيروم", "غسول", "شامبو", "بلسم", "واقي شمس", "عطر", "مكياج"
    ]

    private static let cosmeticBrands: [String] = [
        "cerave", "la roche-posay", "la roche posay", "cetaphil", "the ordinary", "neutrogena", "nivea",
        "eucerin", "bioderma", "aveeno", "olay", "dove", "garnier", "paula's choice",
        "clinique", "estee lauder", "kiehl", "cosrx", "laneige", "beauty of joseon", "shiseido", "vichy", "avene",
        "vaseline", "aquaphor", "burt's bees", "maybelline", "l'oreal", "loreal", "nyx",
        "fenty", "rare beauty", "charlotte tilbury", "huda beauty", "head & shoulders",
        "pantene", "tresemme", "ogx", "moroccanoil", "kerastase", "olaplex", "glow recipe",
        "drunk elephant", "sunday riley", "skinfix", "tatcha", "caudalie", "sephora",
        "the inkey list", "innisfree", "anua", "skin1004", "supergoop", "glossier"
    ]

    private static let foodKeywords: Set<String> = [
        "chips", "crisps", "snack", "snacks", "popcorn", "pretzel", "crackers", "cookie", "cookies",
        "biscuit", "chocolate", "candy", "cereal", "granola", "oats", "oatmeal", "juice",
        "soda", "cola", "drink", "beverage", "water", "tea", "coffee", "milk", "cheese",
        "yogurt", "yoghurt", "butter", "bread", "pasta", "noodles", "rice", "sauce",
        "ketchup", "mayo", "mayonnaise", "soup", "beef", "chicken", "pizza", "ice cream",
        "شيبس", "بسكويت", "شوكولاتة", "عصير", "حليب", "جبن", "زبادي", "خبز"
    ]

    static func cleanProductName(_ rawName: String, barcode: String = "") -> String {
        var cleaned = rawName
            .replacingOccurrences(of: #"<[^>]*>"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&#x27;", with: "'")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&ndash;", with: "-")
            .replacingOccurrences(of: "&mdash;", with: "-")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if !barcode.isEmpty {
            cleaned = cleaned.replacingOccurrences(of: barcode, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        cleaned = cleaned
            .replacingOccurrences(
                of: #"\s*[\|\-–—:]\s*(Barcode Lookup|Go-UPC|UPCitemdb|Open Food Facts|Open Beauty Facts|Brocade|EAN-Search|Barcode Spider).*$"#,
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
        if tokens.contains(where: { foodKeywords.contains($0) }) { return true }
        for phrase in foodKeywords where phrase.contains(" ") {
            if lower.contains(phrase) { return true }
        }
        return false
    }

    // MARK: - Full Android-Parity Multi-Database Barcode Waterfall

    private static let cacheTTLSeconds: TimeInterval = 30 * 24 * 60 * 60
    private static let maxCachedEntries = 120

    private struct CachedBarcodeEntry: Codable {
        let savedAt: TimeInterval
        let product: LookedUpProduct
    }

    private final class BarcodeDiskCache: @unchecked Sendable {
        static let shared = BarcodeDiskCache()
        private let lock = NSLock()
        private var entries: [String: CachedBarcodeEntry]?

        private var fileURL: URL? {
            FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
                .appendingPathComponent("yuck_barcode_cache_v1.json")
        }

        private func loadLocked() -> [String: CachedBarcodeEntry] {
            if let entries { return entries }
            guard let url = fileURL,
                  let data = try? Data(contentsOf: url),
                  let decoded = try? JSONDecoder().decode([String: CachedBarcodeEntry].self, from: data) else {
                entries = [:]
                return [:]
            }
            let now = Date().timeIntervalSince1970
            let pruned = decoded.filter { now - $0.value.savedAt <= cacheTTLSeconds }
            entries = pruned
            return pruned
        }

        private func persistLocked(_ dict: [String: CachedBarcodeEntry]) {
            guard let url = fileURL,
                  let data = try? JSONEncoder().encode(dict) else { return }
            try? data.write(to: url, options: .atomic)
        }

        func load(barcode: String) -> LookedUpProduct? {
            lock.lock()
            defer { lock.unlock() }
            var dict = loadLocked()
            guard let hit = dict[barcode] else { return nil }
            let now = Date().timeIntervalSince1970
            guard now - hit.savedAt <= cacheTTLSeconds else {
                dict.removeValue(forKey: barcode)
                entries = dict
                persistLocked(dict)
                return nil
            }
            return hit.product
        }

        func save(_ product: LookedUpProduct, for keys: [String]) {
            lock.lock()
            defer { lock.unlock() }
            var dict = loadLocked()
            let now = Date().timeIntervalSince1970
            for key in keys where !key.isEmpty {
                dict[key] = CachedBarcodeEntry(savedAt: now, product: product)
            }
            if dict.count > maxCachedEntries {
                let oldestKeys = dict.sorted { $0.value.savedAt < $1.value.savedAt }
                    .prefix(dict.count - maxCachedEntries)
                    .map(\.key)
                for k in oldestKeys { dict.removeValue(forKey: k) }
            }
            entries = dict
            persistLocked(dict)
        }
    }

    static func lookupBarcode(_ barcode: String, preferCosmetic: Bool = false) async -> LookedUpProduct? {
        let clean = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }

        var variants: [String] = [clean]
        if clean.count == 12 {
            variants.append("0\(clean)")
        } else if clean.count == 13 && clean.hasPrefix("0") {
            variants.append(String(clean.dropFirst()))
        }

        for code in variants {
            if let cached = BarcodeDiskCache.shared.load(barcode: code) {
                return cached
            }
        }

        let openFactsHosts: [(url: String, isCosmetic: Bool)] = preferCosmetic
            ? [
                ("https://world.openbeautyfacts.org/api/v2/product", true),
                ("https://world.openproductsfacts.org/api/v2/product", true),
                ("https://world.openfoodfacts.org/api/v2/product", false),
            ]
            : [
                ("https://world.openfoodfacts.org/api/v2/product", false),
                ("https://world.openbeautyfacts.org/api/v2/product", true),
                ("https://world.openproductsfacts.org/api/v2/product", true),
            ]

        // 1. OpenFoodFacts / OpenBeautyFacts / OpenProductsFacts
        for code in variants {
            for host in openFactsHosts {
                if let hit = await fetchOpenFacts(baseURL: host.url, barcode: code, defaultCosmetic: host.isCosmetic) {
                    BarcodeDiskCache.shared.save(hit, for: variants)
                    return hit
                }
            }
        }

        // 2. Go-UPC (strong cosmetic + US/global barcode coverage + packshots)
        for code in variants {
            if let hit = await fetchGoUPC(barcode: code, preferCosmetic: preferCosmetic) {
                BarcodeDiskCache.shared.save(hit, for: variants)
                return hit
            }
        }

        // 3. Brocade.io
        if let hit = await fetchBrocade(barcode: clean, preferCosmetic: preferCosmetic) {
            BarcodeDiskCache.shared.save(hit, for: variants)
            return hit
        }

        // 4. UPCitemdb public tier
        for code in variants {
            if let hit = await fetchUPCItemDB(barcode: code, preferCosmetic: preferCosmetic) {
                BarcodeDiskCache.shared.save(hit, for: variants)
                return hit
            }
        }

        return nil
    }

    // MARK: - Real Product Image + Fact Search by Name

    static func searchProductsByName(_ query: String, limit: Int = 8) async -> [ProductSearchSuggestion] {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else { return [] }

        async let foodHits = queryOpenFactsSearch(
            host: "https://world.openfoodfacts.org",
            query: clean,
            defaultCosmetic: false,
            pageSize: 6
        )
        async let beautyHits = queryOpenFactsSearch(
            host: "https://world.openbeautyfacts.org",
            query: clean,
            defaultCosmetic: true,
            pageSize: 6
        )

        let combined = await (foodHits + beautyHits)
        var seen = Set<String>()
        var deduplicated: [ProductSearchSuggestion] = []

        // Prefer cosmetics first when query looks cosmetic
        let preferCosmetic = isLikelyCosmetic(clean)
        let ordered = preferCosmetic
            ? combined.sorted { ($0.isCosmetic && !$1.isCosmetic) }
            : combined

        for item in ordered {
            let key = "\(item.name.lowercased())|\(item.brand.lowercased())"
            if seen.insert(key).inserted {
                deduplicated.append(item)
                if deduplicated.count >= limit { break }
            }
        }
        return deduplicated
    }

    static func fetchBestMatchByName(_ query: String, isCosmetic: Bool? = nil) async -> LookedUpProduct? {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count >= 2 else { return nil }

        let preferCosm = isCosmetic ?? isLikelyCosmetic(clean)
        let suggestions = await searchProductsByName(clean, limit: 5)
        let best = suggestions.first(where: { $0.isCosmetic == preferCosm && $0.imageURL != nil })
            ?? suggestions.first(where: { $0.imageURL != nil })
            ?? suggestions.first

        if let best, !best.barcode.isEmpty,
           let fullProduct = await lookupBarcode(best.barcode, preferCosmetic: best.isCosmetic) {
            return fullProduct
        }

        if let best {
            let cat: ProductCategory = best.isCosmetic ? .cosmetic : .food
            return LookedUpProduct(
                barcode: best.barcode,
                name: best.name,
                brand: best.brand,
                isCosmetic: best.isCosmetic,
                facts: ProductFacts(
                    barcode: best.barcode.isEmpty ? nil : best.barcode,
                    name: best.name,
                    brand: best.brand,
                    category: cat,
                    isDataIncomplete: true,
                    imageURL: best.imageURL,
                    sources: ["database": .database]
                ),
                imageURL: best.imageURL
            )
        }
        return nil
    }

    static func fetchProductImageURL(for productName: String, isCosmetic: Bool? = nil) async -> String? {
        let suggestions = await searchProductsByName(productName, limit: 4)
        if let isCosmetic,
           let match = suggestions.first(where: { $0.isCosmetic == isCosmetic && $0.imageURL != nil }) {
            return match.imageURL
        }
        return suggestions.first(where: { $0.imageURL != nil })?.imageURL
    }

    // MARK: - Database Connectors

    private static func fetchOpenFacts(baseURL: String, barcode: String, defaultCosmetic: Bool) async -> LookedUpProduct? {
        guard let url = URL(string: "\(baseURL)/\(barcode).json") else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 5
        req.setValue("YuckApp-iOS/4.2 (zyad199911@gmail.com)", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await dataWithRetry(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  (root["status"] as? Int) == 1 || (root["status"] as? String) == "success",
                  let product = root["product"] as? [String: Any] else {
                return nil
            }
            return parseOpenFactsProduct(product, barcode: barcode, defaultCosmetic: defaultCosmetic)
        } catch {
            return nil
        }
    }

    private static func queryOpenFactsSearch(
        host: String,
        query: String,
        defaultCosmetic: Bool,
        pageSize: Int
    ) async -> [ProductSearchSuggestion] {
        guard var components = URLComponents(string: "\(host)/cgi/search.pl") else { return [] }
        components.queryItems = [
            URLQueryItem(name: "search_terms", value: query),
            URLQueryItem(name: "search_simple", value: "1"),
            URLQueryItem(name: "action", value: "process"),
            URLQueryItem(name: "json", value: "1"),
            URLQueryItem(name: "page_size", value: "\(pageSize)"),
            URLQueryItem(name: "fields", value: "code,product_name,product_name_en,brands,image_front_url,image_front_small_url,image_url"),
        ]
        guard let url = components.url else { return [] }

        var req = URLRequest(url: url)
        req.timeoutInterval = 5
        req.setValue("YuckApp-iOS/4.2 (zyad199911@gmail.com)", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await dataWithRetry(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let products = root["products"] as? [[String: Any]] else {
                return []
            }

            return products.compactMap { prod in
                let code = (prod["code"] as? String) ?? ""
                let rawName = (prod["product_name_en"] as? String)
                    ?? (prod["product_name"] as? String)
                    ?? ""
                guard isValidProductName(rawName, barcode: code) else { return nil }
                let cleanName = cleanProductName(rawName, barcode: code)
                let brand = ((prod["brands"] as? String) ?? "")
                    .components(separatedBy: ",")
                    .first?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let imageURL = cleanImageURL(
                    (prod["image_front_small_url"] as? String)
                        ?? (prod["image_front_url"] as? String)
                        ?? (prod["image_url"] as? String)
                )
                let isCosm = isLikelyCosmetic(cleanName) || (defaultCosmetic && !isLikelyFood(cleanName))
                return ProductSearchSuggestion(
                    id: code.isEmpty ? "\(cleanName)-\(brand)" : code,
                    barcode: code,
                    name: cleanName,
                    brand: brand,
                    isCosmetic: isCosm,
                    imageURL: imageURL
                )
            }
        } catch {
            return []
        }
    }

    private static func parseOpenFactsProduct(
        _ product: [String: Any],
        barcode: String,
        defaultCosmetic: Bool
    ) -> LookedUpProduct? {
        let rawName = (product["product_name_en"] as? String)
            ?? (product["product_name"] as? String)
            ?? (product["generic_name"] as? String)
            ?? ""
        let brand = ((product["brands"] as? String) ?? "")
            .components(separatedBy: ",")
            .first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard isValidProductName(rawName, barcode: barcode) else { return nil }
        let cleanName = cleanProductName(rawName, barcode: barcode)

        let ingredientsText = ((product["ingredients_text_en"] as? String)
            ?? (product["ingredients_text"] as? String)
            ?? (product["ingredients_text_with_allergens"] as? String)
            ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        let resolvedCosmetic = isLikelyCosmetic(cleanName) || (defaultCosmetic && !isLikelyFood(cleanName))
        let nova = (product["nova_group"] as? NSNumber)?.intValue
        let nutriments = product["nutriments"] as? [String: Any]

        let kcalVal = doubleVal(nutriments?["energy-kcal_100g"])
            ?? doubleVal(nutriments?["energy_100g"]).map { $0 / 4.184 }
        let saltVal = doubleVal(nutriments?["salt_100g"])
            ?? doubleVal(nutriments?["sodium_100g"]).map { $0 * 2.5 }

        let nutrition: NutritionPer100? = nutriments.map { n in
            NutritionPer100(
                kcal: kcalVal,
                carbsG: doubleVal(n["carbohydrates_100g"]),
                sugarG: doubleVal(n["sugars_100g"]),
                fatG: doubleVal(n["fat_100g"]),
                satFatG: doubleVal(n["saturated-fat_100g"]),
                saltG: saltVal,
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

        let hasNutrition = nutrition?.kcal != nil || nutrition?.sugarG != nil || nutrition?.satFatG != nil || nutrition?.saltG != nil
        let isIncomplete: Bool
        if resolvedCosmetic {
            isIncomplete = ingredientsText.isEmpty && cosmeticIngredients.isEmpty
        } else {
            isIncomplete = ingredientsText.isEmpty && !hasNutrition
        }

        let resolvedImageURL = cleanImageURL(
            (product["image_front_url"] as? String)
                ?? (product["image_front_small_url"] as? String)
                ?? (product["image_url"] as? String)
        )

        var sources: [String: FactSource] = ["database": .database]
        if !ingredientsText.isEmpty { sources["ingredients"] = .database }
        if hasNutrition { sources["nutrition"] = .label }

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
            sources: sources
        )

        return LookedUpProduct(
            barcode: barcode,
            name: cleanName,
            brand: brand,
            isCosmetic: resolvedCosmetic,
            facts: facts,
            imageURL: resolvedImageURL
        )
    }

    private static func fetchGoUPC(barcode: String, preferCosmetic: Bool) async -> LookedUpProduct? {
        let digits = barcode.filter(\.isNumber)
        guard !digits.isEmpty, let url = URL(string: "https://go-upc.com/search?q=\(digits)") else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 5
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await dataWithRetry(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let html = String(data: data, encoding: .utf8) else {
                return nil
            }

            let rawName = firstCapture(in: html, pattern: #"<h1[^>]*class="product-name"[^>]*>(.*?)<\/h1>"#)
                ?? firstCapture(in: html, pattern: #"<h1[^>]*>(.*?)<\/h1>"#)
                ?? ""
            guard isValidProductName(rawName, barcode: digits) else { return nil }
            let cleanName = cleanProductName(rawName, barcode: digits)

            let imageURL = cleanImageURL(
                firstCapture(in: html, pattern: #"<figure[^>]*class="product-image[^"]*"[^>]*>[\s\S]*?<img[^>]*src="([^"]+)""#)
            )
            let brand = cleanProductName(
                firstCapture(in: html, pattern: #"<td[^>]*>\s*Brand\s*<\/td>\s*<td[^>]*>(.*?)<\/td>"#) ?? ""
            )
            let ingredients = cleanProductName(
                firstCapture(in: html, pattern: #"<h2[^>]*>\s*Ingredients\s*<\/h2>\s*<span[^>]*>(.*?)<\/span>"#) ?? ""
            )

            let resolvedCosmetic = isLikelyCosmetic(cleanName) || (preferCosmetic && !isLikelyFood(cleanName))
            let additives = resolvedCosmetic ? [] : AdditiveDatabase.extractAdditives(from: ingredients)
            let cosmeticIngredients = resolvedCosmetic ? CosmeticDatabase.extractIngredients(from: ingredients) : []
            let isIncomplete = ingredients.isEmpty

            let facts = ProductFacts(
                barcode: barcode,
                name: cleanName,
                brand: brand,
                category: resolvedCosmetic ? .cosmetic : .food,
                ingredientsText: ingredients,
                additives: additives,
                cosmeticIngredients: cosmeticIngredients,
                isDataIncomplete: isIncomplete,
                imageURL: imageURL,
                sources: ["database": .database]
            )

            return LookedUpProduct(
                barcode: barcode,
                name: cleanName,
                brand: brand,
                isCosmetic: resolvedCosmetic,
                facts: facts,
                imageURL: imageURL
            )
        } catch {
            return nil
        }
    }

    private static func fetchBrocade(barcode: String, preferCosmetic: Bool) async -> LookedUpProduct? {
        guard let url = URL(string: "https://brocade.io/api/items/\(barcode)") else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 4

        do {
            let (data, response) = try await dataWithRetry(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let rawName = json["name"] as? String,
                  isValidProductName(rawName, barcode: barcode) else {
                return nil
            }
            let cleanName = cleanProductName(rawName, barcode: barcode)
            let brand = (json["brand"] as? String) ?? ""
            let imageURL = cleanImageURL(json["image"] as? String)
            let resolvedCosmetic = isLikelyCosmetic(cleanName) || (preferCosmetic && !isLikelyFood(cleanName))

            let facts = ProductFacts(
                barcode: barcode,
                name: cleanName,
                brand: brand,
                category: resolvedCosmetic ? .cosmetic : .food,
                isDataIncomplete: true,
                imageURL: imageURL,
                sources: ["database": .database]
            )
            return LookedUpProduct(
                barcode: barcode,
                name: cleanName,
                brand: brand,
                isCosmetic: resolvedCosmetic,
                facts: facts,
                imageURL: imageURL
            )
        } catch {
            return nil
        }
    }

    private static func fetchUPCItemDB(barcode: String, preferCosmetic: Bool) async -> LookedUpProduct? {
        guard let url = URL(string: "https://api.upcitemdb.com/prod/trial/lookup?upc=\(barcode)") else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 4

        do {
            let (data, response) = try await dataWithRetry(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let items = json["items"] as? [[String: Any]],
                  let first = items.first,
                  let rawName = first["title"] as? String,
                  isValidProductName(rawName, barcode: barcode) else {
                return nil
            }
            let cleanName = cleanProductName(rawName, barcode: barcode)
            let brand = ((first["brand"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let images = first["images"] as? [String]
            let imageURL = cleanImageURL(images?.first)
            let resolvedCosmetic = isLikelyCosmetic(cleanName) || (preferCosmetic && !isLikelyFood(cleanName))

            let facts = ProductFacts(
                barcode: barcode,
                name: cleanName,
                brand: brand,
                category: resolvedCosmetic ? .cosmetic : .food,
                isDataIncomplete: true,
                imageURL: imageURL,
                sources: ["database": .database]
            )
            return LookedUpProduct(
                barcode: barcode,
                name: cleanName,
                brand: brand,
                isCosmetic: resolvedCosmetic,
                facts: facts,
                imageURL: imageURL
            )
        } catch {
            return nil
        }
    }

    private static func firstCapture(in text: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return nil
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, range: range), match.numberOfRanges > 1,
              let swiftRange = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[swiftRange])
    }

    private static func cleanImageURL(_ raw: String?) -> String? {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        if trimmed.hasPrefix("https://") { return trimmed }
        if trimmed.hasPrefix("http://") { return "https://" + trimmed.dropFirst("http://".count) }
        return nil
    }

    private static func doubleVal(_ raw: Any?) -> Double? {
        if let n = raw as? NSNumber { return n.doubleValue }
        if let s = raw as? String { return Double(s) }
        return nil
    }
}
