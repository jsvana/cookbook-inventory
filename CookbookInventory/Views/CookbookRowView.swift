import SwiftUI

struct CookbookRowView: View {
    let cookbook: Cookbook

    var body: some View {
        HStack(spacing: 12) {
            if let photoData = cookbook.coverPhoto,
               let uiImage = UIImage(data: photoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 60, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color("AppBlush"))
                    .frame(width: 60, height: 80)
                    .overlay {
                        Image(systemName: "book.closed")
                            .foregroundStyle(Color("AppSteelBlue"))
                    }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(cookbook.title)
                    .font(.system(size: 20, weight: .semibold))

                if let author = cookbook.author {
                    Text(author)
                        .font(.system(size: 16))
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 4) {
                    if let cuisine = cookbook.cuisineType {
                        Text(cuisine)
                    }
                    if cookbook.cuisineType != nil && cookbook.location != nil {
                        Text("·")
                    }
                    if let location = cookbook.location {
                        Text(location)
                    }
                }
                .font(.system(size: 14))
                .foregroundStyle(.tertiary)

                if cookbook.hasTriedRecipes {
                    Text("Tried recipes ✓")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color("AppBlush"))
                        .foregroundStyle(Color("AppTeal"))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(.vertical, 4)
    }
}
