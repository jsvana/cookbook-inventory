import SwiftUI
import SwiftData
import VisionKit
import Vision

enum AddMode: Hashable {
    case barcode
    case search
    case photo
}

struct ScannerSheetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Cookbook.dateAdded, order: .reverse) private var recentCookbooks: [Cookbook]
    @State private var addMode: AddMode = .barcode
    @State private var isLookingUp = false
    @State private var scannedCookbook: Cookbook?
    @State private var showManualEntry = false
    @State private var lookupFailed = false
    @State private var lookupErrorMessage = ""
    @State private var searchResults: [BookLookupResult] = []
    @State private var showSearchResults = false
    @State private var searchQuery = ""
    @State private var capturedPhoto: Data?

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
                            let cookbook = Cookbook(
                                title: "",
                                location: recentCookbooks.first?.location
                            )
                            modelContext.insert(cookbook)
                            scannedCookbook = cookbook
                        }
                } else if showSearchResults {
                    searchResultsView
                } else if isLookingUp {
                    ProgressView("Looking up book...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    mainContent
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Lookup Issue", isPresented: $lookupFailed) {
                Button("Enter Manually") { showManualEntry = true }
                Button("Try Again") { lookupFailed = false }
            } message: {
                Text(lookupErrorMessage)
            }
        }
    }

    private var navigationTitle: String {
        if scannedCookbook != nil { return "Confirm Details" }
        if showSearchResults { return "Select Edition" }
        return "Add Cookbook"
    }

    // MARK: - Search Results (with edition info)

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
                    HStack(spacing: 12) {
                        // Thumbnail
                        if result.coverImageURL != nil {
                            AsyncImage(url: result.coverImageURL) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Rectangle().fill(Color("AppBlush"))
                            }
                            .frame(width: 50, height: 70)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(result.title)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                            if let author = result.author {
                                Text(author)
                                    .font(.system(size: 14))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            if let edition = result.editionSummary {
                                Text(edition)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.tertiary)
                                    .lineLimit(1)
                            }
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

    // MARK: - Main Content (mode switcher)

    private var mainContent: some View {
        VStack(spacing: 0) {
            // Mode-specific content
            Group {
                switch addMode {
                case .barcode:
                    barcodeContent
                case .search:
                    searchContent
                case .photo:
                    photoContent
                }
            }
            .frame(maxHeight: .infinity)

            // Mode picker + manual entry
            VStack(spacing: 12) {
                Picker("Add Mode", selection: $addMode) {
                    Text("Barcode").tag(AddMode.barcode)
                    Text("Search").tag(AddMode.search)
                    Text("Photo").tag(AddMode.photo)
                }
                .pickerStyle(.segmented)

                Button("Enter manually") {
                    showManualEntry = true
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(.systemBackground))
        }
    }

    // MARK: - Barcode Mode

    private var barcodeContent: some View {
        Group {
            if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                ScannerView(
                    scanMode: .barcode,
                    onBarcodeFound: { isbn in
                        Task { @MainActor in handleBarcode(isbn) }
                    },
                    onTextFound: { _ in }
                )
            } else {
                ContentUnavailableView(
                    "Camera Not Available",
                    systemImage: "camera.fill",
                    description: Text("This device doesn't support scanning.")
                )
            }
        }
    }

    // MARK: - Search Mode

    @State private var searchFieldText = ""

    private var searchContent: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(Color("AppSteelBlue"))

            Text("Search by Title")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color("AppTeal"))

            Text("Type the book title and we'll find it for you")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            HStack {
                TextField("e.g. Joy of Cooking", text: $searchFieldText)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.search)
                    .onSubmit { performTitleSearch(searchFieldText) }

                Button {
                    performTitleSearch(searchFieldText)
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 36)
                        .background(Color("AppTeal"))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .disabled(searchFieldText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal, 24)

            Spacer()
            Spacer()
        }
    }

    // MARK: - Photo Mode (snap cover → OCR → search)

    @State private var showCamera = false
    @State private var photoYearFilter = ""

    private var photoContent: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "camera.viewfinder")
                .font(.system(size: 48))
                .foregroundStyle(Color("AppSteelBlue"))

            Text("Snap the Cover")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color("AppTeal"))

            Text("Take a photo of the cover or title page.\nWe'll read the title, match the cover, and search.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            HStack {
                TextField("Year (optional)", text: $photoYearFilter)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
                    .frame(width: 140)
                Text("Filters results by publication year")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 24)

            Button {
                showCamera = true
            } label: {
                Label("Take Photo", systemImage: "camera.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(Color("AppTeal"))
                    .clipShape(Capsule())
            }

            Spacer()
            Spacer()
        }
        .sheet(isPresented: $showCamera) {
            CameraCapture { imageData in
                Task { @MainActor in
                    showCamera = false
                    if let imageData {
                        capturedPhoto = imageData
                        processPhoto(imageData)
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func showError(_ error: Error) {
        lookupErrorMessage = error.localizedDescription
        lookupFailed = true
    }

    private func showError(_ message: String) {
        lookupErrorMessage = message
        lookupFailed = true
    }

    private func handleBarcode(_ isbn: String) {
        isLookingUp = true
        Task {
            do {
                let result = try await GoogleBooksService.lookupISBN(isbn)
                await createCookbook(from: result, isbn: isbn)
            } catch {
                showError(error)
            }
            isLookingUp = false
        }
    }

    private func performTitleSearch(_ text: String) {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        searchQuery = query
        isLookingUp = true
        Task {
            do {
                let results = try await GoogleBooksService.searchByTitle(query)
                if results.isEmpty {
                    showError("No results found for \"\(query)\".")
                } else {
                    searchResults = results
                    showSearchResults = true
                }
            } catch {
                showError(error)
            }
            isLookingUp = false
        }
    }

    private func processPhoto(_ imageData: Data) {
        isLookingUp = true
        Task {
            let extractedText = await recognizeText(in: imageData)
            if let title = extractedText, !title.isEmpty {
                searchQuery = title
                do {
                    var results = try await GoogleBooksService.searchByTitle(title)

                    // Filter by year if specified
                    let yearFilter = photoYearFilter.trimmingCharacters(in: .whitespaces)
                    if !yearFilter.isEmpty {
                        results = results.filter { result in
                            result.publishedDate?.contains(yearFilter) ?? false
                        }
                    }

                    // Rank by cover image similarity
                    results = await rankBySimilarity(results: results, referenceImage: imageData)

                    if results.isEmpty {
                        let msg = yearFilter.isEmpty
                            ? "No results found for \"\(title)\"."
                            : "No results found for \"\(title)\" published in \(yearFilter)."
                        showError(msg)
                    } else {
                        searchResults = results
                        showSearchResults = true
                    }
                } catch {
                    showError(error)
                }
            } else {
                showError("Couldn't read any text from the photo.")
            }
            isLookingUp = false
        }
    }

    private func rankBySimilarity(results: [BookLookupResult], referenceImage: Data) async -> [BookLookupResult] {
        guard let refPrint = featurePrint(from: referenceImage) else { return results }

        var scored: [(result: BookLookupResult, score: Float)] = []

        for result in results {
            var similarity: Float = 0
            if let coverURL = result.coverImageURL,
               let (data, _) = try? await URLSession.shared.data(from: coverURL),
               let coverPrint = featurePrint(from: data) {
                var distance: Float = 0
                try? refPrint.computeDistance(&distance, to: coverPrint)
                // Lower distance = more similar; invert for sorting
                similarity = 1.0 / (1.0 + distance)
            }
            scored.append((result, similarity))
        }

        return scored.sorted { $0.score > $1.score }.map(\.result)
    }

    private func featurePrint(from imageData: Data) -> VNFeaturePrintObservation? {
        guard let uiImage = UIImage(data: imageData),
              let cgImage = uiImage.cgImage else { return nil }

        let request = VNGenerateImageFeaturePrintRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage)
        try? handler.perform([request])
        return request.results?.first
    }

    private func recognizeText(in imageData: Data) async -> String? {
        guard let uiImage = UIImage(data: imageData),
              let cgImage = uiImage.cgImage else { return nil }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: nil)
                    return
                }
                let sorted = observations.sorted { $0.boundingBox.height > $1.boundingBox.height }
                let topTexts = sorted.prefix(3).compactMap { $0.topCandidates(1).first?.string }
                let combined = topTexts.joined(separator: " ")
                continuation.resume(returning: combined.isEmpty ? nil : combined)
            }
            request.recognitionLevel = .accurate

            let handler = VNImageRequestHandler(cgImage: cgImage)
            try? handler.perform([request])
        }
    }

    private func selectSearchResult(_ result: BookLookupResult) {
        isLookingUp = true
        showSearchResults = false
        Task {
            await createCookbook(from: result, isbn: result.isbn)
            isLookingUp = false
        }
    }

    private func createCookbook(from result: BookLookupResult, isbn: String?) async {
        var coverData: Data?
        if let coverURL = result.coverImageURL {
            coverData = await GoogleBooksService.fetchCoverImage(from: coverURL)
        }
        // If we captured a photo and there's no API cover, use the captured photo
        if coverData == nil, let capturedPhoto {
            coverData = ImageUtils.downsizedJPEGData(from: capturedPhoto)
        }

        let lastLocation = recentCookbooks.first?.location

        let cookbook = Cookbook(
            title: result.title,
            author: result.author,
            coverPhoto: coverData,
            isbn: isbn,
            cuisineType: result.cuisineType,
            location: lastLocation,
            publisher: result.publisher,
            publishedDate: result.publishedDate,
            edition: result.edition
        )
        modelContext.insert(cookbook)
        scannedCookbook = cookbook
    }
}
