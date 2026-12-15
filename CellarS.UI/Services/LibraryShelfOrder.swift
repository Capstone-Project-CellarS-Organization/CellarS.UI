import Foundation
import Combine

enum LibraryLayout: String, CaseIterable, Identifiable, Codable {
    case grid = "Grid"
    case list = "List"

    var id: String { rawValue }
}

enum LibrarySort: String, CaseIterable, Identifiable, Codable {
    case title = "Title A–Z"
    case genre = "Genre"
    case custom = "Custom"

    var id: String { rawValue }
}

@MainActor
final class LibraryShelfOrder: ObservableObject {
    @Published private(set) var sort: LibrarySort = .title
    @Published private(set) var ids: [Int] = []
    @Published private(set) var layout: LibraryLayout = .grid

    private struct Saved: Codable {
        var sort: LibrarySort
        var ids: [Int]
        var layout: LibraryLayout?
    }

    private let defaults: UserDefaults
    private var key: String?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func configure(userID: String?, api: URL) {
        let nextKey = userID.map {
            "CellarS.Shelf.v1."
                + Data(api.absoluteString.utf8).base64EncodedString()
                + "."
                + Data($0.utf8).base64EncodedString()
        }

        guard nextKey != key else { return }

        key = nextKey

        let saved = nextKey
            .flatMap { defaults.data(forKey: $0) }
            .flatMap {
                try? JSONDecoder().decode(Saved.self, from: $0)
            }

        sort = saved?.sort ?? .title
        layout = saved?.layout ?? .grid

        var seen = Set<Int>()
        ids = (saved?.ids ?? []).filter {
            seen.insert($0).inserted
        }
    }

    func setSort(_ value: LibrarySort) {
        sort = value
        save()
    }
    
    func setLayout(_ value: LibraryLayout) {
        layout = value
        save()
    }

    func synchronize(_ books: [Book]) {
        var seen = Set(ids)

        let added = books.map(\.id).filter {
            seen.insert($0).inserted
        }

        guard !added.isEmpty else { return }

        ids.append(contentsOf: added)
        save()
    }

    func ordered(_ books: [Book]) -> [Book] {
        let ranks = Dictionary(
            uniqueKeysWithValues: ids.enumerated().map {
                ($0.element, $0.offset)
            }
        )

        return books.sorted { a, b in
            if sort == .custom {
                let left = ranks[a.id] ?? Int.max
                let right = ranks[b.id] ?? Int.max

                if left != right {
                    return left < right
                }
            }

            if sort == .genre {
                let result = a.genre.localizedStandardCompare(b.genre)

                if result != .orderedSame {
                    return result == .orderedAscending
                }
            }

            let result = a.title.localizedStandardCompare(b.title)

            return result == .orderedSame
                ? a.id < b.id
                : result == .orderedAscending
        }
    }

    @discardableResult
    func move(
        _ source: Int,
        onto target: Int,
        books: [Book]
    ) -> Bool {
        guard key != nil, sort == .custom else {
            return false
        }

        var live = ordered(books).map(\.id)

        guard let from = live.firstIndex(of: source),
              let to = live.firstIndex(of: target) else {
            return false
        }

        guard from != to else { return true }

        live.insert(live.remove(at: from), at: to)

        // Keep saved positions for temporarily unavailable books.
        let visible = Set(live)
        ids = live + ids.filter { !visible.contains($0) }

        save()

        return true
    }
    
    func move(
        fromOffsets source: IndexSet,
        toOffset destination: Int,
        books: [Book]
    ) {
        guard key != nil,
              sort == .custom,
              !source.isEmpty else {
            return
        }

        var live = ordered(books).map(\.id)

        guard source.allSatisfy({ live.indices.contains($0) }),
              (0...live.count).contains(destination) else {
            return
        }

        let moving = source.sorted().map { live[$0] }

        let insertion =
            destination - source.filter { $0 < destination }.count

        for index in source.sorted().reversed() {
            live.remove(at: index)
        }

        live.insert(contentsOf: moving, at: insertion)

        let visible = Set(live)
        ids = live + ids.filter { !visible.contains($0) }

        save()
    }

    private func save() {
        guard let key,
              let data = try? JSONEncoder().encode(
                Saved(sort: sort, ids: ids, layout: layout)
              ) else {
            return
        }

        defaults.set(data, forKey: key)
    }
}
