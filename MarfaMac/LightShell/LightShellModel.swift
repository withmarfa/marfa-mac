#if DEBUG
import Foundation
import Observation

/// What the light shell's Items page lists, read from the library once for each change and never in a view's body.
/// A prototype of frame FD2 on the Marfa app shell canvas: it reads and writes nothing.
@Observable
final class LightShellModel {
    struct Chip: Identifiable, Hashable {
        /// Nil for All.
        let type: TypeID?
        let label: String
        let count: Int
        var id: String { type?.rawValue ?? "" }
    }

    struct Row: Identifiable, Hashable {
        let id: ItemID
        let icon: String?
        let title: String
        let context: String?
        let tier: Tier
        let type: String
        let source: String
        let time: String
    }

    struct Day: Identifiable, Hashable {
        let id: Date
        let title: String
        let rows: [Row]
    }

    struct Basis: Hashable {
        var content: Int
        var membership: Int
        var names: Int
        var chosen: TypeID?
        var query: String
    }

    var chosen: TypeID?
    var query = ""
    private(set) var chips: [Chip] = []
    /// The types past the chips, for More.
    private(set) var more: [Chip] = []
    private(set) var days: [Day] = []
    private(set) var shown = 0
    private var built: Basis?

    func basis(of library: any ItemLibrary) -> Basis {
        Basis(content: library.contentRevision, membership: library.membershipRevision, names: library.namesRevision, chosen: chosen, query: query)
    }

    func refresh(from library: any ItemLibrary) {
        let basis = basis(of: library)
        guard basis != built else { return }
        built = basis
        let catalogue = library.catalogue

        let everything = library.items(in: .library, scope: .all, archived: .hidden, includingKinds: true)
            + library.items(in: .feed, scope: .all, archived: .hidden, includingKinds: true)
        let types = library.itemTypeCounts.filter { $0.count > 0 }.sorted { $0.count > $1.count }
        let typeChips = types.map { Chip(type: $0.id, label: catalogue.plural(for: $0.id), count: $0.count) }
        chips = [Chip(type: nil, label: String(localized: "All"), count: everything.count)] + typeChips.prefix(6)
        more = Array(typeChips.dropFirst(6))

        var items = chosen.map { library.items(in: .type($0), scope: .all, archived: .hidden, includingKinds: true) } ?? everything
        let needle = query.trimmingCharacters(in: .whitespaces)
        if !needle.isEmpty { items = items.filter { $0.displayTitle.localizedStandardContains(needle) } }
        items.sort { $0.modified > $1.modified }
        shown = items.count

        let calendar = library.calendar()
        let now = library.now()
        let today = calendar.startOfDay(for: now)
        let list = RowList(mixesTypes: true, datesApart: true, marksFeed: true, day: today)
        let time = Date.FormatStyle(date: .omitted, time: .shortened)
        var looks: [TypeID: TypeLook] = [:]
        var grouped: [(day: Date, rows: [Row])] = []
        for item in items {
            let look = looks[item.type] ?? {
                let look = LookPreset.suggested(for: item.type, in: catalogue).look(for: item.type, in: catalogue)
                looks[item.type] = look
                return look
            }()
            let relations = library.relations(of: item, wanting: look.relations, counts: look.counts, limit: RowContent.shownLinks)
            let content = RowContent.make(for: item, look: look, catalogue: catalogue, list: list, relations: relations, includesDate: false)
            let row = Row(
                id: item.id, icon: catalogue.icon(for: item.type), title: item.displayTitle, context: content.secondary, tier: item.tier,
                type: catalogue.label(for: item.type), source: item.source.map { library.sources.name($0) } ?? "",
                time: item.modified.formatted(time))
            let day = calendar.startOfDay(for: item.modified)
            if grouped.last?.day == day { grouped[grouped.count - 1].rows.append(row) } else { grouped.append((day, [row])) }
        }
        days = grouped.map { Day(id: $0.day, title: Self.title(of: $0.day, today: today, calendar: calendar), rows: $0.rows) }
    }

    private static func title(of day: Date, today: Date, calendar: Calendar) -> String {
        if day == today { return String(localized: "Today") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: today), day == yesterday { return String(localized: "Yesterday") }
        let sameYear = calendar.isDate(day, equalTo: today, toGranularity: .year)
        let style = Date.FormatStyle().weekday(.wide).day().month(.wide)
        return sameYear ? day.formatted(style) : day.formatted(style.year())
    }
}
#endif
