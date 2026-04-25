# Cookbook Inventory Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build an iOS app that lets a user scan cookbooks via barcode or OCR, fetch metadata automatically, and browse an inventory with list/grid views, search, and filtering — all synced via iCloud.

**Architecture:** Single-screen SwiftUI app with modal scanner sheet. SwiftData `Cookbook` model with CloudKit sync. VisionKit for barcode/OCR scanning, Open Library API for ISBN lookup. No third-party dependencies.

**Tech Stack:** SwiftUI, SwiftData, CloudKit, VisionKit, Vision, URLSession

---

## File Structure

```
CookbookInventory/
├── CookbookInventoryApp.swift          — App entry point, ModelContainer setup
├── Models/
│   └── Cookbook.swift                   — @Model class
├── Services/
│   └── OpenLibraryService.swift        — ISBN lookup via Open Library API
├── Views/
│   ├── InventoryListView.swift         — Root view: search, filters, list/grid, FAB
│   ├── CookbookRowView.swift           — List row: thumbnail + title + metadata
│   ├── CookbookGridItemView.swift      — Grid cell: cover photo + title
│   ├── CookbookDetailView.swift        — Detail/edit screen for a single cookbook
│   ├── ScannerView.swift               — UIViewControllerRepresentable wrapper for DataScannerViewController
│   └── ScannerSheetView.swift          — Modal sheet: scanner + mode toggle + manual entry button
├── Utilities/
│   └── ImageUtils.swift                — JPEG downsizing helper
└── Tests/
    ├── CookbookTests.swift             — Model tests
    └── OpenLibraryServiceTests.swift   — API parsing tests
```

---

### Task 1: Xcode Project Scaffolding

**Files:**
- Create: Xcode project `CookbookInventory` with SwiftUI lifecycle
- Create: `CookbookInventory/CookbookInventoryApp.swift`

- [ ] **Step 1: Create Xcode project**

Create a new Xcode project:
- Template: iOS > App
- Product Name: `CookbookInventory`
- Interface: SwiftUI
- Storage: SwiftData
- Organization Identifier: `com.jsvana`
- Minimum deployment: iOS 17.0

Enable iCloud capability with CloudKit container `iCloud.com.jsvana.CookbookInventory`.

- [ ] **Step 2: Clean up the default template**

Replace the template `ContentView.swift` and `Item.swift` with a minimal app entry point. Delete `Item.swift`.

`CookbookInventoryApp.swift`:
```swift
import SwiftUI
import SwiftData

@main
struct CookbookInventoryApp: App {
    var body: some Scene {
        WindowGroup {
            Text("Cookbook Inventory")
        }
        .modelContainer(for: Cookbook.self)
    }
}
```

This won't compile yet — `Cookbook` doesn't exist. That's Task 2.

- [ ] **Step 3: Commit**

```bash
git init
git add -A
git commit -m "chore: scaffold Xcode project with SwiftData and iCloud"
```

Add `.superpowers/` to `.gitignore`.

---

### Task 2: Cookbook Data Model

**Files:**
- Create: `CookbookInventory/Models/Cookbook.swift`
- Create: `CookbookInventoryTests/CookbookTests.swift`

- [ ] **Step 1: Write the failing test**

`CookbookInventoryTests/CookbookTests.swift`:
```swift
import Testing
import Foundation
@testable import CookbookInventory

@Suite struct CookbookTests {
    @Test func createCookbookWithDefaults() {
        let cookbook = Cookbook(title: "Test Book")

        #expect(cookbook.title == "Test Book")
        #expect(cookbook.author == nil)
        #expect(cookbook.coverPhoto == nil)
        #expect(cookbook.isbn == nil)
        #expect(cookbook.cuisineType == nil)
        #expect(cookbook.location == nil)
        #expect(cookbook.notes == nil)
        #expect(cookbook.hasTriedRecipes == false)
        #expect(cookbook.tags.isEmpty)
        #expect(cookbook.dateAdded <= Date.now)
    }

    @Test func createCookbookWithAllFields() {
        let photoData = Data([0xFF, 0xD8, 0xFF])
        let cookbook = Cookbook(
            title: "Italian Classics",
            author: "Marcella Hazan",
            coverPhoto: photoData,
            isbn: "9780394584041",
            cuisineType: "Italian",
            location: "Kitchen shelf",
            notes: "Mom's favorite",
            hasTriedRecipes: true,
            tags: ["italian", "classic"]
        )

        #expect(cookbook.title == "Italian Classics")
        #expect(cookbook.author == "Marcella Hazan")
        #expect(cookbook.coverPhoto == photoData)
        #expect(cookbook.isbn == "9780394584041")
        #expect(cookbook.cuisineType == "Italian")
        #expect(cookbook.location == "Kitchen shelf")
        #expect(cookbook.notes == "Mom's favorite")
        #expect(cookbook.hasTriedRecipes == true)
        #expect(cookbook.tags == ["italian", "classic"])
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Build and run tests. Expected: compilation error — `Cookbook` not defined.

- [ ] **Step 3: Implement the model**

`CookbookInventory/Models/Cookbook.swift`:
```swift
import Foundation
import SwiftData

