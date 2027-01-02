# Matches cartridges to the cheat files in the libretro database (CC BY-SA 4.0).
# Writes only an index. The app downloads the cheats themselves when asked.
import json
import re
import subprocess
import sys
import tempfile

COMMIT = "ebd053693daaf0b355afad39ef9a0d4d0c892f2f"
SYSTEMS = ["Nintendo - Game Boy", "Nintendo - Game Boy Color", "Nintendo - Game Boy Advance"]

with tempfile.TemporaryDirectory() as folder:
    def git(*command):
        return subprocess.run(["git", "-C", folder, *command], check=True, capture_output=True).stdout.decode()

    git("init", "-q")
    git("remote", "add", "origin", "https://github.com/libretro/libretro-database.git")
    git("config", "remote.origin.promisor", "true")
    git("config", "remote.origin.partialclonefilter", "blob:none")
    git("fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", COMMIT)
    files = git("-c", "core.quotepath=off", "ls-tree", "-r", "--name-only", COMMIT, "cht/").splitlines()
    games = {}
    for system in SYSTEMS:
        sheets = {}
        for path in files:
            if path.startswith(f"cht/{system}/") and path.endswith(".cht"):
                name = path.split("/", 2)[2][:-4]
                # "Game (USA) (GameShark)" belongs to "Game (USA)".
                parts = name.split(" (")
                for end in range(1, len(parts) + 1):
                    sheets.setdefault(" (".join(parts[:end]), []).append(path[4:])
        roms = git("show", f"{COMMIT}:metadat/no-intro/{system}.dat")
        for name, sha1 in re.findall(r'rom \( name "(.+?)\.gbc?a?" .*?sha1 ([0-9A-Fa-f]{40})', roms):
            if " (" not in name:
                continue
            found = sheets.get(name, [])
            if not found:
                # Same title and a shared region: another revision or an older name.
                # The app shows which version the list was made for.
                title, tags = name.split(" (", 1)
                region = set(tags.split(")")[0].split(", "))
                found = ["~" + path for path in sheets.get(title, [])
                         if region & set(path.split(title + " (", 1)[-1].split(")")[0].split(", "))]
            if found:
                games[sha1.lower()] = sorted(found)

with open(sys.argv[1], "w") as out:
    json.dump({"commit": COMMIT, "games": games}, out, ensure_ascii=False, separators=(",", ":"))
print(len(games), "cartridges with cheats")
