<# : batch launcher - lets you double-click this file on Windows
@echo off
setlocal
set "GOG_SELF=%~f0"
set "GOG_DIR=%~dp0"
set "GOG_TEXT="
if /i "%~1"=="/text" set "GOG_TEXT=1"
if defined GOG_TEXT shift
set "GOG_ARG=%~1"
powershell -NoProfile -ExecutionPolicy Bypass -STA -Command "Invoke-Expression ([System.IO.File]::ReadAllText($env:GOG_SELF))"
endlocal
goto :eof
#>

# =====================================================================
#  GTNH Garden of Grind (GoG) config patcher - Windows version
#  Made for GT New Horizons version 2.9.
#  No Python needed: runs on the PowerShell built into Windows 10/11.
#
#  Usage: put this file in your GTNH instance folder (the one that
#  contains .minecraft) and double-click it. A window opens. For the
#  text version instead, run:  gtnh_gog_config.cmd /text
#
#  It first CHECKS every file and setting and shows what it found.
#  Nothing is changed until you click Apply (or say yes in the text version).
#  Each changed file is backed up as <name>.bak before editing. An existing
#  .bak is never overwritten: later backups get the date and time in the name.
# =====================================================================

$ErrorActionPreference = 'Stop'
$CHANGED = [System.Collections.Generic.List[string]]::new()   # files changed so far

function Show-Changed {
    if ($CHANGED.Count -gt 0) {
        Write-Host "  These files WERE already changed:" -ForegroundColor Yellow
        foreach ($c in $CHANGED) { Write-Host "    - $c" -ForegroundColor Yellow }
    } else {
        Write-Host "  No files were changed."
    }
}

# Any unexpected error: show it and keep the window open instead of closing.
trap {
    Write-Host "`nUNEXPECTED ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Show-Changed
    [void](Read-Host "`nPress Enter to close")
    exit 1
}

function C($cat, $key, $val, $normal) { [pscustomobject]@{ Cat = $cat; Key = $key; Val = $val; Normal = $normal } }

# file -> list of (category, key, Garden of Grind value, normal GTNH value)
# The normal values are the ones GTNH 2.9.0 to 2.9.3 ship with.
$CHANGES = [ordered]@{
    'GregTech/WorldGeneration.cfg' = @(
        (C 'endasteroids' 'B:generateEndAsteroids' 'false' 'true')
    )
    'hodgepodge.cfg' = @(
        (C 'tweaks' 'B:disableChunkTerrainGeneration' 'true' 'false'),
        (C 'tweaks' 'B:disableWorldTypeChunkPopulation' 'true' 'false'),
        (C 'tweaks' 'B:disableModdedChunkPopulation' 'true' 'false')
    )
    # disableModdedChunkPopulation should already stop everything below. These stay off
    # for when Chaos Islands are let in, because that turns mod generation back on.
    'DraconicEvolution.cfg' = @(
        (C 'general' 'B:"Generate Ender Comets"' 'false' 'true')
    )
    'Natura.cfg' = @(
        (C 'disabler' 'B:"Generate Ash Clouds"' 'false' 'true'),
        (C 'disabler' 'B:"Generate Dark Clouds"' 'false' 'true'),
        (C 'disabler' 'B:"Generate Overworld Clouds"' 'false' 'false'),
        (C 'disabler' 'B:"Generate Sulfur Clouds"' 'false' 'true'),
        (C 'disabler' 'B:"Generate Thornvines"' 'false' 'true')
    )
    'Thaumcraft.cfg' = @(
        (C 'world_generation' 'B:generate_aura_nodes' 'false' 'true'),
        (C 'world_generation' 'B:generate_structures' 'false' 'true')
    )
    'TinkersConstruct.cfg' = @(
        (C 'dimblacklist' 'B:slimeIslGenDim0' 'false' 'true')
    )
    'witchery.cfg' = @(
        (C 'general' 'B:GenerateCovens' 'false' 'true'),
        (C 'general' 'B:GenerateHobgoblinHuts' 'false' 'true'),
        (C 'general' 'B:GenerateShacks' 'false' 'true'),
        (C 'general' 'B:GenerateWickerMen' 'false' 'true'),
        (C 'general' 'B:GenerateWitchHuts' 'false' 'true'),
        (C 'general' 'B:GenerateApothecaries' 'true' 'true')   # keep TRUE (clay trade)
    )
}

# Files where a missing line may be ADDED (the guide says to add these).
# Everywhere else the mod writes every setting on first launch, so a missing
# line means the name is wrong for your version: we warn instead of adding.
$ALLOW_ADD = @('hodgepodge.cfg')

# ---- Optional: let Chaos Islands generate, late in a GoG run (asked at start) ----
# They come from Draconic Evolution's own generator, so this setting must be
# false for them. Ore asteroids in the space asteroid belts then generate too.
$CHAOS_CFG = 'hodgepodge.cfg'
$CHAOS_KEY = 'B:disableModdedChunkPopulation'

# ---- Optional: turn off GregTech pollution (asked at start) ----
$POLLUTION_CFG = 'GregTech/Pollution.cfg'
$POLLUTION_CHANGES = @( (C 'pollution' 'B:"Activate Pollution"' 'false') )

# ---- Optional: Thaumcraft research, hard or easy (asked at start) ----
# hard = every research is solved at the research table (the GTNH default),
# easy = research is bought directly with research points.
$RESEARCH_CFG = 'Thaumcraft.cfg'
$RESEARCH_CHANGES = @{
    hard = @( (C 'research' 'I:research_difficulty' '1') )
    easy = @( (C 'research' 'I:research_difficulty' '-1') )
}

# ---- Optional: ServerUtilities claiming / chunk loading (asked at start) ----
# Ranks MUST be enabled, otherwise ranks.txt is ignored.
# Both files live in .minecraft/serverutilities/, NOT in the config folder.
$SU_CFG = '../serverutilities/serverutilities.cfg'
$SU_CFG_CHANGES = @(
    (C 'ranks' 'B:enabled' 'true'),
    (C 'world' 'B:chunk_claiming' 'true'),
    (C 'world' 'B:chunk_loading' 'true')
)
$RANKS_FILE = '../serverutilities/server/ranks.txt'
$DEFAULT_CHUNKS = 5000
$MAX_CHUNKS = 30000   # hard limit in ServerUtilities

function Get-RanksChanges($claim, $load) {
    $list = @()
    foreach ($r in @('player', 'vip', 'admin')) {
        $list += (C $r 'serverutilities.claims.max_chunks' "$claim")
        $list += (C $r 'serverutilities.chunkloader.max_chunks' "$load")
        $list += (C $r 'serverutilities.chunkloader.load_offline' 'true')
    }
    return ,$list
}

function Get-RanksTemplate($claim, $load) {
    return @"
// For more info visit https://github.com/GTNewHorizons/ServerUtilities

[player]
default_player_rank: true
power: 1
serverutilities.claims.max_chunks: $claim
serverutilities.chunkloader.max_chunks: $load
serverutilities.chunkloader.load_offline: true
serverutilities.homes.max: 1
serverutilities.homes.warmup: 5s
serverutilities.homes.cooldown: 5s
serverutilities.homes.cross_dim: false

[vip]
power: 20
serverutilities.chat.name_format: <&bVIP {name}&r>
serverutilities.claims.max_chunks: $claim
serverutilities.chunkloader.max_chunks: $load
serverutilities.chunkloader.load_offline: true
serverutilities.homes.max: 1
serverutilities.homes.warmup: 0s
serverutilities.homes.cooldown: 1s
serverutilities.homes.cross_dim: false

[admin]
default_op_rank: true
power: 100
serverutilities.chat.name_format: <&2{name}&r>
serverutilities.claims.max_chunks: $claim
serverutilities.chunkloader.max_chunks: $load
serverutilities.chunkloader.load_offline: true
serverutilities.claims.bypass_limits: true
serverutilities.homes.max: 1
serverutilities.homes.warmup: 0s
serverutilities.homes.cooldown: 0s
serverutilities.homes.cross_dim: false
"@
}

