# GoG World Patcher

Changes [GregTech New Horizons](https://github.com/GTNewHorizons/GT-New-Horizons-Modpack) to **Garden of Grind** (GoG), the skyblock-style challenge, on or off with one click. Made for **GTNH 2.9.3**.

<p><img src="docs/window.png" width="584" alt="The patcher window: pick Garden of Grind or normal GTNH, choose the extra options, then click Apply"></p>

It can also:

- let Chaos Islands generate late in a GoG run, when you need Chaos Crystals
- turn GregTech pollution off or back on
- make Thaumcraft research hard or easy
- set how many chunks each player can claim and keep loaded

## How to use

1. Start GTNH once so its settings files exist, then **close the game**.
2. Open [`gtnh_gog_config.cmd`](gtnh_gog_config.cmd), click **Download raw file**, and put it in your instance folder (the one with `.minecraft` in it).
3. Double-click it. There is nothing to install. If Windows shows "Windows protected your PC", click **More info → Run anyway**.
4. Check that it found your game folder. If not, use **Change folder** and **Browse** to pick your instance folder.
5. Choose what you want. The **Extras** show what is set now. Click **Preview** to see the full list first, then click **Apply**. Leave the black window in the taskbar open; it closes by itself.
6. Start the game and create a new world. Only new chunks are affected, so existing worlds keep what is already there.

**Linux or macOS:** use [`gtnh_gog_config.py`](gtnh_gog_config.py) instead. It needs [Python 3](https://www.python.org/downloads/) and asks the same questions as text. Put it in your instance folder and run `python3 gtnh_gog_config.py`. If it can't find your settings files, add the folder: `python3 gtnh_gog_config.py "path/to/your/instance"`.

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

GoG keeps the End empty, so Chaos Islands don't generate either. When you need Chaos Crystals, run the patcher again, tick **Let Chaos Islands generate** and click **Apply**.

- Only new chunks are affected. Parts of the End you already visited stay empty, so look somewhere new.
- It turns mod world generation back on. The patcher keeps Ender Comets and the other known structures off, but ore asteroids in the space asteroid belts can't be turned off separately.
- To close it again, untick the box and click **Apply**.

## Good to know

- **Used an older version of this patcher?** Run it again. It left mod world generation on, so Ender Comets and ore asteroids could still generate. Already visiting Chaos Islands? Then tick **Let Chaos Islands generate** too.
- Nothing changes until you click **Apply**, or say yes to a file in the text version. **Preview** lists everything Garden of Grind (or your other choices) will switch on, off or set, in plain words. Tick **Show file details** for the files and setting names. The text version always shows this list first.
- If a file can't be written, for example because the game is running, or needs different changes than the ones you were shown, the patcher stops, shows which files it already changed and leaves the rest alone.
- If a file or setting can't be found, for example on another GTNH version, you get a warning that names it before anything is changed. You can cancel, or skip what is missing and change the rest. Only `hodgepodge.cfg` gets missing settings added.
- If you set up chunk claiming: the limits add up across a team, loaded chunks keep running while players are offline, and thousands of them will slow the game down.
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
| | `serverutilities/server/ranks.txt` | Claim and load limits (default 5000 each, max 30000) and `load_offline: true` for `player`, `vip` and `admin` |

The names were checked against the mods' source code. Thaumcraft and Witchery aren't open source, so theirs were checked against the config files in the [GTNH modpack](https://github.com/GTNewHorizons/GT-New-Horizons-Modpack).

</details>
