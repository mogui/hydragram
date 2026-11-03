import Foundation

/// One row of the Palette comandi.
public enum PaletteItem: Equatable, Sendable {
    case file(URL)
    case command(Command)
}

public enum Palette {
    /// The rows for `query`: File recenti above, commands below; a leading `>` shows only commands.
    public static func results(query: String, recenti: [URL], current: URL?, commands: [Command]) -> [PaletteItem] {
        if query.hasPrefix(">") {
            let query = query.dropFirst().trimmingCharacters(in: .whitespaces)
            return ranked(commands, by: query, text: \.title).map(PaletteItem.command)
        }
        let currentPath = current?.standardizedFileURL.path
        let files = ranked(recenti.filter { $0.standardizedFileURL.path != currentPath }, by: query) {
            "\($0.lastPathComponent) \($0.deletingLastPathComponent().path)"
        }
        return files.map(PaletteItem.file) + ranked(commands, by: query, text: \.title).map(PaletteItem.command)
    }

    /// Matching items, best score first; ties keep their order.
    private static func ranked<T>(_ items: [T], by query: String, text: (T) -> String) -> [T] {
        items
            .map { (item: $0, score: score(query, in: text($0))) }
            .filter { $0.score > 0 }
            .enumerated()
            .sorted { ($0.element.score, $1.offset) > ($1.element.score, $0.offset) }
            .map(\.element.item)
    }

    /// Subsequence match, case-insensitive: 3 per character next to the previous match, 1 otherwise, 0 when `query` does not match.
    private static func score(_ query: String, in text: String) -> Int {
        if query.isEmpty { return 1 }
        let query = Array(query.lowercased())
        var matched = 0, score = 0, last = -2
        for (index, character) in text.lowercased().enumerated() where matched < query.count && character == query[matched] {
            score += index == last + 1 ? 3 : 1
            last = index
            matched += 1
        }
        return matched == query.count ? score : 0
    }
}
