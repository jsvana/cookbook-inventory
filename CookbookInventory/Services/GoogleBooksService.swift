import Foundation

struct BookLookupResult: Sendable {
    let title: String
    let author: String?
    let cuisineType: String?
    let coverImageURL: URL?
    let publisher: String?
    let publishedDate: String?
    let pageCount: Int?
    let isbn: String?
    let edition: String?

    var editionSummary: String? {
        var parts: [String] = []
        if let publisher { parts.append(publisher) }
        if let publishedDate { parts.append(publishedDate) }
        if let edition { parts.append(edition) }
        if let pageCount { parts.append("\(pageCount) pages") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

enum GoogleBooksService {
    private static let apiKey = Secrets.googleBooksAPIKey

    static func lookupISBN(_ isbn: String) async throws -> BookLookupResult {
        let cleaned = isbn.replacingOccurrences(of: "-", with: "")
        let url = URL(string: "https://www.googleapis.com/books/v1/volumes?q=isbn:\(cleaned)&key=\(apiKey)")!
        let (data, response) = try await URLSession.shared.data(from: url)
        try checkHTTPResponse(response)
        return try parseResponse(data)
    }

    static func searchByTitle(_ title: String) async throws -> [BookLookupResult] {
        let query = title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? title
        let url = URL(string: "https://www.googleapis.com/books/v1/volumes?q=\(query)&maxResults=10&key=\(apiKey)")!
        let (data, response) = try await URLSession.shared.data(from: url)
        try checkHTTPResponse(response)
        return try parseSearchResults(data)
    }

    private static func checkHTTPResponse(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { return }
        if http.statusCode == 429 {
            throw LookupError.rateLimited
        } else if http.statusCode >= 400 {
            throw LookupError.serverError(http.statusCode)
        }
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
                let secure = thumbnail.replacingOccurrences(of: "http://", with: "https://")
                coverURL = URL(string: secure)
            }

            let publisher = volumeInfo["publisher"] as? String
            let publishedDate = volumeInfo["publishedDate"] as? String
            let pageCount = volumeInfo["pageCount"] as? Int
            let edition = volumeInfo["subtitle"] as? String

            // Extract ISBN from industryIdentifiers
            var isbn: String?
            if let identifiers = volumeInfo["industryIdentifiers"] as? [[String: String]] {
                isbn = identifiers.first(where: { $0["type"] == "ISBN_13" })?["identifier"]
                    ?? identifiers.first(where: { $0["type"] == "ISBN_10" })?["identifier"]
            }

            return BookLookupResult(
                title: title,
                author: author,
                cuisineType: cuisineType,
                coverImageURL: coverURL,
                publisher: publisher,
                publishedDate: publishedDate,
                pageCount: pageCount,
                isbn: isbn,
                edition: edition
            )
        }
    }

    static func fetchCoverImage(from url: URL) async -> Data? {
        guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
        return ImageUtils.downsizedJPEGData(from: data)
    }

    enum LookupError: Error, LocalizedError {
        case notFound
        case rateLimited
        case serverError(Int)

        var errorDescription: String? {
            switch self {
            case .notFound: "No results found for this book."
            case .rateLimited: "Too many lookups. Please wait a moment and try again."
            case .serverError(let code): "Server error (\(code)). Please try again."
            }
        }
    }
}
