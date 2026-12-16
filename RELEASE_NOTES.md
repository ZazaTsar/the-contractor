## The Contractor by ZazaTsar, v2.0 beta 6: the stealth update (early beta, open source)

> **Early beta.** Please report bugs with your `vise.log` (beside `vodka.exe`) on the Issues page. Copy it right after the problem, before you restart the game: the game rewrites it at every start.

**Needs:** GTA VI build 1.0.2.1 on PC through VODKA. Everything else is in the zip.

### New in beta 6
- **ASSASSINATE.** Come up behind anyone who has not noticed you and the game's prompt shows on them. Press its button and you take them in the game's own grab from behind; they go down without a shot. It works on anyone, on a contract or off it. Whoever sees it happen still sees it.
- **Guards see for themselves.** The game's own test knew where you were through walls and hedges once it had seen you, so the mod works sight out itself: guards see well ahead, less to the sides and nothing behind them, and walls, cars and anything solid block their view. Standing still or walking slowly you are seen from less far; running you are seen from further, and heard from behind.
- **Bushes hide you.** With leaves round you nobody sees you, unless they are right on top of you or you run. A chip, HIDDEN IN THE BUSHES, says so.
- **Hide the bodies.** Pick a body up the game's own way (its button held over someone who is down), carry it into bushes and put it down there: nobody finds it. Picked up again, it can be found again.
- **Lures, on a contract.** **H** whistles, and the nearest guard in earshot comes to where you stood. **J** throws a coin the way you look, and the guard nearest to where it lands goes to look. On a controller: the right stick pressed in with D-pad left, or with D-pad right.
- **A new kind of contract, MANSIONS: "A message to the cartel".** A cartel boss at home in his mansion, his bodyguards, armed guards round the grounds, a pool party, and his tiger loose in the house. The job is the boss and the tiger, both. In a guard's clothes the house takes you for one of theirs; the tiger is not fooled up close.
- **The app while you drive.** In a vehicle the app has a list of its own (D-pad or the arrow keys, A or Enter, B or Backspace) and leaves you the steering, the pedals and getting out.

### Fixed
- **A hat, glasses or a mask changed your whole outfit while disguised.** The game dressed you again from its own record. The disguise is now put back on, with the hat or glasses you chose.
- **A Lucia made with Modmee was refused a disguise** (contractor-dress.asi version 8). Modmee is still not needed.
- The contractor's texts are shorter.

### How far it has been tested
Played in the game: ASSASSINATE, taking a guard's uniform after it, and the HIDDEN IN THE BUSHES chip. Checked offline only so far (a stand-in game that runs the scripts): carrying a body into bushes, the whistle and the coin, the mansion, the app's list in a vehicle, and the hat-and-glasses fix. If the mansion's house cannot be read when you get there, the contract is void at no cost. Tell us how these go.

### Known
- ASSASSINATE plays the game's grab from behind and then they drop; there is no finishing move of its own yet.
- The whistle and coin keys are not on the app's CONTROLS page yet: they are in CONFIG at the top of `scripts\contractor_moves.luau`.

Beta 5's fixes and beta 4's disguise update are all still here: see the [beta 5 notes](https://github.com/ZazaTsar/the-contractor/releases/tag/v2.0-beta.5).

### Install
Close the game, unzip, double-click `Install.cmd`, start the game. Installing over an earlier beta keeps your progress.

### Source
Open source under GPL-3.0-only with [additional terms](https://github.com/ZazaTsar/the-contractor/blob/main/ADDITIONAL-TERMS.md). See [SOURCE.md](https://github.com/ZazaTsar/the-contractor/blob/main/SOURCE.md) to check every file in the zip.
