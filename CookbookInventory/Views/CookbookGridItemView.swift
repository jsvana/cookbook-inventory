import SwiftUI

struct CookbookGridItemView: View {
    let cookbook: Cookbook

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let photoData = cookbook.coverPhoto,
               let uiImage = UIImage(data: photoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 140)
                    .clipped()
            } else {
                Rectangle()
                    .fill(Color.secondary.opacity(0.15))
                    .frame(height: 140)
                    .overlay {
                        Image(systemName: "book.closed")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                    }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(cookbook.title)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)

                if let author = cookbook.author {
                    Text(author)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if let cuisine = cookbook.cuisineType {
                    Text(cuisine)
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(10)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
    }
}
