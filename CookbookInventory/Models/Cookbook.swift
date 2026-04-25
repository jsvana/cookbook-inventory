import Foundation
import SwiftData

@Model
final class Cookbook {
    var title: String
    var author: String?
    var coverPhoto: Data?
    var isbn: String?
    var cuisineType: String?
    var location: String?
    var notes: String?
    var hasTriedRecipes: Bool
    var dateAdded: Date
    var tags: [String]
    var publisher: String?
    var publishedDate: String?
    var edition: String?

    init(
        title: String,
        author: String? = nil,
        coverPhoto: Data? = nil,
        isbn: String? = nil,
        cuisineType: String? = nil,
        location: String? = nil,
        notes: String? = nil,
        hasTriedRecipes: Bool = false,
        tags: [String] = [],
        publisher: String? = nil,
        publishedDate: String? = nil,
        edition: String? = nil
    ) {
        self.title = title
        self.author = author
        self.coverPhoto = coverPhoto
        self.isbn = isbn
        self.cuisineType = cuisineType
        self.location = location
        self.notes = notes
        self.hasTriedRecipes = hasTriedRecipes
        self.dateAdded = Date.now
        self.tags = tags
        self.publisher = publisher
        self.publishedDate = publishedDate
        self.edition = edition
    }
}
