# Source code and how the release is built

The Contractor by ZazaTsar is free and open source under the **GNU General Public License v3.0 only** ([LICENSE](LICENSE)), with [additional terms](ADDITIONAL-TERMS.md) on credit, marking changed versions, and the name and logo. This page says what every file in the release zip is, where its source is, and how to check it.

## Layout

| Folder | What it is |
|---|---|
| [`src/scripts`](src/scripts) | The Luau scripts exactly as shipped (Luau is run from source, there is no compiling). Installed into `scripts\` beside `vodka.exe`. |
| [`src/build`](src/build) | Templates and tools that make three of those scripts: `build.ps1` makes `contractor.luau` and `lib/contractor_font.luau` from the templates; `cover-build/mkcover.js` makes `contractor_cover.luau`; `icon-build/mkicon.js` draws the phone tile `contractor_icon.png`; `luacheck.js` is a syntax checker. |
| [`src/plugins`](src/plugins) | C source of the two native plugins, `contractor-dress.asi` and `contractor-pay.asi`, with [`build.cmd`](src/plugins/build.cmd). |
| [`installer`](installer) | `Install.cmd`, `Uninstall.cmd`, the overlay switches, `tools/contractor-setup.ps1` (the installer itself), the player README and `vise.ini`. |
| [`licenses`](licenses) | MIT licences of VISE and Luau. |

The website (`index.html`, `img`, `video`, `assets`) is also in this repository.

## What the two plugins do

Both are loaded by VISE from `plugins\` beside `vodka.exe`. Neither uses the network, starts programs, touches the registry or reads or writes anything outside the game's own process and its folder.

**contractor-dress.asi**: the disguise system. The game has no script call that dresses the player in someone else's clothes over their own body, so this plugin calls the game's own outfit composer, the way the game's wardrobe does (method as in the GPL Protagonist Swap Mod).
- Takes requests from `vise.log` lines written by `contractor_cover.luau`, and answers in a small memory block it allocates at a fixed address.
- Runs the job on the script's thread by wrapping VISE's `GetAsyncKeyState` call (found by code pattern in `vise-luau.asi`; anything not its own is passed on).
- Reads `protagonist-swap.ini` (if that mod is installed) and writes `contractor-dress.log`.

**contractor-pay.asi**: payouts into Buckme.
- Takes requests from `vise.log` lines written by `contractor.luau`, and answers in a memory block it allocates at a fixed address.
- Pays with a real game transaction through the game's own inventory routines. To run on the right thread it redirects one call inside `drug-inv.asi` (14 bytes) to itself.
- Fallback: finds the Buckme cash record in the game's memory and changes its amount, then checks it worked and puts it back if not.
- Writes `contractor-pay.log`, `contractor-pay.ledger` (payouts to restore at the next start) and `contractor-pay.native` (a crash guard) beside `vodka.exe`.

## Check the release yourself

1. **Scripts:** compare `src/scripts` with `files/scripts` in the zip. They are byte for byte the same. To rebuild the generated ones: `node src/build/cover-build/mkcover.js src/build/cover-build/cover.template.luau out.luau` gives `contractor_cover.luau`. `build.ps1` needs the Drug Dealer mod's `drug_menu.luau` for the pixel letters (`-Reference`).
2. **Plugins:** run [`src/plugins/build.cmd`](src/plugins/build.cmd). The results match the released `.asi` files except for build timestamps: 6 bytes for contractor-dress (PE header and debug stamp), 20 bytes for contractor-pay (PE header and build id).
3. **Checksums** of every file in `The-Contractor-by-ZazaTsar-v2.0-beta.3.zip` are below.

## Files in the zip that are not built from this repository

| File | From | Licence |
|---|---|---|
| `xinput1_4.dll`, `vise_core.dll`, `plugins/vise-luau.asi`, `profiles/*.json` | VISE 0.5.0, the VI Script Extender | MIT ([licenses/VISE-MIT.txt](licenses/VISE-MIT.txt)) |
| `scripts/lib/game_ui*.luau`, `*_helpers.luau`, `menu_bridge.luau` | VISE's script helper libraries (source is the file itself) | MIT |
| `plugins/drug-inv.asi` | The Drug Dealer mod's helper plugin: draws the app on the phone's screen, reads the controller, pays cash | belongs to the Drug Dealer mod |

## SHA-256 of the release files

```
b083fd36a841bf96268a8ba9f26ef87c9ccf3be1c71db9fac85c2d455d2bba6e  ADDITIONAL-TERMS.txt
a84e3b546f6104683a196e929067e2709bccb8a02727960e56ed2d66ae098e40  Install.cmd
e57f1c320b8cf8798a7d2ff83a6f9e06a33a03585f6e065fea97f1d86db84052  LICENSE.txt
9240b43b39ee3057faa219dfcff6be88b5445193728926454d0d8c43ca924b02  README.txt
f1fa7e08c4cdac3fcf971b815faa6510052dd475f44dbb2c574a63985b155159  Tracker-Overlay-Off.cmd
5741cfcd5eabeb745a19b37dda01ce409b98daeb480b9a37d61ed43dee8738f2  Tracker-Overlay-On.cmd
b2394fd9ab555aae761566fc055c0cd17b08ef728745c9089621c0f50e49b4ce  Uninstall.cmd
c7c6f287cc2594eec205aac1a5561d2a9d12c375483aff6b32f379da99544f84  files/licenses/Luau.txt
f2abfc0f7f7168ffc35149304d20099c85cbe78c48bd64dd51b91775611e0c15  files/licenses/VISE.txt
badbc740ba5f0966b7af689be43ba53726c97e917326f0441ceefc698852ea53  files/plugins/contractor-dress.asi
de1b61e736f3bd8f8f5b3d4346b76912c14fa748c419e56b32cefb321afea9f5  files/plugins/contractor-pay.asi
67d52eeba650badada12aa0d2d7e91537a106f0b4238eb7cf801172a03bbd19a  files/plugins/drug-inv.asi
381eb7b42e640f5bcc8b5a29455cbe134db13aae390ed5f4a4677a834f2d0761  files/plugins/vise-luau.asi
4716aff968e8541f5920d983673c901961a6a1db96353110e928ff70d6bdfa22  files/profiles/1.0.2.1.json
2ae5631f14f1c71ba3309ec6371226841128af288c10c6068c3819b2e24e15fd  files/profiles/natives.1.0.2.1.json
326da4f3b778a9f0b6cfae95183231a26c2e0288015a81bf4f6c8c953f0bcf1b  files/scripts/contractor.luau
a8f49bdf23ccf1403dd59bc26f2eab6b57ee5edb6c1969ca5ff3876698783660  files/scripts/contractor.readme.txt
9d3b8b455791f0a8c3df6cc91a693594125283519498dcb9872f62ff2a4d2acd  files/scripts/contractor_cover.luau
f5b784555297902004e382f6baa7e914c4b2a090a6d35d4e0bb22edebafe0c58  files/scripts/lib/contractor_crew.luau
73bf79756db9c8e2c00be0383fb35a8d9cafed9ff81783e2a45dab6a33976b93  files/scripts/lib/contractor_files.luau
082e37b31afa9a0a609ec47e1b17de98d4ddd07fa2bfdd4710357d962b929ec9  files/scripts/lib/contractor_font.luau
b3c3e5031e7a8c951f71198d795d0bad67335823a533b294d346c3171477f80e  files/scripts/lib/contractor_icon.png
1f503d0720f519681ee9c67abe0af23c082c22c247f5fca6229c8c6e3c85ca1d  files/scripts/lib/contractor_keys.luau
37d0ec8bc1ea0d8ea5741a29e995c12a0bc4a0e84d11fcd66239fafde4a3aa8a  files/scripts/lib/contractor_kit.luau
9102b1475ef33fdd3f8732a258ebaedcca69ce4568e66ad0d7cc05ff6c442780  files/scripts/lib/contractor_more.luau
fa8701fdf24fbcc54e44973162f06ba966e85ab6e04fcb746a18ea8d589a16b1  files/scripts/lib/contractor_rank.luau
3fe9c481be0d39c59cd1af2b73940c65fd2666297ac69774c5a3795fa3161fd3  files/scripts/lib/contractor_screen.luau
96f027a31984e1686de5ab4644ff932908cf4a4ddbf950bb60e9a1d662950813  files/scripts/lib/contractor_snipe.luau
ff6b4e5749d786d504c2fbf8dcdc3e774432ade3e7a45b6c7e7ac74c5aa00f78  files/scripts/lib/contractor_tile.luau
f220e812370d3ad7c47e5def66d9768eee356264ab62ca6278b0a0b1c5ad064f  files/scripts/lib/contractor_yacht.luau
b3f0a5bf0ed6612ddb3978f25536253d0bcb6ce5f73f2043b03ba7010606bafa  files/scripts/lib/game_ui.luau
25ca52a8ddc9e1fe4340a1c9f89c902bffadf7574457663ca5e3590a1adb40b3  files/scripts/lib/game_ui_native.luau
c2a5420c1bb4d1829b20696157b454f64e88bb06e15c50deceb0d178c7adc7b6  files/scripts/lib/list_menu_helpers.luau
4da881799701c4d0aeecf6af6af8ca2ef6428b0a2a842ce73a131f3ffc33f399  files/scripts/lib/math_helpers.luau
2b1df35f8d24168c0931e97f2eb88e6f2d849739db6febf4d9fdce2fddf30516  files/scripts/lib/menu_bridge.luau
0c7477f66429c7e90f2906dfc81c07f5b7606ebcc9e07681d903cef5a614974c  files/scripts/lib/prompt_helpers.luau
c4d44bd9d50c649b9b84594a0cae7fe2ec69c64a58eeff195b02f9bbe82bb9ce  files/scripts/lib/vehicle_helpers.luau
ae180503fa829972744f6ce0b6ec8d57124dfba4d6fecb2f368f7b2aaac24f06  files/scripts/lib/vise_helpers.luau
b6258fa27c6d6414d25b9296cca39b4f0940a0c6b055b8b5d1b78482fd227011  files/scripts/lib/world_helpers.luau
1cc233865161f4df733f4cd42717d1eda197d60d4013c72253722b27ea704303  files/vise.ini
29628e9c740115b4adc17cda8beeaf73d738c59cff14c8867cd890ad94e19089  files/vise_core.dll
539808b156bc66ad216337bf502f876e78e6137d894dee915204a5189df49e6b  files/xinput1_4.dll
4999d3d67d681f604b3c00998c0c6dca5bf2b1c3416b36960466e7a12a649fd9  tools/contractor-setup.ps1
```
