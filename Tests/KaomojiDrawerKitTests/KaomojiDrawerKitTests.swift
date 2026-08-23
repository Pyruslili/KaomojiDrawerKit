import XCTest
@testable import KaomojiDrawerKit

final class KaomojiDrawerKitTests: XCTestCase {
    @MainActor
    func testBundledLibraryLoadsWithoutExcludedCategories() {
        let categories = KaomojiLibraryStore.bundledCategories()
        XCTAssertFalse(categories.isEmpty)
        XCTAssertFalse(categories.contains { $0.name == "邪恶反派" })
        XCTAssertFalse(categories.contains { $0.name == "兴奋" })
        XCTAssertGreaterThan(categories.flatMap(\.items).count, 100)
    }

    @MainActor
    func testAddAndDeletePersist() {
        let suite = "KaomojiDrawerKitTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let key = "test.library"
        let store = KaomojiLibraryStore(
            categories: [KaomojiCategory(name: "Cute", items: ["(˶ᵔ ᵕ ᵔ˶)"])],
            storageKey: key,
            defaults: defaults
        )
        store.add("(づ￣ ³￣)づ～", to: "Cute")

        let restored = KaomojiLibraryStore(storageKey: key, defaults: defaults)
        XCTAssertTrue(restored.categories[0].items.contains("(づ￣ ³￣)づ～"))

        restored.delete("(づ￣ ³￣)づ～", from: "Cute")
        XCTAssertFalse(restored.categories[0].items.contains("(づ￣ ³￣)づ～"))
    }
}
