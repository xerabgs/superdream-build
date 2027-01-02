import GameController
import SwiftUI
import UIKit

// Saiyume's Mac features: key bindings, fast forward, save states, cheats and window sizes.
// Written by Claude (Anthropic) with xerabgs.

/// What the menus need from the player on screen.
@MainActor public protocol SaiyumeHost: AnyObject {
  var saiyumeSlot: String { get }
  var saiyumeRunning: Bool { get }
  func saiyumePause()
  func saiyumeResume()
  func saiyumeSaveState(to url: URL) throws
  func saiyumeLoadState(from url: URL) throws
}

// MARK: - Keyboard

@MainActor public enum PapanTombol {
  struct Aksi: Identifiable {
    let id: String
    let name: String
    let bit: Int32
    let keys: [Int]
  }
  private static let fast: Int32 = 1 << 16
  // Numbers are USB keyboard codes, the same ones UIKit and GameController use.
  static let actions: [Aksi] = [
    Aksi(id: "up", name: "Up", bit: 64, keys: [82]),
    Aksi(id: "down", name: "Down", bit: 128, keys: [81]),
    Aksi(id: "left", name: "Left", bit: 32, keys: [80]),
    Aksi(id: "right", name: "Right", bit: 16, keys: [79]),
    Aksi(id: "a", name: "A", bit: 1, keys: [27]),
    Aksi(id: "b", name: "B", bit: 2, keys: [29]),
    Aksi(id: "l", name: "L", bit: 512, keys: [4]),
    Aksi(id: "r", name: "R", bit: 256, keys: [22]),
    Aksi(id: "select", name: "Select", bit: 4, keys: [25]),
    Aksi(id: "start", name: "Start", bit: 8, keys: [40, 5]),
    Aksi(id: "fast", name: "Fast forward (hold)", bit: 1 << 16, keys: [44]),
  ]
  private static let store = "saiyume.keys"
  private(set) static var bindings: [String: [Int]] = {
    let saved = UserDefaults.standard.dictionary(forKey: store) as? [String: [Int]] ?? [:]
    return Dictionary(uniqueKeysWithValues: actions.map { ($0.id, saved[$0.id] ?? $0.keys) })
  }() {
    didSet { pairs = flatten() }
  }
  private static var pairs: [(key: Int, bit: Int32)] = flatten()
  private static func flatten() -> [(key: Int, bit: Int32)] {
    actions.flatMap { action in (bindings[action.id] ?? []).map { (key: $0, bit: action.bit) } }
  }

  /// A key belongs to one control. The newest choice wins.
  static func bind(_ key: Int, to id: String) {
    var next = bindings.mapValues { keys in keys.filter { $0 != key } }
    next[id] = [key]
    bindings = next
    UserDefaults.standard.set(next, forKey: store)
  }
  static func restoreDefaults() {
    UserDefaults.standard.removeObject(forKey: store)
    bindings = Dictionary(uniqueKeysWithValues: actions.map { ($0.id, $0.keys) })
  }

  /// Set while the Controls page waits for a key.
  static var capture: ((Int) -> Void)? {
    didSet {
      let input = GCKeyboard.coalesced?.keyboardInput
      if capture == nil {
        input?.keyChangedHandler = nil
      } else {
        input?.keyChangedHandler = { _, _, code, pressed in
          guard pressed else { return }
          let key = Int(code.rawValue)
          DispatchQueue.main.async { capture?(key) }
        }
      }
    }
  }

  // macOS plays the alert sound for a key that nothing handles. The game reads
  // the keyboard directly, so its own keys stop here while it runs.
  private static let silence: Void = {
    let name = #selector(UIResponder.pressesBegan(_:with:))
    guard let method = class_getInstanceMethod(UIWindow.self, name) else { return }
    typealias Function = @convention(c) (AnyObject, Selector, NSSet, UIPressesEvent?) -> Void
    let original = unsafeBitCast(method_getImplementation(method), to: Function.self)
    let block: @convention(block) (AnyObject, NSSet, UIPressesEvent?) -> Void = { window, presses, event in
      for case let press as UIPress in presses {
        guard let key = press.key, swallows(key, press.responder) else {
          return original(window, name, presses, event)
        }
      }
    }
    class_replaceMethod(
      UIWindow.self, name, imp_implementationWithBlock(block), method_getTypeEncoding(method))
  }()
  private static func swallows(_ key: UIKey, _ responder: UIResponder?) -> Bool {
    if capture != nil { return true }
    guard Saiyume.host?.saiyumeRunning == true, !Saiyume.sheetOpen,
      !key.modifierFlags.contains(.command), !(responder is UITextInput)
    else { return false }
    let code = Int(key.keyCode.rawValue)
    return pairs.contains { $0.key == code }
  }
  static func prepare() { _ = silence }

