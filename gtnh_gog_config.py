#!/usr/bin/env python3
"""
GTNH Garden of Grind (GoG) config patcher.
Made for GT New Horizons version 2.9.

Usage:
    Drop this file in your GTNH instance folder (the one containing .minecraft)
    and double-click it, or run:  python gtnh_gog_config.py
    You can also pass the instance, .minecraft or config folder as an argument.

Launch the instance at least once first so all configs exist.

The script first CHECKS every file and setting and shows what it found,
without changing anything. Then it asks before changing each file.
Each changed file is backed up as <name>.bak before editing. An existing
.bak is never overwritten: later backups get the date and time in the name.
"""
import functools
import os
import re
import shutil
import stat
import sys
import time

# file -> list of (category, key, Garden of Grind value, normal GTNH value)
# The normal values are the ones GTNH 2.9.0 to 2.9.3 ship with.
CHANGES = {
    "GregTech/WorldGeneration.cfg": [
        ("endasteroids", "B:generateEndAsteroids", "false", "true"),
    ],
    "hodgepodge.cfg": [
        ("tweaks", "B:disableChunkTerrainGeneration", "true", "false"),
        ("tweaks", "B:disableWorldTypeChunkPopulation", "true", "false"),
        ("tweaks", "B:disableModdedChunkPopulation", "true", "false"),
    ],
    # disableModdedChunkPopulation should already stop everything below. These stay off
    # for when Chaos Islands are let in, because that turns mod generation back on.
    "DraconicEvolution.cfg": [
        ("general", 'B:"Generate Ender Comets"', "false", "true"),
    ],
    "Natura.cfg": [
        ("disabler", 'B:"Generate Ash Clouds"', "false", "true"),
        ("disabler", 'B:"Generate Dark Clouds"', "false", "true"),
        ("disabler", 'B:"Generate Overworld Clouds"', "false", "false"),
        ("disabler", 'B:"Generate Sulfur Clouds"', "false", "true"),
        ("disabler", 'B:"Generate Thornvines"', "false", "true"),
    ],
    "Thaumcraft.cfg": [
        ("world_generation", "B:generate_aura_nodes", "false", "true"),
        ("world_generation", "B:generate_structures", "false", "true"),
    ],
    "TinkersConstruct.cfg": [
        ("dimblacklist", "B:slimeIslGenDim0", "false", "true"),
    ],
    "witchery.cfg": [
        ("general", "B:GenerateCovens", "false", "true"),
        ("general", "B:GenerateHobgoblinHuts", "false", "true"),
        ("general", "B:GenerateShacks", "false", "true"),
        ("general", "B:GenerateWickerMen", "false", "true"),
        ("general", "B:GenerateWitchHuts", "false", "true"),
        ("general", "B:GenerateApothecaries", "true", "true"),  # keep TRUE (clay trade)
    ],
}

# ---- Optional: let Chaos Islands generate, late in a GoG run (asked at start) ----
# They come from Draconic Evolution's own generator, so this setting must be
# false for them. Ore asteroids in the space asteroid belts then generate too.
CHAOS_CFG = "hodgepodge.cfg"
CHAOS_KEY = "B:disableModdedChunkPopulation"

# ---- Optional: turn off GregTech pollution (asked at start) ----
# From GT5-Unofficial PollutionConfig: file GregTech/Pollution.cfg,
# category "Pollution", setting "Activate Pollution" (default true).
POLLUTION_CFG = "GregTech/Pollution.cfg"
POLLUTION_CHANGES = [
    ("pollution", 'B:"Activate Pollution"', "false"),
]

# ---- Optional: Thaumcraft research, hard or easy (asked at start) ----
# h = hard: every research is solved at the research table (the GTNH default).
# e = easy: research is bought directly with research points.
RESEARCH_CFG = "Thaumcraft.cfg"
RESEARCH_CHANGES = {
    "h": [("research", "I:research_difficulty", "1")],
    "e": [("research", "I:research_difficulty", "-1")],
}

# ---- Optional: ServerUtilities claiming / chunk loading (asked at start) ----
# ranks MUST be enabled, otherwise ranks.txt is ignored and players fall back
# to the built-in limits (100 claimed / 50 loaded chunks).
# Both files live in .minecraft/serverutilities/, NOT in the config folder.
SU_CFG = "../serverutilities/serverutilities.cfg"
SU_CFG_CHANGES = [
    ("ranks", "B:enabled", "true"),
    ("world", "B:chunk_claiming", "true"),
    ("world", "B:chunk_loading", "true"),
]
RANKS_FILE = "../serverutilities/server/ranks.txt"
DEFAULT_CHUNKS = 5000
MAX_CHUNKS = 30000  # hard limit in ServerUtilities


