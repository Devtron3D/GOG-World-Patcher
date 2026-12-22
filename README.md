# GTNH Garden of Grind (GoG) Config Patcher

> **Made for GTNH 2.9.** On other versions, settings with different names are reported as not found instead of changed.

Applies the Garden of Grind world-generation config changes to a GT New Horizons instance, or turns them off again. It can also turn off pollution, switch Thaumcraft research between hard and easy, and set ServerUtilities claim and chunk-load limits.

## Usage

1. Launch your GTNH instance once so all configs exist, then **close Minecraft**. If the game is running, it can save its old settings over the changes when it exits.
2. Put one of the scripts in your instance folder (the one containing `.minecraft`) and double-click it:
   - **`gtnh_gog_config.cmd`**: Windows 10/11, opens a window, nothing to install. If Windows shows "Windows protected your PC", click **More info → Run anyway**.
   - **`gtnh_gog_config.py`**: any OS, asks its questions as text, needs [Python 3](https://www.python.org/downloads/).

Both versions make exactly the same changes.

### The window (Windows)

1. Check that it found your game folder. If not, click **Browse** and pick your instance folder.
2. Pick **Garden of Grind** or **Normal GTNH** and tick what else you want. The top line shows how many changes are ready, and **Show every change** lists them all.
3. Click **Apply**.

**Undo last run** puts the files back as they were before the last run. Click it again to undo the run before that. It can't undo runs made with the Python version.

Leave the black window behind it open; it closes by itself. To use text questions instead of the window, run `gtnh_gog_config.cmd /text`.

### The text version

If it can't find your configs, run `python gtnh_gog_config.py "path\to\your\instance"`.

## Turning GoG off

Pick **Normal GTNH** (or answer `n` in the text version) and apply. This sets every Garden of Grind setting back to the value GTNH 2.9 ships with, even if the backups are gone or GoG was set up by hand. Pollution, ServerUtilities and Thaumcraft research are separate and stay as they are.

It only affects new chunks: chunks that already exist stay as they are. For a completely normal world, create a new one.

## How it works

1. **Asks** whether you want Garden of Grind or normal GTNH, whether to turn off pollution, whether Thaumcraft research should be hard or easy, and whether to set up ServerUtilities claiming (default 5000 claimed and 5000 loaded chunks per player, max 30000).
2. **Checks** every file and setting without changing anything. If something is missing, it lists it and lets you quit with no changes.
3. **Changes nothing until you say so**: you click Apply in the window, or confirm each file in the text version. It saves a `.bak` backup of every file it changes. Running it again never overwrites an earlier backup: later ones get the date and time in the name, like `Natura.cfg.20260131-184500.bak`.

If a file can't be written (locked, read-only, or the game is running), it stops, shows which files were already changed, and leaves the rest untouched.

**To undo:** click **Undo last run** in the window. By hand: delete the changed file and rename its backup to the original name. The plain `.bak` is the oldest backup, from before the first change; dated ones are from later runs.

## Changes

These are the Garden of Grind values. **Normal GTNH** sets the same settings back to the GTNH defaults.

| File | Settings |
|---|---|
| `config/GregTech/WorldGeneration.cfg` | `generateEndAsteroids=false` |
| `config/hodgepodge.cfg` | `disableChunkTerrainGeneration=true`, `disableWorldTypeChunkPopulation=true`, `disableModdedChunkPopulation=false` (keeps Chaos Islands) |
| `config/Natura.cfg` | Ash, Dark, Overworld and Sulfur Clouds and Thornvines off |
| `config/Thaumcraft.cfg` | `generate_aura_nodes=false`, `generate_structures=false` |
| `config/TinkersConstruct.cfg` | `slimeIslGenDim0=false` |
| `config/witchery.cfg` | Covens, Hobgoblin Huts, Shacks, Wicker Men and Witch Huts off. **Apothecaries stay on** for the clay trade. |
| `config/GregTech/Pollution.cfg` *(optional)* | `"Activate Pollution"=false` |
| `config/Thaumcraft.cfg` *(optional)* | `research_difficulty`: `1` for hard (solve it at the research table, the GTNH default) or `-1` for easy (buy it with research points). Left alone unless you pick the other one. |
| `serverutilities/serverutilities.cfg` *(optional)* | Ranks, chunk claiming and chunk loading on |
| `serverutilities/server/ranks.txt` *(optional)* | Claim and chunk-load limits for the `player`, `vip` and `admin` ranks, and `load_offline: true`, which keeps loaded chunks running while their owner is offline |

ServerUtilities ignores `ranks.txt` unless ranks are enabled. Limits add up across a team, and keeping thousands of chunks loaded will hurt TPS.

## Verified against

The setting names were checked against the source code of [GT5-Unofficial](https://github.com/GTNewHorizons/GT5-Unofficial), [Hodgepodge](https://github.com/GTNewHorizons/Hodgepodge), [Natura](https://github.com/GTNewHorizons/Natura), [TinkersConstruct](https://github.com/GTNewHorizons/TinkersConstruct), [ServerUtilities](https://github.com/GTNewHorizons/ServerUtilities) and [GTNHLib](https://github.com/GTNewHorizons/GTNHLib). Thaumcraft and Witchery aren't open source, so their names were checked against the config files shipped in the [GTNH modpack](https://github.com/GTNewHorizons/GT-New-Horizons-Modpack) instead.
