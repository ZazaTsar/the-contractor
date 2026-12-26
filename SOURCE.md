# Source code and how the release is built

The Contractor by ZazaTsar is free and open source under the **GNU General Public License v3.0 only** ([LICENSE](LICENSE)), with [additional terms](ADDITIONAL-TERMS.md) on credit, marking changed versions, and the name and logo. This page says what every file in the release zip is, where its source is, and how to check it.

## Layout

| Folder | What it is |
|---|---|
| [`src/scripts`](src/scripts) | The Luau scripts exactly as shipped (Luau is run from source, there is no compiling). Installed into `scripts\` beside `vodka.exe`. |
| [`src/build`](src/build) | Templates and tools that make three of those scripts: `build.ps1` makes `contractor.luau` and `lib/contractor_font.luau` from the templates; `cover-build/mkcover.js` makes `contractor_cover.luau`; `icon-build/mkicon.js` draws the phone tile `contractor_icon.png`; `uniforms/make-uniforms.js` and `uniforms/make-vehicles.js` make `lib/contractor_uniforms.luau` and `lib/contractor_vehicles.luau` from the game's ped and vehicle lists beside them; `disguise-icons/make-icons.html` draws the disguise icons in `lib/disguise` (open it in a browser); `music/mkmusic.js` makes the barge's music `lib/contractor_party.wav` (an original loop made from scratch); `luacheck.js` is a syntax checker. |
| [`src/plugins`](src/plugins) | C source of the three native plugins, `contractor-dress.asi`, `contractor-pay.asi` and `contractor-prone.asi`, with [`build.cmd`](src/plugins/build.cmd). |
| [`installer`](installer) | The player README (`README.txt`), `ADDITIONAL-TERMS.txt` and `vise.ini`, which are in the zip. Also the old installer (`Install.cmd`, `Uninstall.cmd`, the overlay switches, `tools/contractor-setup.ps1`), which is no longer in the zip since beta 9.1: players copy the files by hand. |
| [`licenses`](licenses) | MIT licences of VISE and Luau, and the worldsmith notice that goes with prone (`WORLDSMITH-NOTICE.md`). |

The website (`index.html`, `img`, `video`, `assets`) is also in this repository.

## What the three plugins do

All three are loaded by VISE from `plugins\` beside `vodka.exe`. A fourth file there, `contractor-helper.dll`, is the Drug Dealer mod's helper plugin (see the table below); VISE does not load it by itself. None of them uses the network, starts programs, touches the registry or reads or writes anything outside the game's own process and its folder.

**contractor-dress.asi**: the disguise system. The game has no script call that dresses the player in someone else's clothes over their own body, so this plugin calls the game's own outfit composer, the way the game's wardrobe does (method as in the GPL Protagonist Swap Mod; the whole-look method is credited to KLVS and Z-ROX and to Modmee).
- Takes requests from `vise.log` lines written by `contractor_cover.luau`, and answers in a small memory block it allocates at a fixed address.
- Runs the job on the script's thread by wrapping VISE's `GetAsyncKeyState` call (found by code pattern in `vise-luau.asi`; anything not its own is passed on).
- Reads `protagonist-swap.ini` (if that mod is installed) and writes `contractor-dress.log`.

**contractor-pay.asi**: payouts into Buckme.
- Takes requests from `vise.log` lines written by `contractor.luau`, and answers in a memory block it allocates at a fixed address.
- Starts the helper plugin. If the Drug Dealer mod's own `plugins\drug-inv.asi` is there, VISE has loaded that one and it serves both mods. If not, this plugin loads `plugins\contractor-helper.dll` (the same plugin under the Contractor's own file name) and passes VISE's start-up call, `vise_plugin_init`, on to it. Only one copy ever runs, and the Contractor's installer never writes or removes `drug-inv.asi`.
- Pays with a real game transaction through the game's own inventory routines. To run on the right thread it redirects one call inside the helper (14 bytes) to itself.
- Is not asked when the helper is `drug-inv.asi` 0.45 or newer: `lib/contractor_payout.luau` then has the helper put the pay into Buckme (`INV K`), with no search of the game's memory.
- Fallback: finds the Buckme cash record in the game's memory and changes its amount, then checks it worked and puts it back if not.
- Writes `contractor-pay.log`, `contractor-pay.ledger` (payouts to restore at the next start) and `contractor-pay.native` (a crash guard) beside `vodka.exe`.

**contractor-prone.asi**: a gun in your hands while lying down (`lib/contractor_prone.luau` lies you down with the game's own stance call; this plugin is only for the gun). From **worldsmith by worldsmithh**, in Zyder's prone edition (GPL-3.0-or-later), written anew in C; notice in [licenses/WORLDSMITH-NOTICE.md](licenses/WORLDSMITH-NOTICE.md).
- The game stands a lying person up when they hold something not marked as usable lying down, lets a lying person use what they hold only in first person, and takes the aim button as a request to crouch. Those are three tests in the game's code; the plugin changes them (8 bytes each), only where the code is byte for byte that of build 1.0.2.1, and puts them back as soon as the script stops asking.
- Asked by `lib/contractor_prone.luau` through VISE's key reads, with key codes nobody has (0x9E, 0x9F).
- Writes `contractor-prone.log` beside `vodka.exe`.

## Check the release yourself

1. **Scripts:** compare `src/scripts` with `scripts` in the zip's `2 - The Contractor` folder (VISE's helper libraries are in `1 - VISE`). They are byte for byte the same. To rebuild the generated ones: `node src/build/cover-build/mkcover.js src/build/cover-build/cover.template.luau out.luau` gives `contractor_cover.luau`. `build.ps1` needs the Drug Dealer mod's `drug_menu.luau` for the pixel letters (`-Reference`).
2. **Plugins:** run [`src/plugins/build.cmd`](src/plugins/build.cmd). The results match the released `.asi` files except for build timestamps: 6 bytes each for contractor-dress and contractor-prone (PE header and debug stamp), 20 bytes for contractor-pay (PE header and build id).
3. **Checksums** of every file in `The-Contractor-by-ZazaTsar-v2.0-beta.9.1.zip` are below. In the zip, `1 - VISE` is VISE 0.5.0 (the first four rows of the table below and VISE's licences), `2 - The Contractor` is the rest.

## Files in the zip that are not built from this repository

| File | From | Licence |
|---|---|---|
| `xinput1_4.dll`, `vise_core.dll`, `plugins/vise-luau.asi`, `profiles/*.json` | VISE 0.5.0, the VI Script Extender | MIT ([licenses/VISE-MIT.txt](licenses/VISE-MIT.txt)) |
| `scripts/lib/game_ui*.luau`, `*_helpers.luau`, `menu_bridge.luau` | VISE's script helper libraries (source is the file itself) | MIT |
| `scripts/lib/ui_kit_draw.luau`, `ui_kit_font.luau`, `ui_kit_atlas.png` | VISE's UI kit (draws the disguise's perks and chip) | MIT |
| `licenses/WORLDSMITH-NOTICE.md` | worldsmith by worldsmithh (the notice prone must carry) | as written in it |
| `plugins/contractor-helper.dll` | The Drug Dealer mod's helper plugin, `drug-inv.asi` (plugin 0.17.3), byte for byte, under another file name so the two mods never share a file: draws the app on the phone's screen, reads the controller, pays cash | belongs to the Drug Dealer mod |

## SHA-256 of the release files

```
7020828fdbd96d493cdab8e5fbc5057be3a2ac0f5723984e167b060ae3de31fd  README.txt
e57f1c320b8cf8798a7d2ff83a6f9e06a33a03585f6e065fea97f1d86db84052  LICENSE.txt
89755ff9c827533c8c9301abdf4ea0f3923dd2fb75d5d011a9a512f71d7437c5  ADDITIONAL-TERMS.txt
c7c6f287cc2594eec205aac1a5561d2a9d12c375483aff6b32f379da99544f84  1 - VISE (skip if you already have VISE)/licenses/Luau.txt
f2abfc0f7f7168ffc35149304d20099c85cbe78c48bd64dd51b91775611e0c15  1 - VISE (skip if you already have VISE)/licenses/VISE.txt
38c499b54795d31b183a2e5567e737a3201e3a010511d9b24bfb53c43de2b88e  2 - The Contractor/licenses/WORLDSMITH-NOTICE.md
0a161c613ff572cc07a476ffcdfb063728ea9abf6f467f66a81a99d5fb6fe2f4  2 - The Contractor/plugins/contractor-dress.asi
67d52eeba650badada12aa0d2d7e91537a106f0b4238eb7cf801172a03bbd19a  2 - The Contractor/plugins/contractor-helper.dll
e72c128e1f4f72e9fa2f9e79c8c583f1158eaab602edcd0a2ad1249b58a4a482  2 - The Contractor/plugins/contractor-pay.asi
38db182dd49327265d4d72c3ee392d11775c1191843b8447765000a67801ef70  2 - The Contractor/plugins/contractor-prone.asi
381eb7b42e640f5bcc8b5a29455cbe134db13aae390ed5f4a4677a834f2d0761  1 - VISE (skip if you already have VISE)/plugins/vise-luau.asi
4716aff968e8541f5920d983673c901961a6a1db96353110e928ff70d6bdfa22  1 - VISE (skip if you already have VISE)/profiles/1.0.2.1.json
2ae5631f14f1c71ba3309ec6371226841128af288c10c6068c3819b2e24e15fd  1 - VISE (skip if you already have VISE)/profiles/natives.1.0.2.1.json
6c1e9c3eab1d7d26086cb07376321eccf47fbe64894ff4329e21857e13b70c14  2 - The Contractor/scripts/contractor.luau
7e1643cd83e8e4e4319025adb9f1d927b2e98adac83d484a3dbd9f553533f293  2 - The Contractor/scripts/contractor.readme.txt
434e07ff942de45a956e88d4e3513ce70817299a5e76b55218adbeaecace3e79  2 - The Contractor/scripts/contractor_cover.luau
e2986d0989b9041bcc2cfdf4af98c28d0f0a841b48529195523231dda3821e25  2 - The Contractor/scripts/contractor_moves.luau
18402d8ff6e726e8f8c31e07c0263a503bdd4ec4279b2827535132bbf3749d57  2 - The Contractor/scripts/lib/contractor_barge.luau
7b86afd3624af362f6db55acc826b20e07789c7e285f237a005438c8b86a4131  2 - The Contractor/scripts/lib/contractor_buff.luau
a6ab3e65d28c94056d88a52f267dcbfcfa4993b4074f73fefb07d210797146cb  2 - The Contractor/scripts/lib/contractor_carlist.luau
d693455d8360d170c1db935977fa34f662b06a329309d8a9128f9fa63ad07755  2 - The Contractor/scripts/lib/contractor_crew.luau
d8469803651784c72ae2700f71180c8cc541abe19ade9fdf0f33cc513a4fc3c3  2 - The Contractor/scripts/lib/contractor_files.luau
082e37b31afa9a0a609ec47e1b17de98d4ddd07fa2bfdd4710357d962b929ec9  2 - The Contractor/scripts/lib/contractor_font.luau
b3c3e5031e7a8c951f71198d795d0bad67335823a533b294d346c3171477f80e  2 - The Contractor/scripts/lib/contractor_icon.png
8cbe44bb808cd0e1e9d0bbf55fe3400b67fec443c9879f4985e12e2d5e176030  2 - The Contractor/scripts/lib/contractor_keys.luau
4c7aecaad54a2ddae83c367f82aae858428c9e9120451654ac18b3c99ced37d2  2 - The Contractor/scripts/lib/contractor_kit.luau
46974109e4d0f0b0d237e1269107e3076b5a5868d2c922ee47c092ff695e6b22  2 - The Contractor/scripts/lib/contractor_mansion.luau
d4dd1d4a719ee10e5f10cfebc66265d0c3ea227c88af3be78a1fddb9f0223858  2 - The Contractor/scripts/lib/contractor_more.luau
34d38a8ac441db322568dbe9d9da1073bcd55f3da3855397e2dcd0a08069a2e3  2 - The Contractor/scripts/lib/contractor_party.wav
b3060568fca61c936923ffde792e3a1dfa0e7d2cc0ae213546716724cc78e850  2 - The Contractor/scripts/lib/contractor_prone.luau
97c21d19c1ab87e3ed7745af2fe4b14340877b8e2077378d3b6d94867de52a4c  2 - The Contractor/scripts/lib/contractor_rank.luau
9c8444a5df0343cf059ab03cc51bed018f5268d475d70dbeedcee1013ebf37d2  2 - The Contractor/scripts/lib/contractor_roles.luau
b8a26364001d0cda19cdb7659eb4043fc03dd90855c73346b99b0894033f45aa  2 - The Contractor/scripts/lib/contractor_routine.luau
8c0b4858042487a1bf9afe2ff6b5d920e8fd83e11442e2451d16387a50a3c0c1  2 - The Contractor/scripts/lib/contractor_screen.luau
4c86e5bc1390f08e24c4d5c8d54017fa18ccede13fa1120867eed350214328e8  2 - The Contractor/scripts/lib/contractor_snipe.luau
51c3b91d967ccc8512f84998df3471820995d0eb280f83a1a2920bb8eed32b6a  2 - The Contractor/scripts/lib/contractor_stage.luau
d1ef6c278ab20dbf6651276215f42bf47a6abea1454105987ace6def1ee95851  2 - The Contractor/scripts/lib/contractor_stealth.luau
460aea3b047e4d68939ee0fe4881b82d09c567f6db66ee362a3c91b95ee50f0f  2 - The Contractor/scripts/lib/contractor_story.luau
ff6b4e5749d786d504c2fbf8dcdc3e774432ade3e7a45b6c7e7ac74c5aa00f78  2 - The Contractor/scripts/lib/contractor_tile.luau
cc1430e74044fc6d83b89c7970ad82c0e7cedd265b126152f6dce57e88e20c3e  2 - The Contractor/scripts/lib/contractor_uniforms.luau
5d293d77e3efe837aba077d1f2f15d41436814cf53f84e5610efc44f533a4568  2 - The Contractor/scripts/lib/contractor_vehicles.luau
5aa02c1ff122f63eed12437a122c4152e6c000cd1a5ea69258d701eaf6d08aca  2 - The Contractor/scripts/lib/contractor_watch.luau
6866bac536ee42bf3e6f42a03603b93fc7d52a75dabd146b8beeef2e5b3de38e  2 - The Contractor/scripts/lib/contractor_yacht.luau
34e6aa48d530ea9d360e828d06267e671f48c9fc5da0b98671241395fca05f5f  2 - The Contractor/scripts/lib/disguise/contractor_dis_anchor.png
c7c8dfb382d5aaddab64c9ac41511ccf1fec96a976b2bb3dfed335f5c671366f  2 - The Contractor/scripts/lib/disguise/contractor_dis_badge.png
2cb8698c93642d29ce8965d660f268fcd0e03f46d1935005e15b7446da1fbade  2 - The Contractor/scripts/lib/disguise/contractor_dis_cicada.png
0aea403898325fcaddd0c8a7e76f169ad3e3a3a988f3b12d1665a2d09cc37d17  2 - The Contractor/scripts/lib/disguise/contractor_dis_flame.png
143bf206eea4f60928b8d52dade026a7409db18d8ff5d5c7660f0b109f4d53f3  2 - The Contractor/scripts/lib/disguise/contractor_dis_glass.png
3fbe726ca9919326e40b851e6b6c1b1a8bea4d940a27d49943bb5457681527df  2 - The Contractor/scripts/lib/disguise/contractor_dis_hardhat.png
d85542f7001c6eacf3c732f55fcbf598dac6876733ccc293ff6d1305a78a754e  2 - The Contractor/scripts/lib/disguise/contractor_dis_idcard.png
698e365bdef661590d3214cf2c16122341b9d647d47accac72b94fd5f4a71739  2 - The Contractor/scripts/lib/disguise/contractor_dis_key.png
c9857b09c16eb72227da908f269347ea9bc72ba76172b657496ec1aa2eb072d6  2 - The Contractor/scripts/lib/disguise/contractor_dis_leaf.png
aed416aa811365a044e1c64b21a7633626512c40a3152c00e419485b15522fa1  2 - The Contractor/scripts/lib/disguise/contractor_dis_mask.png
5b54fbf65116b3684d0dab41a6a083f1a97edf7f342989514e5ba91c10d6c545  2 - The Contractor/scripts/lib/disguise/contractor_dis_medic.png
cf8d9dfecb4eedaaffe4db05ba4965fda6e046aed29007afcd6af8cbee849bb3  2 - The Contractor/scripts/lib/disguise/contractor_dis_plane.png
3d1749ff0c77908895591eefd447d60f4ce29e3b97d89e85f1a81a3c0b10a730  2 - The Contractor/scripts/lib/disguise/contractor_dis_plus.png
af522de6684971808666ddee83169f595da6b10bb48fd9b2318e83f0acb4b15f  2 - The Contractor/scripts/lib/disguise/contractor_dis_shades.png
575e8978e99f8da2694aef2f9e32acf5b1889fe4c4340de97549ce3860059859  2 - The Contractor/scripts/lib/disguise/contractor_dis_shield.png
be8a8313961b02e1e9d0df33dbd3894b64ce86d891826fdeab73c006a4daf3c8  2 - The Contractor/scripts/lib/disguise/contractor_dis_star.png
1512373464f4a2680908f509c90374187c46a2137d127cdecba3c2a7907c0278  2 - The Contractor/scripts/lib/disguise/contractor_dis_unseen.png
b3f0a5bf0ed6612ddb3978f25536253d0bcb6ce5f73f2043b03ba7010606bafa  1 - VISE (skip if you already have VISE)/scripts/lib/game_ui.luau
25ca52a8ddc9e1fe4340a1c9f89c902bffadf7574457663ca5e3590a1adb40b3  1 - VISE (skip if you already have VISE)/scripts/lib/game_ui_native.luau
c2a5420c1bb4d1829b20696157b454f64e88bb06e15c50deceb0d178c7adc7b6  1 - VISE (skip if you already have VISE)/scripts/lib/list_menu_helpers.luau
4da881799701c4d0aeecf6af6af8ca2ef6428b0a2a842ce73a131f3ffc33f399  1 - VISE (skip if you already have VISE)/scripts/lib/math_helpers.luau
2b1df35f8d24168c0931e97f2eb88e6f2d849739db6febf4d9fdce2fddf30516  1 - VISE (skip if you already have VISE)/scripts/lib/menu_bridge.luau
0c7477f66429c7e90f2906dfc81c07f5b7606ebcc9e07681d903cef5a614974c  1 - VISE (skip if you already have VISE)/scripts/lib/prompt_helpers.luau
c1c1f55a50e4828dbdf0393c7a81bbccd341802026bb9ded97f8b74074864d3b  1 - VISE (skip if you already have VISE)/scripts/lib/ui_kit_atlas.png
937fadccbf087231031115c07aed4fbf9f5d908ae9e0117f1a813fbc32725ab6  1 - VISE (skip if you already have VISE)/scripts/lib/ui_kit_draw.luau
9fff5a08e7a84949ff05ff105773b39c500fdec5daa230e61e4098dce78d7d8e  1 - VISE (skip if you already have VISE)/scripts/lib/ui_kit_font.luau
c4d44bd9d50c649b9b84594a0cae7fe2ec69c64a58eeff195b02f9bbe82bb9ce  1 - VISE (skip if you already have VISE)/scripts/lib/vehicle_helpers.luau
ae180503fa829972744f6ce0b6ec8d57124dfba4d6fecb2f368f7b2aaac24f06  1 - VISE (skip if you already have VISE)/scripts/lib/vise_helpers.luau
b6258fa27c6d6414d25b9296cca39b4f0940a0c6b055b8b5d1b78482fd227011  1 - VISE (skip if you already have VISE)/scripts/lib/world_helpers.luau
1cc233865161f4df733f4cd42717d1eda197d60d4013c72253722b27ea704303  1 - VISE (skip if you already have VISE)/vise.ini
29628e9c740115b4adc17cda8beeaf73d738c59cff14c8867cd890ad94e19089  1 - VISE (skip if you already have VISE)/vise_core.dll
539808b156bc66ad216337bf502f876e78e6137d894dee915204a5189df49e6b  1 - VISE (skip if you already have VISE)/xinput1_4.dll
```