# The limits GTNH comes with: rank -> chunks claimed, chunks kept loaded.
GTNH_LIMITS = {"player": (100, 50), "vip": (500, 100), "admin": (1000, 1000)}


def ranks_changes(limits, offline):
    """limits is rank -> (claimed, loaded). offline is "true", "false" or ""
    (leave it as it is): do chunks stay loaded while the players are offline?
    GTNH's default is yes."""
    changes = {}
    for rank, (claim, load) in limits.items():
        changes[rank] = [
            ("serverutilities.claims.max_chunks", str(claim)),
            ("serverutilities.chunkloader.max_chunks", str(load)),
        ]
        if offline:
            changes[rank].append(("serverutilities.chunkloader.load_offline", offline))
    return changes


def ranks_template(limits, offline):
    """Used only if ranks.txt doesn't exist yet."""
    offline = offline or "true"
    return f"""// For more info visit https://github.com/GTNewHorizons/ServerUtilities

[player]
default_player_rank: true
power: 1
serverutilities.claims.max_chunks: {limits['player'][0]}
serverutilities.chunkloader.max_chunks: {limits['player'][1]}
serverutilities.chunkloader.load_offline: {offline}
serverutilities.homes.max: 1
serverutilities.homes.warmup: 5s
serverutilities.homes.cooldown: 5s
serverutilities.homes.cross_dim: false

[vip]
power: 20
serverutilities.chat.name_format: <&bVIP {{name}}&r>
serverutilities.claims.max_chunks: {limits['vip'][0]}
serverutilities.chunkloader.max_chunks: {limits['vip'][1]}
serverutilities.chunkloader.load_offline: {offline}
serverutilities.homes.max: 1
serverutilities.homes.warmup: 0s
serverutilities.homes.cooldown: 1s
serverutilities.homes.cross_dim: false

[admin]
default_op_rank: true
power: 100
serverutilities.chat.name_format: <&2{{name}}&r>
serverutilities.claims.max_chunks: {limits['admin'][0]}
serverutilities.chunkloader.max_chunks: {limits['admin'][1]}
serverutilities.chunkloader.load_offline: {offline}
serverutilities.claims.bypass_limits: true
serverutilities.homes.max: 1
serverutilities.homes.warmup: 0s
serverutilities.homes.cooldown: 0s
serverutilities.homes.cross_dim: false
"""


# What each setting does, in plain words. Shown before anything is changed.
LABELS = {
    "B:generateEndAsteroids": "Ore asteroids in the End",
    "B:disableChunkTerrainGeneration": "Terrain (ground, caves, water)",
    "B:disableWorldTypeChunkPopulation": "Things placed with the terrain (trees, villages, structures)",
    "B:disableModdedChunkPopulation": "Everything else mods add (ores, structures, clouds)",
    'B:"Generate Ender Comets"': "Ender Comets in the End",
    'B:"Generate Ash Clouds"': "Ash clouds in the Nether",
    'B:"Generate Dark Clouds"': "Dark clouds in the End",
    'B:"Generate Overworld Clouds"': "White clouds in the Overworld",
    'B:"Generate Sulfur Clouds"': "Sulfur clouds in the Nether",
    'B:"Generate Thornvines"': "Thornvines in the Nether",
    "B:generate_aura_nodes": "Thaumcraft aura nodes",
    "B:generate_structures": "Thaumcraft structures",
    "B:slimeIslGenDim0": "Slime islands in the Overworld",
    "B:GenerateCovens": "Witchery covens",
    "B:GenerateHobgoblinHuts": "Witchery hobgoblin huts",
    "B:GenerateShacks": "Witchery shacks",
    "B:GenerateWickerMen": "Witchery wicker men",
    "B:GenerateWitchHuts": "Witchery witch huts",
    "B:GenerateApothecaries": "Witchery apothecaries (needed for the clay trade)",
    'B:"Activate Pollution"': "GregTech pollution",
    "I:research_difficulty": "Thaumcraft research",
    "B:enabled": "ServerUtilities ranks (needed for the chunk limits)",
    "B:chunk_claiming": "Chunk claiming",
    "B:chunk_loading": "Chunk loading",
    "serverutilities.claims.max_chunks": "Chunks each player can claim",
    "serverutilities.chunkloader.max_chunks": "Chunks each player can keep loaded",
    "serverutilities.chunkloader.load_offline": "Chunks stay loaded while the player is offline",
}


