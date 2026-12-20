## The Contractor by ZazaTsar, v2.0 beta 9: STORY MODE (early beta, open source)

> **Early beta.** Please report bugs with your `vise.log` (beside `vodka.exe`) on the Issues page. Copy it right after the problem, before you restart the game: the game rewrites it at every start.

**Needs:** GTA VI build 1.0.2.1 on PC through VODKA. Everything else is in the zip.

### STORY MODE
The Contractor now has a story. **STORY MODE** is the first row of the app: one story, played in order, from the bottom of a chain of money, blackmail and protection to the top. The app shows it as a ladder. Each chapter is decrypted once you cut the one below it, with its own dossier and the Cicada's texts along the way, and keeps your best run (done, professional, silent assassin).

| | Chapter | Where |
|---|---|---|
| 1 | **THE COURIER** | The rooftop bar of Effluvia (new) |
| 2 | **THE PATRON** | A long shot from the helipad of Maven Residences (new) |
| 3 | **CARTEL MESSAGE** | The mansion: the boss and his tiger |
| 4 | **THE FINANCIER** | The party on his yacht |

- **Chapter 1, the courier.** He drinks every night on the rooftop of Effluvia with a bodyguard, security and a crowd. Get a parachute from Ammu-Nation first: that roof has one quick way down. Once he knows you're there he doesn't run, because there's nowhere to go. He's scared and puts his hands up. Face to face he drops to his knees and begs. Kill him then for the **COLD BLOODED** bonus (+10%).
- **Chapter 2, the patron.** From the helipad on the roof of Maven Residences, a long shot at a crowd on the walkway by the concert hall, about 250 m below. The mark has the contract's marker over him. Hit somebody else and it costs a quarter of the pay, and they all run.
- **The mansion's boss keeps a routine** (his office, the pool, a quiet spot, a back room) with a bodyguard on his heels, and every second guard walks a beat. A found body stops it all.

The mansion and the yacht party moved into the story; whatever you had done of them stays done.

**More is coming soon.** These four chapters are the start. More chapters and missions are on the way, and **version 10 is where it all comes together**.

### Also new
- **Prone.** F3, or the right stick pressed in with D-pad down, lies you down. Crawl with the stick. Lying down, guards see you from half as far away and low walls hide you, and a gun stays in your hands.
- **THE SHOWMAN** (AT SEA): his car show on a party barge on the waterways, with music, supercars, SUVs with product in the boots, and a jetski for you. New and rough, see Known.
- **A pink route to every contract's area**, instead of the waypoint that disappeared whenever you set one of your own. Your own waypoint takes over while you have it. Clear it or reach it and the pink route comes back.
- **Detection meter** at the top of the screen, under the compass, while a contract's guards notice you. Full, they draw.
- **Swimwear** counts as a guest's at any pool or boat party, your own bikini or trunks too.

### Bug fixes from rune
Big thanks to **rune**, who sent in a set of fixes. They're merged and checked:
- ASSASSINATE no longer shows through walls, doors or cars, where the game won't let you take out a weapon, or on the story's named characters and the people the game's own missions put in place. Each check can be switched off in CONFIG in `scripts\contractor_moves.luau` (`walls`, `no_weapons`, `story`).
- **DISGUISE TIP** in MORE: switch off the note that names the key for taking someone's clothes (the key still works). The choice is kept for your next game.
- The MORE page is drawn tighter, and the words fit their rows.

### Known
- THE SHOWMAN: the barge can run aground on its way down the waterway, and the game may put its own cargo on the deck. If the deck can't be cleared, the contract is void at no cost.
- Chapter 1: no Ammu-Nation is marked on the map yet. Buy a parachute at any Ammu-Nation before you go up.
- Prone: aiming and firing lying down are new. Moving while aiming doesn't work.
- ASSASSINATE plays the game's grab from behind and then they drop. There's no finishing move of its own yet.

Everything from beta 8 is still here: see the [beta 8 notes](https://github.com/ZazaTsar/the-contractor/releases/tag/v2.0-beta.8).

### Install
Close the game, unzip, double-click `Install.cmd`, start the game. Installing over an earlier beta keeps your progress.

### Credits
- Bug fixes: **rune**.
- Prone and firing while prone: from **worldsmith by worldsmithh**, in **Zyder**'s prone edition (GPL-3.0-or-later). Its notice is in `files\licenses\WORLDSMITH-NOTICE.md`.

### Source
Open source under GPL-3.0-only with [additional terms](https://github.com/ZazaTsar/the-contractor/blob/main/ADDITIONAL-TERMS.md). See [SOURCE.md](https://github.com/ZazaTsar/the-contractor/blob/main/SOURCE.md) to check every file in the zip.
