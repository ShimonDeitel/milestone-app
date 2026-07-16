import XCTest
import SwiftData
import StoreKit
@testable import Milestone

/// Tests for the app state: owner setup, the free-tier milestone cap, person comparison,
/// upcoming anniversaries, the bundled catalog, and StoreKit defaults.
@MainActor
final class AppModelTests: XCTestCase {

    private func memoryModel() -> ModelContainer {
        try! ModelContainer(for: Person.self, Milestone.self,
                            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    private func model() -> AppModel { AppModel(container: memoryModel()) }

    func testSetOwnerCreatesThenUpdatesSingleMe() {
        let m = model()
        XCTAssertFalse(m.hasOwner)
        let birth = Date(timeIntervalSince1970: 0)
        m.setOwner(name: "Alex", birthdate: birth)
        XCTAssertTrue(m.hasOwner)
        XCTAssertEqual(m.me?.name, "Alex")
        XCTAssertEqual(m.people.filter { $0.isMe }.count, 1)

        // Calling again edits the same owner, never creating a second "me".
        m.setOwner(name: "Alexandra", birthdate: birth)
        XCTAssertEqual(m.me?.name, "Alexandra")
        XCTAssertEqual(m.people.filter { $0.isMe }.count, 1)
    }

    func testFreeMilestoneCapBlocksSixth() {
        let m = model()
        m.setOwner(name: "A", birthdate: .now)
        // No store => not Pro => cap of 5 applies.
        for i in 0..<AppModel.freeMilestoneLimit {
            XCTAssertTrue(m.addMilestone(label: "M\(i)", date: .now, category: "Personal", symbol: "star.fill"))
        }
        XCTAssertTrue(m.milestoneLimitReached)
        XCTAssertFalse(m.addMilestone(label: "Overflow", date: .now, category: "Personal", symbol: "star.fill"))
        XCTAssertEqual(m.milestoneCount, AppModel.freeMilestoneLimit)
    }

    func testAddAndDeletePerson() {
        let m = model()
        m.setOwner(name: "Me", birthdate: .now)
        let other = m.addPerson(name: "Sam", birthdate: .now)
        XCTAssertEqual(m.others.count, 1)
        XCTAssertEqual(m.others.first?.name, "Sam")
        m.deletePerson(other)
        XCTAssertEqual(m.others.count, 0)
    }

    func testDeletePersonNeverRemovesOwner() {
        let m = model()
        m.setOwner(name: "Me", birthdate: .now)
        if let me = m.me { m.deletePerson(me) }
        XCTAssertTrue(m.hasOwner, "owner must not be deletable via deletePerson")
    }

    func testUpcomingAnniversariesSortedByDaysAway() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = cal.date(from: DateComponents(year: 2024, month: 6, day: 1))!
        let m = model()
        m.setOwner(name: "Me", birthdate: now)
        // Two milestones: one anniversary on Jun 10, one on Dec 25 (same year).
        m.addMilestone(label: "Near", date: cal.date(from: DateComponents(year: 2010, month: 6, day: 10))!,
                       category: "Personal", symbol: "star.fill")
        m.addMilestone(label: "Far", date: cal.date(from: DateComponents(year: 2010, month: 12, day: 25))!,
                       category: "Personal", symbol: "star.fill")
        let rows = m.upcomingAnniversaries(from: now, calendar: cal)
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(rows.first?.milestone.label, "Near")
        XCTAssertLessThan(rows[0].daysAway, rows[1].daysAway)
    }

    func testDeleteAllDataClearsEverything() {
        let m = model()
        m.setOwner(name: "Me", birthdate: .now)
        m.addMilestone(label: "X", date: .now, category: "Personal", symbol: "star.fill")
        m.addPerson(name: "Sam", birthdate: .now)
        m.deleteAllData()
        XCTAssertFalse(m.hasOwner)
        XCTAssertEqual(m.milestoneCount, 0)
        XCTAssertTrue(m.people.isEmpty)
    }

    func testCatalogLoadsBundledCategories() {
        let cat = Catalog.load(bundle: .main)
        XCTAssertFalse(cat.categories.isEmpty)
        // The bundled categories.json includes Education with a graduation cap symbol.
        XCTAssertEqual(cat.symbol(for: "Education"), "graduationcap.fill")
        // Unknown category falls back to a safe default symbol.
        XCTAssertEqual(cat.symbol(for: "Nonexistent"), "star.fill")
    }

    func testStoreStartsLockedAtRightPrice() async {
        let store = Store()
        try? await Task.sleep(for: .seconds(0.3))
        XCTAssertEqual(Store.productID, "milestone_pro_unlock")
        XCTAssertEqual(store.displayPrice, "$0.99")
        XCTAssertFalse(store.isPro, "Pro must start locked")
    }
}
