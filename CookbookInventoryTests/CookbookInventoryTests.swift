import Testing
import Foundation
@testable import CookbookInventory

@Suite struct CookbookTests {
    @Test func createCookbookWithDefaults() {
        let cookbook = Cookbook(title: "Test Book")

        #expect(cookbook.title == "Test Book")
        #expect(cookbook.author == nil)
        #expect(cookbook.coverPhoto == nil)
        #expect(cookbook.isbn == nil)
        #expect(cookbook.cuisineType == nil)
        #expect(cookbook.location == nil)
        #expect(cookbook.notes == nil)
        #expect(cookbook.hasTriedRecipes == false)
        #expect(cookbook.tags.isEmpty)
        #expect(cookbook.dateAdded <= Date.now)
    }

    @Test func createCookbookWithAllFields() {
        let photoData = Data([0xFF, 0xD8, 0xFF])
        let cookbook = Cookbook(
            title: "Italian Classics",
            author: "Marcella Hazan",
            coverPhoto: photoData,
            isbn: "9780394584041",
            cuisineType: "Italian",
            location: "Kitchen shelf",
            notes: "Mom's favorite",
            hasTriedRecipes: true,
            tags: ["italian", "classic"]
        )

        #expect(cookbook.title == "Italian Classics")
        #expect(cookbook.author == "Marcella Hazan")
        #expect(cookbook.coverPhoto == photoData)
        #expect(cookbook.isbn == "9780394584041")
        #expect(cookbook.cuisineType == "Italian")
        #expect(cookbook.location == "Kitchen shelf")
        #expect(cookbook.notes == "Mom's favorite")
        #expect(cookbook.hasTriedRecipes == true)
        #expect(cookbook.tags == ["italian", "classic"])
    }
}
