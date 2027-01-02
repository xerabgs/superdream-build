# Keyboard and window support for the Mac build. Runs in src/ before catalyst.py.
from pathlib import Path


def ubah(p, *ganti):
    f = Path(p)
    s = f.read_text()
    for a, b in ganti:
        if s.count(a) != 1:
            raise SystemExit(f"{p}: {s.count(a)}x {a[:40]}")
        s = s.replace(a, b)
    f.write_text(s)


app = "ios/Packages/Emerald/Sources/App.swift"
ubah(app, ("      #if targetEnvironment(macCatalyst)\n        MacKeys.merge(&game.pad)\n      #endif\n",
           "      PapanTombol.gabung(&game.pad, jalan: living && stage == .walking && field?.walksFreely == true)\n"))
Path(app).write_text(Path(app).read_text() + '''

/// Key bindings live in Console/Saiyume.swift. This joins them with the touch pad.
extension PapanTombol {
  private static var lama: Int32 = 0
  static func gabung(_ pad: inout Pad, jalan: Bool) {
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
}
''')
ubah("ios/Platform/Host/Player.swift",
     ("var input = keys | taps\n", "var input = keys | taps | PapanTombol.bits()\n"))
ubah("ios/Console/build.py",
     ('TARGETED_DEVICE_FAMILY="1"', 'TARGETED_DEVICE_FAMILY="1,2"'),
     ('            "UIInterfaceOrientationPortrait",\n',
      '            "UIInterfaceOrientationPortrait",\n            "UIInterfaceOrientationPortraitUpsideDown",\n'),
     ('        "UIRequiresFullScreen": False,\n',
      '        "UIRequiresFullScreen": False,\n        "UISupportsTrueScreenSizeOnMac": True,\n'))
