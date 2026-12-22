# Changelog

Every release of **The Contractor by ZazaTsar**, newest first. All are early-beta pre-releases for GTA VI build 1.0.2.1 on PC through VODKA. Downloads are on the [Releases](https://github.com/ZazaTsar/the-contractor/releases) page.

---

## v2.0 beta 9.1: no installer (22 December 2026)

Beta 9 packed again, with the same game.

### Changed
- **No installer.** Nothing in the zip runs by itself. It holds two folders, `1 - VISE` and `2 - The Contractor`, that you copy beside `vodka.exe` yourself. Antivirus programs took the old installer for a trojan.
- The helper plugin is now `plugins\contractor-helper.dll` (it was `contractor-helper.bin`). Coming from beta 9 or older, delete the old `.bin`.

---

## v2.0 beta 9: STORY MODE (20 December 2026)

### New
- **STORY MODE**, the first row of the app. One story, played in order, from the bottom of a chain of money, blackmail and protection to the top. The app shows it as a ladder: each chapter is decrypted once you cut the one below it, with its own dossier and the Cicada's texts along the way. Each chapter keeps your best run (done, professional, silent assassin).
  1. **THE COURIER**: the rooftop bar of Effluvia (new)
  2. **THE PATRON**: a long shot from the helipad of Maven Residences (new)
  3. **CARTEL MESSAGE**: the mansion, the boss and his tiger
  4. **THE FINANCIER**: the party on his yacht
- **Chapter 1, the courier.** Get a parachute from Ammu-Nation first: the roof has one quick way down. Once he knows you're there he doesn't run, because there's nowhere to go. He's scared and puts his hands up. Face to face he drops to his knees and begs. Kill him then for the **COLD BLOODED** bonus (+10%).
- **Chapter 2, the patron.** From the helipad, a long shot at a crowd on the walkway by the concert hall, about 250 m below. The mark has the contract's marker over him. Hit somebody else and it costs a quarter of the pay, and they all run.
- **The mansion's boss keeps a routine** (office, pool, a quiet spot, a back room) with a bodyguard on his heels, and every second guard walks a beat. A found body stops it all.
- **THE SHOWMAN** (AT SEA): his car show on a party barge on the waterways, with music, supercars, SUVs with product in the boots, and a jetski for you.
- **Prone.** F3, or the right stick pressed in with D-pad down. Crawl with the stick. Lying down, guards see you from half as far away, low walls hide you, and a gun stays in your hands.
- **A pink route to every contract's area**, instead of the waypoint that disappeared whenever you set your own.
- **Detection meter** under the compass while a contract's guards notice you. Full, they draw.
- **Swimwear** counts as a guest's at any pool or boat party, your own bikini or trunks too.

### Changed
- The mansion and the yacht party moved into STORY MODE; whatever you had done of them stays done. MANSIONS is no longer a kind of contract.

### Fixed (sent in by rune)
- ASSASSINATE no longer shows through walls, doors or cars, where the game won't let you take out a weapon, or on the story's named characters and the people the game's own missions put in place. Each check has a switch in CONFIG in `scripts\contractor_moves.luau`.
- **DISGUISE TIP** in MORE: switch off the note that names the key for taking someone's clothes. The choice is kept.
- The MORE page is drawn tighter, and the words fit their rows.

### Known
- THE SHOWMAN is rough: the barge can run aground, and if the game's cargo stays on the deck the contract is void at no cost.
- Chapter 1: no Ammu-Nation is marked on the map yet.
- Prone: moving while aiming doesn't work.

---

## v2.0 beta 8: the undressed-in-a-disguise fix (17 December 2026)

### Fixed
- **A disguise could leave you undressed.** When the game took garments off you (after a takedown, getting out of a car, taking off a hat, glasses or body armour), the mod took it for you changing clothes and stopped putting the disguise back. Now it only leaves you alone when you really have other clothes on; otherwise the disguise goes back on within about a second.
- It no longer gives up for good after the disguise has come off five times. The count starts again once it has stayed on for 20 seconds.
- With another window in front of the game, the disguise now goes back on when you return, instead of the watch ending.

---

## v2.0 beta 7: beside the Drug Dealer mod (16 December 2026)

### Fixed
- **The clash with the Drug Dealer mod.** The helper plugin used to be installed as `plugins\drug-inv.asi`, the Drug Dealer mod's own file name. It is now `plugins\contractor-helper.bin`, and the installer never writes or removes `drug-inv.asi`. Only one copy of the helper ever runs.
- **The mansion could be locked.** The game locks that house after its own robbery there. "A message to the cartel" moved to a house that stays open.
- **People missing from a job.** Anyone who took more than five seconds to appear was given up on. They now get twelve.

### New
- **Low hedges hide you.** Leaves anywhere from the knee to the chest count, and guards don't see you through them. A single pot plant or tree no longer counts.
- **Bodies in water** are hidden, like bodies in bushes.

---

## v2.0 beta 6: the stealth update (16 December 2026)

### New
- **ASSASSINATE.** Come up behind anyone who hasn't noticed you and take them in the game's own grab from behind. On a contract or off it.
- **Guards see for themselves:** well ahead, less to the sides, nothing behind them, and not through walls, cars or anything solid. Running makes you seen from further and heard from behind.
- **Bushes hide you**, with the HIDDEN IN THE BUSHES chip.
- **Hide the bodies:** carry a body into bushes and put it down, and nobody finds it.
- **Lures on a contract:** H whistles a guard over; J throws a coin for a guard to check.
- **MANSIONS: "A message to the cartel".** A cartel boss at home, his bodyguards, armed guards, a pool party and his tiger. The job is the boss and the tiger, both.
- **The app while you drive**, with its own list, leaving you the steering and the pedals.

### Fixed
- A hat, glasses or a mask changed your whole outfit while disguised.
- A Lucia made with Modmee was refused a disguise.
- The contractor's texts are shorter.

---

## v2.0 beta 5: fixes (16 December 2026)

### Fixed
- **Slowdown as you closed in on a guarded mark** (worst on File 10). The game was searched for the mark and bodyguards every frame; now a few times a second, with models loaded side by side.
- **People in your uniform turned on you on their own ground.** Everyone in the same uniform now takes you for one of them, at any site or company. Shop and hotel staff clothes still count only at their own workplace.

---

## v2.0 beta 4: the disguise update (16 December 2026)

### New
- **Every uniform in the game is known** (533 kinds of people): police, security, construction, airport staff, boat crews, fire, medics, military, navy and workplace staff.
- **Their clothes give you their role:** their group takes you for one of them, and their ground is open to you.
- **Perks you can see:** the disguise's name, icon and perks slide in, and a chip above the map shows the disguise with a meter for how closely you're watched.
- **The cover lasts until someone sees through it**, instead of running out after three minutes. Seniors of each kind look closer.
- **The law in a police uniform:** stations, impound lots and restricted areas are open, and small crimes are overlooked.
- **Marked cars** don't blow your cover until an officer sees you in one.
- **Vehicle keycards:** each uniform opens its own vehicles, with no hotwiring.
- **Whole looks:** the person you take a disguise from is left in their underwear.

### Fixed
- Picking up a hat while disguised changed your outfit.
- A security guard counted as work clothes.
- A police uniform could be blown the moment it went on.

---

## v2.0 beta 3 (16 December 2026)

### New
- **Set every key and button in the game:** MORE, then CONTROLS. Kept for the next game; RESET ALL puts everything back. Keys two actions share are shown in red.
- **A MORE page** with CONTROLS, HOW TO PLAY and ABOUT.
- **The disguise's tap button can be changed.**

### Fixed
- Knocked-out bodies kept losing their TAKE DISGUISE prompt after about half a minute.

---

## v2.0 beta 2: open source (14 December 2026)

### Changed
- **Now open source** under GPL-3.0 only: the scripts, the plugins' C code and the installer, with [SOURCE.md](SOURCE.md) explaining every file in the zip.
- The zip unpacks properly with every tool, Linux and macOS included.
- Gameplay is the same as beta 1.

---

## v2.0 beta 1 (14 December 2026)

The first release on GitHub.

- **The Contractor app** on your phone, with its own cicada home-screen tile.
- **Six kinds of work:** hits, stealth, kidnappings & interrogations, long shots, drive-bys and work at sea (superyacht parties and speedboat chases).
- **Marks made for every contract**, with routines and one to three armoured bodyguards.
- **Disguises taken from bodies**, with roles, a SUSPICION meter and an enforcer who sees through you.
- **Ratings** (SILENT ASSASSIN to BUTCHER) decide your pay; ranks from UNKNOWN to CICADA.
- **Agency kit:** a boat at the shore, an inside man with a uniform, getaway cars.
- Built on VISE 0.5.0, with pay into Buckme.