  private static func held() -> Int32 {
    guard capture == nil, !Saiyume.sheetOpen, let keyboard = GCKeyboard.coalesced?.keyboardInput
    else { return 0 }
    func down(_ key: Int) -> Bool {
      keyboard.button(forKeyCode: GCKeyCode(rawValue: key))?.isPressed == true
    }
    // Command shortcuts such as Command-S are never game input.
    if down(227) || down(231) { return 0 }
    var result: Int32 = 0
    for pair in pairs where down(pair.key) { result |= pair.bit }
    return result
  }
  public static func bits() -> Int32 { held() & 1023 }

  /// How many cartridge frames to run for each one that is due.
  public static var pace: Int {
    let saved = UserDefaults.standard.integer(forKey: "saiyume.speed")
    let speed = held() & fast != 0 ? (saved == 0 ? 4 : min(4, max(2, saved))) : 1
    gameSetSpeed(Int32(speed))
    return speed
  }

  static func label(_ key: Int) -> String {
    switch key {
    case 4...29: return String(UnicodeScalar(UInt8(65 + key - 4)))
    case 30...38: return String(key - 29)
    case 39: return "0"
    case 58...69: return "F\(key - 57)"
    case 89...97: return "Keypad \(key - 88)"
    default:
      let names: [Int: String] = [
        40: "Return", 42: "Delete", 43: "Tab", 44: "Space", 45: "-", 46: "=", 47: "[", 48: "]",
        49: "\\", 51: ";", 52: "'", 53: "`", 54: ",", 55: ".", 56: "/", 57: "Caps Lock",
        79: "→", 80: "←", 81: "↓", 82: "↑", 88: "Keypad Enter", 98: "Keypad 0",
        224: "Left Control", 225: "Left Shift", 226: "Left Option",
        228: "Right Control", 229: "Right Shift", 230: "Right Option",
      ]
      return names[key] ?? "Key \(key)"
    }
  }
}

// MARK: - Game actions

@MainActor public enum Saiyume {
  public private(set) static weak var host: SaiyumeHost?
  fileprivate(set) static var sheetOpen = false

  /// Call after a cartridge starts.
  public static func began(_ player: SaiyumeHost) {
    host = player
    PapanTombol.prepare()
    _ = CheatBook.apply(player.saiyumeSlot)
  }

  static var slot: String? {
    if let slot = host?.saiyumeSlot, !slot.isEmpty { return slot }
    return UserDefaults.standard.string(forKey: "current")
  }
  private static func stateFile(_ slot: String) -> URL {
    Library.directory.appendingPathComponent(slot + "-quick\(number).state")
  }
  private static var active: SaiyumeHost? {
    guard let host, host.saiyumeRunning, !sheetOpen else { return nil }
    return host
  }

  /// The save state slot that Command-S and Command-L use, from 1 to 9.
  static var number: Int { min(9, max(1, UserDefaults.standard.integer(forKey: "saiyume.slot"))) }
  static func choose(_ slot: Int) {
    UserDefaults.standard.set(slot, forKey: "saiyume.slot")
    guard let host = active else { return notice("Slot \(number)") }
    let info = try? FileManager.default.attributesOfItem(atPath: stateFile(host.saiyumeSlot).path)
    let date = info?[.modificationDate] as? Date
    let saved = date.map { "saved " + $0.formatted(date: .abbreviated, time: .shortened) }
    notice("Slot \(number): " + (saved ?? "empty"))
  }
  static func saveState() {
    guard let host = active else { return notice("Open a game first") }
    do {
      try host.saiyumeSaveState(to: stateFile(host.saiyumeSlot))
      notice("Saved to slot \(number)")
    } catch { notice("Couldn’t save the state") }
  }
  static func loadState() {
    guard let host = active else { return notice("Open a game first") }
    let file = stateFile(host.saiyumeSlot)
    guard FileManager.default.fileExists(atPath: file.path) else {
      return notice("Slot \(number) is empty")
    }
    do {
      try host.saiyumeLoadState(from: file)
      notice("Loaded slot \(number)")
    } catch { notice("Couldn’t load the state") }
  }