def label(cat, key, val):
    """For example "OFF  Ender Comets in the End" or "SET  Thaumcraft research: hard"."""
    text = LABELS.get(key, key)
    if key.startswith("serverutilities."):
        text += f" (rank {cat})"
    if val in ("true", "false"):
        # "disable..." settings work the other way round: true turns the thing off.
        on = (val == "true") != key.startswith("B:disable")
        return f"{'ON ' if on else 'OFF'}  {text}"
    if key == "I:research_difficulty":
        val = "hard" if val == "1" else "easy"
    return f"SET  {text}: {val}"


def ask_number(prompt, default):
    while True:
        try:
            ans = input(f"{prompt} [{default}]: ").strip()
        except EOFError:
            return default
        if not ans:
            return default
        if ans.isdecimal() and 0 <= int(ans) <= MAX_CHUNKS:
            return int(ans)
        print(f"  Please enter a whole number from 0 to {MAX_CHUNKS}.")


OPEN_RE = re.compile(r'^\s*(?:"([^"]+)"|([^\s{]+))\s*\{\s*$')
CLOSE_RE = re.compile(r'^\s*\}\s*$')


def find_file(root, rel):
    """Case-insensitive path lookup (e.g. Worldgeneration vs WorldGeneration)."""
    cur = root
    for part in rel.split("/"):
        if part == "..":
            cur = os.path.dirname(os.path.abspath(cur))
            continue
        if not os.path.isdir(cur):
            return None
        names = os.listdir(cur)
        # The exact name wins: Linux allows both spellings next to each other.
        match = part if part in names else next((n for n in names if n.lower() == part.lower()), None)
        if match is None:
            return None
        cur = os.path.join(cur, match)
    return cur


def norm_key(k):
    return k.strip().lower()


# Files where a missing line may be ADDED (the guide says to add these).
# Everywhere else the mod writes every setting on first launch, so a missing
# line means the name is wrong for your version: we warn instead of adding.
ALLOW_ADD = {"hodgepodge.cfg"}


# Settings are plain ASCII. latin-1 maps every byte to one character and back,
# so any other text in the file (comments, colour codes) is kept byte for byte.
ENCODING = "latin-1"


def read_lines(path):
    with open(path, encoding=ENCODING, newline="") as f:
        lines = re.split(r"\r?\n", f.read())  # not splitlines(): it also splits on other characters
    if lines[-1] == "":
        lines.pop()
    return lines


def plan(path, changes, allow_add=False):
    """Work out what needs changing without touching the file.

    Returns (new_lines, items); items are (status, category, key, value, detail)
    with status OK, CHANGE, ADD or NOCAT.
    """
    lines = read_lines(path)

    pending = list(changes)
    items = []
    replace = {}  # line index -> new text
    insert = {}   # closing-brace line index -> [lines to insert before it]
    closed_at = {}  # category -> its first closing-brace line index
    stack = []
    for i, line in enumerate(lines):
        m = OPEN_RE.match(line)
        if m:
            stack.append((m.group(1) or m.group(2)).lower())
        elif CLOSE_RE.match(line) and stack:
            closed_at.setdefault(stack.pop(), i)
        elif "=" in line and stack:
            cat = stack[-1]
            key, _, val = line.partition("=")
            # Check repeated lines too, so none is left with the old value.
            for c in changes:
                if c[0].lower() == cat and norm_key(key) == norm_key(c[1]):
                    if val.strip().lower() == c[2]:
                        items.append(("OK", c[0], c[1], c[2],
                                      f"already {c[2]} (line {i + 1})"))
                    else:
                        indent = re.match(r"^(\s*)", line).group(1)
                        replace[i] = f"{indent}{key.strip()}={c[2]}"
                        items.append(("CHANGE", c[0], c[1], c[2],
                                      f"{val.strip()} -> {c[2]} (line {i + 1})"))
                    if c in pending:
                        pending.remove(c)
                    break

    # Only now is it certain that a setting is missing: a category can appear twice.
    for c in pending:
        at = closed_at.get(c[0].lower())
        if at is None:
            items.append(("NOCAT", c[0], c[1], c[2],
                          f"section '{c[0]}' not found - set {c[1]}={c[2]} manually"))
        elif not allow_add:
            items.append(("NOCAT", c[0], c[1], c[2],
                          f"line not found in [{c[0]}] - NOT added; check the "
                          f"setting name for your GTNH version"))
        else:
            indent = re.match(r"^(\s*)", lines[at]).group(1) + "    "
            insert.setdefault(at, []).append(f"{indent}{c[1]}={c[2]}")
            items.append(("ADD", c[0], c[1], c[2],
                          f"line not in file, will be added at line {at + 1}"))

    new_lines = []
    for i, line in enumerate(lines):
        new_lines.extend(insert.get(i, []))
        new_lines.append(replace.get(i, line))
    return new_lines, items


