## The Contractor by ZazaTsar, v2.0 beta 4: the disguise update (early beta, open source)

> **Early beta.** Please report bugs with your `vise.log` (beside `vodka.exe`) on the Issues page.

**Needs:** GTA VI build 1.0.2.1 on PC through VODKA. Everything else is in the zip.

### New in beta 4
- **Every uniform in the game is known.** Police, security, construction, airport staff, boat crews, firefighters, medics, the military, the navy and workplace staff (533 kinds of people).
- **Their clothes give you their role.** Their group takes you for one of them, and their ground is open to you: a police station, a building site, an airport, a base.
- **Perks you can see.** When a disguise goes on, its name, icon and perks slide in at the side of the screen, in the game's own style. A chip above the map shows the disguise while you wear it, with a meter for how closely you're being watched.
- **The cover lasts until someone sees through it.** It no longer runs out after three minutes. The seniors of each kind look closer: SWAT and tactical officers, the site supervisor, the head of security, a captain, an officer. Raising a gun, running or standing over a body in front of them fills the meter faster.
- **The law in a police uniform.** Stations, impound lots and restricted areas are open, and small crimes are overlooked. Hurting an officer, or a second person in front of the police within two minutes, blows the cover.
- **Marked cars.** A car the police are after, taken with no officer seeing, doesn't blow your cover until an officer sees you in it.
- **Vehicle keycards.** Each uniform opens its own vehicles, with no hotwiring and no crime for taking them: police cars, military vehicles, navy boats, aircraft for airport staff, boats for a boat crew, forklifts and other building-site vehicles for work clothes, fire trucks, ambulances and security vans.
- **Whole looks.** The person you take a disguise from is left in their underwear.
- **Fixed:** picking up a hat while disguised changed your outfit; a security guard counted as work clothes; a police uniform could be blown as "you attacked a police officer" the moment it went on.

### Tested how
The underwear, roles, perks list and police law were played in the game. Recognising every uniform, suspicion for every disguise and the keycards have been checked offline so far. If a vehicle your uniform should open stays locked, send the `keycard:` lines of `vise.log`: most police cars are a civilian model in police colours, and those open only when the game says the car belongs to the police.

### Install
Close the game, unzip, double-click `Install.cmd`, start the game. Phone out, then the cicada tile or RB (Q). Installing over an earlier beta keeps your progress.

### Credits
The whole-look method is credited to KLVS and Z-ROX and to Modmee (Modmee is not needed).

### Source
Open source under GPL-3.0-only with [additional terms](https://github.com/ZazaTsar/the-contractor/blob/main/ADDITIONAL-TERMS.md). See [SOURCE.md](https://github.com/ZazaTsar/the-contractor/blob/main/SOURCE.md) to check every file in the zip.
