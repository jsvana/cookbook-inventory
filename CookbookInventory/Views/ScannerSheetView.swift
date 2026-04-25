import SwiftUI
import SwiftData
import VisionKit

struct ScannerSheetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var scanMode: ScannerView.ScanMode = .barcode
    @State private var isLookingUp = false
    @State private var scannedCookbook: Cookbook?
    @State private var showManualEntry = false
    @State private var lookupFailed = false
    @State private var searchResults: [BookLookupResult] = []
    @State private var showSearchResults = false
    @State private var searchQuery = ""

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
                    ProgressView()
                        .onAppear {
                            let cookbook = Cookbook(title: "")
                            modelContext.insert(cookbook)
                            scannedCookbook = cookbook
                        }
                } else if showSearchResults {
                    searchResultsView
                } else if isLookingUp {
                    ProgressView("Looking up book...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    scannerContent
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Book Not Found", isPresented: $lookupFailed) {
                Button("Enter Manually") { showManualEntry = true }
                Button("Try Again") { lookupFailed = false }
            } message: {
                Text("Couldn't find this book. You can enter the details manually.")
            }
        }
    }

    private var navigationTitle: String {
        if scannedCookbook != nil { return "Confirm Details" }
        if showSearchResults { return "Select Book" }
        return "Scan Cookbook"
    }

    private var searchResultsView: some View {
        List {
            Section {
                Text("Results for \"\(searchQuery)\"")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ForEach(Array(searchResults.enumerated()), id: \.offset) { _, result in
                Button {
                    selectSearchResult(result)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(result.title)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.primary)
                        if let author = result.author {
                            Text(author)
                                .font(.system(size: 15))
                                .foregroundStyle(.secondary)
                        }
                        if let cuisine = result.cuisineType {
                            Text(cuisine)
                                .font(.system(size: 13))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            Section {
                Button("Enter Manually Instead") {
                    showSearchResults = false
                    showManualEntry = true
                }
            }
        }
    }

    private var scannerContent: some View {
        VStack(spacing: 0) {
            if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                ZStack(alignment: .bottom) {
                    ScannerView(
                        scanMode: scanMode,
                        onBarcodeFound: { isbn in
                            Task { @MainActor in
                                handleBarcode(isbn)
                            }
                        },
                        onTextFound: { text in
                            Task { @MainActor in
                                handleOCRText(text)
                            }
                        }
                    )
                    .id(scanMode)

                    if scanMode == .text {
                        Text("Tap on the book title to select it")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .padding(.bottom, 12)
                    }
                }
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
                let result = try await GoogleBooksService.lookupISBN(isbn)
                var coverData: Data?
                if let coverURL = result.coverImageURL {
                    coverData = await GoogleBooksService.fetchCoverImage(from: coverURL)
                }

                let cookbook = Cookbook(
                    title: result.title,
                    author: result.author,
                    coverPhoto: coverData,
                    isbn: isbn,
                    cuisineType: result.cuisineType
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
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        searchQuery = query
        isLookingUp = true
        Task {
            do {
                let results = try await GoogleBooksService.searchByTitle(query)
                if results.isEmpty {
                    lookupFailed = true
                } else {
                    searchResults = results
                    showSearchResults = true
                }
            } catch {
                lookupFailed = true
            }
            isLookingUp = false
        }
    }

    private func selectSearchResult(_ result: BookLookupResult) {
        isLookingUp = true
        showSearchResults = false
        Task {
            var coverData: Data?
            if let coverURL = result.coverImageURL {
                coverData = await GoogleBooksService.fetchCoverImage(from: coverURL)
            }

            let cookbook = Cookbook(
                title: result.title,
                author: result.author,
                coverPhoto: coverData,
                cuisineType: result.cuisineType
            )
            modelContext.insert(cookbook)
            scannedCookbook = cookbook
            isLookingUp = false
        }
    }
}