  // MARK: Window

  private static var window: UIWindow? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
    return windows.first { $0.isKeyWindow } ?? windows.first
  }
  static func resize(_ scale: Int) {
    #if targetEnvironment(macCatalyst)
      guard let window, let scene = window.windowScene else { return }
      scene.sizeRestrictions?.minimumSize = CGSize(width: 240, height: 160)
      let frame = scene.effectiveGeometry.systemFrame
      guard !frame.isNull, !frame.isEmpty, !frame.isInfinite else { return }
      // The title bar is extra. It counts either as frame or as safe area.
      let size = CGSize(
        width: CGFloat(240 * scale) + max(0, frame.width - window.bounds.width),
        height: CGFloat(160 * scale) + max(0, frame.height - window.bounds.height)
          + window.safeAreaInsets.top)
      let wanted = UIWindowScene.GeometryPreferences.Mac(
        systemFrame: CGRect(origin: frame.origin, size: size))
      scene.requestGeometryUpdate(wanted) { _ in
        DispatchQueue.main.async { notice("Leave full screen first") }
      }
    #endif
  }

  // MARK: Pages

  private final class Page: UIHostingController<AnyView> {
    var closed: (() -> Void)?
    override func viewDidDisappear(_ animated: Bool) {
      super.viewDidDisappear(animated)
      let done = closed
      closed = nil
      // The owner still counts this page as open until the dismissal ends.
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { done?() }
    }
  }
  static func show<Content: View>(_ content: Content) {
    guard !sheetOpen, var top = window?.rootViewController else { return }
    while let next = top.presentedViewController { top = next }
    guard !(top is UIAlertController), !top.isBeingDismissed, !top.isBeingPresented else { return }
    let player = host
    let running = player?.saiyumeRunning == true
    if running { player?.saiyumePause() }
    sheetOpen = true
    let page = Page(rootView: AnyView(NavigationStack { content }.tint(.mint)))
    page.overrideUserInterfaceStyle = .dark
    page.closed = {
      sheetOpen = false
      if running { player?.saiyumeResume() }
    }
    top.present(page, animated: true)
  }

  private static weak var toast: UILabel?
  static func notice(_ text: String) {
    guard let window else { return }
    toast?.removeFromSuperview()
    let label = UILabel()
    label.text = text
    label.font = .systemFont(ofSize: 14, weight: .semibold)
    label.textColor = .white
    label.textAlignment = .center
    label.backgroundColor = UIColor(red: 0.16, green: 0.11, blue: 0.33, alpha: 0.92)
    label.layer.cornerRadius = 16
    label.clipsToBounds = true
    label.isUserInteractionEnabled = false
    let fit = label.intrinsicContentSize
    label.frame = CGRect(
      x: (window.bounds.width - fit.width - 32) / 2, y: window.safeAreaInsets.top + 12,
      width: fit.width + 32, height: 32)
    label.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin]
    window.addSubview(label)
    toast = label
    UIAccessibility.post(notification: .announcement, argument: text)
    UIView.animate(withDuration: 0.3, delay: 1.4, options: []) {
      label.alpha = 0
    } completion: { _ in
      label.removeFromSuperview()
    }
  }
}

// MARK: - Cheats

struct Cheat: Codable, Identifiable, Equatable {
  var id = UUID()
  var name = ""
  var code = ""
  var on = true
}