# What each setting does, in plain words. Shown before anything is changed.
$LABELS = @{
    'B:generateEndAsteroids' = 'Ore asteroids in the End'
    'B:disableChunkTerrainGeneration' = 'Terrain (ground, caves, water)'
    'B:disableWorldTypeChunkPopulation' = 'Things placed with the terrain (trees, villages, structures)'
    'B:disableModdedChunkPopulation' = 'Everything else mods add (ores, structures, clouds)'
    'B:"Generate Ender Comets"' = 'Ender Comets in the End'
    'B:"Generate Ash Clouds"' = 'Ash clouds in the Nether'
    'B:"Generate Dark Clouds"' = 'Dark clouds in the End'
    'B:"Generate Overworld Clouds"' = 'White clouds in the Overworld'
    'B:"Generate Sulfur Clouds"' = 'Sulfur clouds in the Nether'
    'B:"Generate Thornvines"' = 'Thornvines in the Nether'
    'B:generate_aura_nodes' = 'Thaumcraft aura nodes'
    'B:generate_structures' = 'Thaumcraft structures'
    'B:slimeIslGenDim0' = 'Slime islands in the Overworld'
    'B:GenerateCovens' = 'Witchery covens'
    'B:GenerateHobgoblinHuts' = 'Witchery hobgoblin huts'
    'B:GenerateShacks' = 'Witchery shacks'
    'B:GenerateWickerMen' = 'Witchery wicker men'
    'B:GenerateWitchHuts' = 'Witchery witch huts'
    'B:GenerateApothecaries' = 'Witchery apothecaries (needed for the clay trade)'
    'B:"Activate Pollution"' = 'GregTech pollution'
    'I:research_difficulty' = 'Thaumcraft research'
    'B:enabled' = 'ServerUtilities ranks (needed for the chunk limits)'
    'B:chunk_claiming' = 'Chunk claiming'
    'B:chunk_loading' = 'Chunk loading'
    'serverutilities.claims.max_chunks' = 'Chunks each player can claim'
    'serverutilities.chunkloader.max_chunks' = 'Chunks each player can keep loaded'
    'serverutilities.chunkloader.load_offline' = 'Chunks stay loaded while the player is offline'
}

# For example "OFF  Ender Comets in the End" or "SET  Thaumcraft research: hard".
function Format-Label($it) {
    $label = if ($LABELS.ContainsKey($it.Key)) { $LABELS[$it.Key] } else { $it.Key }
    if ($it.Key -like 'serverutilities.*') { $label += " (rank $($it.Cat))" }
    if ($it.Val -eq 'true' -or $it.Val -eq 'false') {
        # "disable..." settings work the other way round: true turns the thing off.
        $on = ($it.Val -eq 'true') -ne ($it.Key -like 'B:disable*')
        if ($on) { return "ON   $label" } else { return "OFF  $label" }
    }
    $val = if ($it.Key -eq 'I:research_difficulty') { if ($it.Val -eq '1') { 'hard' } else { 'easy' } } else { $it.Val }
    return "SET  $($label): $val"
}

$OPEN_RE  = '^\s*(?:"([^"]+)"|([^\s{]+))\s*\{\s*$'
$CLOSE_RE = '^\s*\}\s*$'

# Settings are plain ASCII. Latin-1 maps every byte to one character and back,
# so any other text in the file (comments, colour codes) is kept byte for byte.
$LATIN1 = [System.Text.Encoding]::GetEncoding(28591)
function Read-Text($path) { return $LATIN1.GetString([System.IO.File]::ReadAllBytes($path)) }

function Read-Lines($path) {
    $text = Read-Text $path
    $lines = [System.Collections.Generic.List[string]]::new()
    if ($text.Length -eq 0) { return ,$lines }
    foreach ($l in ($text -split "`r?`n")) { $lines.Add($l) }
    if ($text.EndsWith("`n")) { $lines.RemoveAt($lines.Count - 1) }
    return ,$lines
}

function Resolve-Rel($root, $rel) {
    $p = $root
    foreach ($part in ($rel -split '/')) { $p = Join-Path $p $part }
    return [System.IO.Path]::GetFullPath($p)
}

function New-Item4($status, $cat, $key, $val, $detail) {
    [pscustomobject]@{ Status = $status; Cat = $cat; Key = $key; Val = $val; Detail = $detail }
}

function Build-NewLines($lines, $replace, $insert) {
    $out = [System.Collections.Generic.List[string]]::new()
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($insert.ContainsKey($i)) { foreach ($x in $insert[$i]) { $out.Add($x) } }
        if ($replace.ContainsKey($i)) { $out.Add($replace[$i]) } else { $out.Add($lines[$i]) }
    }
    if ($insert.ContainsKey($lines.Count)) { foreach ($x in $insert[$lines.Count]) { $out.Add($x) } }
    return ,$out
}

# Work out what needs changing in a Forge .cfg without touching the file.
function Get-Plan($path, $changes, $allowAdd) {
    $lines = Read-Lines $path
    $pending = [System.Collections.Generic.List[object]]::new()
    foreach ($c in $changes) { $pending.Add($c) }
    $items = [System.Collections.Generic.List[object]]::new()
    $replace = @{}
    $insert = @{}
    $closedAt = @{}   # category -> its first closing-brace line
    $stack = [System.Collections.Generic.List[string]]::new()

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        $m = [regex]::Match($line, $OPEN_RE)
        if ($m.Success) {
            $name = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
            $stack.Add($name.ToLower())
        }
        elseif (($line -match $CLOSE_RE) -and $stack.Count -gt 0) {
            $cat = $stack[$stack.Count - 1]
            $stack.RemoveAt($stack.Count - 1)
            if (-not $closedAt.ContainsKey($cat)) { $closedAt[$cat] = $i }
        }
        elseif ($line.Contains('=') -and $stack.Count -gt 0) {
            $cat = $stack[$stack.Count - 1]
            $idx = $line.IndexOf('=')
            $key = $line.Substring(0, $idx)
            $val = $line.Substring($idx + 1)
            # Check repeated lines too, so none is left with the old value.
            foreach ($c in $changes) {
                if ($c.Cat.ToLower() -eq $cat -and $key.Trim() -eq $c.Key) {
                    if ($val.Trim() -eq $c.Val) {
                        $items.Add((New-Item4 'OK' $c.Cat $c.Key $c.Val "already $($c.Val) (line $($i + 1))"))
                    } else {
                        $indent = ([regex]::Match($line, '^(\s*)')).Groups[1].Value
                        $replace[$i] = "$indent$($key.Trim())=$($c.Val)"
                        $items.Add((New-Item4 'CHANGE' $c.Cat $c.Key $c.Val "$($val.Trim()) -> $($c.Val) (line $($i + 1))"))
                    }
                    [void]$pending.Remove($c)
                    break
                }
            }
        }
    }
    # Only now is it certain that a setting is missing: a category can appear twice.
    foreach ($c in $pending) {
        $cat = $c.Cat.ToLower()
        if (-not $closedAt.ContainsKey($cat)) {
            $items.Add((New-Item4 'NOCAT' $c.Cat $c.Key $c.Val "section '$($c.Cat)' not found - set $($c.Key)=$($c.Val) manually"))
        } elseif (-not $allowAdd) {
            $items.Add((New-Item4 'NOCAT' $c.Cat $c.Key $c.Val "line not found in [$($c.Cat)] - NOT added; check the setting name for your GTNH version"))
        } else {
            $at = $closedAt[$cat]
            $indent = ([regex]::Match($lines[$at], '^(\s*)')).Groups[1].Value + '    '
            if (-not $insert.ContainsKey($at)) { $insert[$at] = @() }
            $insert[$at] += "$indent$($c.Key)=$($c.Val)"
            $items.Add((New-Item4 'ADD' $c.Cat $c.Key $c.Val "line not in file, will be added at line $($at + 1)"))
        }
    }
    [pscustomobject]@{ NewLines = (Build-NewLines $lines $replace $insert); Items = $items }
}

