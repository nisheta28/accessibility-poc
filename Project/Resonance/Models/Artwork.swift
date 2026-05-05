import Foundation

struct Artwork: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let artist: String
    let year: String
    let thumbnailName: String
    let shortDescription: String
    let lenses: ArtworkLenses
    let interpretations: [Interpretation]

    static func == (lhs: Artwork, rhs: Artwork) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct ArtworkLenses: Codable {
    let emotional: LensContent
    let contextual: LensContent
    let formal: LensContent
    let minimal: LensContent

    subscript(_ type: LensType) -> LensContent {
        switch type {
        case .emotional:  return emotional
        case .contextual: return contextual
        case .formal:     return formal
        case .minimal:    return minimal
        }
    }
}

struct LensContent: Codable {
    let description: String
}

enum LensType: String, CaseIterable, Codable, Hashable {
    case emotional, contextual, formal, minimal

    var displayName: String { rawValue.capitalized }

    var tagline: String {
        switch self {
        case .emotional:  return "How does it feel?"
        case .contextual: return "What's the story behind it?"
        case .formal:     return "How is it constructed?"
        case .minimal:    return "Just the essentials."
        }
    }

    var systemIconName: String {
        switch self {
        case .emotional:  return "heart.fill"
        case .contextual: return "clock.fill"
        case .formal:     return "square.grid.2x2.fill"
        case .minimal:    return "minus.circle.fill"
        }
    }
}

struct Interpretation: Identifiable, Codable {
    let id: String
    let author: String
    let text: String
    let tone: Tone

    enum Tone: String, Codable {
        case similar, opposing

        var sectionTitle: String {
            switch self {
            case .similar:  return "Similar perspectives"
            case .opposing: return "Opposing perspectives"
            }
        }
    }
}