@MainActor enum CheatBook {
  private static func file(_ slot: String) -> URL {
    Library.directory.appendingPathComponent(slot + "-cheats.json")
  }
  static func load(_ slot: String) -> [Cheat] {
    guard let data = try? Data(contentsOf: file(slot)) else { return [] }
    return (try? JSONDecoder().decode([Cheat].self, from: data)) ?? []
  }
  static func save(_ cheats: [Cheat], _ slot: String) {
    do { try JSONEncoder().encode(cheats).write(to: file(slot), options: .atomic) }
    catch { Saiyume.notice("Couldn’t save the cheats") }
  }
  /// Replaces every active cheat. Returns false if a code could not be read.
  static func apply(_ slot: String) -> Bool {
    guard let host = Saiyume.host, host.saiyumeSlot == slot else { return true }
    gameCheatsClear()
    var good = true
    for cheat in load(slot) where cheat.on {
      if !gameCheatAdd(cheat.code) { good = false }
    }
    return good
  }
  /// Without a running game there is nothing to check the code against.
  static func readable(_ code: String, _ slot: String) -> Bool {
    guard let host = Saiyume.host, host.saiyumeSlot == slot else { return true }
    gameCheatsClear()
    let good = gameCheatAdd(code)
    _ = apply(slot)
    return good
  }
}

// MARK: - Settings pages

struct ControlsView: View {
  private let sheet: Bool
  @Environment(\.dismiss) private var dismiss
  @State private var bindings = PapanTombol.bindings
  @State private var waiting: String?
  @AppStorage("saiyume.speed") private var speed = 4

  init(sheet: Bool = false) { self.sheet = sheet }

  var body: some View {
    Form {
      Section {
        ForEach(PapanTombol.actions) { action in
          Button {
            record(action.id)
          } label: {
            HStack {
              Text(action.name).foregroundStyle(Color.primary)
              Spacer()
              Text(value(action.id))
                .foregroundStyle(waiting == action.id ? Color.mint : Color.secondary)
            }
          }
        }
      } footer: {
        Text("Click a control, then press the key you want. Press Esc to cancel.")
      }
      Section("Fast forward") {
        Picker("Speed", selection: $speed) {
          Text("2×").tag(2)
          Text("3×").tag(3)
          Text("4×").tag(4)
        }
        .pickerStyle(.segmented)
      }
      Section {
        Button("Restore Defaults", role: .destructive) {
          stop()
          PapanTombol.restoreDefaults()
          bindings = PapanTombol.bindings
          speed = 4
        }
      }
    }
    .navigationTitle("Controls")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      if sheet {
        ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
      }
    }
    .onDisappear { stop() }
  }

  private func value(_ id: String) -> String {
    if waiting == id { return "Press a key…" }
    let keys = bindings[id] ?? []
    return keys.isEmpty ? "Not set" : keys.map { PapanTombol.label($0) }.joined(separator: " or ")
  }
  private func stop() {
    waiting = nil
    PapanTombol.capture = nil
  }
  private func record(_ id: String) {
    PapanTombol.prepare()
    waiting = id
    PapanTombol.capture = { key in
      if key == 227 || key == 231 { return }  // Command stays free for the menus.
      if key != 41 { PapanTombol.bind(key, to: id) }
      bindings = PapanTombol.bindings
      stop()
    }
  }
}

struct CheatsView: View {
  private let slot: String?
  private let sheet: Bool
  @Environment(\.dismiss) private var dismiss
  @State private var cheats = [Cheat]()
  @State private var editing: Cheat?

  init(slot: String?, sheet: Bool = false) {
    self.slot = slot
    self.sheet = sheet
  }

  var body: some View {
    Form {
      if let slot {
        Section {
          ForEach(cheats) { cheat in
            HStack {
              Button {
                editing = cheat
              } label: {
                VStack(alignment: .leading, spacing: 2) {
                  Text(cheat.name.isEmpty ? "Cheat" : cheat.name).foregroundStyle(Color.primary)
                  Text(cheat.code.replacingOccurrences(of: "\n", with: " · "))
                    .font(.caption.monospaced()).foregroundStyle(Color.secondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
              }
              .buttonStyle(.plain)
              Toggle(cheat.name, isOn: Binding(
                get: { cheat.on },
                set: { on in
                  var next = cheat
                  next.on = on
                  store(next, slot)
                })
              ).labelsHidden()
            }
          }
          Button {
            editing = Cheat()
          } label: {
            Label("Add Cheat", systemImage: "plus")
          }
          NavigationLink {
            OnlineCheatsView(slot: slot)
          } label: {
            Label("Find Cheats Online", systemImage: "magnifyingglass")
          }
        } footer: {
          Text(
            "GameShark, Action Replay and CodeBreaker codes work. They must match your exact game version. Save a state before you try a new code, because a wrong one can damage your save. Turning a cheat off does not undo what it already changed."
          )
        }
      } else {
        Text("Open a game first.").foregroundStyle(Color.secondary)
      }
    }
    .navigationTitle("Cheats")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      if sheet {
        ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
      }
    }
    .onAppear { if let slot { cheats = CheatBook.load(slot) } }
    .sheet(item: $editing) { cheat in
      if let slot {
        CheatEditor(
          cheat: cheat, slot: slot, exists: cheats.contains { $0.id == cheat.id },
          save: { store($0, slot) },
          delete: {
            cheats.removeAll { $0.id == cheat.id }
            commit(slot)
          })
      }
    }
  }

  private func store(_ cheat: Cheat, _ slot: String) {
    if let index = cheats.firstIndex(where: { $0.id == cheat.id }) {
      cheats[index] = cheat
    } else {
      cheats.append(cheat)
    }
    commit(slot)
  }
  private func commit(_ slot: String) {
    CheatBook.save(cheats, slot)
    if !CheatBook.apply(slot) { Saiyume.notice("A cheat code couldn’t be read") }
  }
}

private struct CheatEditor: View {
  @State private var cheat: Cheat
  private let slot: String
  private let exists: Bool
  private let save: (Cheat) -> Void
  private let delete: () -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var wrong = false