@Model
final class Cookbook {
    var title: String
    var author: String?
    var coverPhoto: Data?
    var isbn: String?
    var cuisineType: String?
    var location: String?
    var notes: String?
    var hasTriedRecipes: Bool
    var dateAdded: Date
    var tags: [String]

    init(
        title: String,
        author: String? = nil,
        coverPhoto: Data? = nil,
        isbn: String? = nil,
        cuisineType: String? = nil,
        location: String? = nil,
        notes: String? = nil,
        hasTriedRecipes: Bool = false,
        tags: [String] = []
    ) {
        self.title = title
        self.author = author
        self.coverPhoto = coverPhoto
        self.isbn = isbn
        self.cuisineType = cuisineType
        self.location = location
        self.notes = notes
        self.hasTriedRecipes = hasTriedRecipes
        self.dateAdded = Date.now
        self.tags = tags
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Build and run tests. Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add CookbookInventory/Models/Cookbook.swift CookbookInventoryTests/CookbookTests.swift
git commit -m "feat: add Cookbook SwiftData model with tests"
```

---

### Task 3: Image Downsizing Utility

**Files:**
- Create: `CookbookInventory/Utilities/ImageUtils.swift`

- [ ] **Step 1: Implement the utility**

`CookbookInventory/Utilities/ImageUtils.swift`:
```swift
import UIKit

enum ImageUtils {
    static func downsizedJPEGData(from image: UIImage, maxWidth: CGFloat = 800, compressionQuality: CGFloat = 0.7) -> Data? {
        let scale = min(1.0, maxWidth / image.size.width)
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
        return resized.jpegData(compressionQuality: compressionQuality)
    }

    static func downsizedJPEGData(from data: Data, maxWidth: CGFloat = 800) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        return downsizedJPEGData(from: image, maxWidth: maxWidth)
    }
}
```

- [ ] **Step 2: Build to verify compilation**

Build the project. Expected: success.

- [ ] **Step 3: Commit**

```bash
git add CookbookInventory/Utilities/ImageUtils.swift
git commit -m "feat: add image downsizing utility"
```

---

### Task 4: Open Library Service

**Files:**
- Create: `CookbookInventory/Services/OpenLibraryService.swift`
- Create: `CookbookInventoryTests/OpenLibraryServiceTests.swift`

- [ ] **Step 1: Write the failing test**

`CookbookInventoryTests/OpenLibraryServiceTests.swift`:
```swift
import Testing
import Foundation
@testable import CookbookInventory

@Suite struct OpenLibraryServiceTests {
    @Test func parseValidResponse() throws {
        let json = """
        {
            "title": "The Joy of Cooking",
            "authors": [{"key": "/authors/OL34170A"}],
            "by_statement": "Irma S. Rombauer",
            "isbn_13": ["9780743246262"]
        }
        """.data(using: .utf8)!

        let result = try OpenLibraryService.parseBookResponse(json)

        #expect(result.title == "The Joy of Cooking")
        #expect(result.author == "Irma S. Rombauer")
    }

    @Test func parseResponseWithNoAuthor() throws {
        let json = """
        {
            "title": "Mystery Cookbook"
        }
        """.data(using: .utf8)!

        let result = try OpenLibraryService.parseBookResponse(json)

        #expect(result.title == "Mystery Cookbook")
        #expect(result.author == nil)
    }

