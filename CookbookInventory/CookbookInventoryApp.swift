import SwiftUI
import SwiftData

@main
struct CookbookInventoryApp: App {
    var body: some Scene {
        WindowGroup {
            InventoryListView()
        }
        .modelContainer(for: Cookbook.self)
    }
}