def plan_ranks(path, changes):
    """Like plan(), but for ranks.txt ([rank] headers, 'key: value' lines)."""
    lines = read_lines(path)

    pending = {r: list(c) for r, c in changes.items()}
    items = []
    replace = {}
    insert = {}   # index -> lines to insert before it (len(lines) = end of file)
    rank = None
    last_content = {}  # rank -> index of its last non-blank line

    for i, line in enumerate(lines):
        s = line.strip()
        m = re.match(r"^\[([^\]]+)\]$", s)
        if m:
            rank = m.group(1).strip().lower()
            last_content[rank] = i
            continue
        if not s or s.startswith("//") or rank is None:
            continue
        last_content[rank] = i
        key, sep, val = s.partition(":")
        if not sep:
            continue
        # Check repeated lines too: the game uses the last one.
        for k, v in changes.get(rank, []):
            if key.strip().lower() == k.lower():
                if val.strip().lower() == v:
                    items.append(("OK", rank, k, v, f"already {v} (line {i + 1})"))
                else:
                    replace[i] = f"{key.strip()}: {v}"
                    items.append(("CHANGE", rank, k, v, f"{val.strip()} -> {v} (line {i + 1})"))
                if (k, v) in pending[rank]:
                    pending[rank].remove((k, v))
                break

    for r, left in pending.items():
        if not left:
            continue
        if r not in last_content:
            for k, v in left:
                items.append(("NOCAT", r, k, v, f"rank [{r}] not found - add {k}: {v} manually"))
            continue
        at = last_content[r] + 1
        insert.setdefault(at, []).extend(f"{k}: {v}" for k, v in left)
        for k, v in left:
            items.append(("ADD", r, k, v, f"line not in file, will be added at line {at + 1}"))

    new_lines = []
    for i, line in enumerate(lines):
        new_lines.extend(insert.get(i, []))
        new_lines.append(replace.get(i, line))
    new_lines.extend(insert.get(len(lines), []))
    return new_lines, items


def fresh_lines(path, new_lines, items, replan):
    """The lines to write for a checked file (replan is None if it is a new file).

    The file is read again, so anything saved to it since the check is kept.
    Stops if it now needs other changes than the ones shown.
    """
    if replan is None:
        same = not os.path.exists(path)
    else:
        new_lines, now = replan()
        was, now = (sorted(i[:3] for i in x if i[0] in ("CHANGE", "ADD")) for x in (items, now))
        same = was == now
    if not same:
        raise OSError("the file changed after it was checked, so it was left as it is. Run this again.")
    return new_lines


def backup_path(path):
    """First backup is <name>.bak; later ones never overwrite an earlier one."""
    bak = path + ".bak"
    stamp = time.strftime("%Y%m%d-%H%M%S")
    n = 1
    while os.path.lexists(bak):
        bak = f"{path}.{stamp}{'' if n == 1 else f'-{n}'}.bak"
        n += 1
    return bak


def write(path, new_lines):
    """Write the file and return its backup's path (None if the file is new)."""
    bak = original = None
    eol = "\r\n" if os.name == "nt" else "\n"
    if os.path.exists(path):
        with open(path, "rb") as f:
            original = f.read()
        eol = "\r\n" if b"\r\n" in original else "\n"  # keep the file's own line endings
        bak = backup_path(path)
    else:
        os.makedirs(os.path.dirname(path), exist_ok=True)
    try:
        if bak:
            shutil.copy2(path, bak)
        with open(path, "w", encoding=ENCODING, newline="") as f:
            f.write(eol.join(new_lines) + eol)
    except BaseException:
        put_back(path, original, bak)
        raise
    return bak