    @Test func coverImageURL() {
        let url = OpenLibraryService.coverImageURL(isbn: "9780743246262")
        #expect(url.absoluteString == "https://covers.openlibrary.org/b/isbn/9780743246262-M.jpg")
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Build and run tests. Expected: compilation error — `OpenLibraryService` not defined.

- [ ] **Step 3: Implement the service**

`CookbookInventory/Services/OpenLibraryService.swift`:
```swift
import Foundation

struct BookLookupResult {
    let title: String
    let author: String?
}

enum OpenLibraryService {
    static func lookupISBN(_ isbn: String) async throws -> BookLookupResult {
        let url = URL(string: "https://openlibrary.org/isbn/\(isbn).json")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try parseBookResponse(data)
    }

    static func parseBookResponse(_ data: Data) throws -> BookLookupResult {
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]

        guard let title = json["title"] as? String else {
            throw LookupError.missingTitle
        }

        let author = json["by_statement"] as? String

        return BookLookupResult(title: title, author: author)
    }

    static func coverImageURL(isbn: String) -> URL {
        URL(string: "https://covers.openlibrary.org/b/isbn/\(isbn)-M.jpg")!
    }

    static func fetchCoverImage(isbn: String) async -> Data? {
        let url = coverImageURL(isbn: isbn)
        guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
        return ImageUtils.downsizedJPEGData(from: data)
    }

    enum LookupError: Error {
        case missingTitle
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Build and run tests. Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add CookbookInventory/Services/OpenLibraryService.swift CookbookInventoryTests/OpenLibraryServiceTests.swift
git commit -m "feat: add Open Library ISBN lookup service with tests"
```

---

### Task 5: Cookbook Detail/Edit View

**Files:**
- Create: `CookbookInventory/Views/CookbookDetailView.swift`

- [ ] **Step 1: Implement the detail/edit view**

`CookbookInventory/Views/CookbookDetailView.swift`:
```swift
import SwiftUI
import SwiftData

struct CookbookDetailView: View {
    @Bindable var cookbook: Cookbook
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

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
            }
        }
        .navigationTitle("Edit Cookbook")
        .navigationBarTitleDisplayMode(.inline)
    }
}
```

- [ ] **Step 2: Build to verify compilation**

Build the project. Expected: success.

- [ ] **Step 3: Commit**

```bash
git add CookbookInventory/Views/CookbookDetailView.swift
git commit -m "feat: add cookbook detail/edit view"
```

---

### Task 6: List Row and Grid Item Views

**Files:**
- Create: `CookbookInventory/Views/CookbookRowView.swift`
- Create: `CookbookInventory/Views/CookbookGridItemView.swift`

- [ ] **Step 1: Implement the list row**

`CookbookInventory/Views/CookbookRowView.swift`:
```swift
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
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 60, height: 80)
                    .overlay {
                        Image(systemName: "book.closed")
                            .foregroundStyle(.secondary)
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
                        .background(Color.green.opacity(0.15))
                        .foregroundStyle(.green)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(.vertical, 4)
    }
}
```

- [ ] **Step 2: Implement the grid item**

`CookbookInventory/Views/CookbookGridItemView.swift`:
```swift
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
```

- [ ] **Step 3: Build to verify compilation**

Build the project. Expected: success.

- [ ] **Step 4: Commit**

```bash
git add CookbookInventory/Views/CookbookRowView.swift CookbookInventory/Views/CookbookGridItemView.swift
git commit -m "feat: add list row and grid item views"
```

---

### Task 7: Inventory List View (Root Screen)

**Files:**
- Create: `CookbookInventory/Views/InventoryListView.swift`
- Modify: `CookbookInventory/CookbookInventoryApp.swift`

- [ ] **Step 1: Implement the inventory list**

`CookbookInventory/Views/InventoryListView.swift`:
```swift
import SwiftUI
import SwiftData

struct InventoryListView: View {
    @Query(sort: \Cookbook.title) private var allCookbooks: [Cookbook]
    @Environment(\.modelContext) private var modelContext
    @State private var searchText = ""
    @State private var selectedCuisine: String? = nil
    @State private var showGrid = false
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
```

- [ ] **Step 2: Update app entry point**

Replace the `Text("Cookbook Inventory")` in `CookbookInventoryApp.swift`:

```swift
import SwiftUI
import SwiftData

@main
struct CookbookInventoryApp: App {
    var body: some Scene {
        WindowGroup {
            InventoryListView()
        }
        .modelContainer(for: Cookbook.self)
    }
}
```

- [ ] **Step 3: Build to verify compilation**

Build the project. Expected: success.

- [ ] **Step 4: Commit**

```bash
git add CookbookInventory/Views/InventoryListView.swift CookbookInventory/CookbookInventoryApp.swift
git commit -m "feat: add inventory list view with search, filter, and grid toggle"
```

---

### Task 8: Scanner View (VisionKit Wrapper)

**Files:**
- Create: `CookbookInventory/Views/ScannerView.swift`

- [ ] **Step 1: Implement the VisionKit wrapper**

`CookbookInventory/Views/ScannerView.swift`:
```swift
import SwiftUI
import VisionKit

struct ScannerView: UIViewControllerRepresentable {
    let scanMode: ScanMode
    let onBarcodeFound: (String) -> Void
    let onTextFound: (String) -> Void

    enum ScanMode {
        case barcode
        case text
    }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let recognizedDataTypes: Set<DataScannerViewController.RecognizedDataType> = switch scanMode {
        case .barcode:
            [.barcode(symbologies: [.ean13, .ean8])]
        case .text:
            [.text()]
        }

        let scanner = DataScannerViewController(
            recognizedDataTypes: recognizedDataTypes,
            qualityLevel: .balanced,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        try? scanner.startScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onBarcodeFound: onBarcodeFound, onTextFound: onTextFound)
    }

    class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onBarcodeFound: (String) -> Void
        let onTextFound: (String) -> Void
        private var hasReported = false

        init(onBarcodeFound: @escaping (String) -> Void, onTextFound: @escaping (String) -> Void) {
            self.onBarcodeFound = onBarcodeFound
            self.onTextFound = onTextFound
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !hasReported else { return }

            for item in addedItems {
                switch item {
                case .barcode(let barcode):
                    if let value = barcode.payloadStringValue {
                        hasReported = true
                        onBarcodeFound(value)
                        return
                    }
                case .text(let text):
                    hasReported = true
                    onTextFound(text.transcript)
                    return
                @unknown default:
                    break
                }
            }
        }
    }
}
```

- [ ] **Step 2: Build to verify compilation**

Build the project. Expected: success.

- [ ] **Step 3: Commit**

```bash
git add CookbookInventory/Views/ScannerView.swift
git commit -m "feat: add VisionKit DataScanner wrapper for barcode and OCR"
```

---

### Task 9: Scanner Sheet View

**Files:**
- Create: `CookbookInventory/Views/ScannerSheetView.swift`
- Modify: `CookbookInventory/Views/InventoryListView.swift` — replace scanner placeholder

- [ ] **Step 1: Implement the scanner sheet**

`CookbookInventory/Views/ScannerSheetView.swift`:
```swift
import SwiftUI
import SwiftData

struct ScannerSheetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var scanMode: ScannerView.ScanMode = .barcode
    @State private var isLookingUp = false
    @State private var scannedCookbook: Cookbook?
    @State private var showManualEntry = false
    @State private var lookupFailed = false

    var body: some View {
        NavigationStack {
            Group {
                if let cookbook = scannedCookbook {
                    CookbookDetailView(cookbook: cookbook)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Save") {
                                    try? modelContext.save()
                                    dismiss()
                                }
                            }
                        }
                } else if showManualEntry {
                    let cookbook = makeNewCookbook()
                    CookbookDetailView(cookbook: cookbook)
                        .onAppear { scannedCookbook = cookbook }
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Save") {
                                    try? modelContext.save()
                                    dismiss()
                                }
                            }
                        }
                } else if isLookingUp {
                    ProgressView("Looking up book...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    scannerContent
                }
            }
            .navigationTitle(scannedCookbook != nil ? "Confirm Details" : "Scan Cookbook")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Lookup Failed", isPresented: $lookupFailed) {
                Button("Enter Manually") { showManualEntry = true }
                Button("Try Again") { lookupFailed = false }
            } message: {
                Text("Couldn't find this book online. You can enter the details manually.")
            }
        }
    }

    private var scannerContent: some View {
        VStack(spacing: 0) {
            if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                ScannerView(
                    scanMode: scanMode,
                    onBarcodeFound: { isbn in handleBarcode(isbn) },
                    onTextFound: { text in handleOCRText(text) }
                )
            } else {
                ContentUnavailableView(
                    "Camera Not Available",
                    systemImage: "camera.fill",
                    description: Text("This device doesn't support scanning.")
                )
            }

            VStack(spacing: 12) {
                Picker("Scan Mode", selection: $scanMode) {
                    Text("Barcode").tag(ScannerView.ScanMode.barcode)
                    Text("Text (OCR)").tag(ScannerView.ScanMode.text)
                }
                .pickerStyle(.segmented)

                Button("Type it in") {
                    showManualEntry = true
                }
                .font(.headline)
            }
            .padding()
            .background(Color(.systemBackground))
        }
    }

    private func handleBarcode(_ isbn: String) {
        isLookingUp = true
        Task {
            do {
                let result = try await OpenLibraryService.lookupISBN(isbn)
                let coverData = await OpenLibraryService.fetchCoverImage(isbn: isbn)

                let cookbook = Cookbook(
                    title: result.title,
                    author: result.author,
                    coverPhoto: coverData,
                    isbn: isbn
                )
                modelContext.insert(cookbook)
                scannedCookbook = cookbook
            } catch {
                lookupFailed = true
            }
            isLookingUp = false
        }
    }

    private func handleOCRText(_ text: String) {
        let cookbook = Cookbook(title: text.trimmingCharacters(in: .whitespacesAndNewlines))
        modelContext.insert(cookbook)
        scannedCookbook = cookbook
    }

    private func makeNewCookbook() -> Cookbook {
        let cookbook = Cookbook(title: "")
        modelContext.insert(cookbook)
        return cookbook
    }
}
```

- [ ] **Step 2: Wire up the scanner sheet in InventoryListView**

In `InventoryListView.swift`, replace the scanner sheet placeholder:

Change:
```swift
.sheet(isPresented: $showScanner) {
    Text("Scanner placeholder")
}
```

To:
```swift
.sheet(isPresented: $showScanner) {
    ScannerSheetView()
}
```

- [ ] **Step 3: Add camera usage description to Info.plist**

Add `NSCameraUsageDescription` to the target's Info.plist:
- Key: `Privacy - Camera Usage Description`
- Value: `CookbookInventory uses the camera to scan book barcodes and covers.`

- [ ] **Step 4: Build to verify compilation**

Build the project. Expected: success.

- [ ] **Step 5: Commit**

```bash
git add CookbookInventory/Views/ScannerSheetView.swift CookbookInventory/Views/InventoryListView.swift CookbookInventory/Info.plist
git commit -m "feat: add scanner sheet with barcode, OCR, and manual entry modes"
```

---

### Task 10: Final Integration and Polish

**Files:**
- Modify: `CookbookInventory/Views/ScannerView.swift` — add `ScanMode` Hashable conformance
- Verify: full app flow on simulator

- [ ] **Step 1: Make ScanMode conform to Hashable for Picker**

In `ScannerView.swift`, update the enum:

```swift
enum ScanMode: Hashable {
    case barcode
    case text
}
```

- [ ] **Step 2: Build and run on simulator**

Build and run on iPhone 16 simulator. Verify:
1. Empty state shows with no cookbooks
2. "+" button opens scanner sheet
3. "Type it in" opens manual entry form
4. Saving a manually entered cookbook shows it in the list
5. Tapping a cookbook opens the detail/edit view
6. Search filters by title
7. Grid/list toggle works and persists

- [ ] **Step 3: Commit**

```bash
git add -A
git commit -m "feat: final integration and polish"
```

---

## Self-Review

**Spec coverage:**
- ✅ Data model with all fields
- ✅ Barcode scanning via VisionKit
- ✅ OCR scanning via VisionKit
- ✅ Open Library API lookup
- ✅ Manual entry
- ✅ Confirmation/edit screen after scan
- ✅ List view with large text and metadata
- ✅ Grid view with cover photos
- ✅ View toggle (persisted)
- ✅ Search by title, author, cuisine
- ✅ Cuisine filter chips
- ✅ Floating "+" button
- ✅ iCloud sync via SwiftData + CloudKit
- ✅ Cover photo downsizing
- ✅ Delete cookbook

**Placeholder scan:** No TBDs, TODOs, or incomplete sections.

**Type consistency:** `Cookbook`, `BookLookupResult`, `ScannerView.ScanMode`, `OpenLibraryService` — all names consistent across tasks.