# Same idea for ranks.txt ([rank] headers, 'key: value' lines).
function Get-RanksPlan($path, $changes) {
    $lines = Read-Lines $path
    $pending = [System.Collections.Generic.List[object]]::new()
    foreach ($c in $changes) { $pending.Add($c) }
    $items = [System.Collections.Generic.List[object]]::new()
    $replace = @{}
    $insert = @{}
    $rank = $null
    $lastContent = @{}

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $s = $lines[$i].Trim()
        $m = [regex]::Match($s, '^\[([^\]]+)\]$')
        if ($m.Success) { $rank = $m.Groups[1].Value.Trim().ToLower(); $lastContent[$rank] = $i; continue }
        if ($s -eq '' -or $s.StartsWith('//') -or $null -eq $rank) { continue }
        $lastContent[$rank] = $i
        $idx = $s.IndexOf(':')
        if ($idx -lt 0) { continue }
        $key = $s.Substring(0, $idx).Trim()
        $val = $s.Substring($idx + 1).Trim()
        # Check repeated lines too: the game uses the last one.
        foreach ($c in $changes) {
            if ($c.Cat -eq $rank -and $key -eq $c.Key) {
                if ($val -eq $c.Val) {
                    $items.Add((New-Item4 'OK' $rank $c.Key $c.Val "already $($c.Val) (line $($i + 1))"))
                } else {
                    $replace[$i] = "$($key): $($c.Val)"
                    $items.Add((New-Item4 'CHANGE' $rank $c.Key $c.Val "$val -> $($c.Val) (line $($i + 1))"))
                }
                [void]$pending.Remove($c)
                break
            }
        }
    }
    foreach ($r in @($pending | ForEach-Object { $_.Cat } | Select-Object -Unique)) {
        $left = @($pending | Where-Object { $_.Cat -eq $r })
        if (-not $lastContent.ContainsKey($r)) {
            foreach ($c in $left) { $items.Add((New-Item4 'NOCAT' $r $c.Key $c.Val "rank [$r] not found - add $($c.Key): $($c.Val) manually")) }
            continue
        }
        $at = $lastContent[$r] + 1
        if (-not $insert.ContainsKey($at)) { $insert[$at] = @() }
        foreach ($c in $left) {
            $insert[$at] += "$($c.Key): $($c.Val)"
            $items.Add((New-Item4 'ADD' $r $c.Key $c.Val "line not in file, will be added at line $($at + 1)"))
        }
    }
    [pscustomobject]@{ NewLines = (Build-NewLines $lines $replace $insert); Items = $items }
}

# First backup is <name>.bak; later ones never overwrite an earlier one.
function Get-BackupPath($path) {
    $bak = "$path.bak"
    $stamp = [DateTime]::Now.ToString('yyyyMMdd-HHmmss', [Globalization.CultureInfo]::InvariantCulture)
    $n = 1
    while (Test-Path -LiteralPath $bak) {
        $suffix = if ($n -eq 1) { '' } else { "-$n" }
        $bak = "$path.$stamp$suffix.bak"
        $n++
    }
    return $bak
}

function Get-Hash($path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    return [BitConverter]::ToString($sha.ComputeHash([System.IO.File]::ReadAllBytes($path))).Replace('-', '')
}

# Writes the file and returns its backup's path ($null if the file is new).
function Write-Cfg($path, $newLines) {
    $bak = $null
    $eol = "`r`n"
    if (Test-Path -LiteralPath $path) {
        $raw = Read-Text $path
        if (-not $raw.Contains("`r`n")) { $eol = "`n" }   # keep the file's own line endings
        $bak = Get-BackupPath $path
    } else {
        [void](New-Item -ItemType Directory -Force -Path (Split-Path $path -Parent))
    }
    try {
        if ($bak) { Copy-Item -LiteralPath $path -Destination $bak }
        [System.IO.File]::WriteAllBytes($path, $LATIN1.GetBytes(($newLines -join $eol) + $eol))
    } catch {
        $err = $_
        # Restore the file and remove its unneeded backup. If that fails, keep
        # the backup: it may be the only good copy.
        try {
            if ($bak) {
                if ((Read-Text $path) -cne $raw) { [System.IO.File]::WriteAllBytes($path, $LATIN1.GetBytes($raw)) }
                if (Test-Path -LiteralPath $bak) { Remove-Item -LiteralPath $bak -Force }
            } elseif (Test-Path -LiteralPath $path) {
                Remove-Item -LiteralPath $path -Force
            }
        } catch { }
        throw $err
    }
    return $bak
}

# Accepts the instance folder, .minecraft or config itself. Returns the config
# folder, or $null if there are no GTNH configs there.
function Resolve-ConfigDir($base) {
    if (-not $base -or -not (Test-Path -LiteralPath $base -PathType Container)) { return $null }
    foreach ($sub in @('.minecraft/config', 'minecraft/config', 'config', '')) {
        $cand = if ($sub) { Resolve-Rel $base $sub } else { [System.IO.Path]::GetFullPath($base) }
        if ((Test-Path -LiteralPath (Join-Path $cand 'hodgepodge.cfg') -PathType Leaf) -or
            (Test-Path -LiteralPath (Join-Path $cand 'GregTech') -PathType Container)) {
            return $cand
        }
    }
    return $null
}

function Find-ConfigDir {
    foreach ($b in @($env:GOG_DIR, (Get-Location).Path)) {
        $found = Resolve-ConfigDir $b
        if ($found) { return $found }
    }
    return $null
}

# The research difficulty set right now: hard, easy or '' (something else).
function Get-Research($root) {
    $path = Resolve-Rel $root $RESEARCH_CFG
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        foreach ($r in 'hard', 'easy') {
            # [-1]: if the line is repeated, the last one counts.
            if (@((Get-Plan $path $RESEARCH_CHANGES[$r] $false).Items)[-1].Status -eq 'OK') { return $r }
        }
    }
    return ''
}

# The world settings to write. $world is gog, chaos (GoG with Chaos Islands) or normal.
function Get-WorldTargets($world) {
    $targets = [ordered]@{}
    foreach ($k in $CHANGES.Keys) {
        $targets[$k] = @($CHANGES[$k])
        if ($world -eq 'normal') { $targets[$k] = @($CHANGES[$k] | ForEach-Object { C $_.Cat $_.Key $_.Normal }) }
    }
    if ($world -eq 'chaos') {
        $targets[$CHAOS_CFG] = @($targets[$CHAOS_CFG] | ForEach-Object { C $_.Cat $_.Key $(if ($_.Key -eq $CHAOS_KEY) { 'false' } else { $_.Val }) })
    }
    return $targets
}

# Is GoG on right now, with Chaos Islands let in? Comets are checked too, because
# older versions of this patcher also set $CHAOS_KEY to false, but left comets on.
function Test-Chaos($root) {
    $targets = Get-WorldTargets 'chaos'
    foreach ($k in $CHAOS_CFG, 'DraconicEvolution.cfg') {
        $path = Resolve-Rel $root $k
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
        if (@((Get-Plan $path $targets[$k] $false).Items | Where-Object { $_.Status -ne 'OK' }).Count -gt 0) { return $false }
    }
    return $true
}

# Plan one file of a check, from what is in the file right now.
function Get-FilePlan($f) {
    if ($f.RelKey -eq $RANKS_FILE) { return Get-RanksPlan $f.Path $f.Changes }
    return Get-Plan $f.Path $f.Changes $f.AllowAdd
}

