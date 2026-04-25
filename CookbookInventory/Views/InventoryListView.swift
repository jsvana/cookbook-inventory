import SwiftUI
import SwiftData

struct InventoryListView: View {
    @Query(sort: \Cookbook.title) private var allCookbooks: [Cookbook]
    @Environment(\.modelContext) private var modelContext
    @State private var searchText = ""
    @State private var selectedCuisine: String? = nil
    @State private var showScanner = false
    @AppStorage("preferGrid") private var preferGrid = false

    private var cuisineTypes: [String] {
        Array(Set(allCookbooks.compactMap(\.cuisineType))).sorted()
    }

    private var filteredCookbooks: [Cookbook] {
        allCookbooks.filter { cookbook in
            let matchesSearch = searchText.isEmpty ||
                cookbook.title.localizedCaseInsensitiveContains(searchText) ||
                (cookbook.author?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                (cookbook.cuisineType?.localizedCaseInsensitiveContains(searchText) ?? false)

            let matchesCuisine = selectedCuisine == nil ||
                cookbook.cuisineType == selectedCuisine

            return matchesSearch && matchesCuisine
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                cuisineFilterChips
                    .padding(.horizontal)
                    .padding(.bottom, 8)

                if preferGrid {
                    gridView
                } else {
                    listView
                }
            }
            .navigationTitle("My Cookbooks")
            .searchable(text: $searchText, prompt: "Search title, author, cuisine...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        preferGrid.toggle()
                    } label: {
                        Image(systemName: preferGrid ? "list.bullet" : "square.grid.2x2")
                    }
                }
            }
            .overlay(alignment: .bottomTrailing) {
                Button {
                    showScanner = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.accentColor)
                        .clipShape(Circle())
                        .shadow(color: .accentColor.opacity(0.4), radius: 8, y: 4)
                }
                .padding(24)
            }
            .sheet(isPresented: $showScanner) {
                Text("Scanner placeholder")
            }
        }
    }

    private var cuisineFilterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                chipButton(label: "All", isSelected: selectedCuisine == nil) {
                    selectedCuisine = nil
                }
                ForEach(cuisineTypes, id: \.self) { cuisine in
                    chipButton(label: cuisine, isSelected: selectedCuisine == cuisine) {
                        selectedCuisine = cuisine
                    }
                }
            }
        }
    }

    private func chipButton(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(isSelected ? Color.accentColor : Color(.systemGray5))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
    }

    private var listView: some View {
        List(filteredCookbooks) { cookbook in
            NavigationLink(value: cookbook) {
                CookbookRowView(cookbook: cookbook)
            }
        }
        .listStyle(.plain)
        .navigationDestination(for: Cookbook.self) { cookbook in
            CookbookDetailView(cookbook: cookbook)
        }
    }

    private var gridView: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(filteredCookbooks) { cookbook in
                    NavigationLink(value: cookbook) {
                        CookbookGridItemView(cookbook: cookbook)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .navigationDestination(for: Cookbook.self) { cookbook in
            CookbookDetailView(cookbook: cookbook)
        }
    }
}
