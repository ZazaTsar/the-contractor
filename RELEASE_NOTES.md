## The Contractor by ZazaTsar, v2.0 beta 9.1: no installer (early beta, open source)

> ⚠️ **Antivirus: it's a false positive.** Some antivirus programs (including Windows Defender and Chrome) may flag this mod. Like any script extender, it loads into the game and changes the game's memory, and that is what they notice. It's open source: every file of ours in the zip is built from the code in this repository. Reported to Microsoft as a false positive (review pending). Got a warning? Open an issue instead of reporting the mod.

**This is beta 9 packed again, with the same game.** What changed is how it comes:
- **No installer.** Nothing in the zip runs by itself: there are no `.cmd` or PowerShell files. You copy two folders yourself.
- The helper plugin is now `plugins\contractor-helper.dll` (it was `contractor-helper.bin`).

Everything new in beta 9 (STORY MODE, prone, THE SHOWMAN, the pink route, rune's fixes) is in the [beta 9 notes](https://github.com/ZazaTsar/the-contractor/releases/tag/v2.0-beta.9).

### Install
1. Close the game.
2. Open the folder `vodka.exe` is in. With the AmericasLauncher: `%LOCALAPPDATA%\AmericasLauncher\sources\vodka\target\release` (paste it into File Explorer's address bar).
3. Copy everything **inside** `1 - VISE (skip if you already have VISE)` into it. Skip this if you already have VISE 0.5.0 or newer there.
4. Copy everything **inside** `2 - The Contractor` into it. Say yes to merging folders and replacing files.
5. Coming from beta 9 or older: delete `plugins\contractor-helper.bin`. From beta 6 or older, also delete `plugins\drug-inv.asi`, unless you have the Drug Dealer mod.
6. Start the game. Your progress is kept.

Uninstalling is in `README.txt`.

**SHA-256** of `The-Contractor-by-ZazaTsar-v2.0-beta.9.1.zip`:
`509a2228dcb6d661bc542be662a594b5cd29f10325572f9f4d9d493ba96b41ad`

### Source
Open source under GPL-3.0-only with [additional terms](https://github.com/ZazaTsar/the-contractor/blob/main/ADDITIONAL-TERMS.md). See [SOURCE.md](https://github.com/ZazaTsar/the-contractor/blob/main/SOURCE.md).
