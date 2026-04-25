import SwiftUI
import VisionKit

struct ScannerView: UIViewControllerRepresentable {
    let scanMode: ScanMode
    let onBarcodeFound: @Sendable (String) -> Void
    let onTextFound: @Sendable (String) -> Void

    enum ScanMode: Hashable {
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

    @MainActor
    class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onBarcodeFound: @Sendable (String) -> Void
        let onTextFound: @Sendable (String) -> Void
        private var hasReported = false

        init(onBarcodeFound: @escaping @Sendable (String) -> Void, onTextFound: @escaping @Sendable (String) -> Void) {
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
