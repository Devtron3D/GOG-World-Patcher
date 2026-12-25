# GoG World Patcher

Changes [GregTech New Horizons](https://github.com/GTNewHorizons/GT-New-Horizons-Modpack) to **Garden of Grind** (GoG), the skyblock-style challenge, on or off with one click. Made for **GTNH 2.9.3**.

**[Download for Windows](https://github.com/Devtron3D/GOG-World-Patcher/releases/latest/download/gtnh_gog_config.cmd)**, then follow the steps under [How to use](#how-to-use).

<p>
<img src="docs/simple.png" width="400" align="top" alt="The Simple view: pick your game, choose Garden of Grind or normal GTNH, then click Apply">
<img src="docs/window.png" width="400" align="top" alt="The Advanced view: the same choice, with all the extra options">
</p>

Just want to play? The **Simple** view only asks which game and which world. Want to change more? The **Advanced** view can also:

- let Chaos Islands generate late in a GoG run, when you need Chaos Crystals
- turn GregTech pollution off or back on
- make Thaumcraft research hard or easy
- set how many chunks players can claim and keep loaded, in single player or on your own server

## How to use

1. Start GTNH once so its settings files exist, then **close the game**.
2. **[Download the patcher](https://github.com/Devtron3D/GOG-World-Patcher/releases/latest/download/gtnh_gog_config.cmd)**. Most browsers save it in your **Downloads** folder, and it works from there. If your browser warns about the file, choose **Keep**.
3. Double-click the file `gtnh_gog_config.cmd`. There is nothing to install. If Windows shows "Windows protected your PC", click **More info → Run anyway**. If it says Smart App Control blocked the file, [unblock it first](#blocked-by-smart-app-control).
4. Check that **Your game** shows the right game. If it is not in the list, choose **Another folder...** and pick your instance folder (the one with `.minecraft` in it), or your [server's folder](#single-player-and-servers).
5. Choose **Garden of Grind** and click **Apply**. If it asks about worlds you already have, read that carefully: [undo can't repair a world](#single-player-and-servers). Leave the black window in the taskbar open; it closes by itself.
6. Start the game and **create a new world**. In Garden of Grind you fall and die at first. [That is normal](#your-first-minutes).

**Linux or macOS:** use [`gtnh_gog_config.py`](https://github.com/Devtron3D/GOG-World-Patcher/releases/latest/download/gtnh_gog_config.py) instead. It needs [Python 3](https://www.python.org/downloads/) and asks the same questions as text. Put it in your instance folder and run `python3 gtnh_gog_config.py`. If it can't find your settings files, add the folder: `python3 gtnh_gog_config.py "path/to/your/instance"`.

### Simple and Advanced

Switch between the two views at the top right. The patcher remembers which one you used last.

- **Simple** turns Garden of Grind on or off and leaves all other options as they are.
- **Advanced** has every option on this page. Click **Preview** there to see the full list of changes first.

Choices you made in Advanced but didn't apply yet are ignored while you are in Simple.

### Your first minutes

A Garden of Grind world has no ground, so you fall and die right away. Nothing is broken: your grave appears with dirt under it. Keep going until there is enough dirt to stand on. The [Garden of Grind guide](https://github.com/OrderedSet86/garden-of-grind-doc/blob/master/pages/reaching_lv.md) explains what to do next.

### After every GTNH update

Updating GTNH replaces its settings, and that turns Garden of Grind off. Run the patcher again **before you open your world**. Otherwise normal land appears in your empty world, and that can't be undone.

### Blocked by Smart App Control

Smart App Control is a Windows 11 security feature. It blocks `.cmd` files that were downloaded from the web, without a **Run anyway** button. To allow only this file:

1. Right-click `gtnh_gog_config.cmd` and choose **Properties**.
2. At the bottom of the **General** tab, tick **Unblock** and click **OK**.
3. Double-click the file again.

Only do this with a copy you downloaded from this page. You don't need to turn Smart App Control off. A newer version you download later has to be unblocked again.

## Single player and servers

**The settings count for a whole instance, not for one world.** With GoG on, new chunks are empty in every world you open there, also in your normal ones. Chunks you already explored stay as they are. Use a separate instance for GoG: in Prism Launcher, right-click GTNH and choose **Copy**, then use the patcher on the copy.

If you already have worlds, the patcher names them and asks before it turns GoG on or off. **Undo last run** puts the settings back, but it can't change land that was created in the meantime.

**Chunk limits** are in the **Advanced** view and work differently in the two modes. The boxes show the limits set now.

| | Single player or LAN | Your own server |
|---|---|---|
| Folder to pick | Your instance | The server's own folder. It is recognized by its `server.properties`. |
| Limits | One for everyone | One each for players, VIPs and admins |
| Chunks stay loaded while players are offline | Not needed | You choose |

- GTNH comes with chunk claiming turned off. If you enter a limit, the patcher turns it on.
- Stop the server first, and start it again when you are done.
- For a server without a screen, use the Python version: `python3 gtnh_gog_config.py "path/to/server"`. It asks whether the limits are for single player or a server.
- **Playing on someone else's server?** Then the server's settings count for world generation, pollution, research and chunk limits. Changing them on your own PC does nothing there; ask the owner.

## Undo

- **Undo last run** puts your files back as they were. It appears once there is something to undo. Click it again to go back one more run. It can't undo runs made with the Python version.
- **Normal GTNH** turns GoG off by setting its world settings back to the GTNH defaults. It works even without backups, and leaves your other choices alone.

### Restore from a backup

Before changing a file, both versions save a copy of it in the same folder. You can use it to put your old settings back by hand.

1. Close Minecraft.
2. Find the backup next to the changed file, for example `Natura.cfg.bak` in `.minecraft/config`. The files are listed under [Every setting it changes](#every-setting-it-changes).
3. Delete the changed file (`Natura.cfg`).
4. Rename the backup to the original name (`Natura.cfg.bak` → `Natura.cfg`).

If a file has several backups, compare their **Date modified**: the one with the oldest date has your oldest settings. Extra backups have a longer name, like `Natura.cfg.20260131-184500.bak`.

A backup is gone once **Undo last run** has put it back. If the patcher created `ranks.txt` itself, there is no backup: delete the file instead.

## Chaos Islands (late game)

GoG keeps the End empty, so Chaos Islands don't generate either. When you need Chaos Crystals, run the patcher again, switch to **Advanced**, tick **Let Chaos Islands generate** and click **Apply**.

- Only new chunks are affected. Parts of the End you already visited stay empty, so look somewhere new.
- It turns mod world generation back on. The patcher keeps Ender Comets and the other known structures off, but ore asteroids in the space asteroid belts can't be turned off separately.
- To close it again, untick the box and click **Apply**.

## Good to know

- **Used an older version of this patcher?** Run it again. It left mod world generation on, so Ender Comets and ore asteroids could still generate. Already visiting Chaos Islands? Then tick **Let Chaos Islands generate** too.
- The list of games shows what it finds in the usual folders of Prism Launcher and CurseForge, and next to the patcher itself. For other launchers, choose **Another folder...**.
- The patcher notices when the game or server is still running. **Simple** waits until you close it, **Advanced** asks if you want to go on.
- Nothing changes until you click **Apply**, or say yes to a file in the text version. **Preview** lists everything Garden of Grind (or your other choices) will switch on, off or set, in plain words. Tick **Show file details** for the files and setting names. The text version always shows this list first.
- If a file can't be written, for example because the game is running, or needs different changes than the ones you were shown, the patcher stops, shows which files it already changed and leaves the rest alone.
- If a file or setting can't be found, for example on another GTNH version, you get a warning that names it before anything is changed. In **Advanced** and in the text version you can cancel, or skip what is missing and change the rest. **Simple** asks you to start the game once first. Only `hodgepodge.cfg` gets missing settings added.
- If you set up chunk claiming: the limits add up across a team, and thousands of loaded chunks will slow the game down.
- The view you used last is saved in `%APPDATA%\GoG World Patcher\view.txt`. You can delete that file.
- Prefer text questions on Windows? Run `gtnh_gog_config.cmd /text`. The text versions can turn pollution off, but not back on.

## Every setting it changes

<details>
<summary>Show the list</summary>

<br>

These are the Garden of Grind values. **Normal GTNH** sets them back to the GTNH defaults.

| File | Settings |
|---|---|
| `config/GregTech/WorldGeneration.cfg` | `generateEndAsteroids=false` |
| `config/hodgepodge.cfg` | `disableChunkTerrainGeneration=true`, `disableWorldTypeChunkPopulation=true`, `disableModdedChunkPopulation=true` (`false` if you let Chaos Islands generate) |
| `config/DraconicEvolution.cfg` | `"Generate Ender Comets"=false` |
| `config/Natura.cfg` | All clouds and Thornvines off |
| `config/Thaumcraft.cfg` | `generate_aura_nodes=false`, `generate_structures=false` |
| `config/TinkersConstruct.cfg` | `slimeIslGenDim0=false` |
| `config/witchery.cfg` | Covens, Hobgoblin Huts, Shacks, Wicker Men and Witch Huts off. Apothecaries stay on for the clay trade. |

Only if you choose them:

| Option | File | Settings |
|---|---|---|
| Pollution | `config/GregTech/Pollution.cfg` | `"Activate Pollution"`: `false` is off, `true` is on (GTNH default) |
| Thaumcraft research | `config/Thaumcraft.cfg` | `research_difficulty`: `1` is hard (GTNH default), `-1` is easy |
| Chunk claiming and loading | `serverutilities/serverutilities.cfg` | Ranks, chunk claiming and chunk loading on |
| | `serverutilities/server/ranks.txt` | `claims.max_chunks` and `chunkloader.max_chunks` (0 to 30000) for `player`, `vip` and `admin`. GTNH defaults: 100 and 50, 500 and 100, 1000 and 1000. In server mode also `chunkloader.load_offline`. |

The names were checked against the mods' source code. Thaumcraft and Witchery aren't open source, so theirs were checked against the config files in the [GTNH modpack](https://github.com/GTNewHorizons/GT-New-Horizons-Modpack).

</details>
