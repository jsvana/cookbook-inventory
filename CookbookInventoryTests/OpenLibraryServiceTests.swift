import Testing
import Foundation
@testable import CookbookInventory

@Suite struct GoogleBooksServiceTests {
    @Test func parseValidResponse() throws {
        let json = """
        {
            "kind": "books#volumes",
            "totalItems": 1,
            "items": [{
                "volumeInfo": {
                    "title": "The Joy of Cooking",
                    "authors": ["Irma S. Rombauer", "Marion Rombauer Becker"],
                    "categories": ["Cooking"],
                    "imageLinks": {
                        "thumbnail": "http://books.google.com/books/content?id=abc123"
                    }
                }
            }]
        }
        """.data(using: .utf8)!

        let result = try GoogleBooksService.parseResponse(json)

        #expect(result.title == "The Joy of Cooking")
        #expect(result.author == "Irma S. Rombauer, Marion Rombauer Becker")
        #expect(result.cuisineType == "Cooking")
        #expect(result.coverImageURL?.absoluteString == "https://books.google.com/books/content?id=abc123")
    }

    @Test func parseResponseWithNoResults() {
        let json = """
        {
            "kind": "books#volumes",
            "totalItems": 0
        }
        """.data(using: .utf8)!

        #expect(throws: GoogleBooksService.LookupError.self) {
            try GoogleBooksService.parseResponse(json)
        }
    }

    @Test func parseSearchResults() throws {
        let json = """
        {
            "items": [
                {"volumeInfo": {"title": "Book One", "authors": ["Author A"]}},
                {"volumeInfo": {"title": "Book Two"}}
            ]
        }
        """.data(using: .utf8)!

        let results = try GoogleBooksService.parseSearchResults(json)

        #expect(results.count == 2)
        #expect(results[0].title == "Book One")
        #expect(results[0].author == "Author A")
        #expect(results[1].title == "Book Two")
        #expect(results[1].author == nil)
    }

    @Test func parseMinimalVolume() throws {
        let json = """
        {
            "items": [{
                "volumeInfo": {
                    "title": "Simple Book"
                }
            }]
        }
        """.data(using: .utf8)!

        let result = try GoogleBooksService.parseResponse(json)

        #expect(result.title == "Simple Book")
        #expect(result.author == nil)
        #expect(result.cuisineType == nil)
        #expect(result.coverImageURL == nil)
    }
}
