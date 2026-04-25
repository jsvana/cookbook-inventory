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
                    "publisher": "Scribner",
                    "publishedDate": "2006-11-01",
                    "pageCount": 1152,
                    "industryIdentifiers": [
                        {"type": "ISBN_13", "identifier": "9780743246262"},
                        {"type": "ISBN_10", "identifier": "0743246268"}
                    ],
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
        #expect(result.publisher == "Scribner")
        #expect(result.publishedDate == "2006-11-01")
        #expect(result.pageCount == 1152)
        #expect(result.isbn == "9780743246262")
        #expect(result.coverImageURL?.absoluteString == "https://books.google.com/books/content?id=abc123")
    }

    @Test func editionSummary() {
        let result = BookLookupResult(
            title: "Test",
            author: nil,
            cuisineType: nil,
            coverImageURL: nil,
            publisher: "Scribner",
            publishedDate: "2006",
            pageCount: 500,
            isbn: nil
        )
        #expect(result.editionSummary == "Scribner · 2006 · 500 pages")
    }

    @Test func editionSummaryPartial() {
        let result = BookLookupResult(
            title: "Test",
            author: nil,
            cuisineType: nil,
            coverImageURL: nil,
            publisher: nil,
            publishedDate: "1975",
            pageCount: nil,
            isbn: nil
        )
        #expect(result.editionSummary == "1975")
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

    @Test func parseSearchResultsMultipleEditions() throws {
        let json = """
        {
            "items": [
                {
                    "volumeInfo": {
                        "title": "Joy of Cooking",
                        "authors": ["Irma S. Rombauer"],
                        "publisher": "Scribner",
                        "publishedDate": "2006",
                        "pageCount": 1152
                    }
                },
                {
                    "volumeInfo": {
                        "title": "Joy of Cooking",
                        "authors": ["Irma S. Rombauer"],
                        "publisher": "Bobbs-Merrill",
                        "publishedDate": "1975",
                        "pageCount": 915
                    }
                }
            ]
        }
        """.data(using: .utf8)!

        let results = try GoogleBooksService.parseSearchResults(json)

        #expect(results.count == 2)
        #expect(results[0].publisher == "Scribner")
        #expect(results[1].publisher == "Bobbs-Merrill")
        #expect(results[0].editionSummary == "Scribner · 2006 · 1152 pages")
        #expect(results[1].editionSummary == "Bobbs-Merrill · 1975 · 915 pages")
    }
}