def put_back(path, original, bak):
    """After a failed write: restore the file and remove its unneeded backup."""
    try:
        if original is None:
            if os.path.exists(path):
                os.remove(path)
            return
        with open(path, "rb") as f:
            damaged = f.read() != original
        if damaged:
            with open(path, "wb") as f:
                f.write(original)
        if os.path.exists(bak):
            os.chmod(bak, stat.S_IREAD | stat.S_IWRITE)  # Windows can't delete read-only files
            os.remove(bak)
    except OSError:
        pass  # keep the backup: it may be the only good copy


def resolve_config_dir(base):
    """Accepts the instance folder, .minecraft or config itself. Returns the
    config folder, or None if there are no GTNH configs there."""
    for sub in (".minecraft/config", "minecraft/config", "config", ""):
        cand = os.path.join(base, sub) if sub else base
        if os.path.isfile(os.path.join(cand, "hodgepodge.cfg")) or \
           os.path.isdir(os.path.join(cand, "GregTech")):
            return cand
    return None


def find_config_dir():
    """Look for the config folder next to this script (GTNH instance root)."""
    here = os.path.dirname(os.path.abspath(__file__))
    return resolve_config_dir(here) or resolve_config_dir(os.getcwd())


def current_limits(root):
    """The chunk limits set right now as rank -> [claimed, loaded] (text), for
    each of GTNH's ranks in the file. None if ServerUtilities doesn't use any."""
    cfg, path = find_file(root, SU_CFG), find_file(root, RANKS_FILE)
    if not cfg or not path or not os.path.isfile(cfg) or not os.path.isfile(path):
        return None
    if any(status != "OK" for status, *_ in plan(cfg, SU_CFG_CHANGES)[1]):
        return None
    found = {}
    rank = None
    for line in read_lines(path):
        s = line.strip()
        m = re.match(r"^\[([^\]]+)\]$", s)
        if m:
            rank = found.setdefault(m.group(1).strip().lower(), {})
            continue
        m = re.match(r"^([A-Za-z_.]+)\s*:\s*(\S+)$", s)
        if m and rank is not None:
            rank[m.group(1).lower()] = m.group(2)  # the game uses the last one
    if "player" not in found:
        return None
    return {r: [found[r].get("serverutilities.claims.max_chunks", ""),
                found[r].get("serverutilities.chunkloader.max_chunks", "")]
            for r in GTNH_LIMITS if r in found}


def format_limits(limits):
    """For example "100 claimed, 50 loaded per player", or a list if the ranks differ."""
    text = [f"{claim} claimed, {load} loaded" for claim, load in limits.values()]
    if len(set(text)) == 1:
        return f"{text[0]} per player"
    return "; ".join(f"{r}: {t}" for r, t in zip(limits, text))


def is_server(root):
    """A server has server.properties next to its config folder."""
    return os.path.isfile(os.path.join(os.path.dirname(os.path.abspath(root)), "server.properties"))


def current_world(root):
    """Is Garden of Grind on right now? "gog", "normal", or "" if hodgepodge.cfg isn't there."""
    path = find_file(root, "hodgepodge.cfg")
    if not path or not os.path.isfile(path):
        return ""
    terrain = [(cat, key, on) for cat, key, on, off in CHANGES["hodgepodge.cfg"]
               if key == "B:disableChunkTerrainGeneration"]
    # [-1]: if the line is repeated, the last one counts.
    return "gog" if plan(path, terrain)[1][-1][0] == "OK" else "normal"


def world_names(root):
    """The names of the worlds in an instance or server."""
    base = os.path.dirname(os.path.abspath(root))
    folder = base if is_server(root) else os.path.join(base, "saves")
    try:
        return sorted((n for n in os.listdir(folder)
                       if os.path.isfile(os.path.join(folder, n, "level.dat"))), key=str.lower)
    except OSError:
        return []


def world_warning(root, normal):
    """The settings count for every world of an instance or server. Returns a
    note if that matters for worlds that are there already, or ""."""
    names, now = world_names(root), current_world(root)
    if not names or not now:
        return ""
    # Nothing new for these worlds, unless several of them share Garden of Grind.
    if (now == "gog") != normal and (normal or len(names) == 1):
        return ""
    listed = ", ".join(names[:3]) + (f" and {len(names) - 3} more" if len(names) > 3 else "")
    which = f"the world already here ({listed})" if len(names) == 1 else f"all {len(names)} worlds already here ({listed})"
    new, other = ("normal", "Garden of Grind worlds") if normal else ("empty", "normal worlds")
    place = "on a separate server" if is_server(root) else "in a separate instance"
    return f"Also counts for {which}: new chunks there will be {new}. Keep {other} {place}."


