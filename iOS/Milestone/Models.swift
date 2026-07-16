import Foundation
import SwiftData

/// A person whose age is tracked. The owner is the first person added ("isMe" = true).
/// Stored locally on-device via SwiftData. All properties have defaults and there are
/// no unique constraints.
@Model
final class Person {
    var id: UUID = UUID()
    var name: String = ""
    var birthdate: Date = Date.now
    var isMe: Bool = false
    var createdAt: Date = Date.now

    init(id: UUID = UUID(), name: String = "", birthdate: Date = .now,
         isMe: Bool = false, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.birthdate = birthdate
        self.isMe = isMe
        self.createdAt = createdAt
    }
}

/// A dated life event on the timeline (graduation, new job, a move, a wedding…).
/// `symbol` is an SF Symbol name; `category` is a free-form label.
@Model
final class Milestone {
    var id: UUID = UUID()
    var label: String = ""
    var date: Date = Date.now
    var category: String = "Personal"
    var symbol: String = "star.fill"
    var notify: Bool = false
    var createdAt: Date = Date.now

    init(id: UUID = UUID(), label: String = "", date: Date = .now,
         category: String = "Personal", symbol: String = "star.fill",
         notify: Bool = false, createdAt: Date = .now) {
        self.id = id
        self.label = label
        self.date = date
        self.category = category
        self.symbol = symbol
        self.notify = notify
        self.createdAt = createdAt
    }
}
