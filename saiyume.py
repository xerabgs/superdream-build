# Saiyume's own features. Runs in src/ after mac.py and catalyst.py.
import shutil
from pathlib import Path

HERE = Path(__file__).resolve().parent


def ubah(p, *ganti):
    f = Path(p)
    s = f.read_text()
    for a, b in ganti:
        if s.count(a) != 1:
            raise SystemExit(f"{p}: {s.count(a)}x {a[:60]}")
        s = s.replace(a, b)
    f.write_text(s)


for name in ("Saiyume.swift", "OnlineCheats.swift"): shutil.copy(HERE / name, "ios/Console/" + name)

ubah("ios/Platform/Core/GameCore.h",
     ("void gameStep(int buttons);\n",
      "void gameStep(int buttons);\nvoid gameSetSpeed(int speed);\nvoid gameCheatsClear(void);\nbool gameCheatAdd(const char *text);\n"))
ubah("ios/Platform/Core/GameDriver.h",
     ('#include "GameReadImpl.h"\n', '#include "GameReadImpl.h"\n' + (HERE / "cheats.h").read_text()),
     # Keep one sample in `pace`, so the sound stays continuous while it runs fast.
     ("    if (used + count > 4096)\n", "    if (used + count / pace > 4096)\n"),
     ("    for (int i = 0; i < count; i++, write++) {\n",
      "    int kept = 0;\n    for (int i = 0; i < count; i++) {\n      if (beat++ % pace) continue;\n"),
     ("      pcm[1][write % Capacity] = temp[1][i];\n    }\n    used += count;\n",
      "      pcm[1][write % Capacity] = temp[1][i];\n      write++;\n      kept++;\n    }\n    used += kept;\n"))

ubah("ios/Console/build.py",
     ('APP_VERSION = "0.1.0"', 'APP_VERSION = "1.0.0"'),
     ('            "AppSettings",\n', '            "AppSettings",\n            "Saiyume",\n            "OnlineCheats",\n'))
# Graphics packs state the superdream version they need, not Saiyume's.
ubah("ios/Console/PackDownload.swift",
     ('      let app =\n        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"\n',
      '      let app = "0.1.0"\n'),
     ("Update superdream to use", "Update Saiyume to use"))
ubah("ios/Console/Main.swift",
     ("      GameSurface().ignoresSafeArea().statusBarHidden()\n    }\n",
      "      GameSurface().ignoresSafeArea().statusBarHidden()\n    }\n    .commands { SaiyumeCommands() }\n"))
ubah("ios/Console/AppSettings.swift",
     ("        Section(ConsoleBrand.title) {\n",
      '        Section("Game") {\n          NavigationLink("Controls") { ControlsView() }\n'
      '          NavigationLink("Cheats") { CheatsView(slot: Saiyume.slot) }\n        }\n'
      "        Section(ConsoleBrand.title) {\n"))

# Play Classic
ubah("ios/Platform/Engine/Session.swift",
     ("  public func save() throws {\n", '''  public var slot: String { String(resume.lastPathComponent.dropLast("-v1.state".count)) }
  public func saveState(to url: URL) throws {
    precondition(Self.owner === self)
    var data = Data(count: size)
    guard data.withUnsafeMutableBytes({ gameSave($0.baseAddress) }) else { throw ImportError.snapshot }
    try data.write(to: url, options: .atomic)
  }
  public func loadState(from url: URL) throws {
    precondition(Self.owner === self)
    let data = try Data(contentsOf: url)
    guard data.count == size, data.withUnsafeBytes({ gameRestore($0.baseAddress, $0.count) })
    else { throw ImportError.snapshot }
  }
  public func save() throws {
'''))
player = "ios/Platform/Host/Player.swift"
ubah(player,
     ("      session.step(input)\n", "      for _ in 0..<PapanTombol.pace { session.step(input) }\n"),
     ("    link = display\n", "    link = display\n    Saiyume.began(self)\n"))
Path(player).write_text(Path(player).read_text() + '''
extension Console: SaiyumeHost {
  var saiyumeSlot: String { session.slot }
  var saiyumeRunning: Bool { link != nil }
  func saiyumePause() { pause() }
  func saiyumeResume() { resume() }
  func saiyumeSaveState(to url: URL) throws { try session.saveState(to: url) }
  func saiyumeLoadState(from url: URL) throws { try session.loadState(from: url) }
}
''')

# Play Enhanced
app = "ios/Packages/Emerald/Sources/App.swift"
ubah(app,
     ("    let ticks = resumedFrame ? 0 : due\n",
      "    let ticks = resumedFrame ? 0 : min(due * PapanTombol.pace, 8)\n"),
     ("    game = session\n    unclaimedTicks = 0\n",
      "    game = session\n    Saiyume.began(self)\n    unclaimedTicks = 0\n"))
Path(app).write_text(Path(app).read_text() + '''
extension GameController: SaiyumeHost {
  var saiyumeSlot: String { game?.cartridge.slot ?? "" }
  var saiyumeRunning: Bool { game != nil && link?.isPaused == false }
  func saiyumePause() { pause() }
  func saiyumeResume() { resume() }
  private func saiyumeFile(_ game: Session) -> URL {
    Library.directory.appendingPathComponent(game.cartridge.slot + "-v1.state")
  }
  func saiyumeSaveState(to url: URL) throws {
    guard let game else { return }
    letGo()
    try game.suspend()
    try Data(contentsOf: saiyumeFile(game)).write(to: url, options: .atomic)
  }
  /// The 3D world follows the cartridge through its own history. Start the
  /// session again from the state instead of swapping memory underneath it.
  func saiyumeLoadState(from url: URL) throws {
    guard let game else { return }
    let item = game.cartridge, original = game.original, file = saiyumeFile(game)
    let state = try Data(contentsOf: url)
    letGo()
    try game.suspend()
    let before = try Data(contentsOf: file)
    func reopen(_ data: Data) throws {
      try data.write(to: file, options: .atomic)
      previousField = nil
      previousMap = nil
      self.game = nil
      try start(item)
      if original { self.game?.original = true }
      view.setNeedsLayout()
    }
    do { try reopen(state) } catch {
      try reopen(before)
      throw error
    }
  }
}
''')