def world_risk(root, normal):
    """Switching Garden of Grind on or off changes the new land in worlds that are
    there already, and nothing can fix land that was created since. Returns what to
    tell the user before that happens, or "" if no world is affected."""
    names, now = world_names(root), current_world(root)
    if not names or not now or (now == "normal") == normal:
        return ""
    server = is_server(root)
    out = f"You already have {len(names)} world{'' if len(names) == 1 else 's'} here:\n\n"
    out += "\n".join(f"  - {n}" for n in names[:8])
    if len(names) > 8:
        out += f"\n  ... and {len(names) - 8} more"
    if normal:
        return out + ("\n\nWith Garden of Grind off, new land you explore there will be normal, with ground, "
                      "ores and structures. Undo can't make that land empty again.\n\n"
                      "That is fine for normal worlds, and for worlds you don't play here any more. "
                      "To keep a Garden of Grind world safe, stop here and use a separate "
                      + ("server for normal worlds." if server else "copy of GTNH for normal worlds."))
    return out + ("\n\nWith Garden of Grind on, new land you explore there will be empty too. "
                  "Undo can't bring that land back.\n\n"
                  "That is fine for Garden of Grind worlds, and for worlds you don't play here any more. "
                  "To keep a normal world safe, stop here, "
                  + ("set up a separate server and use the patcher there." if server
                     else "make a copy of GTNH in your launcher and use the patcher on the copy."))


def next_steps(root, was, chaos):
    """What to do after a run, one step per item. was is current_world() before the run."""
    now, server = current_world(root), is_server(root)
    if not now:
        once = "the server once, stop it" if server else "the game once, close it"
        return [f"Start {once} and run this again, because an important file is missing."]
    if now == was:
        go = "You can start the server now." if server else "You can start the game now."
        if chaos:
            go += " Parts of the End you already visited stay empty, so look somewhere new."
        return [go]
    start = "Start the server with a new world" if server else "Start the game and create a new world"
    if now == "normal":
        return [f"{start}. Land that is already there stays as it is."]
    if world_names(root):
        start += ", or go on with a Garden of Grind world you already have"
    return [
        f"{start}.",
        f"In a new world {'players' if server else 'you'} fall and die at first. "
        "That is normal: the grave leaves dirt to stand on.",
        "After every GTNH update, run this again before you play. Updates turn Garden of Grind off.",
    ]


def ask_limits(root):
    """Ask for the chunk limits. Returns what ranks_changes() needs."""
    now = current_limits(root)
    ranks = list(now or GTNH_LIMITS)
    if ask("  Limits for: s = single player or LAN (one for everyone), v = a server (one for each rank) [s/v] ", ["s", "v"]) != "v":
        claim = ask_number("  How many chunks can each player CLAIM?", DEFAULT_CHUNKS)
        load = ask_number("  How many chunks can each player CHUNK LOAD?", DEFAULT_CHUNKS)
        return {r: (claim, load) for r in ranks}, ""
    limits = {}
    for r in ranks:
        start = list(GTNH_LIMITS[r])
        for i, text in enumerate(now[r] if now else []):
            if text.isdecimal() and int(text) <= MAX_CHUNKS:
                start[i] = int(text)
        claim = ask_number(f"  Rank {r}: how many chunks can each one CLAIM?", start[0])
        load = ask_number(f"  Rank {r}: how many chunks can each one CHUNK LOAD?", start[1])
        limits[r] = (claim, load)
    offline = ask("  Keep chunks loaded while players are offline? [y/n] ", ["y", "n"])
    return limits, {"y": "true", "n": "false"}.get(offline, "")


def ask(prompt, options):
    while True:
        try:
            ans = input(prompt).strip().lower()
        except EOFError:
            return "q"
        if ans in options:
            return ans
        print(f"  Please type one of: {', '.join(options)}")


def pause():
    try:
        input("\nPress Enter to close...")
    except EOFError:
        pass


TAGS = {"OK": "  OK      ", "CHANGE": "  CHANGE  ", "ADD": "  ADD     ", "NOCAT": "  !!      "}


changed_files = []  # files changed so far, shown if something goes wrong


