## The Contractor by ZazaTsar, v2.0 beta 5: fixes (early beta, open source)

> **Early beta.** Please report bugs with your `vise.log` (beside `vodka.exe`) on the Issues page. Copy it right after the problem, before you restart the game: the game rewrites it at every start.

**Needs:** GTA VI build 1.0.2.1 on PC through VODKA. Everything else is in the zip.

### Fixed in beta 5
- **Slowdown as you close in on a guarded mark** (worst on File 10, reported by a player: 15–30 s at a few frames a second). While the mark, the bodyguards and the getaway car were being made, the game was asked to search the area for them every frame. It now looks a few times a second, loads their models side by side, and a detail uses at most two bodyguard models.
- **People in your uniform turned on you on their own ground.** A uniform only counted with the site or company it came from. Now everyone in the same uniform (security at any firm, workers at any building site, airport staff, boat crews, fire, medics, the military and the navy) takes you for one of them, and their ground is open to you. Shop and hotel staff clothes still count only at their own workplace.

Beta 4's disguise update (uniforms, roles, perks, the law, suspicion and vehicle keycards) is all still here: see the [beta 4 notes](https://github.com/ZazaTsar/the-contractor/releases/tag/v2.0-beta.4).

### Install
Close the game, unzip, double-click `Install.cmd`, start the game. Installing over an earlier beta keeps your progress.

### Source
Open source under GPL-3.0-only with [additional terms](https://github.com/ZazaTsar/the-contractor/blob/main/ADDITIONAL-TERMS.md). See [SOURCE.md](https://github.com/ZazaTsar/the-contractor/blob/main/SOURCE.md) to check every file in the zip.
