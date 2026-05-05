import SwiftUI

/// Card = one outer frame. Inside: image fill → full-card gradient (clear → dark) → transparent label frame pinned to bottom.
struct ArtworkCardView: View {
    static let cornerRadius: CGFloat = 12

    let artwork: Artwork
    let namespace: Namespace.ID
    let onSelect: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var cardHeight: CGFloat {
        let base: CGFloat = 300
        switch dynamicTypeSize {
        case .xLarge, .xxLarge, .xxxLarge:
            return base + 16
        case .accessibility1, .accessibility2:
            return base + 44
        case .accessibility3, .accessibility4, .accessibility5:
            return base + 80
        default:
            return base
        }
    }

    var body: some View {
        Button(action: onSelect) {
            ZStack(alignment: .bottomLeading) {
                // 1) Image fills the card; any asset aspect ratio — scale to fill, clip to bounds.
                Image(artwork.thumbnailName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .matchedGeometryEffect(id: "artwork-\(artwork.id)", in: namespace)
                    .frame(minWidth: 0, minHeight: 0)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .accessibilityHidden(true)

                // 2) Gradient over the whole card: top clear, bottom darker (label area sees the dark end through transparency).
                Rectangle()
                    .fill(cardGradient)
                    .allowsHitTesting(false)

                // 3) Bottom-aligned label frame — no fill; gradient shows through.
                VStack(alignment: .leading, spacing: 6) {
                    Text(artwork.title)
                        .font(.resonanceHeadline)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                        .minimumScaleFactor(0.55)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHidden(true)

                    Text(artwork.artist)
                        .font(.resonanceSubheadline)
                        .foregroundStyle(.white.opacity(0.92))
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHidden(true)
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
            .frame(maxWidth: .infinity)
            .frame(height: cardHeight)
            .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
            .shadow(color: .black.opacity(0.1), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .frame(height: cardHeight)
        .contentShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(artwork.title), by \(artwork.artist), \(artwork.year)")
        .accessibilityHint("Double-tap to explore this artwork")
        .accessibilityAddTraits(.isButton)
        .accessibilityCustomContent("Description", artwork.shortDescription)
    }

    private var cardGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: .black.opacity(0.12), location: 0.35),
                .init(color: .black.opacity(0.45), location: 0.65),
                .init(color: .black.opacity(0.82), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