def print_changed():
    if changed_files:
        print("  These files WERE already changed:")
        for c in changed_files:
            print(f"    - {c}")
    else:
        print("  No files were changed.")


def print_items(items):
    for status, cat, key, val, detail in items:
        print(f"{TAGS[status]}{label(cat, key, val)}")
        if status != "OK":
            print(f"               {key}: {detail}")


def print_problems(problems):
    print("!" * 70)
    print(f"  ERROR: {len(problems)} thing(s) were NOT found and were NOT changed:")
    print("!" * 70)
    for p in problems:
        print(f"  - {p}")
    print("!" * 70)
    print("  Fix these by hand, or launch the instance once and run this again.\n")


def main():
    if len(sys.argv) > 1:
        root = resolve_config_dir(sys.argv[1]) or sys.argv[1]
    else:
        root = find_config_dir()
    if not root or not os.path.isdir(root):
        print("Couldn't find the config folder. Put this script in your GTNH")
        print("instance folder (the one containing .minecraft) and run it again.")
        pause()
        sys.exit(1)
    print(f"Using config folder: {root}\n")

    print("This turns Garden of Grind (GoG) world generation on or off.")
    print("Made for GTNH version 2.9. Other versions may use different setting names.\n")
    print("IMPORTANT: Minecraft / the server must be CLOSED while you run this.")
    print("If it is running, it can save its old settings over these files when it exits.\n")
    was = current_world(root)
    if was:
        print(f"Right now, Garden of Grind is {'ON' if was == 'gog' else 'OFF'} in this folder.\n")
    normal = ask("World: g = Garden of Grind, n = normal GTNH (turn GoG off) [g/n] ", ["g", "n"]) == "n"
    if normal:
        print("  Turning GoG off only affects new chunks: chunks that already exist stay as they are.")
    targets = {rel: [(cat, key, off if normal else on) for cat, key, on, off in changes]
               for rel, changes in CHANGES.items()}
    chaos = False
    if not normal:
        print("Chaos Islands: only needed late in the game, for Chaos Crystals. Say n until then:")
        print("  y also lets ore asteroids generate in the space asteroid belts.")
        chaos = ask("Let Chaos Islands generate? [y/n] ", ["y", "n"]) == "y"
        if chaos:
            targets[CHAOS_CFG] = [(cat, key, "false" if key == CHAOS_KEY else val)
                                  for cat, key, val in targets[CHAOS_CFG]]
            print("  Only new chunks are affected: parts of the End you already visited stay empty.")
    risk = world_risk(root, normal)
    if risk:
        print(f"\n{risk}\n")
        if ask(f"Turn {'off' if normal else 'on'} Garden of Grind here? [y/n] ", ["y", "n"]) != "y":
            print("Stopped. Nothing was changed.")
            pause()
            sys.exit(1)
    else:
        warning = world_warning(root, normal)
        if warning:
            print(f"  NOTE: {warning}")
    if ask("Turn OFF GregTech pollution? [y/n] ", ["y", "n"]) == "y":
        targets[POLLUTION_CFG] = POLLUTION_CHANGES
    print("Thaumcraft research: h = hard (GTNH default), e = easy (buy it with research points), k = keep as it is")
    research = ask("Thaumcraft research? [h/e/k] ", ["h", "e", "k"])
    if research in RESEARCH_CHANGES:
        targets[RESEARCH_CFG] = targets[RESEARCH_CFG] + RESEARCH_CHANGES[research]
    su = ask("Also set up ServerUtilities chunk claiming and chunk loading? [y/n] ", ["y", "n"]) == "y"
    if su:
        limits, offline = ask_limits(root)
        targets[SU_CFG] = SU_CFG_CHANGES
    print()

    # 1) Check everything first. Nothing is changed in this step.
    print("=== Checking files (nothing is changed yet) ===\n")
    todo = []
    problems = []  # everything that was NOT found
    found_any = 0  # how many files were found at all
    for rel, changes in targets.items():
        path = find_file(root, rel)
        rel = rel.replace("../", "")
        if path is None:
            print(f"[MISSING FILE] {rel}")
            print("  !!      file not found - launch the instance once to generate it\n")
            problems.append(f"{rel}: FILE NOT FOUND - launch the instance once to generate it")
            continue
        replan = functools.partial(plan, path, changes, allow_add=rel in ALLOW_ADD)
        new_lines, items = replan()
        found_any += 1
        print(f"[found] {rel}")
        print_items(items)
        problems += [f"{rel}: {LABELS.get(key, key)} ({key}) - {detail}" for status, _, key, _, detail in items if status == "NOCAT"]
        print()
        if any(s in ("CHANGE", "ADD") for s, *_ in items):
            todo.append((rel, path, new_lines, items, replan))

    # ServerUtilities ranks.txt (outside the config folder)
    rel = "serverutilities/server/ranks.txt"
    path = os.path.normpath(os.path.join(root, RANKS_FILE))
    if not su:
        pass
    elif os.path.isfile(path):
        replan = functools.partial(plan_ranks, path, ranks_changes(limits, offline))
        new_lines, items = replan()
        found_any += 1
        print(f"[found] {rel}")
        print_items(items)
        problems += [f"{rel}: {detail}" for status, *_, detail in items if status == "NOCAT"]
        if any(s in ("CHANGE", "ADD") for s, *_ in items):
            todo.append((rel, path, new_lines, items, replan))
    else:
        print(f"[MISSING FILE] {rel}")
        print(f"  CREATE  will be created with these chunk limits: {format_limits(limits)}")
        todo.append((rel, path, ranks_template(limits, offline).splitlines(), [("ADD",)], None))
    if su:
        print()

    if problems:
        print_problems(problems)
        if found_any == 0:
            print("NOTHING was found. Either this is the wrong folder, or the instance")
            print("has never been launched. Nothing was changed.")
            pause()
            sys.exit(1)
        if todo:
            print("What do you want to do?")
            print("  c = continue and fix only what WAS found")
            print("  q = quit now, change NOTHING")
            if ask("[c/q] ", ["c", "q", "y", "n"]) in ("q", "n"):
                print("Quit. Nothing was changed.")
                pause()
                sys.exit(1)
        print()

    if not todo:
        if problems:
            print("Nothing else to change, but the problems above still need fixing.")
            pause()
            sys.exit(1)
        print("Nothing to change - everything is already set correctly.")
        pause()
        return

    # 2) Ask before changing each file.
    count = sum(1 for _, _, _, items, _ in todo for s, *_ in items if s in ("CHANGE", "ADD"))
    print("=== Apply changes ===")
    print(f"Everything that will change is listed above: {count} change{'' if count == 1 else 's'} "
          f"in {len(todo)} file{'' if len(todo) == 1 else 's'}.")
    print("Nothing has been changed yet.")
    print("For each file: y = change it, n = skip it, a = change all remaining, q = quit\n")
    apply_all = False
    for rel, path, new_lines, items, replan in todo:
        n = sum(1 for s, *_ in items if s in ("CHANGE", "ADD"))
        verb = "Create" if not os.path.exists(path) else f"Apply {n} change(s) to"
        if not apply_all:
            ans = ask(f"{verb} {rel}? [y/n/a/q] ", ["y", "n", "a", "q"])
            if ans == "q":
                print("  stopped - remaining files left untouched")
                break
            if ans == "n":
                print("  skipped")
                continue
            if ans == "a":
                apply_all = True
        try:
            bak = write(path, fresh_lines(path, new_lines, items, replan))
        except OSError as e:
            print(f"\n  ERROR: could not write {rel}: {e}")
            print("  (Is the file open in another program, read-only, or is Minecraft running?)")
            print_changed()
            print("  Remaining files were left untouched.")
            pause()
            sys.exit(1)
        if bak:
            changed_files.append(f"{rel} (backup: {os.path.basename(bak)})")
            print(f"  changed (backup saved as {os.path.basename(bak)})")
        else:
            changed_files.append(f"{rel} (newly created)")
            print("  created")

    skipped = len(todo) - len(changed_files)
    print(f"\nDone. {len(changed_files)} file(s) changed.")
    if skipped:
        print(f"{skipped} file(s) were skipped and still have their old settings.")
    if problems:
        print_problems(problems)
    elif not skipped:
        print("All settings found and set. No problems.")
    if changed_files:
        print("\nWhat to do now:")
        for step in next_steps(root, was, chaos):
            print(f"  - {step}")
    pause()
    if problems:
        sys.exit(1)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n\nStopped.")
        print_changed()
        sys.exit(1)
    except Exception as e:  # keep the window open instead of closing on an error
        print(f"\nUNEXPECTED ERROR: {e}")
        print_changed()
        pause()
        sys.exit(1)
