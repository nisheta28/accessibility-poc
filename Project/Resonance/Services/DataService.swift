import Foundation

enum DataService {
    static func loadArtworks() -> [Artwork] {
        guard let url = Bundle.main.url(forResource: "artworks", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            print("[DataService] artworks.json not found in bundle")
            return []
        }
        do {
            return try JSONDecoder().decode([Artwork].self, from: data)
        } catch {
            print("[DataService] Decode error: \(error)")
            return []
        }
    }
}
