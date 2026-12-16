## The Contractor by ZazaTsar, v2.0 beta 7: beside the Drug Dealer mod (early beta, open source)

> **Early beta.** Please report bugs with your `vise.log` (beside `vodka.exe`) on the Issues page. Copy it right after the problem, before you restart the game: the game rewrites it at every start.

**Needs:** GTA VI build 1.0.2.1 on PC through VODKA. Everything else is in the zip.

### Fixed: the clash with the Drug Dealer mod
Earlier betas installed their helper plugin as `plugins\drug-inv.asi`, which is the Drug Dealer mod's own file name. Installing, updating or removing one mod could change or break the other.
- The Contractor's copy of the helper is now `plugins\contractor-helper.bin`, and its installer never writes or removes `drug-inv.asi` again.
- **With the Drug Dealer mod installed**, that mod's own plugin serves both mods. **Without it**, the Contractor starts its own copy. Only one copy ever runs.
- `contractor-pay.log` (beside `vodka.exe`) says which is in use, on a line starting `helper:`.
- Installing over an earlier beta removes the old `drug-inv.asi` only if it is still the file the Contractor put there and the Drug Dealer mod is not installed.

### New
- **Low hedges hide you.** Waist-high hedges and planted borders were not counted as bushes. Now leaves anywhere from the knee to the chest count, and guards do not see you through them. The HIDDEN IN THE BUSHES chip shows off a contract too. One pot plant or tree beside you no longer counts: it takes leaves on most sides.
- **Bodies in water.** A body dropped or thrown into water is hidden, as one put down in bushes is. Washed out again, it can be found again.

### Fixed
- **The mansion could be locked.** The game locks that house after its own robbery there, which left the boss and the tiger shut inside. "A message to the cartel" is now at a house that stays open, and the boss, his guards and the tiger are only put where there is a way to walk in.
- **People missing from a job.** Anyone who took more than five seconds to appear (the boss, the tiger, some guards) was given up on. They get twelve seconds now.

### How far it has been tested
Played in the game: the low-hedge chip and the longer wait for people to appear. Checked offline only so far (a stand-in game that runs the scripts): a body in a hedge, a body in water, and the mansion at its new house. The helper under its new name was run in VISE's own plugin host, and the installer in test folders, with and without the Drug Dealer mod's plugin; **it has not yet been played in the game without the Drug Dealer mod installed.** If the app's screen stays blank after this update, please send `contractor-pay.log` and `vise.log`; beta 6 is still on the Releases page.

### Known
- ASSASSINATE plays the game's grab from behind and then they drop; there is no finishing move of its own yet.
- The whistle and coin keys are not on the app's CONTROLS page yet: they are in CONFIG at the top of `scripts\contractor_moves.luau`.

Beta 6's stealth update is all still here: see the [beta 6 notes](https://github.com/ZazaTsar/the-contractor/releases/tag/v2.0-beta.6).

### Install
Close the game, unzip, double-click `Install.cmd`, start the game. Installing over an earlier beta keeps your progress.

### Source
Open source under GPL-3.0-only with [additional terms](https://github.com/ZazaTsar/the-contractor/blob/main/ADDITIONAL-TERMS.md). See [SOURCE.md](https://github.com/ZazaTsar/the-contractor/blob/main/SOURCE.md) to check every file in the zip.
