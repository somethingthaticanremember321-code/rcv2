import Foundation

/// Points out ingredients a halal shopper may want to avoid or check.
/// It never says that a product is halal: no match only means nothing on this list was found.
enum HalalChecker {
    struct Result: Equatable {
        /// Pork and pork fat.
        var avoid: [String] = []
        /// Depends on the source or the ruling followed: gelatin, carmine, E471, alcohol.
        var check: [String] = []
        var isEmpty: Bool { avoid.isEmpty && check.isEmpty }
    }

    // Scripts with spaces between words use \b. Arabic, Hindi, Japanese and Korean match anywhere,
    // because prefixes and compounds hide the word start.
    static let porkPattern = #"(?<!no )(?<!without )\b(?:pork|pigs?|swine|porcine|bacon|lard|ham|prosciutto|pancetta|domuz\w*|varkens\w*|spek|fläsk\w*|svine\w*|svin|smult|sianliha\w*|silava|wieprz\w*|słonin\w*|smalec|χοιριν\w*|λαρδί|babi|свиня\w*|свинин\w*|porc|saindoux)\b(?![\s-]*free)|خنزير|सूअर|돼지|돈지|豚|ラード"#

    static let checkPattern = #"(?<!fish )(?<!halal )\b(?:gelatine?|gélatine|jelatin|żelatyn\w*|желатин\w*|liivate\w*|ζελατίν\w*)\b(?![\s-]*free)|جيلاتين|جلاتين|जिलेटिन|젤라틴|ゼラチン|\b(?:carmine|cochineal|karmin\w*|кармін\w*|καρμίνιο)\b|كارمين|코치닐|コチニール|\bE[\s-]?(?:120|441|471|542)[a-z]?\b"#

    /// Food only. In skincare "alcohol" is often a fatty alcohol such as cetyl alcohol.
    static let alcoholPattern = #"\b(?:wine(?!\s+vinegar)|rum|brandy|liqueur|beer|ethanol|ethyl alcohol|alcohol(?![\s-]*free)|şarap|alkol(?!süz)|wijn(?!azijn)|alkohol|αλκοόλ|алкоголь|alcool)\b|كحول|주정|アルコール|洋酒"#

    static func evaluate(_ facts: ProductFacts) -> Result {
        let text = ([facts.ingredientsText]
            + facts.additives.map { "\($0.code) \($0.name)" }
            + facts.cosmeticIngredients.map(\.name)
            + [facts.name]).joined(separator: ", ")
        var result = Result()
        result.avoid = matches(porkPattern, in: text)
        result.check = matches(checkPattern, in: text)
        if facts.category != .cosmetic {
            result.check += matches(alcoholPattern, in: text)
        }
        return result
    }

    private static func matches(_ pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        var seen: Set<String> = []
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { match in
            guard let range = Range(match.range, in: text) else { return nil }
            let word = String(text[range])
            return seen.insert(word.lowercased()).inserted ? word : nil
        }
    }
}
