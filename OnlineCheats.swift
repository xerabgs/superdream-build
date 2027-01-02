import SwiftUI

// Cheat lists from the libretro database, matched to the cartridge by its checksum.
// Only an index ships with the app. A list is downloaded when its page opens.

@MainActor enum OnlineCheats {
  struct Sheet: Identifiable {
    let path: String
    /// Made for another revision or release of the same game.
    let near: Bool
    var id: String { path }
    var title: String {
      let name = path.split(separator: "/").last.map { String($0) } ?? path
      return name.hasSuffix(".cht") ? String(name.dropLast(4)) : name
    }
  }
  private struct Index: Decodable {
    let commit: String
    let games: [String: [String]]
  }
  private static let index: Index? = {
    guard let url = Bundle.main.url(forResource: "cheats", withExtension: "json"),
      let data = try? Data(contentsOf: url)
    else { return nil }
    return try? JSONDecoder().decode(Index.self, from: data)
  }()

  static func sheets(_ slot: String) -> [Sheet] {
    (index?.games[slot] ?? []).map { path in
      let near = path.hasPrefix("~")
      return Sheet(path: near ? String(path.dropFirst()) : path, near: near)
    }
  }

  static func fetch(_ sheet: Sheet) async throws -> [Cheat] {
    guard let commit = index?.commit,
      let path = ("libretro/libretro-database/" + commit + "/cht/" + sheet.path)
        .addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
      let url = URL(string: "https://raw.githubusercontent.com/" + path)
    else { throw URLError(.badURL) }
    let (data, response) = try await URLSession.shared.data(from: url)
    guard (response as? HTTPURLResponse)?.statusCode == 200, data.count < 4_000_000 else {
      throw URLError(.badServerResponse)
    }
    let text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
    return parse(text, advance: sheet.path.hasPrefix("Nintendo - Game Boy Advance/"))
  }

  static func parse(_ text: String, advance: Bool) -> [Cheat] {
    var names = [Int: String]()
    var codes = [Int: String]()
    for raw in text.split(whereSeparator: { $0.isNewline }) {
      let line = raw.trimmingCharacters(in: .whitespaces)
      guard line.hasPrefix("cheat"), let equal = line.firstIndex(of: "=") else { continue }
      let key = line[..<equal].trimmingCharacters(in: .whitespaces).dropFirst(5).split(separator: "_")
      guard key.count == 2, let number = Int(key[0]) else { continue }
      let value = line[line.index(after: equal)...]
        .trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
      if key[1] == "desc" { names[number] = value }
      if key[1] == "code" { codes[number] = value }
    }
    return codes.keys.sorted().compactMap { number in
      let code = lines(codes[number] ?? "", advance: advance)
      return code.isEmpty ? nil : Cheat(name: names[number] ?? "Cheat", code: code)
    }
  }
  /// The database joins everything with "+". Advance codes come in pairs.
  private static func lines(_ code: String, advance: Bool) -> String {
    let parts = code.split(whereSeparator: { $0 == "+" || $0.isWhitespace }).map { String($0) }
    var result = [String]()
    var i = 0
    while i < parts.count {
      if advance, parts[i].count == 8, !parts[i].contains(":"), i + 1 < parts.count {
        result.append(parts[i] + " " + parts[i + 1])
        i += 2
      } else {
        result.append(parts[i])
        i += 1
      }
    }
    return result.joined(separator: "\n")
  }

  /// Leaves out entries with typing errors or placeholders such as "????".
  static func usable(_ cheats: [Cheat], _ slot: String) -> [Cheat] {
    guard let host = Saiyume.host, host.saiyumeSlot == slot else { return cheats }
    let good = cheats.filter { cheat in
      gameCheatsClear()
      return gameCheatAdd(cheat.code)
    }
    _ = CheatBook.apply(slot)
    return good
  }

  static func add(_ cheat: Cheat, _ slot: String) {
    var mine = CheatBook.load(slot)
    // Later codes can depend on the master code.
    if cheat.name.localizedCaseInsensitiveContains("master") {
      mine.insert(cheat, at: 0)
    } else {
      mine.append(cheat)
    }
    CheatBook.save(mine, slot)
    if !CheatBook.apply(slot) { Saiyume.notice("A cheat code couldn’t be read") }
  }
}

struct OnlineCheatsView: View {
  private struct Found: Identifiable {
    let sheet: OnlineCheats.Sheet
    let cheats: [Cheat]
    var id: String { sheet.path }
  }
  private let slot: String
  @State private var found = [Found]()
  @State private var added = Set<String>()
  @State private var search = ""
  @State private var loading = true
  @State private var failed = false
  @State private var attempt = 0

  init(slot: String) { self.slot = slot }

  var body: some View {
    Form {
      if loading {
        HStack(spacing: 12) {
          ProgressView()
          Text("Finding cheats for this game…")
        }
      } else if failed {
        Text("Couldn’t download the cheats. Check your connection.")
        Button("Try Again") { attempt += 1 }
      } else if found.isEmpty {
        Text("No cheat list matches this file. ROM hacks and translations aren’t covered.")
          .foregroundStyle(Color.secondary)
      }
      ForEach(found) { item in
        Section {
          ForEach(item.cheats.filter { matches($0) }) { cheat in
            row(cheat)
          }
        } header: {
          Text(item.sheet.title)
        } footer: {
          if item.sheet.near {
            Text("This list was made for another version of your game. Some codes may not work.")
          }
        }
      }
      if !found.isEmpty {
        Section {
        } footer: {
          Text(
            "If a cheat does nothing, also add the Master Code from the same list. Cheats come from the libretro database, CC BY-SA 4.0."
          )
        }
      }
    }
    .navigationTitle("Find Cheats")
    .navigationBarTitleDisplayMode(.inline)
    .searchable(text: $search, prompt: "Search cheats")
    .task(id: attempt) { await load() }
  }

  private func row(_ cheat: Cheat) -> some View {
    HStack {
      Text(cheat.name).frame(maxWidth: .infinity, alignment: .leading)
      if added.contains(cheat.code) {
        Image(systemName: "checkmark").foregroundStyle(Color.mint)
          .accessibilityLabel("Added")
      } else {
        Button("Add") {
          OnlineCheats.add(cheat, slot)
          added.insert(cheat.code)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel("Add " + cheat.name)
      }
    }
  }
  private func matches(_ cheat: Cheat) -> Bool {
    search.isEmpty || cheat.name.localizedCaseInsensitiveContains(search)
  }

  private func load() async {
    loading = true
    failed = false
    added = Set(CheatBook.load(slot).map { $0.code })
    do {
      var result = [Found]()
      for sheet in OnlineCheats.sheets(slot) {
        let cheats = OnlineCheats.usable(try await OnlineCheats.fetch(sheet), slot)
        if !cheats.isEmpty { result.append(Found(sheet: sheet, cheats: cheats)) }
      }
      found = result
    } catch {
      if Task.isCancelled { return }
      failed = true
    }
    loading = false
  }
}
