## The Contractor by ZazaTsar, v2.0 beta 8: the undressed-in-a-disguise fix (early beta, open source)

> **Early beta.** Please report bugs with your `vise.log` (beside `vodka.exe`) on the Issues page. Copy it right after the problem, before you restart the game: the game rewrites it at every start.

**Needs:** GTA VI build 1.0.2.1 on PC through VODKA. Everything else is in the zip.

This is beta 7 with one fix. Only `scripts\contractor_cover.luau` and the README changed.

### Fixed: a disguise could leave you undressed
While you wear a disguise the game sometimes takes garments off you again: after a takedown, getting out of a car, taking off a hat, glasses or body armour. The mod is meant to put the disguise back on. Instead it often took that for you changing clothes yourself, stopped watching, and left you part undressed.
- **It now tells the two apart.** You are left alone only when you really have other clothes on: two garments or more that are neither the disguise's nor your own. Otherwise the disguise goes back on within about a second.
- **It no longer gives up for good** after the game has taken the disguise off five times. The count starts again once the disguise has stayed on for 20 seconds.
- **Another window in front of the game.** The plugin that dresses you is not reached while the game is not the window in front, and those unanswered tries used to end the watch. Now they are not counted: it keeps asking, and the disguise goes back on when you return to the game.

### How far it has been tested
Checked offline (a stand-in game that runs the scripts, with stand-in clothing data): stripped and put back, really changed and left alone, a minute with no answer, and the five tries. The same checks fail on beta 7. The rest of the offline checks give the same results as beta 7. In the game the new check has been seen spotting the stripped state and asking for the disguise back; the disguise going back on in the game has not been seen yet. You may see about a second of missing clothes before they return.

### Known
- ASSASSINATE plays the game's grab from behind and then they drop; there is no finishing move of its own yet.
- The whistle and coin keys are not on the app's CONTROLS page yet: they are in CONFIG at the top of `scripts\contractor_moves.luau`.

Everything from beta 7 is still here: see the [beta 7 notes](https://github.com/ZazaTsar/the-contractor/releases/tag/v2.0-beta.7).

### Install
Close the game, unzip, double-click `Install.cmd`, start the game. Installing over an earlier beta keeps your progress.

### Source
Open source under GPL-3.0-only with [additional terms](https://github.com/ZazaTsar/the-contractor/blob/main/ADDITIONAL-TERMS.md). See [SOURCE.md](https://github.com/ZazaTsar/the-contractor/blob/main/SOURCE.md) to check every file in the zip.
