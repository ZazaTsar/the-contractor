# Source code and how the release is built

The Contractor by ZazaTsar is free and open source under the **GNU General Public License v3.0 only** ([LICENSE](LICENSE)), with [additional terms](ADDITIONAL-TERMS.md) on credit, marking changed versions, and the name and logo. This page says what every file in the release zip is, where its source is, and how to check it.

## Layout

| Folder | What it is |
|---|---|
| [`src/scripts`](src/scripts) | The Luau scripts exactly as shipped (Luau is run from source, there is no compiling). Installed into `scripts\` beside `vodka.exe`. |
| [`src/build`](src/build) | Templates and tools that make three of those scripts: `build.ps1` makes `contractor.luau` and `lib/contractor_font.luau` from the templates; `cover-build/mkcover.js` makes `contractor_cover.luau`; `icon-build/mkicon.js` draws the phone tile `contractor_icon.png`; `uniforms/make-uniforms.js` and `uniforms/make-vehicles.js` make `lib/contractor_uniforms.luau` and `lib/contractor_vehicles.luau` from the game's ped and vehicle lists beside them; `disguise-icons/make-icons.html` draws the disguise icons in `lib/disguise` (open it in a browser); `luacheck.js` is a syntax checker. |
| [`src/plugins`](src/plugins) | C source of the two native plugins, `contractor-dress.asi` and `contractor-pay.asi`, with [`build.cmd`](src/plugins/build.cmd). |
| [`installer`](installer) | `Install.cmd`, `Uninstall.cmd`, the overlay switches, `tools/contractor-setup.ps1` (the installer itself), the player README and `vise.ini`. |
| [`licenses`](licenses) | MIT licences of VISE and Luau. |

The website (`index.html`, `img`, `video`, `assets`) is also in this repository.

## What the two plugins do

Both are loaded by VISE from `plugins\` beside `vodka.exe`. A third file there, `contractor-helper.bin`, is the Drug Dealer mod's helper plugin (see the table below); VISE does not load it by itself. Neither uses the network, starts programs, touches the registry or reads or writes anything outside the game's own process and its folder.

**contractor-dress.asi**: the disguise system. The game has no script call that dresses the player in someone else's clothes over their own body, so this plugin calls the game's own outfit composer, the way the game's wardrobe does (method as in the GPL Protagonist Swap Mod; the whole-look method is credited to KLVS and Z-ROX and to Modmee).
- Takes requests from `vise.log` lines written by `contractor_cover.luau`, and answers in a small memory block it allocates at a fixed address.
- Runs the job on the script's thread by wrapping VISE's `GetAsyncKeyState` call (found by code pattern in `vise-luau.asi`; anything not its own is passed on).
- Reads `protagonist-swap.ini` (if that mod is installed) and writes `contractor-dress.log`.

**contractor-pay.asi**: payouts into Buckme.
- Takes requests from `vise.log` lines written by `contractor.luau`, and answers in a memory block it allocates at a fixed address.
- Starts the helper plugin. If the Drug Dealer mod's own `plugins\drug-inv.asi` is there, VISE has loaded that one and it serves both mods. If not, this plugin loads `plugins\contractor-helper.bin` (the same plugin under the Contractor's own file name) and passes VISE's start-up call, `vise_plugin_init`, on to it. Only one copy ever runs, and the Contractor's installer never writes or removes `drug-inv.asi`.
- Pays with a real game transaction through the game's own inventory routines. To run on the right thread it redirects one call inside the helper (14 bytes) to itself.
- Fallback: finds the Buckme cash record in the game's memory and changes its amount, then checks it worked and puts it back if not.
- Writes `contractor-pay.log`, `contractor-pay.ledger` (payouts to restore at the next start) and `contractor-pay.native` (a crash guard) beside `vodka.exe`.

## Check the release yourself

1. **Scripts:** compare `src/scripts` with `files/scripts` in the zip. They are byte for byte the same. To rebuild the generated ones: `node src/build/cover-build/mkcover.js src/build/cover-build/cover.template.luau out.luau` gives `contractor_cover.luau`. `build.ps1` needs the Drug Dealer mod's `drug_menu.luau` for the pixel letters (`-Reference`).
2. **Plugins:** run [`src/plugins/build.cmd`](src/plugins/build.cmd). The results match the released `.asi` files except for build timestamps: 6 bytes for contractor-dress (PE header and debug stamp), 20 bytes for contractor-pay (PE header and build id).
3. **Checksums** of every file in `The-Contractor-by-ZazaTsar-v2.0-beta.7.zip` are below.

## Files in the zip that are not built from this repository

| File | From | Licence |
|---|---|---|
| `xinput1_4.dll`, `vise_core.dll`, `plugins/vise-luau.asi`, `profiles/*.json` | VISE 0.5.0, the VI Script Extender | MIT ([licenses/VISE-MIT.txt](licenses/VISE-MIT.txt)) |
| `scripts/lib/game_ui*.luau`, `*_helpers.luau`, `menu_bridge.luau` | VISE's script helper libraries (source is the file itself) | MIT |
| `scripts/lib/ui_kit_draw.luau`, `ui_kit_font.luau`, `ui_kit_atlas.png` | VISE's UI kit (draws the disguise's perks and chip) | MIT |
| `plugins/contractor-helper.bin` | The Drug Dealer mod's helper plugin, `drug-inv.asi` (plugin 0.17.3), byte for byte, under another file name so the two mods never share a file: draws the app on the phone's screen, reads the controller, pays cash | belongs to the Drug Dealer mod |

## SHA-256 of the release files

```
2e2ddf95da87811556d7f4573895ddb649c85dc87b75a34eaae32396e2ec6c9a  ADDITIONAL-TERMS.txt
a84e3b546f6104683a196e929067e2709bccb8a02727960e56ed2d66ae098e40  Install.cmd
e57f1c320b8cf8798a7d2ff83a6f9e06a33a03585f6e065fea97f1d86db84052  LICENSE.txt
25afb6cbf8cbc91591c18407fb7db813ff19951e82f09f31cf3c1ed82ee83479  README.txt
f1fa7e08c4cdac3fcf971b815faa6510052dd475f44dbb2c574a63985b155159  Tracker-Overlay-Off.cmd
5741cfcd5eabeb745a19b37dda01ce409b98daeb480b9a37d61ed43dee8738f2  Tracker-Overlay-On.cmd
b2394fd9ab555aae761566fc055c0cd17b08ef728745c9089621c0f50e49b4ce  Uninstall.cmd
1cc233865161f4df733f4cd42717d1eda197d60d4013c72253722b27ea704303  files/vise.ini
29628e9c740115b4adc17cda8beeaf73d738c59cff14c8867cd890ad94e19089  files/vise_core.dll
539808b156bc66ad216337bf502f876e78e6137d894dee915204a5189df49e6b  files/xinput1_4.dll
c7c6f287cc2594eec205aac1a5561d2a9d12c375483aff6b32f379da99544f84  files/licenses/Luau.txt
f2abfc0f7f7168ffc35149304d20099c85cbe78c48bd64dd51b91775611e0c15  files/licenses/VISE.txt
0a161c613ff572cc07a476ffcdfb063728ea9abf6f467f66a81a99d5fb6fe2f4  files/plugins/contractor-dress.asi
67d52eeba650badada12aa0d2d7e91537a106f0b4238eb7cf801172a03bbd19a  files/plugins/contractor-helper.bin
a54890368d27e0b65771cda40da7727a2dc06707a9ee535a06f7523ed897b9b5  files/plugins/contractor-pay.asi
381eb7b42e640f5bcc8b5a29455cbe134db13aae390ed5f4a4677a834f2d0761  files/plugins/vise-luau.asi
4716aff968e8541f5920d983673c901961a6a1db96353110e928ff70d6bdfa22  files/profiles/1.0.2.1.json
2ae5631f14f1c71ba3309ec6371226841128af288c10c6068c3819b2e24e15fd  files/profiles/natives.1.0.2.1.json
8abba8574535fa4026d53d5beea08e7aba08c8fbec332e69c4f517be2f1c0a1a  files/scripts/contractor.luau
537271184b67944cc0e2345beed494e21dd9cd8af9c6f135a7a7cd0e30eda1ee  files/scripts/contractor.readme.txt
1b4e6c0c85bb06cfa44460a37d7e2b6ddabee83970da24ae6ca99815b6616ee9  files/scripts/contractor_cover.luau
38f7caac8bbe4a9b5c93597e8b2ac46d045c28194ec2bc489467f555fbad26f9  files/scripts/contractor_moves.luau
c6c338ed947bf45d41aad9d2068f638484a0fe479aeb2921c4f338420ca40a14  files/scripts/lib/contractor_buff.luau
a6ab3e65d28c94056d88a52f267dcbfcfa4993b4074f73fefb07d210797146cb  files/scripts/lib/contractor_carlist.luau
b2ea78fc9404b49aa3cb05359cff989be497316403e669eb87e9198df01b8ab5  files/scripts/lib/contractor_crew.luau
974afac3bf3d6ad4622a276a106871795a53eabab7564ce248f8c100b6201aa1  files/scripts/lib/contractor_files.luau
082e37b31afa9a0a609ec47e1b17de98d4ddd07fa2bfdd4710357d962b929ec9  files/scripts/lib/contractor_font.luau
b3c3e5031e7a8c951f71198d795d0bad67335823a533b294d346c3171477f80e  files/scripts/lib/contractor_icon.png
8cbe44bb808cd0e1e9d0bbf55fe3400b67fec443c9879f4985e12e2d5e176030  files/scripts/lib/contractor_keys.luau
37d0ec8bc1ea0d8ea5741a29e995c12a0bc4a0e84d11fcd66239fafde4a3aa8a  files/scripts/lib/contractor_kit.luau
72633f44d1a9135a2a16dd087ef04de716fc052dd266814053291e2cd6a7d0b7  files/scripts/lib/contractor_mansion.luau
bf9273d6f161b29c7cb84e8ae272378b2c50eada8b1ebbe3c68f3f4ef88faab7  files/scripts/lib/contractor_more.luau
33bbe57816ecdcfb9161c12d4a4bf9c94e045e9a0868beae37a9011fe41357a0  files/scripts/lib/contractor_rank.luau
08936a7a1fa2b41aad7f765e32decf27f567061d9cf42b6f28afb1bf74e8e22e  files/scripts/lib/contractor_roles.luau
cc0ff19cc7d676de122f97e8f5510ce66a6aeb22fbea009b039f5a605a4069bf  files/scripts/lib/contractor_screen.luau
96f027a31984e1686de5ab4644ff932908cf4a4ddbf950bb60e9a1d662950813  files/scripts/lib/contractor_snipe.luau
c88d52b877f30248112c5befe9e185912eb42f9415d84c79f1fbf10ca8f3d9fe  files/scripts/lib/contractor_stealth.luau
ff6b4e5749d786d504c2fbf8dcdc3e774432ade3e7a45b6c7e7ac74c5aa00f78  files/scripts/lib/contractor_tile.luau
cc1430e74044fc6d83b89c7970ad82c0e7cedd265b126152f6dce57e88e20c3e  files/scripts/lib/contractor_uniforms.luau
5d293d77e3efe837aba077d1f2f15d41436814cf53f84e5610efc44f533a4568  files/scripts/lib/contractor_vehicles.luau
5aa02c1ff122f63eed12437a122c4152e6c000cd1a5ea69258d701eaf6d08aca  files/scripts/lib/contractor_watch.luau
15def4b1057bbaad0da3169fd7a6bb0c89e17d522277492df905986ac00166ac  files/scripts/lib/contractor_yacht.luau
b3f0a5bf0ed6612ddb3978f25536253d0bcb6ce5f73f2043b03ba7010606bafa  files/scripts/lib/game_ui.luau
25ca52a8ddc9e1fe4340a1c9f89c902bffadf7574457663ca5e3590a1adb40b3  files/scripts/lib/game_ui_native.luau
c2a5420c1bb4d1829b20696157b454f64e88bb06e15c50deceb0d178c7adc7b6  files/scripts/lib/list_menu_helpers.luau
4da881799701c4d0aeecf6af6af8ca2ef6428b0a2a842ce73a131f3ffc33f399  files/scripts/lib/math_helpers.luau
2b1df35f8d24168c0931e97f2eb88e6f2d849739db6febf4d9fdce2fddf30516  files/scripts/lib/menu_bridge.luau
0c7477f66429c7e90f2906dfc81c07f5b7606ebcc9e07681d903cef5a614974c  files/scripts/lib/prompt_helpers.luau
c1c1f55a50e4828dbdf0393c7a81bbccd341802026bb9ded97f8b74074864d3b  files/scripts/lib/ui_kit_atlas.png
937fadccbf087231031115c07aed4fbf9f5d908ae9e0117f1a813fbc32725ab6  files/scripts/lib/ui_kit_draw.luau
9fff5a08e7a84949ff05ff105773b39c500fdec5daa230e61e4098dce78d7d8e  files/scripts/lib/ui_kit_font.luau
c4d44bd9d50c649b9b84594a0cae7fe2ec69c64a58eeff195b02f9bbe82bb9ce  files/scripts/lib/vehicle_helpers.luau
ae180503fa829972744f6ce0b6ec8d57124dfba4d6fecb2f368f7b2aaac24f06  files/scripts/lib/vise_helpers.luau
b6258fa27c6d6414d25b9296cca39b4f0940a0c6b055b8b5d1b78482fd227011  files/scripts/lib/world_helpers.luau
34e6aa48d530ea9d360e828d06267e671f48c9fc5da0b98671241395fca05f5f  files/scripts/lib/disguise/contractor_dis_anchor.png
c7c8dfb382d5aaddab64c9ac41511ccf1fec96a976b2bb3dfed335f5c671366f  files/scripts/lib/disguise/contractor_dis_badge.png
2cb8698c93642d29ce8965d660f268fcd0e03f46d1935005e15b7446da1fbade  files/scripts/lib/disguise/contractor_dis_cicada.png
0aea403898325fcaddd0c8a7e76f169ad3e3a3a988f3b12d1665a2d09cc37d17  files/scripts/lib/disguise/contractor_dis_flame.png
143bf206eea4f60928b8d52dade026a7409db18d8ff5d5c7660f0b109f4d53f3  files/scripts/lib/disguise/contractor_dis_glass.png
3fbe726ca9919326e40b851e6b6c1b1a8bea4d940a27d49943bb5457681527df  files/scripts/lib/disguise/contractor_dis_hardhat.png
d85542f7001c6eacf3c732f55fcbf598dac6876733ccc293ff6d1305a78a754e  files/scripts/lib/disguise/contractor_dis_idcard.png
698e365bdef661590d3214cf2c16122341b9d647d47accac72b94fd5f4a71739  files/scripts/lib/disguise/contractor_dis_key.png
c9857b09c16eb72227da908f269347ea9bc72ba76172b657496ec1aa2eb072d6  files/scripts/lib/disguise/contractor_dis_leaf.png
aed416aa811365a044e1c64b21a7633626512c40a3152c00e419485b15522fa1  files/scripts/lib/disguise/contractor_dis_mask.png
5b54fbf65116b3684d0dab41a6a083f1a97edf7f342989514e5ba91c10d6c545  files/scripts/lib/disguise/contractor_dis_medic.png
cf8d9dfecb4eedaaffe4db05ba4965fda6e046aed29007afcd6af8cbee849bb3  files/scripts/lib/disguise/contractor_dis_plane.png
3d1749ff0c77908895591eefd447d60f4ce29e3b97d89e85f1a81a3c0b10a730  files/scripts/lib/disguise/contractor_dis_plus.png
af522de6684971808666ddee83169f595da6b10bb48fd9b2318e83f0acb4b15f  files/scripts/lib/disguise/contractor_dis_shades.png
575e8978e99f8da2694aef2f9e32acf5b1889fe4c4340de97549ce3860059859  files/scripts/lib/disguise/contractor_dis_shield.png
be8a8313961b02e1e9d0df33dbd3894b64ce86d891826fdeab73c006a4daf3c8  files/scripts/lib/disguise/contractor_dis_star.png
1512373464f4a2680908f509c90374187c46a2137d127cdecba3c2a7907c0278  files/scripts/lib/disguise/contractor_dis_unseen.png
0f616c0b9e26958ad53f47bd51c1081d8e7f2bb1296c9d984cbb3b903f13ea82  tools/contractor-setup.ps1
```
