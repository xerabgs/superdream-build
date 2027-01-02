import re
from pathlib import Path
T = '''

@MainActor enum PapanTombol {
  private static var lama: Int32 = 0
  private static let peta: [(GCKeyCode, Int32)] = [
    (.keyZ, 1), (.keyX, 2), (.keyV, 4), (.keyB, 8),
    (.rightArrow, 16), (.leftArrow, 32), (.upArrow, 64), (.downArrow, 128),
    (.keyS, 256), (.keyA, 512),
  ]
  static func bits() -> Int32 {
    guard let papan = GCKeyboard.coalesced?.keyboardInput else { return 0 }
    return peta.reduce(0) { papan.button(forKeyCode: $1.0)?.isPressed == true ? $0 | $1.1 : $0 }
  }
'''
M = '''  static func gabung(_ pad: inout Pad, jalan: Bool) {
    let kini = bits()
    let arah: Int32 = jalan ? 240 : 0
    pad.keys = (pad.keys & ~lama) | (kini & ~arah)
    pad.taps |= kini & ~lama & ~arah
    lama = kini
    guard jalan, kini & 240 != 0 else { return }
    let x: Float = (kini & 16 != 0 ? 1 : 0) - (kini & 32 != 0 ? 1 : 0)
    let y: Float = (kini & 128 != 0 ? 1 : 0) - (kini & 64 != 0 ? 1 : 0)
    let panjang = max(1, (x * x + y * y).squareRoot())
    pad.stick = V2(x / panjang, y / panjang)
  }
'''
def ubah(p, *ganti):
    f = Path(p); s = f.read_text()
    for a, b in ganti:
        if s.count(a) != 1: raise SystemExit(f"{p}: {s.count(a)}x {a[:40]}")
        s = s.replace(a, b)
    f.write_text(s)
app = "ios/Packages/Emerald/Sources/App.swift"
ubah(app, ("import MetalKit\n", "import GameController\nimport MetalKit\n"),
  ("      #if targetEnvironment(macCatalyst)\n        MacKeys.merge(&game.pad)\n      #endif\n",
   "      PapanTombol.gabung(&game.pad, jalan: living && stage == .walking && field?.walksFreely == true)\n"))
Path(app).write_text(Path(app).read_text() + T + M + "}\n")
main = "ios/Platform/Host/Player.swift"
ubah(main, ("import AVFAudio\n", "import AVFAudio\nimport GameController\n"),
  ("var input = keys | taps\n", "var input = keys | taps | PapanTombol.bits()\n"))
Path(main).write_text(Path(main).read_text() + T.replace("  private static var lama: Int32 = 0\n", "") + "}\n")
ubah("ios/Console/build.py", ('TARGETED_DEVICE_FAMILY="1"', 'TARGETED_DEVICE_FAMILY="1,2"'),
  ('            "UIInterfaceOrientationPortrait",\n', '            "UIInterfaceOrientationPortrait",\n            "UIInterfaceOrientationPortraitUpsideDown",\n'),
  ('        "UIRequiresFullScreen": False,\n', '        "UIRequiresFullScreen": False,\n        "UISupportsTrueScreenSizeOnMac": True,\n'))
for p in (app, main): ubah(p, ('  static func bits() -> Int32 {\n', '  private static let senyap: Void = {\n    let pilih = #selector(UIResponder.pressesBegan(_:with:))\n    guard let asli = class_getInstanceMethod(UIWindow.self, pilih) else { return }\n    typealias Fungsi = @convention(c) (AnyObject, Selector, NSSet, UIPressesEvent?) -> Void\n    let semula = unsafeBitCast(method_getImplementation(asli), to: Fungsi.self)\n    let kode = Set(peta.map { Int($0.0.rawValue) })\n    let blok: @convention(block) (AnyObject, NSSet, UIPressesEvent?) -> Void = { jendela, tekan, acara in\n      for case let satu as UIPress in tekan {\n        guard let tombol = satu.key, kode.contains(Int(tombol.keyCode.rawValue)),\n          !tombol.modifierFlags.contains(.command), !(satu.responder is UITextInput)\n        else { return semula(jendela, pilih, tekan, acara) }\n      }\n    }\n    class_replaceMethod(UIWindow.self, pilih, imp_implementationWithBlock(blok), method_getTypeEncoding(asli))\n  }()\n  static func bits() -> Int32 {\n    _ = senyap\n'))
