<# : batch launcher - lets you double-click this file on Windows
@echo off
setlocal
set "GOG_SELF=%~f0"
set "GOG_DIR=%~dp0"
set "GOG_TEXT="
if /i "%~1"=="/text" set "GOG_TEXT=1"
if defined GOG_TEXT shift
set "GOG_ARG=%~1"
if defined GOG_TEXT goto text
start "GoG World Patcher" /min powershell -NoProfile -ExecutionPolicy Bypass -STA -Command "Invoke-Expression ([System.IO.File]::ReadAllText($env:GOG_SELF))"
goto :eof
:text
powershell -NoProfile -ExecutionPolicy Bypass -STA -Command "Invoke-Expression ([System.IO.File]::ReadAllText($env:GOG_SELF))"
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

# The window's own console is minimized, so anything to read there would be missed.
# This opens the text version in a normal console instead, with a note on why.
function Start-TextVersion($why) {
    $env:GOG_NOTE = $why
    Start-Process $env:ComSpec "/c `"`"$env:GOG_SELF`" /text `"$env:GOG_ARG`"`""
}

# Any unexpected error: show it and keep the window open instead of closing.
trap {
    if (-not $env:GOG_TEXT) {
        Start-TextVersion "Unexpected error: $($_.Exception.Message)"
        exit 1
    }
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

# ---- Optional: GregTech pollution, on (the GTNH default) or off (asked at start) ----
$POLLUTION_CFG = 'GregTech/Pollution.cfg'
$POLLUTION_CHANGES = @{
    on  = @( (C 'pollution' 'B:"Activate Pollution"' 'true') )
    off = @( (C 'pollution' 'B:"Activate Pollution"' 'false') )
}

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

# The limits GTNH comes with: rank -> chunks claimed, chunks kept loaded.
$GTNH_LIMITS = [ordered]@{ player = @(100, 50); vip = @(500, 100); admin = @(1000, 1000) }

# $limits is rank -> (claimed, loaded). $offline is true, false or '' (leave it as it is):
# do chunks stay loaded while the players are offline? GTNH's default is yes.
function Get-RanksChanges($limits, $offline) {
    $list = @()
    foreach ($r in $limits.Keys) {
        $list += (C $r 'serverutilities.claims.max_chunks' "$($limits[$r][0])")
        $list += (C $r 'serverutilities.chunkloader.max_chunks' "$($limits[$r][1])")
        if ($offline) { $list += (C $r 'serverutilities.chunkloader.load_offline' $offline) }
    }
    return ,$list
}

function Get-RanksTemplate($limits, $offline) {
    if (-not $offline) { $offline = 'true' }
    return @"
// For more info visit https://github.com/GTNewHorizons/ServerUtilities

[player]
default_player_rank: true
power: 1
serverutilities.claims.max_chunks: $($limits['player'][0])
serverutilities.chunkloader.max_chunks: $($limits['player'][1])
serverutilities.chunkloader.load_offline: $offline
serverutilities.homes.max: 1
serverutilities.homes.warmup: 5s
serverutilities.homes.cooldown: 5s
serverutilities.homes.cross_dim: false

[vip]
power: 20
serverutilities.chat.name_format: <&bVIP {name}&r>
serverutilities.claims.max_chunks: $($limits['vip'][0])
serverutilities.chunkloader.max_chunks: $($limits['vip'][1])
serverutilities.chunkloader.load_offline: $offline
serverutilities.homes.max: 1
serverutilities.homes.warmup: 0s
serverutilities.homes.cooldown: 1s
serverutilities.homes.cross_dim: false

[admin]
default_op_rank: true
power: 100
serverutilities.chat.name_format: <&2{name}&r>
serverutilities.claims.max_chunks: $($limits['admin'][0])
serverutilities.chunkloader.max_chunks: $($limits['admin'][1])
serverutilities.chunkloader.load_offline: $offline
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

function Get-Label($it) {
    $label = if ($LABELS.ContainsKey($it.Key)) { $LABELS[$it.Key] } else { $it.Key }
    if ($it.Key -like 'serverutilities.*') { $label += " (rank $($it.Cat))" }
    return $label
}

# A setting's value in plain words: on, off, hard, easy or the value itself.
function Format-Value($key, $val) {
    if ($val -eq 'true' -or $val -eq 'false') {
        # "disable..." settings work the other way round: true turns the thing off.
        if (($val -eq 'true') -ne ($key -like 'B:disable*')) { return 'on' } else { return 'off' }
    }
    if ($key -eq 'I:research_difficulty') { if ($val -eq '1') { return 'hard' } elseif ($val -eq '-1') { return 'easy' } }
    return $val
}

# For example "OFF  Ender Comets in the End" or "SET  Thaumcraft research: hard".
function Format-Label($it) {
    $val = Format-Value $it.Key $it.Val
    if ($val -eq 'on') { return "ON   $(Get-Label $it)" }
    if ($val -eq 'off') { return "OFF  $(Get-Label $it)" }
    return "SET  $(Get-Label $it): $val"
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

function New-Item4($status, $cat, $key, $val, $detail, $old = '') {
    [pscustomobject]@{ Status = $status; Cat = $cat; Key = $key; Val = $val; Detail = $detail; Old = $old }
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
                        $items.Add((New-Item4 'CHANGE' $c.Cat $c.Key $c.Val "$($val.Trim()) -> $($c.Val) (line $($i + 1))" $val.Trim()))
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
                    $items.Add((New-Item4 'CHANGE' $rank $c.Key $c.Val "$val -> $($c.Val) (line $($i + 1))" $val))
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

# Which of the choices in $changes is set right now, or '' (something else).
function Get-Current($root, $cfg, $changes) {
    $path = Resolve-Rel $root $cfg
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        foreach ($name in $changes.Keys) {
            # [-1]: if the line is repeated, the last one counts.
            if (@((Get-Plan $path $changes[$name] $false).Items)[-1].Status -eq 'OK') { return $name }
        }
    }
    return ''
}

# The chunk limits set right now, or $null if ServerUtilities doesn't use any.
# Ranks is rank -> (claimed, loaded), for each of GTNH's ranks that is in the file.
function Get-Limits($root) {
    $cfg = Resolve-Rel $root $SU_CFG
    $path = Resolve-Rel $root $RANKS_FILE
    foreach ($p in $cfg, $path) { if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { return $null } }
    if (@((Get-Plan $cfg $SU_CFG_CHANGES $false).Items | Where-Object { $_.Status -ne 'OK' }).Count -gt 0) { return $null }
    $found = @{}
    $rank = ''
    foreach ($line in (Read-Lines $path)) {
        $s = $line.Trim()
        if ($s -match '^\[([^\]]+)\]$') {
            $rank = $Matches[1].Trim().ToLower()
            if (-not $found.ContainsKey($rank)) { $found[$rank] = @{} }
        } elseif ($rank -and $s -match '^([a-z_.]+)\s*:\s*(\S+)$') { $found[$rank][$Matches[1]] = $Matches[2] }   # the game uses the last one
    }
    if (-not $found.ContainsKey('player')) { return $null }
    $ranks = [ordered]@{}
    $offline = 'false'
    foreach ($r in $GTNH_LIMITS.Keys) {
        if (-not $found.ContainsKey($r)) { continue }
        $ranks[$r] = @("$($found[$r]['serverutilities.claims.max_chunks'])", "$($found[$r]['serverutilities.chunkloader.max_chunks'])")
        if ($found[$r]['serverutilities.chunkloader.load_offline'] -ne 'false') { $offline = 'true' }
    }
    return [pscustomobject]@{ Ranks = $ranks; Offline = $offline }
}

# For example "100 claimed, 50 loaded per player", or a list if the ranks differ.
function Format-Limits($limits) {
    $all = @($limits.Keys | ForEach-Object { "$($limits[$_][0]) claimed, $($limits[$_][1]) loaded" })
    if (@($all | Select-Object -Unique).Count -eq 1) { return "$($all[0]) per player" }
    return @($limits.Keys | ForEach-Object { "$($_): $($limits[$_][0]) claimed, $($limits[$_][1]) loaded" }) -join '; '
}

# A server has server.properties next to its config folder.
function Test-Server($root) {
    $dir = Split-Path $root -Parent
    return $dir -and (Test-Path -LiteralPath (Join-Path $dir 'server.properties') -PathType Leaf)
}

# Is Garden of Grind on in this hodgepodge.cfg? gog, normal, or '' if the file isn't there.
function Get-FileWorld($path) {
    if (-not $path -or -not (Test-Path -LiteralPath $path -PathType Leaf)) { return '' }
    $terrain = @($CHANGES['hodgepodge.cfg'] | Where-Object { $_.Key -eq 'B:disableChunkTerrainGeneration' })
    # [-1]: if the line is repeated, the last one counts.
    if (@((Get-Plan $path $terrain $false).Items)[-1].Status -eq 'OK') { return 'gog' }
    return 'normal'
}

function Get-World($root) { return Get-FileWorld (Resolve-Rel $root 'hodgepodge.cfg') }

# The names of the worlds in an instance or server.
function Get-WorldNames($root) {
    $dir = Split-Path $root -Parent
    if (-not $dir) { return }
    if (-not (Test-Server $root)) { $dir = Join-Path $dir 'saves' }
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { return }
    Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'level.dat') -PathType Leaf } | ForEach-Object { $_.Name }
}

# The settings count for every world of an instance or server. Returns a note if that
# matters for worlds that are there already, or ''.
function Get-WorldWarning($root, $world) {
    $names = @(Get-WorldNames $root)
    $is = Get-World $root
    if ($names.Count -eq 0 -or -not $is) { return '' }
    $gog = $world -ne 'normal'
    # Nothing new for these worlds, unless several of them share Garden of Grind.
    if ($gog -eq ($is -eq 'gog') -and -not ($gog -and $names.Count -gt 1)) { return '' }
    $list = ($names | Select-Object -First 3) -join ', '
    if ($names.Count -gt 3) { $list += " and $($names.Count - 3) more" }
    $which = if ($names.Count -eq 1) { "the world already here ($list)" } else { "all $($names.Count) worlds already here ($list)" }
    $new, $other = if ($gog) { 'empty', 'normal worlds' } else { 'normal', 'Garden of Grind worlds' }
    $place = if (Test-Server $root) { 'on a separate server' } else { 'in a separate instance' }
    return "Also counts for $($which): new chunks there will be $new. Keep $other $place."
}

# Switching Garden of Grind on or off changes the new land in worlds that are there already,
# and undo can't fix land that was created since. Returns what to tell the user before that
# happens, or '' if no world is affected.
function Get-WorldRisk($root, $world) {
    $names = @(Get-WorldNames $root)
    $is = Get-World $root
    $gog = $world -ne 'normal'
    if ($names.Count -eq 0 -or -not $is -or $gog -eq ($is -eq 'gog')) { return '' }
    $list = @($names | Select-Object -First 8 | ForEach-Object { "  - $_" })
    if ($names.Count -gt 8) { $list += "  ... and $($names.Count - 8) more" }
    $server = Test-Server $root
    $out = "You already have $(Format-Count $names.Count 'world') here:`n`n$($list -join "`n")`n`n"
    if ($gog) {
        $out += "With Garden of Grind on, new land you explore there will be empty too. Undo can't bring that land back.`n`n"
        $out += "That is fine for Garden of Grind worlds, and for worlds you don't play here any more. To keep a normal world safe, stop here, "
        $out += if ($server) { 'set up a separate server and use the patcher there.' } else { 'make a copy of GTNH in your launcher and use the patcher on the copy.' }
    } else {
        $out += "With Garden of Grind off, new land you explore there will be normal, with ground, ores and structures. Undo can't make that land empty again.`n`n"
        $out += "That is fine for normal worlds, and for worlds you don't play here any more. To keep a Garden of Grind world safe, stop here and use a separate "
        $out += if ($server) { 'server for normal worlds.' } else { 'copy of GTNH for normal worlds.' }
    }
    return $out
}

# What to do after a run, one step per line. $was is what Get-World said before the run.
function Get-NextSteps($root, $was, $world) {
    $is = Get-World $root
    $server = Test-Server $root
    if (-not $is) { return "Start $(if ($server) { 'the server once, stop it' } else { 'the game once, close it' }) and run this again, because an important file is missing." }
    if ($is -eq $was) {
        $go = if ($server) { 'You can start the server now.' } else { 'You can start the game now.' }
        if ($world -eq 'chaos') { $go += ' Parts of the End you already visited stay empty, so look somewhere new.' }
        return $go
    }
    $start = if ($server) { 'Start the server with a new world' } else { 'Start the game and create a new world' }
    if ($is -eq 'normal') { return "$start. Land that is already there stays as it is." }
    if (@(Get-WorldNames $root).Count -gt 0) { $start += ', or go on with a Garden of Grind world you already have' }
    $who = if ($server) { 'players' } else { 'you' }
    return @(
        "$start.",
        "In a new world $who fall and die at first. That is normal: the grave leaves dirt to stand on.",
        'After every GTNH update, run this again before you play. Updates turn Garden of Grind off.'
    )
}

# The name of the instance a config folder belongs to, and the folder that instance is in.
function Get-Instance($root) {
    $dir = Split-Path $root -Parent
    $up = Split-Path $dir -Parent
    # Not when .minecraft is directly on a drive or in the Windows profile: that folder's name says nothing.
    if ((Split-Path $dir -Leaf) -in '.minecraft', 'minecraft' -and (Split-Path $up -Parent) -and $up -ne $env:APPDATA) { $dir = $up }
    return [pscustomobject]@{ Name = Split-Path $dir -Leaf; In = Split-Path $dir -Parent }
}

# The name of a game as the launcher shows it, or else the name of its folder.
function Get-GameName($root) {
    $inst = Get-Instance $root
    $cfg = Join-Path (Split-Path (Split-Path $root -Parent) -Parent) 'instance.cfg'   # Prism Launcher and MultiMC
    if (Test-Path -LiteralPath $cfg -PathType Leaf) {
        foreach ($line in [System.IO.File]::ReadAllLines($cfg)) {
            # A name with \ in it has special characters written as codes: use the folder's name then.
            if ($line -match '^name=(.+)$' -and $Matches[1] -notmatch '\\') { return $Matches[1].Trim().Trim('"') }
        }
    }
    return $inst.Name
}

# The config folders of the GTNH games on this PC: around this file, and where Prism Launcher
# and CurseForge keep theirs. Games in other places have to be picked by hand.
function Find-Games {
    $places = @($env:GOG_DIR)
    if (Resolve-ConfigDir $env:GOG_DIR) { $places += Split-Path $env:GOG_DIR.TrimEnd('\') -Parent }
    if ($env:APPDATA) {
        $prism = Join-Path $env:APPDATA 'PrismLauncher'
        $dir = 'instances'
        $cfg = Join-Path $prism 'prismlauncher.cfg'
        if (Test-Path -LiteralPath $cfg -PathType Leaf) {
            foreach ($line in [System.IO.File]::ReadAllLines($cfg)) { if ($line -match '^InstanceDir=(.+)$') { $dir = $Matches[1].Trim().Trim('"').Replace('\\', '/') } }
        }
        $places += if ([System.IO.Path]::IsPathRooted($dir)) { $dir } else { Join-Path $prism $dir }
    }
    if ($env:USERPROFILE) { $places += Join-Path $env:USERPROFILE 'curseforge\minecraft\Instances' }
    $found = foreach ($place in $places) {
        if (-not $place -or -not (Test-Path -LiteralPath $place -PathType Container)) { continue }
        foreach ($d in @(Get-ChildItem -LiteralPath $place -Directory -ErrorAction SilentlyContinue)) {
            $root = Resolve-ConfigDir $d.FullName
            # Both: other modpacks can have a GregTech folder too.
            if ($root -and (Test-Path -LiteralPath (Join-Path $root 'hodgepodge.cfg') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $root 'GregTech') -PathType Container)) { $root }
        }
    }
    return @($found | Sort-Object -Unique)
}

# Is this game or server running? It keeps its log open for as long as it runs, so opening
# that file without sharing it fails. This works for every launcher, and only for this game.
function Test-Running($root) {
    if (-not $root) { return $false }
    $logs = Join-Path (Split-Path $root -Parent) 'logs'
    foreach ($name in 'latest.log', 'fml-client-latest.log', 'fml-server-latest.log') {
        $path = Join-Path $logs $name
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        try { [System.IO.File]::Open($path, 'Open', 'Read', 'None').Dispose() }
        catch { if (($_.Exception.GetBaseException().HResult -band 0xFFFF) -eq 32) { return $true } }   # 32: in use by another program
    }
    return $false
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
# $world is gog, chaos or normal, $pollution is on, off or '' (leave it as it is),
# $research is hard, easy or '' (leave it as it is), $limits and $offline are as in
# Get-RanksChanges, or $null to leave the chunk limits as they are.
function Get-Check($root, $world, $pollution, $research, $limits, $offline) {
    $targets = Get-WorldTargets $world
    if ($pollution) { $targets[$POLLUTION_CFG] = $POLLUTION_CHANGES[$pollution] }
    if ($research) { $targets[$RESEARCH_CFG] = @($targets[$RESEARCH_CFG]) + $RESEARCH_CHANGES[$research] }
    if ($limits) { $targets[$SU_CFG] = $SU_CFG_CHANGES }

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
    if ($limits) {
        $path = Resolve-Rel $root $RANKS_FILE
        $rel = $RANKS_FILE.Replace('../', '')
        $f = [pscustomobject]@{ RelKey = $RANKS_FILE; Rel = $rel; Path = $path; State = 'create'; Items = @(); NewLines = $null; Count = 1; Changes = (Get-RanksChanges $limits $offline); AllowAdd = $true; Create = (Format-Limits $limits) }
        $files.Add($f)
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            $plan = Get-FilePlan $f
            $f.State = 'found'; $f.Items = $plan.Items; $f.NewLines = $plan.NewLines
            foreach ($it in $plan.Items) { if ($it.Status -eq 'NOCAT') { $problems.Add("$($rel): $($it.Detail)") } }
        } else {
            $f.NewLines = (Get-RanksTemplate $limits $offline) -split "`r?`n"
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
# Dark colours and control styles for both windows. No other files or packages are needed.
$STYLES = @'
    <SolidColorBrush x:Key="Page" Color="#1F1F1F"/>
    <SolidColorBrush x:Key="Card" Color="#2B2B2B"/>
    <SolidColorBrush x:Key="Edge" Color="#454545"/>
    <SolidColorBrush x:Key="Glyph" Color="#9E9E9E"/>
    <SolidColorBrush x:Key="Ink" Color="#F3F3F3"/>
    <SolidColorBrush x:Key="Soft" Color="#BDBDBD"/>
    <SolidColorBrush x:Key="Accent" Color="#4CC2FF"/>
    <SolidColorBrush x:Key="OnAccent" Color="#00131F"/>
    <SolidColorBrush x:Key="ready" Color="#4CC2FF"/>
    <SolidColorBrush x:Key="good" Color="#6CCB5F"/>
    <SolidColorBrush x:Key="warn" Color="#F5C04A"/>
    <SolidColorBrush x:Key="bad" Color="#FF99A4"/>
    <Style x:Key="Head" TargetType="TextBlock"><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Margin" Value="0,0,0,6"/></Style>
    <Style x:Key="Note" TargetType="TextBlock">
      <Setter Property="FontSize" Value="12"/><Setter Property="Foreground" Value="{DynamicResource Soft}"/><Setter Property="TextWrapping" Value="Wrap"/>
    </Style>
    <Style x:Key="Icon" TargetType="TextBlock"><Setter Property="FontFamily" Value="Segoe Fluent Icons, Segoe MDL2 Assets"/><Setter Property="FontSize" Value="18"/></Style>
    <Style x:Key="Box" TargetType="Border">
      <Setter Property="Background" Value="{DynamicResource Card}"/><Setter Property="BorderBrush" Value="{DynamicResource Edge}"/>
      <Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="4"/>
      <Setter Property="Padding" Value="14,6"/><Setter Property="Margin" Value="0,0,0,14"/>
    </Style>
    <Style x:Key="Line" TargetType="Border">
      <Setter Property="Height" Value="1"/><Setter Property="Background" Value="{DynamicResource Edge}"/><Setter Property="Margin" Value="-14,5"/>
    </Style>
    <Style x:Key="Focus"><Setter Property="Control.Template"><Setter.Value><ControlTemplate>
      <Rectangle Margin="-3" RadiusX="6" RadiusY="6" StrokeThickness="2" Stroke="{DynamicResource Ink}"/>
    </ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="Button">
      <Setter Property="Background" Value="{DynamicResource Card}"/><Setter Property="BorderBrush" Value="{DynamicResource Edge}"/>
      <Setter Property="Foreground" Value="{DynamicResource Ink}"/><Setter Property="Padding" Value="14,0"/>
      <Setter Property="MinHeight" Value="32"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border Name="Face" CornerRadius="4" BorderThickness="1" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}">
          <Grid>
            <Border Name="Shade" CornerRadius="3" Background="{DynamicResource Ink}" Opacity="0"/>
            <ContentPresenter Margin="{TemplateBinding Padding}" HorizontalAlignment="Center" VerticalAlignment="Center" RecognizesAccessKey="True"/>
          </Grid>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Shade" Property="Opacity" Value="0.06"/></Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="Shade" Property="Opacity" Value="0.14"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Face" Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Main" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="{DynamicResource Accent}"/><Setter Property="BorderBrush" Value="{DynamicResource Accent}"/>
      <Setter Property="Foreground" Value="{DynamicResource OnAccent}"/><Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="{DynamicResource Ink}"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <DockPanel Name="Row" Background="Transparent">
          <Border Name="Face" Width="18" Height="18" Margin="0,4,10,0" VerticalAlignment="Top" CornerRadius="4" BorderThickness="1"
                  Background="{DynamicResource Card}" BorderBrush="{DynamicResource Glyph}">
            <Path Name="Mark" Data="M3.5,8.2 L6.6,11.3 L12.6,5.2" StrokeThickness="1.6" Stroke="{DynamicResource OnAccent}" Visibility="Collapsed"/>
          </Border>
          <ContentPresenter Margin="0,3,0,4" RecognizesAccessKey="True"/>
        </DockPanel>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Face" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
          <Trigger Property="IsChecked" Value="True">
            <Setter TargetName="Face" Property="Background" Value="{DynamicResource Accent}"/><Setter TargetName="Face" Property="BorderBrush" Value="{DynamicResource Accent}"/>
            <Setter TargetName="Mark" Property="Visibility" Value="Visible"/>
          </Trigger>
          <Trigger Property="IsChecked" Value="{x:Null}">
            <Setter TargetName="Mark" Property="Data" Value="M4,8 L12,8"/><Setter TargetName="Mark" Property="Stroke" Value="{DynamicResource Ink}"/>
            <Setter TargetName="Mark" Property="Visibility" Value="Visible"/>
          </Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Row" Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="RadioButton">
      <Setter Property="Foreground" Value="{DynamicResource Ink}"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <DockPanel Name="Row" Background="Transparent">
          <Border Name="Face" Width="18" Height="18" Margin="0,4,10,0" VerticalAlignment="Top" CornerRadius="9" BorderThickness="1"
                  Background="{DynamicResource Card}" BorderBrush="{DynamicResource Glyph}">
            <Ellipse Name="Mark" Width="8" Height="8" Fill="{DynamicResource OnAccent}" Visibility="Collapsed"/>
          </Border>
          <ContentPresenter Margin="0,3,0,4" RecognizesAccessKey="True"/>
        </DockPanel>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Face" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
          <Trigger Property="IsChecked" Value="True">
            <Setter TargetName="Face" Property="Background" Value="{DynamicResource Accent}"/><Setter TargetName="Face" Property="BorderBrush" Value="{DynamicResource Accent}"/>
            <Setter TargetName="Mark" Property="Visibility" Value="Visible"/>
          </Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Row" Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="TextBox">
      <Setter Property="Background" Value="{DynamicResource Card}"/><Setter Property="BorderBrush" Value="{DynamicResource Glyph}"/>
      <Setter Property="Foreground" Value="{DynamicResource Ink}"/><Setter Property="Padding" Value="8,0"/>
      <Setter Property="CaretBrush" Value="{DynamicResource Ink}"/><Setter Property="SelectionBrush" Value="{DynamicResource Accent}"/>
      <Setter Property="MinHeight" Value="32"/><Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
        <Border Name="Face" CornerRadius="4" BorderThickness="1" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}">
          <ScrollViewer Name="PART_ContentHost" VerticalAlignment="{TemplateBinding VerticalContentAlignment}" Focusable="False"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Face" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="{DynamicResource Ink}"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem">
        <Border Name="Face" CornerRadius="3" Background="Transparent" Padding="8,6"><ContentPresenter/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Face" Property="Background" Value="{DynamicResource Accent}"/><Setter Property="Foreground" Value="{DynamicResource OnAccent}"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ComboBox">
      <Setter Property="Foreground" Value="{DynamicResource Ink}"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox">
        <Grid>
          <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
            <ToggleButton.Template><ControlTemplate TargetType="ToggleButton">
              <Border Name="Face" CornerRadius="4" BorderThickness="1" Background="{DynamicResource Card}" BorderBrush="{DynamicResource Glyph}">
                <TextBlock Style="{StaticResource Icon}" Text="&#xE70D;" FontSize="12" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,10,0" Foreground="{DynamicResource Ink}"/>
              </Border>
              <ControlTemplate.Triggers>
                <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Face" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger>
              </ControlTemplate.Triggers>
            </ControlTemplate></ToggleButton.Template>
          </ToggleButton>
          <ContentPresenter Content="{TemplateBinding SelectionBoxItem}" Margin="10,0,32,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
          <Popup Name="PART_Popup" IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True" Focusable="False">
            <Border CornerRadius="4" BorderThickness="1" Background="{DynamicResource Card}" BorderBrush="{DynamicResource Glyph}" Padding="3" Margin="0,2,0,0"
                    MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}" MaxHeight="{TemplateBinding MaxDropDownHeight}">
              <ScrollViewer VerticalScrollBarVisibility="Auto"><ItemsPresenter/></ScrollViewer>
            </Border>
          </Popup>
        </Grid>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Style.Triggers><Trigger Property="Orientation" Value="Vertical">
        <Setter Property="Width" Value="12"/>
        <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar">
          <Grid Background="Transparent"><Track Name="PART_Track" IsDirectionReversed="True"><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb">
            <Border CornerRadius="3" Margin="3,2" Background="{DynamicResource Glyph}"/>
          </ControlTemplate></Thumb.Template></Thumb></Track.Thumb></Track></Grid>
        </ControlTemplate></Setter.Value></Setter>
      </Trigger></Style.Triggers>
    </Style>
    <Style x:Key="BarButton" TargetType="Button">
      <Setter Property="Width" Value="44"/><Setter Property="Foreground" Value="{DynamicResource Ink}"/><Setter Property="IsTabStop" Value="False"/>
      <Setter Property="WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border Name="Face" Background="Transparent"><TextBlock Style="{StaticResource Icon}" FontSize="10" Text="{TemplateBinding Content}" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Face" Property="Background" Value="{DynamicResource Accent}"/><Setter Property="Foreground" Value="{DynamicResource OnAccent}"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Frame" TargetType="Window">
      <Setter Property="WindowChrome.WindowChrome"><Setter.Value><WindowChrome CaptionHeight="32" CornerRadius="0" GlassFrameThickness="0,0,0,1" UseAeroCaptionButtons="False"/></Setter.Value></Setter>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Window">
        <Border Background="{TemplateBinding Background}" BorderBrush="{DynamicResource Edge}" BorderThickness="1">
          <DockPanel>
            <DockPanel DockPanel.Dock="Top" Height="32">
              <Button Name="BarClose" DockPanel.Dock="Right" Style="{StaticResource BarButton}" Content="&#xE8BB;" AutomationProperties.Name="Close"/>
              <Button Name="BarMin" DockPanel.Dock="Right" Style="{StaticResource BarButton}" Content="&#xE921;" AutomationProperties.Name="Minimize"/>
              <TextBlock Text="{TemplateBinding Title}" FontSize="12" Margin="20,0,0,0" VerticalAlignment="Center"/>
            </DockPanel>
            <AdornerDecorator><ContentPresenter/></AdornerDecorator>
          </DockPanel>
        </Border>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  
'@

$XAML = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="GoG World Patcher - GTNH 2.9" Width="600" SizeToContent="Height" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" FontSize="14" UseLayoutRounding="True"
        Background="{DynamicResource Page}" Foreground="{DynamicResource Ink}">
  <Window.Resources>@STYLES@</Window.Resources>
  <Grid>
    <Grid.RowDefinitions><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <ScrollViewer Name="Options" VerticalScrollBarVisibility="Auto" Focusable="False">
      <StackPanel Margin="20,12,20,16">
        <DockPanel>
          <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" Margin="0,-4,0,2">
            <RadioButton Name="RadSimple" GroupName="View" Content="Si_mple" IsChecked="True" AutomationProperties.Name="View: simple"/>
            <RadioButton Name="RadAdvanced" GroupName="View" Content="Advan_ced" Margin="20,0,0,0" AutomationProperties.Name="View: advanced, all options"/>
          </StackPanel>
          <TextBlock Name="HeadFolder" Text="Your game" Style="{StaticResource Head}"/>
        </DockPanel>
        <Border Name="BoxGame" Style="{StaticResource Box}" Padding="14,10">
          <StackPanel>
            <ComboBox Name="CmbGame" MinHeight="32" Padding="8,0" VerticalContentAlignment="Center" AutomationProperties.Name="Your game"/>
            <TextBlock Name="TxtGame" Style="{StaticResource Note}" Margin="0,6,0,0" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/>
          </StackPanel>
        </Border>
        <Border Name="BoxFolder" Style="{StaticResource Box}" Visibility="Collapsed">
          <StackPanel>
            <DockPanel>
              <Button Name="BtnEdit" DockPanel.Dock="Right" Content="Change _folder" Margin="12,0,0,0" VerticalAlignment="Center"/>
              <TextBlock Style="{StaticResource Icon}" Text="&#xE8B7;" Margin="0,0,12,0" VerticalAlignment="Center"/>
              <StackPanel VerticalAlignment="Center">
                <TextBlock Name="TxtName" TextTrimming="CharacterEllipsis"/>
                <TextBlock Name="TxtPath" Style="{StaticResource Note}" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/>
              </StackPanel>
            </DockPanel>
            <DockPanel Name="RowFolder" Margin="0,8,0,4">
              <Button Name="BtnFolder" DockPanel.Dock="Right" Content="_Browse..." Margin="8,0,0,0"/>
              <TextBox Name="TxtFolder" AutomationProperties.Name="Game folder"/>
            </DockPanel>
          </StackPanel>
        </Border>
        <TextBlock Style="{StaticResource Head}"><Run Text="World"/><Run Name="RunWorld" FontSize="12" FontWeight="Normal" Foreground="{DynamicResource Soft}"/></TextBlock>
        <Border Style="{StaticResource Box}">
          <StackPanel>
            <RadioButton Name="RadGog" GroupName="World" AutomationProperties.Name="World: Garden of Grind">
              <StackPanel><StackPanel Orientation="Horizontal"><AccessText Text="_Garden of Grind"/><TextBlock Name="TagGog" Style="{StaticResource Note}" Text="On now" Margin="10,0,0,0" VerticalAlignment="Center"/></StackPanel><TextBlock Name="TxtGog" Style="{StaticResource Note}"/></StackPanel>
            </RadioButton>
            <StackPanel Name="RowChaos" Margin="28,0,0,0" Visibility="Collapsed">
              <CheckBox Name="ChkChaos" AutomationProperties.Name="Let Chaos Islands generate"
                        AutomationProperties.HelpText="For Chaos Crystals, late in the game. Ore asteroids will then generate in space too.">
                <StackPanel><AccessText Text="Let Chaos _Islands generate"/><TextBlock Style="{StaticResource Note}" Text="For Chaos Crystals, late in the game. Ore asteroids will then generate in space too."/></StackPanel>
              </CheckBox>
            </StackPanel>
            <RadioButton Name="RadNormal" GroupName="World" AutomationProperties.Name="World: normal GTNH, turn Garden of Grind off">
              <StackPanel><StackPanel Orientation="Horizontal"><AccessText Text="_Normal GTNH"/><TextBlock Name="TagNormal" Style="{StaticResource Note}" Text="On now" Margin="10,0,0,0" VerticalAlignment="Center"/></StackPanel><TextBlock Name="TxtNormal" Style="{StaticResource Note}"/></StackPanel>
            </RadioButton>
            <DockPanel Name="RowWorlds" Margin="0,4,0,4" Visibility="Collapsed">
              <TextBlock Style="{StaticResource Icon}" Text="&#xE7BA;" FontSize="16" Foreground="{DynamicResource warn}" Margin="1,1,11,0" VerticalAlignment="Top"/>
              <TextBlock Name="TxtWorlds" Style="{StaticResource Note}" Foreground="{DynamicResource Ink}"/>
            </DockPanel>
          </StackPanel>
        </Border>
        <TextBlock Name="HeadExtras" Text="Extras" Style="{StaticResource Head}"/>
        <Border Name="BoxExtras" Style="{StaticResource Box}" Margin="0">
          <StackPanel>
            <CheckBox Name="ChkPollution" AutomationProperties.Name="GregTech pollution">
              <StackPanel><AccessText Text="GregTech _pollution"/><TextBlock Name="TxtPollution" Style="{StaticResource Note}"/></StackPanel>
            </CheckBox>
            <Border Style="{StaticResource Line}"/>
            <DockPanel>
              <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                <RadioButton Name="RadHard" GroupName="Research" Content="_Hard" Margin="12,0,0,0" AutomationProperties.Name="Thaumcraft research: hard"/>
                <RadioButton Name="RadEasy" GroupName="Research" Content="_Easy" Margin="20,0,0,0" AutomationProperties.Name="Thaumcraft research: easy"/>
              </StackPanel>
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="Thaumcraft research"/>
                <TextBlock Name="TxtResearch" Style="{StaticResource Note}"/>
              </StackPanel>
            </DockPanel>
            <Border Style="{StaticResource Line}"/>
            <DockPanel>
              <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                <RadioButton Name="RadSingle" GroupName="Mode" Content="_Single player" IsChecked="True" Margin="12,0,0,0" AutomationProperties.Name="Chunk limits: single player"/>
                <RadioButton Name="RadServer" GroupName="Mode" Content="Se_rver" Margin="20,0,0,0" AutomationProperties.Name="Chunk limits: server"/>
              </StackPanel>
              <StackPanel VerticalAlignment="Center">
                <TextBlock Text="Chunk limits"/>
                <TextBlock Name="TxtLimits" Style="{StaticResource Note}"/>
              </StackPanel>
            </DockPanel>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,2,0,2">
              <TextBlock Style="{StaticResource Note}" Text="Claimed" Width="88"/>
              <TextBlock Style="{StaticResource Note}" Text="Kept loaded" Width="80"/>
            </StackPanel>
            <DockPanel Margin="0,0,0,6">
              <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                <TextBox Name="TxtClaim" Width="80" MaxLength="6" AutomationProperties.Name="Players: chunks claimed"/>
                <TextBox Name="TxtLoad" Width="80" MaxLength="6" Margin="8,0,0,0" AutomationProperties.Name="Players: chunks kept loaded"/>
              </StackPanel>
              <StackPanel VerticalAlignment="Center"><TextBlock Name="TxtWho" Text="Everyone"/><TextBlock Style="{StaticResource Note}" Text="GTNH default: 100 and 50"/></StackPanel>
            </DockPanel>
            <DockPanel Name="RowVip" Margin="0,0,0,6">
              <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                <TextBox Name="TxtClaimVip" Width="80" MaxLength="6" AutomationProperties.Name="VIPs: chunks claimed"/>
                <TextBox Name="TxtLoadVip" Width="80" MaxLength="6" Margin="8,0,0,0" AutomationProperties.Name="VIPs: chunks kept loaded"/>
              </StackPanel>
              <StackPanel VerticalAlignment="Center"><TextBlock Text="VIPs"/><TextBlock Style="{StaticResource Note}" Text="GTNH default: 500 and 100"/></StackPanel>
            </DockPanel>
            <DockPanel Name="RowAdmin" Margin="0,0,0,6">
              <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                <TextBox Name="TxtClaimAdmin" Width="80" MaxLength="6" AutomationProperties.Name="Admins: chunks claimed"/>
                <TextBox Name="TxtLoadAdmin" Width="80" MaxLength="6" Margin="8,0,0,0" AutomationProperties.Name="Admins: chunks kept loaded"/>
              </StackPanel>
              <StackPanel VerticalAlignment="Center"><TextBlock Text="Admins"/><TextBlock Style="{StaticResource Note}" Text="GTNH default: 1000 and 1000, and they can claim more"/></StackPanel>
            </DockPanel>
            <CheckBox Name="ChkOffline" Content="_Keep chunks loaded while players are offline"/>
            <TextBlock Style="{StaticResource Note}" Margin="0,0,0,4" Text="Limits add up across a team. Thousands of loaded chunks can slow the game down."/>
          </StackPanel>
        </Border>
      </StackPanel>
    </ScrollViewer>
    <Border Grid.Row="1" Background="{DynamicResource Card}" BorderBrush="{DynamicResource Edge}" BorderThickness="0,1,0,0" Padding="20,12">
      <StackPanel>
        <DockPanel>
          <TextBlock Name="IcoStatus" Style="{StaticResource Icon}" Margin="0,1,10,0" VerticalAlignment="Top"/>
          <StackPanel>
            <TextBlock Name="TxtStatus" FontWeight="SemiBold" TextWrapping="Wrap"/>
            <TextBlock Name="TxtHint" Style="{StaticResource Note}"/>
          </StackPanel>
        </DockPanel>
        <DockPanel Margin="0,12,0,0" LastChildFill="False">
          <Button Name="BtnUndo" DockPanel.Dock="Left" Content="_Undo last run"/>
          <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
            <Button Name="BtnPreview" Content="Pre_view" MinWidth="90"/>
            <Button Name="BtnApply" Content="_Apply" MinWidth="120" Margin="8,0,0,0" Style="{StaticResource Main}"/>
          </StackPanel>
        </DockPanel>
      </StackPanel>
    </Border>
  </Grid>
</Window>
'@

# The list opened by "Preview".
$PREVIEW_XAML = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Preview - GoG World Patcher" Width="600" Height="520" MinWidth="420" MinHeight="300"
        WindowStartupLocation="CenterOwner" ShowInTaskbar="False" FontFamily="Segoe UI" FontSize="14" UseLayoutRounding="True"
        Background="{DynamicResource Page}" Foreground="{DynamicResource Ink}">
  <Window.Resources>@STYLES@</Window.Resources>
  <DockPanel Margin="20,16">
    <TextBlock Name="TxtTitle" DockPanel.Dock="Top" FontSize="20" FontWeight="SemiBold" TextWrapping="Wrap"/>
    <TextBlock Style="{StaticResource Note}" DockPanel.Dock="Top" Margin="0,2,0,12"
               Text="This is only a list. Nothing is changed until you click Apply in the main window."/>
    <DockPanel DockPanel.Dock="Bottom" Margin="0,12,0,0" LastChildFill="False">
      <CheckBox Name="ChkDetails" DockPanel.Dock="Left" Content="Show file _details" VerticalAlignment="Center"/>
      <Button Name="BtnClose" DockPanel.Dock="Right" Content="_Close" IsDefault="True" IsCancel="True" MinWidth="90"/>
    </DockPanel>
    <TextBox Name="TxtList" IsReadOnly="True" Padding="12,8" VerticalContentAlignment="Stretch" TextWrapping="Wrap"
             VerticalScrollBarVisibility="Auto" AutomationProperties.Name="Everything that will change"/>
  </DockPanel>
</Window>
'@

$NORMAL_NOTE = 'Turning GoG off only affects new chunks: chunks that already exist stay as they are.'
$CHAOS_NOTE = 'Only new chunks are affected: parts of the End you already visited stay empty.'

function Format-Count($n, $word) { if ($n -eq 1) { "1 $word" } else { "$n $($word)s" } }

function New-Window($xaml) {
    $win = [Windows.Markup.XamlReader]::Parse($xaml.Replace('@STYLES@', $STYLES))
    if ([Windows.SystemParameters]::HighContrast) {
        # A Windows contrast theme is on: use its colours instead of ours.
        $sys = [Windows.SystemColors]
        foreach ($k in 'Page', 'Card') { $win.Resources[$k] = $sys::WindowBrush }
        foreach ($k in 'Edge', 'Glyph', 'Ink', 'Soft', 'ready', 'good', 'warn', 'bad') { $win.Resources[$k] = $sys::WindowTextBrush }
        $win.Resources['Accent'] = $sys::HighlightBrush
        $win.Resources['OnAccent'] = $sys::HighlightTextBrush
    }
    # Windows would draw a light title bar, so the windows have their own.
    $win.Style = $win.Resources['Frame']
    [void]$win.ApplyTemplate()
    $win.Template.FindName('BarClose', $win).Add_Click({ $win.Close() }.GetNewClosure())
    $min = $win.Template.FindName('BarMin', $win)
    $min.Add_Click({ $win.WindowState = 'Minimized' }.GetNewClosure())
    if (-not $win.ShowInTaskbar) { $min.Visibility = 'Collapsed' }
    return $win
}

# $kind is ready, good, warn or bad: the icon and its colour.
function Set-Status($kind, $title, $hint) {
    $ui.IcoStatus.Text = [string][char]$(switch ($kind) { 'ready' { 0xE946 } 'good' { 0xE930 } 'warn' { 0xE7BA } default { 0xEA39 } })
    $ui.IcoStatus.SetResourceReference([Windows.Controls.TextBlock]::ForegroundProperty, $kind)
    $ui.TxtStatus.Text = $title
    $ui.TxtHint.Text = $hint
}

function Show-Part($part, $show) { $part.Visibility = if ($show) { 'Visible' } else { 'Collapsed' } }

# The game folder: its name, or the box to type or browse for another one.
function Show-Folder($root) {
    if (-not $root) { $ui.EditFolder = $true }
    Show-Part $ui.RowFolder $ui.EditFolder
    Show-Part $ui.BtnEdit ([bool]$root)
    Show-Part $ui.TxtPath ([bool]$root)
    $ui.BtnEdit.Content = if ($ui.EditFolder) { '_Done' } else { 'Change _folder' }
    if ($root) {
        $inst = Get-Instance $root
        $ui.TxtName.Text = $inst.Name
        $ui.TxtPath.Text = $inst.In
        $ui.TxtPath.ToolTip = $root
    } else { $ui.TxtName.Text = 'No GTNH folder chosen' }
}

# The simple view only turns Garden of Grind on or off. The advanced view has every option.
$OTHER_GAME = 'Another folder...'

function Show-View {
    $simple = $ui.Simple = [bool]$ui.RadSimple.IsChecked
    Show-Part $ui.BoxGame $simple
    foreach ($n in 'BoxFolder', 'HeadExtras', 'BoxExtras') { Show-Part $ui[$n] (-not $simple) }
    $ui.HeadFolder.Text = if ($simple) { 'Your game' } else { 'Game folder' }
    $ui.RunWorld.Text = if ($simple) { '' } else { '  For every world in this folder, new chunks only' }
    $ui.TxtGog.Text = if ($simple) { 'An empty world. You start with nothing.' } else { 'Empty skyblock world' }
    $ui.TxtNormal.Text = if ($simple) { 'A normal world with land, trees and ores.' } else { 'Standard world generation. Turns Garden of Grind off.' }
}

# The game list of the simple view. A folder that was picked by hand is added to it.
function Show-Games($root) {
    if ($root -and $ui.Games -notcontains $root) { $ui.Games = @($ui.Games) + $root }
    $names = @($ui.Games | ForEach-Object { Get-GameName $_ })
    $ui.Loading = $true   # not picked by the user
    try {
        $ui.CmbGame.Items.Clear()
        for ($i = 0; $i -lt $names.Count; $i++) {
            $same = @($names | Where-Object { $_ -eq $names[$i] }).Count -gt 1
            [void]$ui.CmbGame.Items.Add($(if ($same) { "$($names[$i]) (in $((Get-Instance $ui.Games[$i]).In))" } else { $names[$i] }))
        }
        [void]$ui.CmbGame.Items.Add($OTHER_GAME)
        $at = -1
        for ($i = 0; $i -lt $ui.Games.Count; $i++) { if ($root -and $ui.Games[$i] -eq $root) { $at = $i } }
        $ui.CmbGame.SelectedIndex = $at
    } finally { $ui.Loading = $false }
    $ui.TxtGame.Text = if ($root) { Split-Path $root -Parent } elseif ($ui.Games.Count -gt 0) { "$(Format-Count $ui.Games.Count 'game') found on this PC" } else { 'No game found by itself' }
    $ui.TxtGame.ToolTip = $ui.TxtGame.Text
}

# Before writing: false if the game is running and the user doesn't want to go on.
function Confirm-Closed($root, $button) {
    if (-not (Test-Running $root)) { return $true }
    $text = if (Test-Server $root) { "The server is still running. It can write its old settings back when it stops.`n`nStop it first, then click $button again." }
            else { "Minecraft is still open. It can write its old settings back when it closes.`n`nClose the game first, then click $button again." }
    if ($ui.Simple) { [void](Show-Box $text 'OK' 'Warning'); return $false }
    return (Show-Box "$text`n`nGo on anyway?" 'YesNo' 'Warning' 'No') -eq 'Yes'
}

function Show-Box($text, $buttons, $icon, $default = 'None') {
    # Let the window finish drawing first, so it isn't out of date behind the message.
    $ui.Win.Dispatcher.Invoke([Action]{ }, [Windows.Threading.DispatcherPriority]::Loaded)
    $ui.Busy = $true
    try { return [Windows.MessageBox]::Show($ui.Win, $text, 'GoG World Patcher', [Windows.MessageBoxButton]$buttons, [Windows.MessageBoxImage]$icon, [Windows.MessageBoxResult]$default) }
    finally { $ui.Busy = $false }
}

# Everything that could not be found, by name: whole files first, then single settings.
function Get-Missing($check) {
    foreach ($f in $check.Files) { if ($f.State -eq 'missing') { "$($f.Rel) (the whole file)" } }
    foreach ($f in $check.Files) {
        foreach ($it in $f.Items) { if ($it.Status -eq 'NOCAT') { "$((Format-Label $it).Substring(5)) - in $($f.Rel)" } }
    }
}

# The list for "Preview" in plain words: what is missing, what changes, what stays.
function Format-Preview($check) {
    $dot = "  $([char]0x2022)  "
    $arrow = [char]0x2192
    $out = @()
    if ($check.Problems.Count -gt 0) {
        $out += 'Not found, will not be changed'
        $out += Get-Missing $check | ForEach-Object { "$dot$_" }
        $out += ''
    }
    if ($check.Todo.Count -gt 0) {
        $out += 'Will change'
        foreach ($f in $check.Todo) {
            if ($f.State -eq 'create') { $out += "$($dot)New file with the chunk limits: $($f.Create)" }
            foreach ($it in $f.Items) {
                if ($it.Status -eq 'CHANGE') { $out += "$dot$(Get-Label $it): $(Format-Value $it.Key $it.Old) $arrow $(Format-Value $it.Key $it.Val)" }
                if ($it.Status -eq 'ADD') { $out += "$dot$(Get-Label $it): $(Format-Value $it.Key $it.Val)" }
            }
        }
        $out += ''
    }
    $same = @($check.Files | ForEach-Object { $_.Items } | Where-Object { $_.Status -eq 'OK' })
    if ($same.Count -gt 0) {
        $out += 'Stays as it is'
        foreach ($it in $same) { $out += "$dot$(Get-Label $it): $(Format-Value $it.Key $it.Val)" }
    }
    return ($out -join "`r`n").TrimEnd()
}

# The same list with the files, setting names and line numbers.
function Format-Details($check) {
    $out = @()
    if ($check.Problems.Count -gt 0) {
        $out += 'Not found, will not be changed:'
        foreach ($p in $check.Problems) { $out += "  - $p" }
        $out += ''
    }
    foreach ($f in $check.Todo) {
        $out += $f.Rel
        if ($f.State -eq 'create') { $out += "  NEW  File with the chunk limits: $($f.Create)" }
        foreach ($it in $f.Items) {
            if ($it.Status -eq 'CHANGE' -or $it.Status -eq 'ADD') { $out += "  $(Format-Label $it)", "       $($it.Key): $($it.Detail)" }
        }
        $out += ''
    }
    foreach ($f in $check.Files) {
        $same = @($f.Items | Where-Object { $_.Status -eq 'OK' })
        if ($same.Count -eq 0) { continue }
        $out += "$($f.Rel), stays as it is"
        foreach ($it in $same) { $out += "  $(Format-Label $it)", "       $($it.Key): $($it.Detail)" }
        $out += ''
    }
    return ($out -join "`r`n").TrimEnd()
}

# The boxes with the chunk limits of each rank: claimed, loaded.
$BOXES = [ordered]@{ player = @('TxtClaim', 'TxtLoad'); vip = @('TxtClaimVip', 'TxtLoadVip'); admin = @('TxtClaimAdmin', 'TxtLoadAdmin') }

# The chunk limits in the boxes. Limits is $null if they are the ones set already ($now).
# If there are none yet, an empty box means GTNH's own limit. For single player the one limit goes to every rank: which one you have depends on cheats.
function Read-Limits($now) {
    $server = [bool]$ui.RadServer.IsChecked
    $ranks = if ($now) { @($now.Ranks.Keys) } else { @($GTNH_LIMITS.Keys) }
    $typed = [ordered]@{}
    $changed = $bad = $false
    foreach ($r in $(if ($server) { $ranks } else { 'player' })) {
        $typed[$r] = @(0, 0)
        foreach ($i in 0, 1) {
            $text = $ui[$BOXES[$r][$i]].Text.Trim()
            if ($text -ne $(if ($now) { $now.Ranks[$r][$i] } else { '' })) { $changed = $true }
            $typed[$r][$i] = if (-not $now -and $text -eq '') { $GTNH_LIMITS[$r][$i] } else { ConvertTo-Chunks $text }
            if ($null -eq $typed[$r][$i]) { $bad = $true }
        }
    }
    $offline = ''
    if ($server) {
        $want = if ($ui.ChkOffline.IsChecked) { 'true' } else { 'false' }
        if ($want -ne $(if ($now) { $now.Offline } else { 'true' })) { $offline = $want; $changed = $true }
    }
    if (-not $changed) { return [pscustomobject]@{ Limits = $null; Offline = ''; Bad = $false } }
    if (-not $server) { foreach ($r in $ranks) { $typed[$r] = $typed['player'] } }
    return [pscustomobject]@{ Limits = $typed; Offline = $offline; Bad = $bad }
}

# Check the chosen folder and options again, and show the result.
# Returns the check, or $null if there is nothing that could be applied.
function Update-Window {
    $ui.Timer.Stop()
    $ui.BtnApply.IsEnabled = $false
    $ui.BtnPreview.IsEnabled = $false

    $folder = $ui.TxtFolder.Text.Trim().Trim('"')
    $root = if ($folder) { try { Resolve-ConfigDir $folder } catch { $null } }
    $ui.Root = $root
    $ui.Running = $false
    Show-View
    $simple = $ui.Simple
    Show-Folder $root
    Show-Games $root
    Show-Part $ui.BtnPreview (-not $simple)
    foreach ($n in 'RowWorlds', 'RowChaos', 'TagGog', 'TagNormal') { Show-Part $ui[$n] $false }
    # If the undo list can't be read right now, clicking the button explains why.
    $canUndo = if ($root) { try { (Read-Runs $root).Count -gt 0 } catch { $true } } else { $false }
    $ui.BtnUndo.IsEnabled = $canUndo
    Show-Part $ui.BtnUndo $canUndo
    if ($simple -and -not $folder) {
        if ($ui.Games.Count -gt 0) { Set-Status 'ready' 'Choose your game' 'Pick it from the list above.' }
        else { Set-Status 'ready' 'Choose your game' "Pick '$OTHER_GAME' in the list above, then the folder of your game. In Prism Launcher, right-click the game and choose Folder to see where it is." }
        return
    }
    if ($simple -and -not $root) {
        Set-Status 'bad' 'This is not a GTNH game folder' 'Pick another one in the list above. In Prism Launcher, right-click the game and choose Folder to see where it is.'
        return
    }
    if (-not $folder) {
        Set-Status 'warn' 'Choose your GTNH folder' 'Click Browse and pick your instance folder (the one with .minecraft in it) or your server folder.'
        return
    }
    if (-not $root) {
        Set-Status 'bad' 'No GTNH configs found in this folder' 'Pick your instance, server, .minecraft or config folder. If this is the right one, start the game once, close it and try again.'
        return
    }

    try {
        $now = Get-Limits $root
        $isServer = Test-Server $root
        # For a newly chosen folder, start with the settings it has now.
        if ($ui.OptionsFor -ne $root) {
            $ui.RadServer.IsChecked = $isServer
            $ui.RadSingle.IsChecked = -not $isServer
            $ui.RadGog.IsChecked = $ui.RadNormal.IsChecked = $false
            $ui.OptionsFor = $root
            $ui.Reload = $true
        }
        if ($ui.Reload) {
            $set = Get-World $root
            if ($set) {   # if it is unknown, the user has to choose
                $ui.RadGog.IsChecked = $set -eq 'gog'
                $ui.RadNormal.IsChecked = $set -eq 'normal'
            }
            $ui.ChkChaos.IsChecked = Test-Chaos $root
            $set = Get-Current $root $RESEARCH_CFG $RESEARCH_CHANGES
            $ui.RadHard.IsChecked = $set -eq 'hard'
            $ui.RadEasy.IsChecked = $set -eq 'easy'
            $set = Get-Current $root $POLLUTION_CFG $POLLUTION_CHANGES
            $ui.ChkPollution.IsChecked = if ($set) { $set -eq 'on' } else { $null }   # a dash: unknown, leave it as it is
            $ui.Loading = $true   # these are not typed by the user
            foreach ($r in $BOXES.Keys) {
                foreach ($i in 0, 1) { $ui[$BOXES[$r][$i]].Text = if ($now -and $now.Ranks.Contains($r)) { $now.Ranks[$r][$i] } else { '' } }
            }
            $ui.Loading = $false
            $ui.ChkOffline.IsChecked = -not $now -or $now.Offline -eq 'true'
            $ui.Reload = $false
        }
        $is = Get-World $root
        # The simple view doesn't show Chaos Islands, so it keeps them as they are.
        $chaos = if ($simple) { Test-Chaos $root } else { [bool]$ui.ChkChaos.IsChecked }
    } catch {
        $ui.Loading = $false
        Set-Status 'bad' "Couldn't read the configs" $_.Exception.GetBaseException().Message
        return
    }
    $research = if ($ui.RadEasy.IsChecked) { 'easy' } elseif ($ui.RadHard.IsChecked) { 'hard' } else { '' }
    $pollution = if ($null -eq $ui.ChkPollution.IsChecked) { '' } elseif ($ui.ChkPollution.IsChecked) { 'on' } else { 'off' }
    $world = if ($ui.RadNormal.IsChecked) { 'normal' } elseif (-not $ui.RadGog.IsChecked) { '' } elseif ($chaos) { 'chaos' } else { 'gog' }
    $ui.World = $world
    if ($simple) { $research = $pollution = '' }   # the same for the extras
    $server = [bool]$ui.RadServer.IsChecked
    Show-Part $ui.RowChaos (-not $simple -and $world -in 'gog', 'chaos')
    Show-Part $ui.TagGog ($simple -and $is -eq 'gog')
    Show-Part $ui.TagNormal ($simple -and $is -eq 'normal')
    foreach ($r in 'Vip', 'Admin') { Show-Part $ui["Row$r"] ($server -and (-not $now -or $now.Ranks.Contains($r.ToLower()))) }
    Show-Part $ui.ChkOffline $server
    $ui.TxtWho.Text = if ($server) { 'Players' } else { 'Everyone' }
    $ui.TxtWorlds.Text = try { Get-WorldWarning $root $world } catch { '' }
    Show-Part $ui.RowWorlds (-not $simple -and $ui.TxtWorlds.Text -ne '')
    $ui.TxtPollution.Text = switch ($pollution) { 'on' { 'On, as in normal GTNH' } 'off' { 'Off' } default { 'Setting not found, stays as it is' } }
    $ui.TxtResearch.Text = switch ($research) { 'easy' { 'Buy it with research points' } 'hard' { 'Solve it at the research table (GTNH default)' } default { 'Choose hard or easy, or leave it as it is' } }
    $mixed = $now -and @($now.Ranks.Keys | ForEach-Object { $now.Ranks[$_] -join ' ' } | Select-Object -Unique).Count -gt 1
    $ui.TxtLimits.Text = if (-not $now) { 'Not set up yet. Boxes left empty get the GTNH default.' }
        elseif ($server -and -not $isServer) { "No server in this folder. A server uses its own limits." }
        elseif ($server) { 'One for each rank on this server' }
        elseif ($mixed) { 'VIPs and admins differ now. New limits count for all.' }
        else { 'One for everyone, also on LAN' }

    if (-not $world) {
        Set-Status 'warn' 'Choose Garden of Grind or normal GTNH' 'The patcher could not find out which one is on now.'
        return
    }
    $typed = if ($simple) { [pscustomobject]@{ Limits = $null; Offline = ''; Bad = $false } } else { Read-Limits $now }
    if ($typed.Bad) {
        Set-Status 'bad' 'Check the chunk limits' "Enter whole numbers from 0 to $MAX_CHUNKS."
        return
    }
    try { $check = Get-Check $root $world $pollution $research $typed.Limits $typed.Offline } catch {
        Set-Status 'bad' "Couldn't read the configs" $_.Exception.GetBaseException().Message
        return
    }
    $ui.BtnPreview.IsEnabled = $true
    # Not called $changes: names ignore case, so that would hide $CHANGES from Get-World.
    $total = 0
    foreach ($t in $check.Todo) { $total += $t.Count }
    $what = "$(Format-Count $total 'change') in $(Format-Count $check.Todo.Count 'file')"
    $ui.Preview = [pscustomobject]@{
        Title = if ($total -gt 0) { $what } else { 'Nothing will be changed' }
        Text  = Format-Preview $check
        Details = Format-Details $check
    }
    $ui.Running = $total -gt 0 -and (Test-Running $root)
    $open = if ($isServer) { 'The server is still running' } else { 'Minecraft is still open' }
    $close = if ($isServer) { 'Stop it first. This message goes away by itself.' } else { 'Close the game first. This message goes away by itself.' }
    if ($simple -and $world -eq 'normal' -and $is -eq 'normal') {
        # Other settings that differ from GTNH's are only shown in the advanced view.
        Set-Status 'ready' 'Garden of Grind is off' 'To turn it on, choose Garden of Grind above, then click Apply.'
        $total = 0
    } elseif ($simple -and $check.Problems.Count -gt 0) {
        Show-Part $ui.BtnPreview $true
        Set-Status 'warn' 'Something is missing' "Start $(if ($isServer) { 'the server once, stop it' } else { 'the game once, close it' }) and open this patcher again. Preview shows what is missing. If this comes back, choose Advanced to go on without it."
    } elseif ($ui.Running) {
        Set-Status 'warn' $open $(if ($simple) { $close } else { "Ready: $what. $close" })
    } elseif ($simple -and $total -gt 0) {
        $title = if ($is -eq 'normal') { 'Ready to turn on Garden of Grind' } elseif ($world -eq 'normal') { 'Ready to turn off Garden of Grind' } else { 'Ready to update Garden of Grind' }
        Set-Status 'ready' $title 'Click Apply. Your old settings are saved, so you can undo this.'
    } elseif ($check.Problems.Count -gt 0) {
        $missing = "$(Format-Count $check.Problems.Count 'item') not found"
        $why = 'Click Preview to see what is missing. Starting the game once and closing it often fixes this.'
        if ($total -gt 0) { Set-Status 'warn' "$what ready, but $missing" "$why Apply asks you first, then changes only what was found." }
        else { Set-Status 'warn' "Nothing to change, but $missing" $why }
    } elseif ($total -gt 0) {
        # One line each, so the buttons below stay where they are.
        $hint = if ($isServer) { 'Stop the server first. ' } else { 'Close Minecraft first. ' }
        $hint += if ($world -eq 'chaos') { 'Parts of the End you already visited stay empty.' }
            elseif ($world -eq 'normal' -and $is -eq 'gog') { 'Chunks that already exist stay as they are.' }
            else { 'Every changed file is backed up.' }
        Set-Status 'ready' "Ready: $what" $hint
    } elseif ($world -eq 'normal') {
        Set-Status 'ready' 'Garden of Grind is off' 'To turn it on, choose Garden of Grind above, then click Apply.'
    } else {
        Set-Status 'good' 'Garden of Grind is on' 'Nothing to change. After every GTNH update, run this again before you play.'
    }
    # The simple view waits until the game is closed and nothing is missing. The advanced view asks when you click Apply.
    $ui.BtnApply.IsEnabled = $total -gt 0 -and -not ($simple -and ($ui.Running -or $check.Problems.Count -gt 0))
    return $check
}

function New-PreviewWindow($preview) {
    $win = New-Window $PREVIEW_XAML
    $list = $win.FindName('TxtList')
    $win.FindName('TxtTitle').Text = $preview.Title
    $list.Text = $preview.Text
    $win.FindName('ChkDetails').Add_Click({
        $list.Text = if ($this.IsChecked) { $preview.Details } else { $preview.Text }
        $list.FontFamily = if ($this.IsChecked) { 'Consolas' } else { 'Segoe UI' }
        $list.FontSize = if ($this.IsChecked) { 12 } else { 14 }
    }.GetNewClosure())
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
    if (-not (Confirm-Closed $ui.Root 'Apply')) { return }
    $was = Get-World $ui.Root
    $risk = Get-WorldRisk $ui.Root $ui.World
    if ($risk) {
        $onOff = if ($ui.World -eq 'normal') { 'off' } else { 'on' }
        if ((Show-Box "$risk`n`nTurn $onOff Garden of Grind here?" 'YesNo' 'Warning' 'No') -ne 'Yes') {
            Set-Status 'warn' 'Stopped: nothing was changed' 'Your worlds stay as they were.'
            return
        }
    }
    if ($check.Problems.Count -gt 0) {
        $missing = @(Get-Missing $check)
        $q = "Could not be found:`n`n" + (($missing | Select-Object -First 12 | ForEach-Object { "  - $_" }) -join "`n")
        if ($missing.Count -gt 12) { $q += "`n  ... and $($missing.Count - 12) more, see Preview" }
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
    $ui.Reload = $true
    $after = Update-Window
    if ($after -and $after.Todo.Count -eq 0) {
        $is = Get-World $ui.Root
        $title = if ($is -eq $was) { "Done: $(Format-Count $done 'file') changed" } elseif ($is -eq 'gog') { 'Done: Garden of Grind is on' } else { 'Done: Garden of Grind is off' }
        $hint = @(Get-NextSteps $ui.Root $was $ui.World) -join "`n"
        if ($after.Problems.Count -eq 0) { Set-Status 'good' $title $hint }
        else { Set-Status 'warn' "$title, $(Format-Count $after.Problems.Count 'item') not found and skipped" $hint }
    }
    Show-UndoError $run
}

function Invoke-UndoClick {
    if (-not $ui.Root -or -not (Confirm-Closed $ui.Root 'Undo last run')) { return }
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
    # Putting hodgepodge.cfg back can switch Garden of Grind too.
    $old = $undo.Files | Where-Object { $_.Entry.RelKey -eq 'hodgepodge.cfg' -and $_.Backup -and -not $_.Lost } | Select-Object -First 1
    $world = if ($old) { Get-FileWorld $old.Backup } else { '' }
    $risk = if ($world) { Get-WorldRisk $undo.Root $world } else { '' }
    $icon, $default = 'Question', 'None'
    if ($risk) {
        $onOff = if ($world -eq 'normal') { 'off' } else { 'on' }
        $q += "`n`nThis turns Garden of Grind $onOff. $risk`n`nUndo the run anyway?"
        $icon, $default = 'Warning', 'No'
    }
    if ((Show-Box $q 'YesNo' $icon $default) -ne 'Yes') { return }
    try { $lost = Invoke-Undo $undo } catch {
        $msg = "Could not put back every file:`n$($_.Exception.GetBaseException().Message)`n`nClose Minecraft and any program using the file, then click Undo last run again."
        $ui.Reload = $true
        [void](Update-Window)
        [void](Show-Box $msg 'OK' 'Error')
        return
    }
    $ui.Reload = $true   # show the settings that were put back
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
    $dlg.Description = 'Pick your GTNH instance folder (the one with .minecraft in it) or your server folder.'
    $dlg.ShowNewFolderButton = $false
    $now = $ui.TxtFolder.Text.Trim().Trim('"')
    if ($now -and (Test-Path -LiteralPath $now -PathType Container)) { $dlg.SelectedPath = $now }
    if ($dlg.ShowDialog() -eq 'OK') {
        $ui.TxtFolder.Text = $dlg.SelectedPath
        $ui.EditFolder = $false
        [void](Update-Window)
    }
}

function Invoke-EditClick {
    $ui.EditFolder = -not $ui.EditFolder
    [void](Update-Window)
    if ($ui.EditFolder) { [void]$ui.TxtFolder.Focus(); $ui.TxtFolder.SelectAll() }
}

# A game was picked in the list of the simple view.
function Invoke-GameChange {
    if ($ui.Loading -or $ui.CmbGame.SelectedIndex -lt 0) { return }
    if ($ui.CmbGame.SelectedItem -eq $OTHER_GAME) { Invoke-BrowseClick }
    else { $ui.TxtFolder.Text = $ui.Games[$ui.CmbGame.SelectedIndex]; $ui.EditFolder = $false }
    [void](Update-Window)   # also after Cancel: shows the game that was chosen before
}

# Remember the chosen view for the next time. If that fails, the simple view opens again.
$VIEW_FILE = if ($env:APPDATA) { Join-Path $env:APPDATA 'GoG World Patcher\view.txt' } else { '' }
function Invoke-ViewClick {
    [void](Update-Window)
    if (-not $VIEW_FILE) { return }
    try {
        [void](New-Item -ItemType Directory -Force -Path (Split-Path $VIEW_FILE -Parent))
        [System.IO.File]::WriteAllText($VIEW_FILE, $(if ($ui.Simple) { 'simple' } else { 'advanced' }))
    } catch { }
}

# Run a click handler. An error is shown in a message instead of closing the window.
function Invoke-Safely($action) {
    try { [void](& $action) } catch { [void](Show-Box "Unexpected error:`n$($_.Exception.GetBaseException().Message)" 'OK' 'Error') }
}

function New-PatcherWindow {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    $win = New-Window $XAML
    $win.MaxHeight = [Windows.SystemParameters]::WorkArea.Height   # on a small screen the options scroll
    $u = @{ Win = $win; Root = $null; World = ''; Simple = $true; Games = @(Find-Games); Running = $false; Busy = $false; WatchTimer = [Windows.Threading.DispatcherTimer]::new(); OptionsFor = $null; Reload = $false; Preview = $null; EditFolder = $false; Loading = $false; Timer = [Windows.Threading.DispatcherTimer]::new() }
    foreach ($n in 'RadSimple', 'RadAdvanced', 'HeadFolder', 'BoxGame', 'CmbGame', 'TxtGame', 'BoxFolder', 'RunWorld', 'TagGog', 'TxtGog', 'TagNormal', 'TxtNormal',
                   'HeadExtras', 'BoxExtras', 'BtnEdit', 'TxtName', 'TxtPath', 'RowFolder', 'BtnFolder', 'TxtFolder', 'RadGog', 'RadNormal', 'RowChaos', 'ChkChaos',
                   'ChkPollution', 'TxtPollution', 'RadHard', 'RadEasy', 'TxtResearch', 'RowWorlds', 'TxtWorlds',
                   'RadSingle', 'RadServer', 'TxtLimits', 'TxtWho', 'TxtClaim', 'TxtLoad', 'RowVip', 'TxtClaimVip', 'TxtLoadVip',
                   'RowAdmin', 'TxtClaimAdmin', 'TxtLoadAdmin', 'ChkOffline',
                   'IcoStatus', 'TxtStatus', 'TxtHint', 'BtnUndo', 'BtnPreview', 'BtnApply') { $u[$n] = $win.FindName($n) }
    $start = if ($env:GOG_ARG) { $env:GOG_ARG } else { Find-ConfigDir }
    if (-not $start -and $u.Games.Count -eq 1) { $start = $u.Games[0] }
    $u.TxtFolder.Text = "$start"
    $view = try { [System.IO.File]::ReadAllText($VIEW_FILE).Trim() } catch { '' }
    if ($view -eq 'advanced') { $u.RadAdvanced.IsChecked = $true }

    # Typing waits a moment before checking; everything else checks right away.
    $u.Timer.Interval = [TimeSpan]::FromMilliseconds(400)
    $u.Timer.Add_Tick({ Invoke-Safely { Update-Window } })
    # While the message about a running game is shown, look every 2 seconds if it was closed.
    $u.WatchTimer.Interval = [TimeSpan]::FromSeconds(2)
    $u.WatchTimer.Add_Tick({ Invoke-Safely { if ($ui.Running -and -not $ui.Busy -and -not (Test-Running $ui.Root)) { Update-Window } } })
    $u.WatchTimer.Start()
    foreach ($n in @('TxtFolder') + @($BOXES.Values | ForEach-Object { $_ })) {
        $u[$n].Add_TextChanged({ if ($ui.Loading) { return }; $ui.BtnApply.IsEnabled = $ui.BtnPreview.IsEnabled = $ui.BtnUndo.IsEnabled = $false; $ui.Timer.Stop(); $ui.Timer.Start() })
    }
    foreach ($n in 'ChkPollution', 'ChkChaos', 'RadGog', 'RadNormal', 'RadHard', 'RadEasy', 'RadSingle', 'RadServer', 'ChkOffline') { $u[$n].Add_Click({ Invoke-Safely { Update-Window } }) }
    # A longer message makes the window taller: move it up if it no longer fits.
    $win.Add_SizeChanged({
        $area = [Windows.SystemParameters]::WorkArea
        if ($ui.Win.Top + $ui.Win.ActualHeight -gt $area.Bottom) {
            $ui.Win.Top = [Math]::Max($area.Top, $area.Bottom - $ui.Win.ActualHeight)
        }
    })
    foreach ($n in 'RadSimple', 'RadAdvanced') { $u[$n].Add_Click({ Invoke-Safely { Invoke-ViewClick } }) }
    $u.CmbGame.Add_SelectionChanged({ Invoke-Safely { Invoke-GameChange } })
    $u.BtnEdit.Add_Click({ Invoke-Safely { Invoke-EditClick } })
    $u.BtnFolder.Add_Click({ Invoke-Safely { Invoke-BrowseClick } })
    $u.BtnPreview.Add_Click({ Invoke-Safely { Invoke-PreviewClick } })
    $u.BtnApply.Add_Click({ Invoke-Safely { Invoke-ApplyClick } })
    $u.BtnUndo.Add_Click({ Invoke-Safely { Invoke-UndoClick } })
    return $u
}

if (-not $env:GOG_TEXT) {
    $Host.UI.RawUI.WindowTitle = 'GoG World Patcher (closes by itself)'
    Write-Host 'This belongs to the GoG World Patcher window. It closes by itself when you are done.'
    $ui = $null
    try {
        $ui = New-PatcherWindow
        [void](Update-Window)
    } catch {
        Start-TextVersion "The window could not be opened ($($_.Exception.GetBaseException().Message)). Using the text version instead."
        exit 1
    }
    # Windows also minimizes the first window of a program that was started minimized: bring it back.
    [void]$ui.Win.Dispatcher.BeginInvoke([Action]{ $ui.Win.WindowState = 'Normal'; [void]$ui.Win.Activate() }, [Windows.Threading.DispatcherPriority]::ApplicationIdle)
    [void]$ui.Win.ShowDialog()
    exit 0
}

# =========================== text version =========================
if ($env:GOG_NOTE) { Write-Host "$env:GOG_NOTE`n" -ForegroundColor Yellow }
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
if (Test-Running $root) { Write-Host "It looks like it is running right now. Close it before you go on.`n" -ForegroundColor Red }

$was = Get-World $root
if ($was) { Write-Host "Right now, Garden of Grind is $(if ($was -eq 'gog') { 'ON' } else { 'OFF' }) in this folder.`n" }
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
$risk = Get-WorldRisk $root $world
if ($risk) {
    Write-Host "`n$risk`n" -ForegroundColor Yellow
    $onOff = if ($world -eq 'normal') { 'off' } else { 'on' }
    if ((Ask "Turn $onOff Garden of Grind here? [y/n]" @('y', 'n')) -ne 'y') {
        Write-Host 'Stopped. Nothing was changed.'
        Pause-End
        exit 1
    }
} else {
    $warning = Get-WorldWarning $root $world
    if ($warning) { Write-Host "  NOTE: $warning" -ForegroundColor Yellow }
}
$pollution = @{ y = 'off'; n = '' }[(Ask 'Turn OFF GregTech pollution? [y/n]' @('y', 'n'))]
Write-Host 'Thaumcraft research: h = hard (GTNH default), e = easy (buy it with research points), k = keep as it is'
$research = @{ h = 'hard'; e = 'easy'; k = '' }[(Ask 'Thaumcraft research? [h/e/k]' @('h', 'e', 'k'))]
$su = (Ask 'Also set up ServerUtilities chunk claiming and chunk loading? [y/n]' @('y', 'n')) -eq 'y'
$limits = $null
$offline = ''
if ($su) {
    $now = Get-Limits $root
    $limits = [ordered]@{}
    foreach ($r in $(if ($now) { @($now.Ranks.Keys) } else { @($GTNH_LIMITS.Keys) })) { $limits[$r] = $GTNH_LIMITS[$r] }
    if ((Ask '  Limits for: s = single player or LAN (one for everyone), v = a server (one for each rank) [s/v]' @('s', 'v')) -eq 'v') {
        foreach ($r in @($limits.Keys)) {
            $start = foreach ($i in 0, 1) { $n = if ($now) { ConvertTo-Chunks $now.Ranks[$r][$i] }; if ($null -ne $n) { $n } else { $GTNH_LIMITS[$r][$i] } }
            $claim = Ask-Number "  Rank $($r): how many chunks can each one CLAIM?" $start[0]
            $load = Ask-Number "  Rank $($r): how many chunks can each one CHUNK LOAD?" $start[1]
            $limits[$r] = @($claim, $load)
        }
        $offline = @{ y = 'true'; n = 'false' }[(Ask '  Keep chunks loaded while players are offline? [y/n]' @('y', 'n'))]
    } else {
        $claim = Ask-Number '  How many chunks can each player CLAIM?' $DEFAULT_CHUNKS
        $load  = Ask-Number '  How many chunks can each player CHUNK LOAD?' $DEFAULT_CHUNKS
        foreach ($r in @($limits.Keys)) { $limits[$r] = @($claim, $load) }
    }
}
Write-Host ''

# 1) Check everything first. Nothing is changed in this step.
Write-Host "=== Checking files (nothing is changed yet) ===`n"
$check = Get-Check $root $world $pollution $research $limits $offline
foreach ($f in $check.Files) {
    if ($f.State -eq 'missing') {
        Write-Host "[MISSING FILE] $($f.Rel)" -ForegroundColor Red
        Write-Host "  !!      file not found - launch the instance once to generate it" -ForegroundColor Red
    } elseif ($f.State -eq 'create') {
        Write-Host "[MISSING FILE] $($f.Rel)" -ForegroundColor Yellow
        Write-Host "  CREATE  will be created with these chunk limits: $($f.Create)" -ForegroundColor Cyan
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
if ($problems.Count -gt 0) { Show-Problems $problems }
elseif ($skipped -eq 0) { Write-Host 'All settings found and set. No problems.' -ForegroundColor Green }
if ($done -gt 0) {
    Write-Host "`nWhat to do now:"
    foreach ($step in @(Get-NextSteps $root $was $world)) { Write-Host "  - $step" }
}
Pause-End
if ($problems.Count -gt 0) { exit 1 }
exit 0