  init(
    cheat: Cheat, slot: String, exists: Bool, save: @escaping (Cheat) -> Void,
    delete: @escaping () -> Void
  ) {
    _cheat = State(initialValue: cheat)
    self.slot = slot
    self.exists = exists
    self.save = save
    self.delete = delete
  }

  var body: some View {
    NavigationStack {
      Form {
        Section("Name") {
          TextField("For example: Rare Candy", text: $cheat.name)
        }
        Section {
          TextEditor(text: $cheat.code)
            .font(.body.monospaced())
            .autocorrectionDisabled()
            .textInputAutocapitalization(.characters)
            .frame(minHeight: 130)
        } header: {
          Text("Code")
        } footer: {
          if wrong {
            Text("This code can’t be read. Check for missing or extra characters.")
              .foregroundStyle(Color.red)
          } else {
            Text("One code per line.")
          }
        }
        if exists {
          Button("Delete Cheat", role: .destructive) {
            delete()
            dismiss()
          }
        }
      }
      .navigationTitle(exists ? "Edit Cheat" : "New Cheat")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") {
            if CheatBook.readable(cheat.code, slot) {
              save(cheat)
              dismiss()
            } else {
              wrong = true
            }
          }
          .disabled(cheat.code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }
    }
    .preferredColorScheme(.dark)
  }
}

// MARK: - Menu bar

@MainActor public struct SaiyumeCommands: Commands {
  @AppStorage("saiyume.slot") private var slot = 1
  public init() {}
  public var body: some Commands {
    // There is one emulator, so there is one window.
    CommandGroup(replacing: .newItem) {}
    CommandMenu("Game") {
      Button("Save State") { Saiyume.saveState() }.keyboardShortcut("s", modifiers: .command)
      Button("Load State") { Saiyume.loadState() }.keyboardShortcut("l", modifiers: .command)
      Menu("State Slot") {
        ForEach(1..<10, id: \.self) { number in
          Toggle("Slot \(number)", isOn: Binding(
            get: { slot == number }, set: { _ in Saiyume.choose(number) })
          )
          .keyboardShortcut(KeyEquivalent(Character("\(number)")), modifiers: [.command, .option])
        }
      }
      Divider()
      Button("Cheats…") { Saiyume.show(CheatsView(slot: Saiyume.slot, sheet: true)) }
        .keyboardShortcut("k", modifiers: .command)
      Button("Controls…") { Saiyume.show(ControlsView(sheet: true)) }
        .keyboardShortcut("j", modifiers: .command)
    }
    CommandMenu("Screen") {
      Button("1× (240 × 160)") { Saiyume.resize(1) }.keyboardShortcut("1", modifiers: .command)
      Button("2× (480 × 320)") { Saiyume.resize(2) }.keyboardShortcut("2", modifiers: .command)
      Button("3× (720 × 480)") { Saiyume.resize(3) }.keyboardShortcut("3", modifiers: .command)
      Button("4× (960 × 640)") { Saiyume.resize(4) }.keyboardShortcut("4", modifiers: .command)
    }
  }
}
