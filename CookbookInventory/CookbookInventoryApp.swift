import SwiftUI
import SwiftData

@main
struct CookbookInventoryApp: App {
    var body: some Scene {
        WindowGroup {
            InventoryListView()
                .tint(Color("AppTeal"))
                .preferredColorScheme(.light)
        }
        .modelContainer(for: Cookbook.self)
    }
}
