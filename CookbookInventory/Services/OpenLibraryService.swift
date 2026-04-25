import Foundation

struct BookLookupResult: Sendable {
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
