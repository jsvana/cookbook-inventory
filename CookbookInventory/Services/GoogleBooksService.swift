import Foundation

struct BookLookupResult: Sendable {
    let title: String
    let author: String?
    let cuisineType: String?
    let coverImageURL: URL?
}

enum GoogleBooksService {
    static func lookupISBN(_ isbn: String) async throws -> BookLookupResult {
        let query = isbn.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? isbn
        let url = URL(string: "https://www.googleapis.com/books/v1/volumes?q=isbn:\(query)")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try parseResponse(data)
    }

    static func searchByTitle(_ title: String) async throws -> [BookLookupResult] {
        let query = title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? title
        let url = URL(string: "https://www.googleapis.com/books/v1/volumes?q=\(query)&maxResults=5")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try parseSearchResults(data)
    }

    static func parseResponse(_ data: Data) throws -> BookLookupResult {
        let results = try parseSearchResults(data)
        guard let first = results.first else {
            throw LookupError.notFound
        }
        return first
    }

    static func parseSearchResults(_ data: Data) throws -> [BookLookupResult] {
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]

        guard let items = json["items"] as? [[String: Any]] else {
            return []
        }

        return items.compactMap { item -> BookLookupResult? in
            guard let volumeInfo = item["volumeInfo"] as? [String: Any],
                  let title = volumeInfo["title"] as? String else {
                return nil
            }

            let authors = volumeInfo["authors"] as? [String]
            let author = authors?.joined(separator: ", ")

            let categories = volumeInfo["categories"] as? [String]
            let cuisineType = categories?.first

            var coverURL: URL?
            if let imageLinks = volumeInfo["imageLinks"] as? [String: String],
               let thumbnail = imageLinks["thumbnail"] {
                // Google Books returns http URLs; upgrade to https
                let secure = thumbnail.replacingOccurrences(of: "http://", with: "https://")
                coverURL = URL(string: secure)
            }

            return BookLookupResult(
                title: title,
                author: author,
                cuisineType: cuisineType,
                coverImageURL: coverURL
            )
        }
    }

    static func fetchCoverImage(from url: URL) async -> Data? {
        guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
        return ImageUtils.downsizedJPEGData(from: data)
    }

    enum LookupError: Error {
        case notFound
    }
}
