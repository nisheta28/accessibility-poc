import SwiftUI

struct LensCardView: View {
    let lens: LensType
    let isSelected: Bool

    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(isSelected ? accentColor : Color(.systemGray5))
                    .frame(width: 44, height: 44)

                Image(systemName: lens.systemIconName)
                    .font(.body)
                    .foregroundStyle(isSelected ? .white : accentColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(lens.displayName)
                    .font(.resonanceHeadline)
                    .foregroundStyle(isSelected ? accentColor : .primary)

                Text(lens.tagline)
                    .font(.resonanceCaption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(accentColor)
                    .font(.body)
                    .accessibilityHidden(true)
            }

            if differentiateWithoutColor && isSelected {
                // Already handled above; guard keeps redundancy away
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isSelected ? accentColor.opacity(0.10) : Color(.secondarySystemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isSelected ? accentColor : Color.clear, lineWidth: 1.5)
                )
        )
        .frame(minHeight: 44)
    }

    private var accentColor: Color {
        switch lens {
        case .emotional:  return .pink
        case .contextual: return .orange
        case .formal:     return .blue
        case .minimal:    return .gray
        }
    }
}