# The lines to write for a checked file. The file is read again, so anything saved
# to it since the check is kept. Stops if it now needs other changes than the ones shown.
function Get-FreshLines($f) {
    $same = $false
    $lines = $f.NewLines
    $there = Test-Path -LiteralPath $f.Path -PathType Leaf
    if ($f.State -eq 'create') { $same = -not $there }
    elseif ($there) {
        $plan = Get-FilePlan $f
        $lines = $plan.NewLines
        $was, $now = foreach ($items in $f.Items, $plan.Items) {
            @($items | Where-Object { $_.Status -eq 'CHANGE' -or $_.Status -eq 'ADD' } | ForEach-Object { "$($_.Status) $($_.Cat) $($_.Key)" } | Sort-Object) -join '|'
        }
        $same = $was -eq $now
    }
    if (-not $same) { throw 'The file changed after it was checked, so it was left as it is. Check it again before changing it.' }
    return ,$lines
}

# Check every file without changing anything. State is found, missing or create.
# $world is gog, chaos or normal, $research is hard, easy or '' (leave it as it is).
function Get-Check($root, $world, $pollution, $research, $su, $claim, $load) {
    $targets = Get-WorldTargets $world
    if ($pollution) { $targets[$POLLUTION_CFG] = $POLLUTION_CHANGES }
    if ($research) { $targets[$RESEARCH_CFG] = @($targets[$RESEARCH_CFG]) + $RESEARCH_CHANGES[$research] }
    if ($su) { $targets[$SU_CFG] = $SU_CFG_CHANGES }

    $files = [System.Collections.Generic.List[object]]::new()
    $problems = [System.Collections.Generic.List[string]]::new()
    foreach ($relKey in $targets.Keys) {
        $path = Resolve-Rel $root $relKey
        $rel = $relKey.Replace('../', '')
        $f = [pscustomobject]@{ RelKey = $relKey; Rel = $rel; Path = $path; State = 'missing'; Items = @(); NewLines = $null; Count = 0; Changes = $targets[$relKey]; AllowAdd = $ALLOW_ADD -contains $rel }
        $files.Add($f)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            $problems.Add("$($rel): FILE NOT FOUND - launch the instance once to generate it")
            continue
        }
        $plan = Get-FilePlan $f
        $f.State = 'found'; $f.Items = $plan.Items; $f.NewLines = $plan.NewLines
        foreach ($it in $plan.Items) { if ($it.Status -eq 'NOCAT') { $problems.Add("$($rel): $($LABELS[$it.Key]) ($($it.Key)) - $($it.Detail)") } }
    }

    # ServerUtilities ranks.txt (outside the config folder)
    if ($su) {
        $path = Resolve-Rel $root $RANKS_FILE
        $rel = $RANKS_FILE.Replace('../', '')
        $f = [pscustomobject]@{ RelKey = $RANKS_FILE; Rel = $rel; Path = $path; State = 'create'; Items = @(); NewLines = $null; Count = 1; Changes = (Get-RanksChanges $claim $load); AllowAdd = $true }
        $files.Add($f)
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            $plan = Get-FilePlan $f
            $f.State = 'found'; $f.Items = $plan.Items; $f.NewLines = $plan.NewLines
            foreach ($it in $plan.Items) { if ($it.Status -eq 'NOCAT') { $problems.Add("$($rel): $($it.Detail)") } }
        } else {
            $f.NewLines = (Get-RanksTemplate $claim $load) -split "`r?`n"
        }
    }

    foreach ($f in $files) {
        if ($f.State -eq 'found') { $f.Count = @($f.Items | Where-Object { $_.Status -eq 'CHANGE' -or $_.Status -eq 'ADD' }).Count }
    }
    [pscustomobject]@{
        Files    = $files
        Problems = $problems
        Todo     = @($files | Where-Object { $_.Count -gt 0 })
        FoundAny = @($files | Where-Object { $_.State -eq 'found' }).Count
    }
}

# ---- Undo list: one "run" line per run, then a "file" line per changed file ----
$UNDO_FILE = 'gog_patcher_undo.txt'
$UNDO_FILES = @($CHANGES.Keys) + @($POLLUTION_CFG, $SU_CFG, $RANKS_FILE)

function Read-Runs($root) {
    $runs = [System.Collections.Generic.List[object]]::new()
    $list = Join-Path $root $UNDO_FILE
    if (-not (Test-Path -LiteralPath $list -PathType Leaf)) { return ,$runs }
    foreach ($line in (Read-Lines $list)) {
        $p = $line.Split('|')
        if ($p[0] -eq 'run' -and $p.Count -eq 2) {
            $runs.Add([pscustomobject]@{ Time = $p[1]; Files = [System.Collections.Generic.List[object]]::new() })
        } elseif ($p[0] -eq 'file' -and $p.Count -eq 4 -and $runs.Count -gt 0) {
            # Only ever touch the files this patcher changes, and backups next to them.
            $leaf = ($p[1] -split '/')[-1]
            $bakOk = $p[2] -eq '' -or ($p[2] -notmatch '[\\/:]' -and $p[2].StartsWith("$leaf.") -and $p[2].EndsWith('.bak'))
            if ($UNDO_FILES -contains $p[1] -and $bakOk) {
                $runs[$runs.Count - 1].Files.Add([pscustomobject]@{ RelKey = $p[1]; Backup = $p[2]; Hash = $p[3] })
            }
        }
    }
    for ($i = $runs.Count - 1; $i -ge 0; $i--) { if ($runs[$i].Files.Count -eq 0) { $runs.RemoveAt($i) } }
    return ,$runs
}

function Save-Runs($root, $runs) {
    $list = Join-Path $root $UNDO_FILE
    $out = @('# Used by "Undo last run" in the GoG patcher. Safe to delete.')
    foreach ($r in $runs) {
        if ($r.Files.Count -eq 0) { continue }
        $out += "run|$($r.Time)"
        foreach ($f in $r.Files) { $out += "file|$($f.RelKey)|$($f.Backup)|$($f.Hash)" }
    }
    if ($out.Count -gt 1) { [System.IO.File]::WriteAllText($list, ($out -join "`r`n") + "`r`n") }
    elseif (Test-Path -LiteralPath $list) { Remove-Item -LiteralPath $list -Force }
}

