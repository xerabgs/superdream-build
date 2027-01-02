# superdream on Mac: unofficial build recipe

Build [superdream](https://github.com/achimala/superdream) as a native Mac app, using only your web browser. No iPhone, no Xcode install and no PlayCover needed. GitHub's servers do the building.

superdream is an emulator by [Anshu Chimala (@anshuc)](https://x.com/anshuc) that gives Pokémon Emerald a 3D world. It officially runs on iOS. This repo holds a small set of patches and a GitHub Actions workflow that turn it into a Mac app.

> [!IMPORTANT]
> This is an unofficial fan project. It is not affiliated with or supported by superdream, Nintendo, The Pokémon Company or Anthropic. **No ROM, game file or prebuilt app is included.** You need your own legally obtained English Emerald ROM.

## What the patches add

- Runs as a regular Mac app through Mac Catalyst
- Keyboard controls
- A resizable window, with 3D rendered at the window's size
- No macOS alert sound while you hold a key

## What you need

- A Mac with Apple silicon (M1 or later) and macOS 15 or later. **Intel Macs are not supported.**
- A free GitHub account
- Your own English Pokémon Emerald ROM, as an unzipped `.gba` file
- About 1 GB of free space for the graphics download

Tested on one Apple silicon MacBook Air. Other Apple silicon Macs should work but have not been tested.

## Step 1: Build the app

1. Sign in to GitHub and open this repository.
2. Click **Fork** (top right), then **Create fork**.
3. In your fork, click the **Actions** tab.
4. Click **I understand my workflows, go ahead and enable them**.
5. In the left sidebar, click **Build superdream Catalyst**.
6. Click **Run workflow** (right side), keep the branch on **main**, then click the green **Run workflow** button.
7. Refresh the page and click the new run. A yellow icon means it is building, green means done and red means it failed.

The build takes about an hour. You can close the tab while it runs.

## Step 2: Download and install

1. Open the finished run and scroll down to **Artifacts**.
2. Click **superdream-catalyst** to download it.
3. Unzip it. There is a second ZIP inside, so unzip that too. You should now see the **superdream** app.
4. Drag **superdream** into your **Applications** folder.
5. Double-click it. If macOS blocks it, click **Done**. Do not click *Move to Trash*.
6. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.
7. Open the app again and confirm.
8. Once the app works, go back to the run and delete the artifact with the trash icon. In a public fork, anyone signed in to GitHub can download it.

macOS shows this warning because the app is signed locally and not notarized by Apple. Only open a build that you made yourself.

## Step 3: Play

1. Click **+** and choose your `.gba` file.
2. Keep the window open while the 3D graphics download (about 694 MB).
3. Click **Play Enhanced** for 3D, or **Play Classic** for the original look.
4. Drag a corner of the window to resize it. A bigger window gives a sharper picture and uses more power.

Save inside the game before you quit.

## Controls

| Game Boy Advance | Keyboard |
| --- | --- |
| D-pad | Arrow keys |
| A | Z |
| B | X |
| L | A |
| R | S |
| Select | V |
| Start | B |

To change the keys, edit the `peta` list near the top of `mac.py` in your fork, then run the workflow again.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| The run fails with "The job was not acquired by Runner" | GitHub had no free Mac server. Run the workflow again later. |
| The run fails with another error | Open the run, copy the text under **Annotations** and open an issue here. |
| The app does not open | Repeat the **Open Anyway** steps above. |
| The graphics download stops | Check your connection and free space, then reopen the app. |

Please do not report problems with this Mac version to the superdream project. Open an issue here first.

## How it works

- `mac.py` adds the keyboard controls, window support and alert sound fix.
- `catalyst.py` adapts the project for Mac Catalyst.
- `.github/workflows/build-catalyst.yml` downloads superdream from its official repository, applies both patches and builds the app.

The workflow is pinned to one superdream commit, `5a0f263`, so new upstream releases are not included automatically. It uses GitHub's Intel Mac servers, and may need changes if GitHub retires them.

## Credits

- **[superdream](https://github.com/achimala/superdream)** was created by **Anshu Chimala ([@anshuc](https://x.com/anshuc))** and the superdream contributors. The emulator, 3D world, graphics and design are their work. If you enjoy it, [buy the creator a coffee](https://buymeacoffee.com/anshuc).
- **[mGBA](https://github.com/mgba-emu/mgba)** is the emulator core that superdream uses.
- **Mac build recipe** by [xerabgs](https://github.com/xerabgs).
- **[Claude](https://claude.ai) by Anthropic** wrote the patches and the build workflow with xerabgs.

## Licenses

This repo does not contain superdream's source code or artwork. The workflow downloads them from the official repository, where they keep their own terms:

- Platform code: MIT
- Emerald enhancement code: [PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0)
- Emerald graphics: [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/)
- superdream name, logo and icon: reserved by their owners

Required Notice: Copyright 2026 Anshu Chimala and the superdream enhancement contributors. Licensed under PolyForm Noncommercial 1.0.0.

Builds are for personal, noncommercial use. Do not sell them or upload them elsewhere as an official superdream app. Read superdream's [licensing guide](https://github.com/achimala/superdream/blob/main/LICENSING.md) and [branding rules](https://github.com/achimala/superdream/blob/main/TRADEMARKS.md) before sharing a build.

Pokémon and related names belong to their respective owners.
