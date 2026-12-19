# Lethal Company mobile port: PC tools

Hosting and mod tools for a private Android port of Lethal Company v81 (Unity 2022.3, HDRP 14, IL2CPP, Vulkan). The phone joins a game hosted by the normal Steam copy on a PC.

**Not included:** the game, the APK, the port's source code (deleted, no copy exists), the mods, and private keys. These files alone do not give you a playable mobile game. You need your own Steam copy of Lethal Company.

## Files
| File | What it does |
|---|---|
| `START_HOST.bat` | Starts your Steam copy as host (UDP 7777). Adds the helper plugin for that session and removes it afterwards |
| `plugin/out/LCPortHost.dll` | The helper plugin (BepInEx 5) |
| `PC MODS.cmd` | Arrow-key menu that deletes or restores mods on the PC |
| `APP MODS.cmd` | The same for an APK built with the port's mod list. Not usable without that APK |

## Hosting setup
1. Install BepInEx 5.4 in the Steam game folder.
2. Copy `connect.example.txt` to `connect.txt` and choose a join code.
3. Over the internet: forward UDP 7777 on your router. With DuckDNS, copy `duckdns.example.txt` to `duckdns.txt` and fill it in. Never share that file.
4. Run `START_HOST.bat`.

`PC MODS.cmd` restores mods from `mods_backup/<mod folder>`, so put a copy of each mod there first.

## Mods (get them from the authors)
- [Monster Plushies](https://thunderstore.io/c/lethal-company/p/Scintesto/Monster_Plushies/)
- [SnatchinBracken](https://thunderstore.io/c/lethal-company/p/readthisifbad/SnatchinBracken/) (did not work on v81 without repairs)
- [men_stalker](https://thunderstore.io/c/lethal-company/p/YaBoiDucki/men_stalker/)
- [CoilHeadStare](https://thunderstore.io/c/lethal-company/p/TwinDimensionalProductions/CoilHeadStare/)
- [SkinwalkersCompat](https://thunderstore.io/c/lethal-company/p/ALAN_TEAM/SkinwalkersCompat/) (needs `HideManagerGameObject = true` in `BepInEx.cfg`)

## How the port worked
- Phone and PC use the game's own networking over a direct connection. Both sides must register the same network prefabs, so mods that add objects must match on both.
- Android IL2CPP has no Harmony, so mod hooks were direct calls in the game scripts.
- `APP MODS.cmd` flips a 0/1 per mod in `assets/lcmods.txt`, fixes the zip checksum and signs the APK again. No rebuild needed.
