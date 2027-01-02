<p align="center"><img src="icon.svg" width="128" alt="Saiyume icon"></p>

# Saiyume

Play Pokémon Emerald in 3D on your Mac. Saiyume is an unofficial Mac version of [superdream](https://github.com/achimala/superdream), the emulator by [Anshu Chimala (@anshuc)](https://x.com/anshuc) that gives Emerald a 3D world. The name is short for *saikō no yume*, Japanese for "the best dream".

### [Download Saiyume for Mac](https://github.com/xerabgs/saiyume/releases/latest/download/Saiyume.zip)

> [!IMPORTANT]
> This is an unofficial fan project. It is not affiliated with or supported by superdream, Nintendo, The Pokémon Company or Anthropic. **No ROM or game file is included.** You need your own legally obtained English Emerald ROM.

## Features

- Runs as a regular Mac app
- 3D graphics drawn at the size of your window
- Keyboard controls that you can change
- Fast forward at 2×, 3× or 4×
- 9 save state slots for each game
- GameShark, Action Replay and CodeBreaker cheats, with a search that finds the list for your game
- Window sizes from 1× to 4×
- Play Classic for the original look, and for other Game Boy, Game Boy Color and Game Boy Advance games

## What you need

- A Mac with Apple silicon (M1 or later) and macOS 15 or later. **Intel Macs are not supported.**
- Your own legally obtained English Pokémon Emerald ROM, as an unzipped `.gba` file. Saiyume does not provide ROMs or links to them.
- About 1 GB of free space for the graphics download

Tested on one Apple silicon MacBook Air. Other Apple silicon Macs should work but have not been tested.

## Step 1: Install

1. [Download Saiyume.zip](https://github.com/xerabgs/saiyume/releases/latest/download/Saiyume.zip) and double-click it to unzip.
2. Drag **Saiyume** into your **Applications** folder.
3. Double-click it. If macOS blocks it, click **Done**. Do not click *Move to Trash*.
4. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.
5. Open Saiyume again and confirm.

macOS shows this warning because the app is not notarized by Apple. If you would rather not trust a download, you can [build it yourself](#build-it-yourself).

## Step 2: Play

1. Click **+** and choose the `.gba` file of your own legally obtained ROM.
2. Keep the window open while the 3D graphics download (about 694 MB).
3. Click **Play Enhanced** for 3D, or **Play Classic** for the original look.

Save inside the game before you quit. Save states are an extra, not a replacement.

## Controls

| Game Boy Advance | Keyboard |
| --- | --- |
| D-pad | Arrow keys |
| A | X |
| B | Z |
| L | A |
| R | S |
| Start | Return or B |
| Select | V |
| Fast forward | Hold Space |

| Menu command | Shortcut |
| --- | --- |
| Save state / Load state | ⌘S / ⌘L |
| Choose a state slot | ⌥⌘1 to ⌥⌘9 |
| Cheats | ⌘K |
| Change the controls and fast forward speed | ⌘J |
| Window size 1× to 4× | ⌘1 to ⌘4 |

## Cheats

1. Start your game and save a state first. A wrong code can damage your save.
2. Press **⌘K** and click **Find Cheats Online**. Saiyume recognizes the game from the file itself and downloads its list from the [libretro database](https://github.com/libretro/libretro-database).
3. Click **Add** next to a cheat. If it does nothing, also add the **Master Code** from the same list.

You can also type in your own codes with **Add Cheat**. ROM hacks and translations have no online list. Some cheats may not work in Play Enhanced.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| The app does not open | Repeat the **Open Anyway** steps above. |
| The graphics download stops | Check your connection and free space, then reopen the app. |
| The window size does not change | Leave full screen first. |
| A cheat breaks the game | Load your state, then turn the cheat off. |

Found a bug? [Open an issue here](https://github.com/xerabgs/saiyume/issues). Please do not report problems with Saiyume to the superdream project.

## Build it yourself

You only need a web browser and a free GitHub account. GitHub's servers do the building.

1. Sign in to GitHub and open this repository.
2. Click **Fork** (top right), then **Create fork**.
3. In your fork, click the **Actions** tab, then **I understand my workflows, go ahead and enable them**.
4. In the left sidebar, click **Build Saiyume**.
5. Click **Run workflow** (right side), keep the branch on **main**, then click the green **Run workflow** button.
6. Wait about an hour. A green icon means it is done. If it fails with "The job was not acquired by Runner", GitHub had no free Mac server, so run it again later.
7. Open the finished run, scroll down to **Artifacts** and click **Saiyume**. Unzip it, then unzip the second ZIP inside.

What each file does:

- `mac.py` and `catalyst.py` adapt superdream for the Mac.
- `saiyume.py`, `Saiyume.swift`, `OnlineCheats.swift` and `cheats.h` add the features listed above.
- `cheatlist.py` matches games to their cheat lists.
- `.github/workflows/build-saiyume.yml` downloads superdream from its official repository, applies the changes and builds the app.
- `.github/workflows/release.yml` publishes a finished build.

The build is pinned to one superdream commit, `5a0f263`, so new superdream releases are not included automatically.

## Credits

- **[superdream](https://github.com/achimala/superdream)** was created by **Anshu Chimala ([@anshuc](https://x.com/anshuc))** and the superdream contributors. The emulator, 3D world, graphics and design are their work. If you enjoy it, [buy the creator a coffee](https://buymeacoffee.com/anshuc).
- **[mGBA](https://github.com/mgba-emu/mgba)** is the emulator core that superdream uses.
- **[libretro database](https://github.com/libretro/libretro-database)** and its contributors provide the cheat lists.
- **Saiyume** is made by [xerabgs](https://github.com/xerabgs).
- **[Claude](https://claude.ai) by Anthropic** wrote the Mac changes, the icon and the build workflow with xerabgs.

## Licenses

Saiyume is free and for noncommercial use only. Do not sell it. It includes work under these terms:

- superdream platform code: MIT
- superdream Emerald enhancement code: [PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0)
- superdream Emerald graphics, downloaded by the app: [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/)
- mGBA: MPL 2.0. Its bundled parts and other libraries are listed in [NOTICE.txt](NOTICE.txt).
- libretro cheat lists: [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)

Required Notice: Copyright 2026 Anshu Chimala and the superdream enhancement contributors. Licensed under PolyForm Noncommercial 1.0.0.

The superdream name, logo and icon belong to their owners. Saiyume uses its own name and icon and is not an official superdream app. The full license texts are in the `Licenses` folder of the download.

Pokémon and related names belong to their respective owners.
