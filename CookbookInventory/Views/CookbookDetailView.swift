import SwiftUI
import SwiftData

struct CookbookDetailView: View {
    @Bindable var cookbook: Cookbook
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Cookbook.dateAdded) private var allCookbooks: [Cookbook]

    private var knownLocations: [String] {
        Array(Set(allCookbooks.compactMap(\.location))).sorted()
    }

    var body: some View {
        Form {
            Section {
                if let photoData = cookbook.coverPhoto,
                   let uiImage = UIImage(data: photoData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 200)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }

            Section("Book Info") {
                TextField("Title", text: $cookbook.title)
                    .font(.title3)
                TextField("Author", text: Binding(
                    get: { cookbook.author ?? "" },
                    set: { cookbook.author = $0.isEmpty ? nil : $0 }
                ))
                TextField("ISBN", text: Binding(
                    get: { cookbook.isbn ?? "" },
                    set: { cookbook.isbn = $0.isEmpty ? nil : $0 }
                ))
                TextField("Publisher", text: Binding(
                    get: { cookbook.publisher ?? "" },
                    set: { cookbook.publisher = $0.isEmpty ? nil : $0 }
                ))
                TextField("Year", text: Binding(
                    get: { cookbook.publishedDate ?? "" },
                    set: { cookbook.publishedDate = $0.isEmpty ? nil : $0 }
                ))
                TextField("Edition", text: Binding(
                    get: { cookbook.edition ?? "" },
                    set: { cookbook.edition = $0.isEmpty ? nil : $0 }
                ))
            }

            Section("Details") {
                TextField("Cuisine Type", text: Binding(
                    get: { cookbook.cuisineType ?? "" },
                    set: { cookbook.cuisineType = $0.isEmpty ? nil : $0 }
                ))
                TextField("Location", text: Binding(
                    get: { cookbook.location ?? "" },
                    set: { cookbook.location = $0.isEmpty ? nil : $0 }
                ))
                if !knownLocations.isEmpty && cookbook.location == nil {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(knownLocations, id: \.self) { loc in
                                Button(loc) {
                                    cookbook.location = loc
                                }
                                .font(.caption)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color("AppBlush"))
                                .foregroundStyle(Color("AppTeal"))
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
                Toggle("Tried Recipes", isOn: $cookbook.hasTriedRecipes)
            }

            Section("Notes") {
                TextField("Notes", text: Binding(
                    get: { cookbook.notes ?? "" },
                    set: { cookbook.notes = $0.isEmpty ? nil : $0 }
                ), axis: .vertical)
                .lineLimit(3...6)
            }

            Section {
                Button("Delete Cookbook", role: .destructive) {
                    modelContext.delete(cookbook)
                    dismiss()
                }
                .foregroundStyle(Color("AppMagenta"))
            }
        }
        .navigationTitle("Edit Cookbook")
        .navigationBarTitleDisplayMode(.inline)
    }
}
