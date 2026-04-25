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
