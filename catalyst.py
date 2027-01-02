import re
from pathlib import Path

def ubah(p, *ganti):
    f = Path(p)
    s = f.read_text()
    for a, b in ganti:
        if s.count(a) != 1:
            raise SystemExit(f"{p}: {s.count(a)}x {a[:50]}")
        s = s.replace(a, b)
    f.write_text(s)

# Kode khusus studio tidak ada di repo publik: pakai jalur iPhone.
for f in Path("ios").rglob("*.swift"):
    s = f.read_text()
    t = s.replace("targetEnvironment(macCatalyst)", "STUDIO_MAC")
    if t != s:
        f.write_text(t)
ubah("ios/Platform/Core/GameCore.h", ("TARGET_OS_MACCATALYST ||", "0 ||"))
ubah("ios/Console/Library/Library.swift",
     ("hardware = Bundle.main.bundleURL.", "hardware = (Bundle.main.resourceURL ?? Bundle.main.bundleURL)."))
ubah("ios/Console/build.py",
     ("DEFAULTS = dict(ARCHS='arm64',", "DEFAULTS = dict(ARCHS='arm64', SUPPORTS_MACCATALYST=True, DERIVE_MACCATALYST_PRODUCT_BUNDLE_IDENTIFIER=False,"),
     ('        "LSRequiresIPhoneOS": True,\n', ''))
ubah("ios/Tools/draco.py", ("arm64-apple-macosx13.0", "arm64-apple-ios18.0-macabi"))
ubah("setup", ("  phone) sdk=iphoneos ;;", "  phone) sdk=iphoneos ;;\n  mac) sdk=macosx ;;"))
ubah("ios/Tools/core.sh",
     ("iphoneos|iphonesimulator);;", "iphoneos|iphonesimulator|macosx);;"),
     ('--sdk "$sdk" --show-sdk-path', '--sdk iphoneos --show-sdk-path'),
     ("-DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=18.0",
      '-DCMAKE_OSX_ARCHITECTURES= -DCMAKE_OSX_DEPLOYMENT_TARGET= "-DCMAKE_C_FLAGS=-target arm64-apple-ios18.0-macabi -Wno-incompatible-sysroot" -DCMAKE_SYSTEM_PROCESSOR=arm64'))
for f in ("ios/Platform/Host/Player.swift", "ios/Packages/Emerald/Sources/Audio.swift"): ubah(f, ("import AVFAudio\n", "import AVFAudio\nimport CoreAudio\n"))
    ubah("ios/Packages/Emerald/Sources/PhoneLog.swift", ("STUDIO_MAC", "targetEnvironment(macCatalyst)"))