function New-Run($root) {
    $runs = Read-Runs $root
    $run = [pscustomobject]@{ Time = (Get-Date).ToString('yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture); Files = [System.Collections.Generic.List[object]]::new() }
    $runs.Add($run)
    [pscustomobject]@{ Root = $root; Runs = $runs; Current = $run; UndoError = '' }
}

# Write one checked file and remember it for undo. Returns the backup's name
# ('' if the file is new).
function Invoke-Change($run, $t) {
    $bak = Write-Cfg $t.Path (Get-FreshLines $t)
    $bakName = if ($bak) { Split-Path $bak -Leaf } else { '' }
    $note = if ($bakName) { "backup: $bakName" } else { 'newly created' }
    $CHANGED.Add("$($t.Rel) ($note)")
    # The change itself worked, so a problem with the undo list is not an error.
    # UndoError lets the window tell the user about it.
    try {
        $run.Current.Files.Add([pscustomobject]@{ RelKey = $t.RelKey; Backup = $bakName; Hash = (Get-Hash $t.Path) })
        Save-Runs $run.Root $run.Runs
    } catch {
        $run.UndoError = $_.Exception.GetBaseException().Message
        Write-Host "  (Could not save the undo list: $($run.UndoError))" -ForegroundColor Yellow
    }
    return $bakName
}

# What undoing the last run would do, or $null if there is nothing to undo.
function Get-Undo($root) {
    $runs = Read-Runs $root
    if ($runs.Count -eq 0) { return $null }
    $last = $runs[$runs.Count - 1]
    $files = foreach ($f in $last.Files) {
        $path = Resolve-Rel $root $f.RelKey
        $bak = if ($f.Backup) { Join-Path (Split-Path $path -Parent) $f.Backup } else { '' }
        $there = Test-Path -LiteralPath $path -PathType Leaf
        [pscustomobject]@{
            Entry = $f; Rel = $f.RelKey.Replace('../', ''); Path = $path; Backup = $bak; Exists = $there
            Edited = $there -and (Get-Hash $path) -ne $f.Hash
            Lost = [bool]$bak -and -not (Test-Path -LiteralPath $bak -PathType Leaf)
        }
    }
    # An undo that stopped half way may have put a file back already: that is not an edit.
    foreach ($f in $files) {
        if ($f.Edited -and $f.Backup -and -not $f.Lost -and (Get-Hash $f.Path) -eq (Get-Hash $f.Backup)) { $f.Edited = $false }
    }
    [pscustomobject]@{ Root = $root; Runs = $runs; Run = $last; Files = @($files) }
}

# Put back the files of the last run. If a file was edited since, the edited
# version is kept as an extra backup. Returns the files whose backup is gone.
function Invoke-Undo($undo) {
    $lost = [System.Collections.Generic.List[string]]::new()
    Save-Runs $undo.Root $undo.Runs   # stops here, before any file is touched, if the list can't be written
    foreach ($f in $undo.Files) {
        if ($f.Lost) {
            $lost.Add($f.Rel)
        } else {
            if ($f.Edited) { Copy-Item -LiteralPath $f.Path -Destination (Get-BackupPath $f.Path) }
            if ($f.Backup) {
                Copy-Item -LiteralPath $f.Backup -Destination $f.Path
            } elseif ($f.Exists) {
                Remove-Item -LiteralPath $f.Path
            }
        }
        # Save after each file, so a retry after an error continues from here.
        [void]$undo.Run.Files.Remove($f.Entry)
        Save-Runs $undo.Root $undo.Runs
        # The backup goes last: until the list is saved, a retry still needs it.
        # The file is back by now, so a backup that can't be deleted is no problem.
        if ($f.Backup -and -not $f.Lost) { try { Remove-Item -LiteralPath $f.Backup -Force } catch { } }
    }
    return ,$lost
}

function Ask($prompt, $options) {
    while ($true) {
        $ans = Read-Host $prompt
        if ($null -eq $ans) { return 'q' }
        $ans = $ans.Trim().ToLower()
        if ($options -contains $ans) { return $ans }
        Write-Host "  Please type one of: $($options -join ', ')"
    }
}

# A whole number from 0 to $MAX_CHUNKS, or $null.
function ConvertTo-Chunks($text) {
    $n = 0
    if ($text.Trim() -match '^[0-9]+$' -and [int]::TryParse($text.Trim(), [ref]$n) -and $n -le $MAX_CHUNKS) { return $n }
    return $null
}

function Ask-Number($prompt, $default) {
    while ($true) {
        $ans = Read-Host "$prompt [$default]"
        if ($null -eq $ans -or $ans.Trim() -eq '') { return $default }
        $n = ConvertTo-Chunks $ans
        if ($null -ne $n) { return $n }
        Write-Host "  Please enter a whole number from 0 to $MAX_CHUNKS."
    }
}

function Pause-End { [void](Read-Host "`nPress Enter to close") }

$TAGS = @{ OK = '  OK      '; CHANGE = '  CHANGE  '; ADD = '  ADD     '; NOCAT = '  !!      ' }

function Show-Items($items) {
    foreach ($it in $items) {
        $color = switch ($it.Status) { 'OK' { 'Green' } 'CHANGE' { 'Yellow' } 'ADD' { 'Cyan' } default { 'Red' } }
        Write-Host "$($TAGS[$it.Status])$(Format-Label $it)" -ForegroundColor $color
        if ($it.Status -ne 'OK') { Write-Host "               $($it.Key): $($it.Detail)" -ForegroundColor DarkGray }
    }
}

function Show-Problems($problems) {
    $bar = '!' * 70
    Write-Host $bar -ForegroundColor Red
    Write-Host "  ERROR: $($problems.Count) thing(s) were NOT found and were NOT changed:" -ForegroundColor Red
    Write-Host $bar -ForegroundColor Red
    foreach ($p in $problems) { Write-Host "  - $p" -ForegroundColor Red }
    Write-Host $bar -ForegroundColor Red
    Write-Host "  Fix these by hand, or launch the instance once and run this again.`n"
}

# ============================= window =============================
$XAML = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        Title="GoG World Patcher - GTNH 2.9" Width="600" SizeToContent="Height" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" FontSize="14" Background="White"
        UseLayoutRounding="True">
  <StackPanel Margin="20">
    <TextBlock Text="Game folder" FontWeight="Bold" Margin="0,0,0,4"/>
    <DockPanel>
      <Button Name="BtnFolder" DockPanel.Dock="Right" Content="_Browse..." Padding="14,5" Margin="8,0,0,0"/>
      <TextBox Name="TxtFolder" Padding="4,5" VerticalContentAlignment="Center" AutomationProperties.Name="Game folder"/>
    </DockPanel>
    <Border Name="BoxStatus" CornerRadius="4" Padding="14,10" Margin="0,14,0,14">
      <StackPanel>
        <TextBlock Name="TxtStatus" FontSize="16" FontWeight="Bold" TextWrapping="Wrap"/>
        <TextBlock Name="TxtHint" TextWrapping="Wrap" Margin="0,4,0,0"/>
      </StackPanel>
    </Border>
    <StackPanel Orientation="Horizontal" Margin="0,0,0,14">
      <TextBlock Text="World:" VerticalAlignment="Center"/>
      <RadioButton Name="RadGog" GroupName="World" Content="_Garden of Grind" IsChecked="True" Margin="14,0,0,0" VerticalContentAlignment="Center"
                   AutomationProperties.Name="World: Garden of Grind"/>
      <RadioButton Name="RadNormal" GroupName="World" Content="_Normal GTNH (turn GoG off)" Margin="18,0,0,0" VerticalContentAlignment="Center"
                   AutomationProperties.Name="World: normal GTNH, turn Garden of Grind off"/>
    </StackPanel>
    <StackPanel Name="RowChaos" Margin="22,0,0,14">
      <CheckBox Name="ChkChaos" Content="Let Chaos _Islands generate (late game)"/>
      <TextBlock Text="Leave off until you need Chaos Crystals. Ore asteroids will then generate in space too."
                 FontSize="12" Foreground="#555555" TextWrapping="Wrap" Margin="0,4,0,0"/>
    </StackPanel>
    <CheckBox Name="ChkPollution" Content="Turn off GregTech _pollution" Margin="0,0,0,10"/>
    <CheckBox Name="ChkClaims" Content="Set up _chunk claiming and chunk loading"/>
    <StackPanel Name="RowClaims" Margin="22,8,0,0">
      <StackPanel Orientation="Horizontal">
        <TextBlock Text="Claim" VerticalAlignment="Center"/>
        <TextBox Name="TxtClaim" Width="70" Margin="8,0,20,0" Padding="4,3" MaxLength="6" AutomationProperties.Name="Chunks each player can claim"/>
        <TextBlock Text="Load" VerticalAlignment="Center"/>
        <TextBox Name="TxtLoad" Width="70" Margin="8,0,12,0" Padding="4,3" MaxLength="6" AutomationProperties.Name="Chunks each player can load"/>
        <TextBlock Text="chunks per player" VerticalAlignment="Center"/>
      </StackPanel>
      <TextBlock Text="Limits add up across a team. Thousands of loaded chunks can slow the game down."
                 FontSize="12" Foreground="#555555" TextWrapping="Wrap" Margin="0,6,0,0"/>
    </StackPanel>
    <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
      <TextBlock Text="Thaumcraft research:" VerticalAlignment="Center"/>
      <RadioButton Name="RadHard" GroupName="Research" Content="_Hard" Margin="14,0,0,0" VerticalContentAlignment="Center"
                   AutomationProperties.Name="Thaumcraft research: hard"/>
      <RadioButton Name="RadEasy" GroupName="Research" Content="_Easy" Margin="18,0,0,0" VerticalContentAlignment="Center"
                   AutomationProperties.Name="Thaumcraft research: easy"/>
    </StackPanel>
    <TextBlock Text="Hard: solve it at the research table (GTNH default). Easy: buy it with research points."
               FontSize="12" Foreground="#555555" TextWrapping="Wrap" Margin="0,4,0,0"/>
    <DockPanel Margin="0,20,0,0" LastChildFill="False">
      <Button Name="BtnUndo" DockPanel.Dock="Left" Content="_Undo last run" Padding="14,7"/>
      <Button Name="BtnApply" DockPanel.Dock="Right" Content="_Apply" Padding="34,7" FontWeight="Bold"/>
      <Button Name="BtnPreview" DockPanel.Dock="Right" Content="_Show what will change" Padding="14,7" Margin="0,0,10,0"/>
    </DockPanel>
  </StackPanel>
</Window>
'@

# The list opened by "Show what will change".
$PREVIEW_XAML = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        Title="What will change - GoG World Patcher" Width="640" Height="560" MinWidth="420" MinHeight="300"
        WindowStartupLocation="CenterOwner" ShowInTaskbar="False" FontFamily="Segoe UI" FontSize="14" Background="White"
        UseLayoutRounding="True">
  <DockPanel Margin="20">
    <TextBlock Name="TxtTitle" DockPanel.Dock="Top" FontSize="16" FontWeight="Bold" TextWrapping="Wrap"/>
    <TextBlock Name="TxtNote" DockPanel.Dock="Top" TextWrapping="Wrap" Margin="0,4,0,12"/>
    <Button Name="BtnClose" DockPanel.Dock="Bottom" Content="_Close" IsDefault="True" IsCancel="True"
            HorizontalAlignment="Right" Padding="28,7" Margin="0,14,0,0"/>
    <TextBox Name="TxtList" IsReadOnly="True" Padding="8" FontFamily="Consolas" FontSize="13" TextWrapping="Wrap"
             VerticalScrollBarVisibility="Auto" AutomationProperties.Name="Everything that will change"/>
  </DockPanel>
</Window>
'@

$NORMAL_NOTE = 'Turning GoG off only affects new chunks: chunks that already exist stay as they are.'
$CHAOS_NOTE = 'Only new chunks are affected: parts of the End you already visited stay empty.'

function Format-Count($n, $word) { if ($n -eq 1) { "1 $word" } else { "$n $($word)s" } }

function Set-Status($kind, $title, $hint) {
    $color = switch ($kind) { 'ready' { '#E3EEFB' } 'good' { '#E1F3E5' } 'warn' { '#FFF1D2' } default { '#FBE3E4' } }
    $ui.BoxStatus.Background = [Windows.Media.BrushConverter]::new().ConvertFromString($color)
    $ui.TxtStatus.Text = $title
    $ui.TxtHint.Text = $hint
}

function Show-Box($text, $buttons, $icon, $default = 'None') {
    # Let the window finish drawing first, so it isn't out of date behind the message.
    $ui.Win.Dispatcher.Invoke([Action]{ }, [Windows.Threading.DispatcherPriority]::Loaded)
    return [Windows.MessageBox]::Show($ui.Win, $text, 'GoG World Patcher', [Windows.MessageBoxButton]$buttons, [Windows.MessageBoxImage]$icon, [Windows.MessageBoxResult]$default)
}

# Everything that could not be found, by name: whole files first, then single settings.
function Get-Missing($check) {
    foreach ($f in $check.Files) { if ($f.State -eq 'missing') { "$($f.Rel) (the whole file)" } }
    foreach ($f in $check.Files) {
        foreach ($it in $f.Items) { if ($it.Status -eq 'NOCAT') { "$((Format-Label $it).Substring(5)) - in $($f.Rel)" } }
    }
}

# The list for "Show what will change": changes first, then what stays as it is.
function Format-Preview($check, $claim, $load) {
    $out = @()
    if ($check.Problems.Count -gt 0) {
        $out += 'NOT FOUND, will not be changed:'
        foreach ($p in $check.Problems) { $out += "  - $p" }
        $out += ''
    }
    foreach ($f in $check.Todo) {
        $out += $f.Rel
        if ($f.State -eq 'create') { $out += "  NEW  File with the chunk limits: $claim claimed, $load loaded per player" }
        foreach ($it in $f.Items) {
            if ($it.Status -eq 'CHANGE' -or $it.Status -eq 'ADD') { $out += "  $(Format-Label $it)", "       $($it.Key): $($it.Detail)" }
        }
        $out += ''
    }
    $same = @($check.Files | ForEach-Object { $_.Items } | Where-Object { $_.Status -eq 'OK' })
    if ($same.Count -gt 0) {
        $out += 'Already set, stays as it is:'
        foreach ($it in $same) { $out += "  $(Format-Label $it)" }
    }
    return ($out -join "`r`n").TrimEnd()
}

# Check the chosen folder and options again, and show the result.
# Returns the check, or $null if there is nothing that could be applied.
function Update-Window {
    $ui.Timer.Stop()
    $ui.BtnApply.IsEnabled = $false
    $ui.BtnPreview.IsEnabled = $false
    $ui.BtnUndo.IsEnabled = $false
    $ui.Root = $null
    $su = [bool]$ui.ChkClaims.IsChecked
    $ui.RowClaims.IsEnabled = $su
    $ui.RowChaos.IsEnabled = -not $ui.RadNormal.IsChecked

    $folder = $ui.TxtFolder.Text.Trim().Trim('"')
    if (-not $folder) {
        Set-Status 'warn' 'Choose your GTNH folder' 'Click Browse and pick your instance folder (the one with .minecraft in it).'
        return
    }
    $root = try { Resolve-ConfigDir $folder } catch { $null }
    if (-not $root) {
        Set-Status 'bad' 'No GTNH configs found in this folder' 'Pick your instance, .minecraft or config folder. If this is the right one, start the game once, close it and try again.'
        return
    }
    $ui.Root = $root
    # If the undo list can't be read right now, clicking the button explains why.
    $ui.BtnUndo.IsEnabled = try { (Read-Runs $root).Count -gt 0 } catch { $true }

    $claim = ConvertTo-Chunks $ui.TxtClaim.Text
    $load = ConvertTo-Chunks $ui.TxtLoad.Text
    if ($su -and ($null -eq $claim -or $null -eq $load)) {
        Set-Status 'bad' 'Check the chunk limits' "Enter whole numbers from 0 to $MAX_CHUNKS."
        return
    }
    try {
        # For a newly chosen folder, start with the Chaos Islands and research settings it has now.
        if ($ui.OptionsFor -ne $root) {
            $ui.ChkChaos.IsChecked = Test-Chaos $root
            $now = Get-Research $root
            $ui.RadHard.IsChecked = $now -eq 'hard'
            $ui.RadEasy.IsChecked = $now -eq 'easy'
            $ui.OptionsFor = $root
        }
        $research = if ($ui.RadEasy.IsChecked) { 'easy' } elseif ($ui.RadHard.IsChecked) { 'hard' } else { '' }
        $world = if ($ui.RadNormal.IsChecked) { 'normal' } elseif ($ui.ChkChaos.IsChecked) { 'chaos' } else { 'gog' }
        $check = Get-Check $root $world ([bool]$ui.ChkPollution.IsChecked) $research $su $claim $load
    } catch {
        Set-Status 'bad' "Couldn't read the configs" $_.Exception.GetBaseException().Message
        return
    }
    $ui.BtnPreview.IsEnabled = $true
    $changes = 0
    foreach ($t in $check.Todo) { $changes += $t.Count }
    $what = "$(Format-Count $changes 'change') in $(Format-Count $check.Todo.Count 'file')"
    $ui.Preview = [pscustomobject]@{
        Title = if ($changes -gt 0) { $what } else { 'Nothing will be changed' }
        Text  = Format-Preview $check $claim $load
    }
    if ($check.Problems.Count -gt 0) {
        $missing = "$(Format-Count $check.Problems.Count 'item') not found"
        $why = 'Click Show what will change to see what is missing. Starting the game once and closing it often fixes this.'
        if ($changes -gt 0) { Set-Status 'warn' "$what ready, but $missing" "$why Apply asks you first, then changes only what was found." }
        else { Set-Status 'warn' "Nothing to change, but $missing" $why }
    } elseif ($changes -gt 0) {
        $hint = 'Close Minecraft before you apply. Every changed file is backed up first.'
        if ($world -eq 'normal') { $hint += " $NORMAL_NOTE" }
        if ($world -eq 'chaos') { $hint += " $CHAOS_NOTE" }
        Set-Status 'ready' "Ready: $what" $hint
    } else {
        Set-Status 'good' 'Already set up' 'Everything selected here is already set correctly.'
    }
    $ui.BtnApply.IsEnabled = $changes -gt 0
    return $check
}

function New-PreviewWindow($preview) {
    $win = [Windows.Markup.XamlReader]::Parse($PREVIEW_XAML)
    $win.FindName('TxtTitle').Text = $preview.Title
    $win.FindName('TxtNote').Text = 'This is only a list. Nothing is changed until you click Apply in the main window.'
    $win.FindName('TxtList').Text = $preview.Text
    return $win
}

function Invoke-PreviewClick {
    $check = Update-Window   # check again, in case a file changed in the meantime
    if ($null -eq $check) { return }
    $win = New-PreviewWindow $ui.Preview
    $win.Owner = $ui.Win
    [void]$win.ShowDialog()
}

# Tell the user if Undo last run can't put this run back.
function Show-UndoError($run) {
    if (-not $run.UndoError) { return }
    $msg = "The files were changed, but this run could not be saved for Undo last run:`n$($run.UndoError)`n`n"
    $msg += 'Undo last run may skip this run and go back to an older one. To undo this run, use the .bak files saved next to the changed files.'
    [void](Show-Box $msg 'OK' 'Warning')
}

function Invoke-ApplyClick {
    $check = Update-Window   # check again, in case a file changed in the meantime
    if ($null -eq $check -or $check.Todo.Count -eq 0) { return }
    if ($check.Problems.Count -gt 0) {
        $missing = @(Get-Missing $check)
        $q = "Could not be found:`n`n" + (($missing | Select-Object -First 12 | ForEach-Object { "  - $_" }) -join "`n")
        if ($missing.Count -gt 12) { $q += "`n  ... and $($missing.Count - 12) more, see Show what will change" }
        $q += "`n`nNothing has been changed yet.`n`nOK: skip these and change the rest.`nCancel: change nothing."
        if ((Show-Box $q 'OKCancel' 'Warning' 'Cancel') -ne 'OK') {
            Set-Status 'warn' 'Cancelled: nothing was changed' 'Starting the game once and closing it often brings missing files and settings back.'
            return
        }
    }
    $run = New-Run $ui.Root
    $done = 0
    foreach ($t in $check.Todo) {
        try { [void](Invoke-Change $run $t) } catch {
            $msg = "Could not write $($t.Rel):`n$($_.Exception.GetBaseException().Message)`n`nIs the file open in another program, read-only, or is Minecraft running?`n`n"
            $msg += if ($done -eq 0) { 'No files were changed.' }
                    elseif ($run.UndoError) { "$(Format-Count $done 'file') had already been changed. Fix the problem and click Apply again." }
                    else { "$(Format-Count $done 'file') had already been changed. Use Undo last run to put them back, or fix the problem and click Apply again." }
            [void](Update-Window)
            [void](Show-Box $msg 'OK' 'Error')
            Show-UndoError $run
            return
        }
        $done++
    }
    $after = Update-Window
    if ($after -and $after.Todo.Count -eq 0) {
        $hint = 'Backups were saved next to them. You can close this window and start the game.'
        if ($after.Problems.Count -eq 0) { Set-Status 'good' "Done: $(Format-Count $done 'file') changed" $hint }
        else { Set-Status 'warn' "Done: $(Format-Count $done 'file') changed, $(Format-Count $after.Problems.Count 'item') not found and skipped" $hint }
    }
    Show-UndoError $run
}

function Invoke-UndoClick {
    if (-not $ui.Root) { return }
    try { $undo = Get-Undo $ui.Root } catch {
        $msg = "Could not check the last run:`n$($_.Exception.GetBaseException().Message)`n`nClose Minecraft and any program using the file, then click Undo last run again."
        [void](Show-Box $msg 'OK' 'Error')
        return
    }
    if ($null -eq $undo) { [void](Update-Window); return }
    $q = "Undo the run from $($undo.Run.Time)?`n`nFolder: $($undo.Root)`n`nThis puts back $(Format-Count $undo.Files.Count 'file') as before that run. Close Minecraft first."
    $edited = @($undo.Files | Where-Object { $_.Edited }).Count
    if ($edited -gt 0) {
        $q += "`n`n$(Format-Count $edited 'file') changed after that run, by the game or by you. The current version will be kept as an extra .bak file."
    }
    if ((Show-Box $q 'YesNo' 'Question') -ne 'Yes') { return }
    try { $lost = Invoke-Undo $undo } catch {
        $msg = "Could not put back every file:`n$($_.Exception.GetBaseException().Message)`n`nClose Minecraft and any program using the file, then click Undo last run again."
        [void](Update-Window)
        [void](Show-Box $msg 'OK' 'Error')
        return
    }
    [void](Update-Window)
    if ($lost.Count -gt 0) {
        [void](Show-Box "These files could not be put back, because their backup is gone:`n`n$($lost -join "`n")" 'OK' 'Warning')
    } else {
        Set-Status 'good' "Undone: $(Format-Count $undo.Files.Count 'file') put back" "The run from $($undo.Run.Time) was undone."
    }
}

function Invoke-BrowseClick {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Pick your GTNH instance folder (the one with .minecraft in it).'
    $dlg.ShowNewFolderButton = $false
    $now = $ui.TxtFolder.Text.Trim().Trim('"')
    if ($now -and (Test-Path -LiteralPath $now -PathType Container)) { $dlg.SelectedPath = $now }
    if ($dlg.ShowDialog() -eq 'OK') {
        $ui.TxtFolder.Text = $dlg.SelectedPath
        [void](Update-Window)
    }
}

# Run a click handler. An error is shown in a message instead of closing the window.
function Invoke-Safely($action) {
    try { [void](& $action) } catch { [void](Show-Box "Unexpected error:`n$($_.Exception.GetBaseException().Message)" 'OK' 'Error') }
}

function New-PatcherWindow {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    $win = [Windows.Markup.XamlReader]::Parse($XAML)
    $u = @{ Win = $win; Root = $null; OptionsFor = $null; Preview = $null; Timer = [Windows.Threading.DispatcherTimer]::new() }
    foreach ($n in 'BtnFolder', 'TxtFolder', 'BoxStatus', 'TxtStatus', 'TxtHint', 'ChkPollution', 'ChkClaims', 'RowClaims',
                   'RadGog', 'RadNormal', 'RowChaos', 'ChkChaos', 'RadHard', 'RadEasy', 'TxtClaim', 'TxtLoad', 'BtnUndo', 'BtnPreview', 'BtnApply') { $u[$n] = $win.FindName($n) }
    $start = if ($env:GOG_ARG) { $env:GOG_ARG } else { Find-ConfigDir }
    $u.TxtFolder.Text = "$start"
    $u.TxtClaim.Text = "$DEFAULT_CHUNKS"
    $u.TxtLoad.Text = "$DEFAULT_CHUNKS"

    # Typing waits a moment before checking; everything else checks right away.
    $u.Timer.Interval = [TimeSpan]::FromMilliseconds(400)
    $u.Timer.Add_Tick({ Invoke-Safely { Update-Window } })
    foreach ($n in 'TxtFolder', 'TxtClaim', 'TxtLoad') {
        $u[$n].Add_TextChanged({ $ui.BtnApply.IsEnabled = $ui.BtnPreview.IsEnabled = $ui.BtnUndo.IsEnabled = $false; $ui.Timer.Stop(); $ui.Timer.Start() })
    }
    foreach ($n in 'ChkPollution', 'ChkClaims', 'ChkChaos', 'RadGog', 'RadNormal', 'RadHard', 'RadEasy') { $u[$n].Add_Click({ Invoke-Safely { Update-Window } }) }
    # A longer message makes the window taller: move it up if it no longer fits.
    $win.Add_SizeChanged({
        $area = [Windows.SystemParameters]::WorkArea
        if ($ui.Win.Top + $ui.Win.ActualHeight -gt $area.Bottom) {
            $ui.Win.Top = [Math]::Max($area.Top, $area.Bottom - $ui.Win.ActualHeight)
        }
    })
    $u.BtnFolder.Add_Click({ Invoke-Safely { Invoke-BrowseClick } })
    $u.BtnPreview.Add_Click({ Invoke-Safely { Invoke-PreviewClick } })
    $u.BtnApply.Add_Click({ Invoke-Safely { Invoke-ApplyClick } })
    $u.BtnUndo.Add_Click({ Invoke-Safely { Invoke-UndoClick } })
    return $u
}

if (-not $env:GOG_TEXT) {
    Write-Host 'Opening the GoG World Patcher window...'
    Write-Host 'Leave this black window open. It closes by itself when you are done.'
    $ui = $null
    try {
        $ui = New-PatcherWindow
        [void](Update-Window)
    } catch {
        $ui = $null
        Write-Host "`nThe window could not be opened ($($_.Exception.GetBaseException().Message))." -ForegroundColor Yellow
        Write-Host "Using the text version instead.`n" -ForegroundColor Yellow
    }
    if ($ui) {
        [void]$ui.Win.ShowDialog()
        exit 0
    }
}

# =========================== text version =========================
$root = if ($env:GOG_ARG) { Resolve-ConfigDir $env:GOG_ARG } else { Find-ConfigDir }
if (-not $root) { $root = $env:GOG_ARG }
if (-not $root -or -not (Test-Path -LiteralPath $root -PathType Container)) {
    Write-Host "Couldn't find the config folder. Put this file in your GTNH"
    Write-Host "instance folder (the one containing .minecraft) and run it again."
    Pause-End
    exit 1
}
Write-Host "Using config folder: $root`n"
Write-Host "This turns Garden of Grind (GoG) world generation on or off."
Write-Host "Made for GTNH version 2.9. Other versions may use different setting names.`n"
Write-Host "IMPORTANT: Minecraft / the server must be CLOSED while you run this." -ForegroundColor Yellow
Write-Host "If it is running, it can save its old settings over these files when it exits.`n" -ForegroundColor Yellow

$world = @{ g = 'gog'; n = 'normal' }[(Ask 'World: g = Garden of Grind, n = normal GTNH (turn GoG off) [g/n]' @('g', 'n'))]
if ($world -eq 'normal') { Write-Host "  $NORMAL_NOTE" -ForegroundColor Yellow }
else {
    Write-Host 'Chaos Islands: only needed late in the game, for Chaos Crystals. Say n until then:'
    Write-Host '  y also lets ore asteroids generate in the space asteroid belts.'
    if ((Ask 'Let Chaos Islands generate? [y/n]' @('y', 'n')) -eq 'y') {
        $world = 'chaos'
        Write-Host "  $CHAOS_NOTE" -ForegroundColor Yellow
    }
}
$pollution = (Ask 'Turn OFF GregTech pollution? [y/n]' @('y', 'n')) -eq 'y'
Write-Host 'Thaumcraft research: h = hard (GTNH default), e = easy (buy it with research points), k = keep as it is'
$research = @{ h = 'hard'; e = 'easy'; k = '' }[(Ask 'Thaumcraft research? [h/e/k]' @('h', 'e', 'k'))]
$su = (Ask 'Also set up ServerUtilities chunk claiming and chunk loading? [y/n]' @('y', 'n')) -eq 'y'
$claim = $load = $DEFAULT_CHUNKS
if ($su) {
    $claim = Ask-Number '  How many chunks can each player CLAIM?' $DEFAULT_CHUNKS
    $load  = Ask-Number '  How many chunks can each player CHUNK LOAD?' $DEFAULT_CHUNKS
}
Write-Host ''

# 1) Check everything first. Nothing is changed in this step.
Write-Host "=== Checking files (nothing is changed yet) ===`n"
$check = Get-Check $root $world $pollution $research $su $claim $load
foreach ($f in $check.Files) {
    if ($f.State -eq 'missing') {
        Write-Host "[MISSING FILE] $($f.Rel)" -ForegroundColor Red
        Write-Host "  !!      file not found - launch the instance once to generate it" -ForegroundColor Red
    } elseif ($f.State -eq 'create') {
        Write-Host "[MISSING FILE] $($f.Rel)" -ForegroundColor Yellow
        Write-Host "  CREATE  will be created with $claim claimed / $load loaded chunks per player" -ForegroundColor Cyan
    } else {
        Write-Host "[found] $($f.Rel)"
        Show-Items $f.Items
    }
    Write-Host ''
}
$todo = $check.Todo
$problems = $check.Problems
$foundAny = $check.FoundAny

if ($problems.Count -gt 0) {
    Show-Problems $problems
    if ($foundAny -eq 0) {
        Write-Host "NOTHING was found. Either this is the wrong folder, or the instance"
        Write-Host "has never been launched. Nothing was changed."
        Pause-End
        exit 1
    }
    if ($todo.Count -gt 0) {
        Write-Host "What do you want to do?"
        Write-Host "  c = continue and fix only what WAS found"
        Write-Host "  q = quit now, change NOTHING"
        if (@('q', 'n') -contains (Ask '[c/q]' @('c', 'q', 'y', 'n'))) {
            Write-Host "Quit. Nothing was changed."
            Pause-End
            exit 1
        }
    }
    Write-Host ''
}

if ($todo.Count -eq 0) {
    if ($problems.Count -gt 0) {
        Write-Host "Nothing else to change, but the problems above still need fixing."
        Pause-End
        exit 1
    }
    Write-Host "Nothing to change - everything is already set correctly." -ForegroundColor Green
    Pause-End
    exit 0
}

# 2) Ask before changing each file.
$count = 0
foreach ($t in $todo) { $count += $t.Count }
Write-Host "=== Apply changes ==="
Write-Host "Everything that will change is listed above: $(Format-Count $count 'change') in $(Format-Count $todo.Count 'file')."
Write-Host "Nothing has been changed yet."
Write-Host "For each file: y = change it, n = skip it, a = change all remaining, q = quit`n"
$applyAll = $false
$run = New-Run $root
$done = 0
foreach ($t in $todo) {
    $exists = Test-Path -LiteralPath $t.Path -PathType Leaf
    $verb = if ($exists) { "Apply $($t.Count) change(s) to" } else { 'Create' }
    if (-not $applyAll) {
        $ans = Ask "$verb $($t.Rel)? [y/n/a/q]" @('y', 'n', 'a', 'q')
        if ($ans -eq 'q') { Write-Host '  stopped - remaining files left untouched'; break }
        if ($ans -eq 'n') { Write-Host '  skipped'; continue }
        if ($ans -eq 'a') { $applyAll = $true }
    }
    try {
        $bakName = Invoke-Change $run $t
    } catch {
        Write-Host "`n  ERROR: could not write $($t.Rel): $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "  (Is the file open in another program, read-only, or is Minecraft running?)" -ForegroundColor Red
        Show-Changed
        Write-Host "  Remaining files were left untouched."
        Pause-End
        exit 1
    }
    $done++
    if ($bakName) {
        Write-Host "  changed $($t.Rel) (backup saved as $bakName)" -ForegroundColor Green
    } else {
        Write-Host "  created $($t.Rel)" -ForegroundColor Green
    }
}

$skipped = $todo.Count - $done
Write-Host "`nDone. $done file(s) changed."
if ($skipped -gt 0) { Write-Host "$skipped file(s) were skipped and still have their old settings." -ForegroundColor Yellow }
if ($problems.Count -gt 0) {
    Show-Problems $problems
    Pause-End
    exit 1
}
if ($skipped -eq 0) { Write-Host 'All settings found and set. No problems.' -ForegroundColor Green }
Pause-End
exit 0
