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
