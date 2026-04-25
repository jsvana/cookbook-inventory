import SwiftUI
import SwiftData

@main
struct CookbookInventoryApp: App {
    var body: some Scene {
        WindowGroup {
            Text("Cookbook Inventory")
        }
        .modelContainer(for: Cookbook.self)
    }
}
