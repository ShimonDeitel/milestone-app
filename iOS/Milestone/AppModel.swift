import Foundation
import SwiftData
import SwiftUI

/// App state: owns the local SwiftData store, the "me" person and everyone being compared,
/// plus milestone CRUD with the free-tier gate. All data stays on-device.
@MainActor
final class AppModel: ObservableObject {
    let container: ModelContainer
    weak var store: Store?

    /// Free users may keep up to this many milestones; Pro is unlimited.
    static let freeMilestoneLimit = 5

    @Published private(set) var people: [Person] = []
    @Published private(set) var milestones: [Milestone] = []
    let catalog: Catalog

    init(container: ModelContainer) {
        self.container = container
        self.catalog = Catalog.load()
        #if DEBUG
        seedIfRequested()
        #endif
        refresh()
    }

    // MARK: Container (local-only on-device persistence)

    static func makeContainer() -> ModelContainer {
        let schema = Schema([Person.self, Milestone.self])
        let local = ModelConfiguration(schema: schema)
        if let c = try? ModelContainer(for: schema, configurations: local) { return c }
        // Last resort so the app never crashes on launch.
        let mem = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try! ModelContainer(for: schema, configurations: mem)
    }

    // MARK: Derived

    /// The owner ("me") — the first person flagged isMe, else the earliest-created person.
    var me: Person? {
        people.first { $0.isMe } ?? people.min { $0.createdAt < $1.createdAt }
    }

    /// People other than "me" (the comparison candidates).
    var others: [Person] {
        let meID = me?.id
        return people.filter { $0.id != meID }
    }

    var hasOwner: Bool { me != nil }

    var milestoneCount: Int { milestones.count }

    /// True when a free user has hit the milestone cap and must upgrade to add more.
    var milestoneLimitReached: Bool {
        (store?.isPro ?? false) ? false : milestoneCount >= Self.freeMilestoneLimit
    }

    /// Milestones in chronological order (oldest first) for the timeline.
    var timeline: [Milestone] {
        milestones.sorted { $0.date < $1.date }
    }

    // MARK: Fetch / refresh

    func refresh() {
        let ctx = container.mainContext
        people = (try? ctx.fetch(FetchDescriptor<Person>())) ?? []
        milestones = (try? ctx.fetch(FetchDescriptor<Milestone>())) ?? []
    }

    // MARK: Person

    @discardableResult
    func setOwner(name: String, birthdate: Date) -> Person {
        let ctx = container.mainContext
        if let existing = me {
            existing.name = name
            existing.birthdate = birthdate
            existing.isMe = true
            try? ctx.save()
            refresh()
            return existing
        }
        let p = Person(name: name, birthdate: birthdate, isMe: true)
        ctx.insert(p)
        try? ctx.save()
        refresh()
        return p
    }

    /// Add another person to compare against (a Pro feature in the UI).
    @discardableResult
    func addPerson(name: String, birthdate: Date) -> Person {
        let ctx = container.mainContext
        let p = Person(name: name.isEmpty ? "Person" : name, birthdate: birthdate, isMe: false)
        ctx.insert(p)
        try? ctx.save()
        refresh()
        return p
    }

    func deletePerson(_ person: Person) {
        guard !person.isMe else { return } // never delete the owner from here
        let ctx = container.mainContext
        ctx.delete(person)
        try? ctx.save()
        refresh()
    }

    // MARK: Milestone

    /// Adds a milestone. Returns false (and adds nothing) when a free user is at the cap.
    @discardableResult
    func addMilestone(label: String, date: Date, category: String, symbol: String,
                      notify: Bool = false) -> Bool {
        guard !milestoneLimitReached else { return false }
        let ctx = container.mainContext
        let m = Milestone(label: label.isEmpty ? category : label, date: date,
                          category: category, symbol: symbol, notify: notify)
        ctx.insert(m)
        try? ctx.save()
        refresh()
        return true
    }

    func deleteMilestone(_ milestone: Milestone) {
        let ctx = container.mainContext
        ctx.delete(milestone)
        try? ctx.save()
        refresh()
    }

    /// Upcoming milestone anniversaries within the next year, soonest first.
    /// Returns (milestone, nextDate, daysAway, anniversaryNumber).
    func upcomingAnniversaries(from now: Date = .now, within days: Int = 366,
                               calendar: Calendar = .current)
        -> [(milestone: Milestone, date: Date, daysAway: Int, number: Int)] {
        var rows: [(Milestone, Date, Int, Int)] = []
        for m in milestones {
            guard let next = AgeMath.nextAnniversary(of: m.date, after: now, calendar: calendar),
                  let away = AgeMath.daysUntilNextAnniversary(of: m.date, from: now, calendar: calendar),
                  away <= days else { continue }
            let number = AgeMath.upcomingAnniversaryNumber(of: m.date, from: now, calendar: calendar) ?? 0
            rows.append((m, next, away, number))
        }
        return rows.sorted { $0.2 < $1.2 }.map { ($0.0, $0.1, $0.2, $0.3) }
    }

    // MARK: Delete-all (Account Deletion)

    func deleteAllData() {
        let ctx = container.mainContext
        try? ctx.delete(model: Milestone.self)
        try? ctx.delete(model: Person.self)
        try? ctx.save()
        refresh()
    }

    // MARK: DEBUG seeding (compiled out of Release)

    #if DEBUG
    private func seedIfRequested() {
        let env = ProcessInfo.processInfo.environment
        guard env["MILESTONE_SEED"] == "1" else { return }
        let ctx = container.mainContext
        let existing = (try? ctx.fetch(FetchDescriptor<Person>())) ?? []
        guard existing.isEmpty else { return }
        let cal = Calendar.current
        let birth = cal.date(from: DateComponents(year: 1992, month: 5, day: 14)) ?? .now
        ctx.insert(Person(name: "Alex", birthdate: birth, isMe: true))
        ctx.insert(Person(name: "Sam",
                          birthdate: cal.date(from: DateComponents(year: 1990, month: 11, day: 2)) ?? .now,
                          isMe: false))
        let events: [(String, DateComponents, String, String)] = [
            ("Graduated school", DateComponents(year: 2014, month: 6, day: 20), "Education", "graduationcap.fill"),
            ("Started first job", DateComponents(year: 2014, month: 9, day: 1), "Career", "briefcase.fill"),
            ("Moved to a new home", DateComponents(year: 2018, month: 3, day: 15), "Home", "house.fill")
        ]
        for (label, dc, cat, sym) in events {
            ctx.insert(Milestone(label: label, date: cal.date(from: dc) ?? .now, category: cat, symbol: sym))
        }
        try? ctx.save()
    }
    #endif
}
