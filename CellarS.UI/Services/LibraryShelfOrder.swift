import Foundation
import Combine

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
    @Published private(set) var canUndo = false

    private struct Saved: Codable {
        var sort: LibrarySort
        var ids: [Int]
    }

    private let defaults: UserDefaults
    private var key: String?
    private var previous: [Int]?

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
        previous = nil
        canUndo = false

        let saved = nextKey
            .flatMap { defaults.data(forKey: $0) }
            .flatMap {
                try? JSONDecoder().decode(Saved.self, from: $0)
            }

        sort = saved?.sort ?? .title

        var seen = Set<Int>()
        ids = (saved?.ids ?? []).filter {
            seen.insert($0).inserted
        }
    }

    func setSort(_ value: LibrarySort) {
        sort = value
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

        previous = ids

        live.insert(live.remove(at: from), at: to)

        // Keep saved positions for temporarily unavailable books.
        let visible = Set(live)
        ids = live + ids.filter { !visible.contains($0) }

        canUndo = true
        save()

        return true
    }

    func undo() {
        guard let previous else { return }

        let old = Set(previous)
        ids = previous + ids.filter { !old.contains($0) }

        self.previous = nil
        canUndo = false

        save()
    }

    private func save() {
        guard let key,
              let data = try? JSONEncoder().encode(
                Saved(sort: sort, ids: ids)
              ) else {
            return
        }

        defaults.set(data, forKey: key)
    }
}
