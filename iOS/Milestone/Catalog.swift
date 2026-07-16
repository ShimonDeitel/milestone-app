import Foundation

/// A milestone category (a label + an SF Symbol). Bundled in `categories.json`.
struct MilestoneCategory: Codable, Identifiable, Equatable, Hashable {
    var name: String
    var symbol: String
    var id: String { name }
}

/// A ready-made milestone suggestion shown on the Add screen for one-tap entry.
struct MilestoneSuggestion: Codable, Identifiable, Equatable, Hashable {
    var label: String
    var category: String
    var symbol: String
    var id: String { label }
}

/// Loads the bundled, original milestone catalog at launch. Falls back to a small
/// built-in set if the resource is missing so the app always has categories.
struct Catalog: Codable {
    var categories: [MilestoneCategory]
    var suggestions: [MilestoneSuggestion]

    static let fallback = Catalog(
        categories: [
            MilestoneCategory(name: "Education", symbol: "graduationcap.fill"),
            MilestoneCategory(name: "Career", symbol: "briefcase.fill"),
            MilestoneCategory(name: "Home", symbol: "house.fill"),
            MilestoneCategory(name: "Travel", symbol: "airplane"),
            MilestoneCategory(name: "Family", symbol: "heart.fill"),
            MilestoneCategory(name: "Personal", symbol: "star.fill")
        ],
        suggestions: [])

    static func load(bundle: Bundle = .main) -> Catalog {
        guard let url = bundle.url(forResource: "categories", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(Catalog.self, from: data),
              !decoded.categories.isEmpty
        else { return fallback }
        return decoded
    }

    func category(named name: String) -> MilestoneCategory? {
        categories.first { $0.name == name }
    }

    func symbol(for category: String) -> String {
        self.category(named: category)?.symbol ?? "star.fill"
    }
}
