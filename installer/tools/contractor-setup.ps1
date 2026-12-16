# Contractor for VODKA: install, uninstall, bring progress over from LarpCity, overlay on / off.
# Run through the .cmd files beside the "tools" folder, or directly:
#   powershell -ExecutionPolicy Bypass -File contractor-setup.ps1 -Action Install [-Vodka <folder>]
# Everything goes into (or comes out of) the folder vodka.exe is in. Nothing else is touched:
# not the game, not VODKA's own files, not your saves.
param(
    [ValidateSet('Install', 'Uninstall', 'Import', 'OverlayOn', 'OverlayOff', 'Where')]
    [string]$Action = 'Install',
    [string]$Vodka = '',     # the folder vodka.exe is in (or vodka.exe itself); found if left empty
    [string]$From = '',      # Import: LarpCity's "bin" folder; found if left empty
    [switch]$Purge,          # Uninstall: also remove your progress and the Buckme ledger
    [switch]$Quiet           # never open a window to ask for the folder
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$pack = Split-Path -Parent $here
$files = Join-Path $pack 'files'
$manifestName = 'contractor-install.json'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Say([string]$text) { Write-Host $text }
function Fail([string]$text) { Write-Host ''; Write-Host "STOPPED: $text" -ForegroundColor Red; exit 1 }
function Hash([string]$path) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }

# The folder vodka.exe is in: the one given, else where the launchers put it, else asked for.
function Find-Vodka {
    $tries = New-Object System.Collections.Generic.List[string]
    if ($Vodka) {
        $given = $Vodka.Trim('"')
        if (Test-Path -LiteralPath $given -PathType Leaf) { $given = Split-Path -Parent $given }
        $tries.Add($given)
        $tries.Add((Join-Path $given 'target\release'))
    } else {
        $running = Get-Process vodka -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($running -and $running.Path) { $tries.Add((Split-Path -Parent $running.Path)) }
        $launcher = Join-Path $env:LOCALAPPDATA 'AmericasLauncher'
        $config = Join-Path $launcher 'config.json'
        if (Test-Path -LiteralPath $config) {
            try {
                $c = Get-Content -LiteralPath $config -Raw | ConvertFrom-Json
                foreach ($root in @($c.VodkaRoot, $c.CustomRunnersDir)) {
                    if ($root) { $tries.Add($root); $tries.Add((Join-Path $root 'target\release')); $tries.Add((Join-Path $root 'vodka\target\release')) }
                }
            } catch { }
        }
        $tries.Add((Join-Path $launcher 'sources\vodka\target\release'))
        foreach ($key in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*') {
            Get-ItemProperty $key -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'VODKA' -and $_.InstallLocation } |
                ForEach-Object { $tries.Add($_.InstallLocation.Trim('"')) }
        }
        foreach ($d in 'Programs\VODKA', 'VODKA', 'Programs\vodka-win64') { $tries.Add((Join-Path $env:LOCALAPPDATA $d)) }
        $tries.Add($pack)
        $tries.Add((Split-Path -Parent $pack))
    }
    foreach ($t in $tries) {
        if ($t -and (Test-Path -LiteralPath (Join-Path $t 'vodka.exe') -PathType Leaf)) { return (Resolve-Path -LiteralPath $t).Path }
    }
    if ($Vodka) { Fail "there is no vodka.exe in `"$Vodka`"." }
    if (-not $Quiet) {
        Say 'VODKA was not found in the usual places. Pick the folder vodka.exe is in.'
        Add-Type -AssemblyName System.Windows.Forms
        $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
        $dialog.Description = 'The folder vodka.exe is in'
        if ($dialog.ShowDialog() -eq 'OK' -and (Test-Path -LiteralPath (Join-Path $dialog.SelectedPath 'vodka.exe'))) { return $dialog.SelectedPath }
    }
    Fail 'VODKA was not found. Drag the folder vodka.exe is in onto Install.cmd, or pass -Vodka <folder>.'
}

function Stop-IfRunning([string]$target) {
    $mine = Get-Process vodka -ErrorAction SilentlyContinue | Where-Object { -not $_.Path -or (Split-Path -Parent $_.Path) -eq $target }
    if ($mine) { Fail 'the game is running on VODKA. Close it first, then run this again.' }
}

# The files of this pack that are VISE itself (the rest is the Contractor).
function Is-Vise([string]$rel) {
    if ($rel -match '^(xinput1_4\.dll|vise_core\.dll|vise\.ini)$') { return $true }
    if ($rel -match '^(profiles|licenses)\\') { return $true }
    if ($rel -eq 'plugins\vise-luau.asi') { return $true }
    return ($rel -match '^scripts\\lib\\' -and $rel -notmatch '\\contractor_')
}

function Read-Manifest([string]$target) {
    $path = Join-Path $target $manifestName
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try { return (Get-Content -LiteralPath $path -Raw | ConvertFrom-Json) } catch { return $null }
}

function Install([string]$target) {
    Stop-IfRunning $target
    $all = Get-ChildItem -LiteralPath $files -Recurse -File | ForEach-Object { $_.FullName.Substring($files.Length + 1) }
    if (-not $all -or -not ($all -contains 'scripts\contractor.luau')) { Fail "the `"files`" folder beside `"tools`" is missing or incomplete." }
    $old = Read-Manifest $target
    $ours = @{}
    if ($old) { foreach ($e in $old.files) { $ours[$e.path] = $e.sha256 } }

    # Something else already loaded through xinput1_4.dll?
    $proxy = Join-Path $target 'xinput1_4.dll'
    $core = Join-Path $target 'vise_core.dll'
    $otherVise = $false
    if (Test-Path -LiteralPath $proxy) {
        $same = (Hash $proxy) -eq (Hash (Join-Path $files 'xinput1_4.dll'))
        if (-not $same -and -not (Test-Path -LiteralPath $core)) {
            Fail ("there is already an xinput1_4.dll beside vodka.exe that is not VISE's (another mod loads through it).`n" +
                '         VISE loads the same way, and only one of them can. Nothing was changed.')
        }
        if (-not $same) { $otherVise = $true }
    }
    if ((Test-Path -LiteralPath $core) -and (Hash $core) -ne (Hash (Join-Path $files 'vise_core.dll'))) { $otherVise = $true }
    if ($otherVise) { Say 'Another version of VISE is already beside vodka.exe: it is kept, and only what it lacks is added.' }

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $written = New-Object System.Collections.Generic.List[object]
    $kept = New-Object System.Collections.Generic.List[string]
    $saved = New-Object System.Collections.Generic.List[string]
    foreach ($rel in $all) {
        $src = Join-Path $files $rel
        $dst = Join-Path $target $rel
        $new = Hash $src
        if (Test-Path -LiteralPath $dst) {
            $have = Hash $dst
            if ($have -eq $new) { if ($ours.ContainsKey($rel) -or -not (Is-Vise $rel)) { $written.Add(@{ path = $rel; sha256 = $new }) }; continue }
            # Yours, or another mod's: VISE's settings, another VISE.
            $mineBefore = $ours.ContainsKey($rel) -and $ours[$rel] -eq $have
            if ($rel -eq 'vise.ini' -or ((Is-Vise $rel) -and -not $mineBefore)) {
                $kept.Add($rel)
                if ($ours.ContainsKey($rel)) { $written.Add(@{ path = $rel; sha256 = $ours[$rel] }) }
                continue
            }
            if (-not $mineBefore) {
                # A Contractor file you changed (its CONFIG, most likely): kept beside it.
                $bak = Join-Path $target ("contractor-backup\$stamp\" + $rel)
                New-Item -ItemType Directory -Force (Split-Path -Parent $bak) | Out-Null
                Copy-Item -LiteralPath $dst -Destination $bak -Force
                $saved.Add($rel)
            }
        }
        New-Item -ItemType Directory -Force (Split-Path -Parent $dst) | Out-Null
        Copy-Item -LiteralPath $src -Destination $dst -Force
        $written.Add(@{ path = $rel; sha256 = $new })
    }
    # The helper plugin. Earlier Contractors put it in as plugins\drug-inv.asi, which is the Drug Dealer mod's own
    # file name; now it is plugins\contractor-helper.bin and that file is never written or removed again. One left
    # by an earlier Contractor is taken away only if it is still the file we wrote and that mod is not installed.
    $legacy = 'plugins\drug-inv.asi'
    $legacyPath = Join-Path $target $legacy
    $legacyNote = ''
    if (Test-Path -LiteralPath $legacyPath) {
        $drugMod = Test-Path -LiteralPath (Join-Path $target 'scripts\drug_dealer.luau')
        if ($ours.ContainsKey($legacy) -and -not $drugMod -and (Hash $legacyPath) -eq $ours[$legacy]) {
            Remove-Item -LiteralPath $legacyPath -Force
            $legacyNote = '  Removed plugins\drug-inv.asi, which an earlier Contractor put there: the helper is now plugins\contractor-helper.bin.'
        } else {
            $legacyNote = '  The Drug Dealer mod''s plugins\drug-inv.asi is there and is not touched: the Contractor uses it while it is (contractor-pay.log says).'
        }
    }
    $manifest = @{ mod = 'Contractor for VODKA'; installed = (Get-Date -Format 's'); files = $written }
    [IO.File]::WriteAllText((Join-Path $target $manifestName), ($manifest | ConvertTo-Json -Depth 4), $utf8)

    Say ''
    Say "Installed into $target"
    Say ("  {0} files are in place." -f $written.Count)
    if ($kept.Count) { Say ('  Kept as they were (yours or another mod''s): ' + ($kept -join ', ')) }
    if ($saved.Count) { Say ("  Your changed copies were saved in contractor-backup\$stamp : " + ($saved -join ', ')) }
    if ($legacyNote) { Say $legacyNote }
    Say ''
    Say 'Start the game as you always do. In the game: phone out (Up arrow / D-pad up), then RB (Q).'
    Say 'If the app does not show, read vise.log beside vodka.exe (lines starting "contractor:").'
}

function Uninstall([string]$target) {
    Stop-IfRunning $target
    $m = Read-Manifest $target
    if (-not $m) { Fail "no $manifestName beside vodka.exe: this install was not made by Install.cmd, so nothing is removed." }
    $rels = @($m.files | ForEach-Object { $_.path })
    $sum = @{}
    foreach ($e in $m.files) { $sum[$e.path] = $e.sha256 }
    # Other scripts or plugins that need VISE? Then VISE stays.
    $others = @()
    foreach ($dir in 'scripts', 'plugins') {
        $d = Join-Path $target $dir
        if (Test-Path -LiteralPath $d) {
            $others += Get-ChildItem -LiteralPath $d -File | Where-Object { $_.Extension -in '.luau', '.asi' } |
                ForEach-Object { "$dir\$($_.Name)" } | Where-Object { $rels -notcontains $_ }
        }
    }
    $removed = 0
    $left = New-Object System.Collections.Generic.List[string]
    foreach ($rel in $rels) {
        $dst = Join-Path $target $rel
        if (-not (Test-Path -LiteralPath $dst)) { continue }
        $vise = Is-Vise $rel
        if ($vise -and $others.Count) { $left.Add($rel); continue }
        if ($vise -and $rel -ne 'vise.ini' -and (Hash $dst) -ne $sum[$rel]) { $left.Add($rel); continue }
        Remove-Item -LiteralPath $dst -Force
        $removed++
    }
    # What the mod wrote while it ran.
    $runtime = @('contractor-pay.log', 'contractor-pay.native')
    if (-not $others.Count) { $runtime += 'vise.log' }
    if ($Purge) { $runtime += @('contractor-pay.ledger', 'scripts\.data\contractor.json') }
    foreach ($rel in $runtime) {
        $dst = Join-Path $target $rel
        if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force; $removed++ }
    }
    Remove-Item -LiteralPath (Join-Path $target $manifestName) -Force
    foreach ($dir in 'scripts\lib\disguise', 'scripts\lib', 'scripts\.data', 'scripts', 'plugins', 'profiles', 'licenses') {
        $d = Join-Path $target $dir
        if ((Test-Path -LiteralPath $d) -and -not (Get-ChildItem -LiteralPath $d -Force)) { Remove-Item -LiteralPath $d -Force }
    }
    Say ''
    Say "Removed $removed files from $target"
    if ($others.Count) { Say ('  VISE stays, because these still need it: ' + ($others -join ', ')) }
    elseif ($left.Count) { Say ('  Left in place (changed since the install): ' + ($left -join ', ')) }
    if (-not $Purge) {
        $keep = @('scripts\.data\contractor.json', 'contractor-pay.ledger') | Where-Object { Test-Path -LiteralPath (Join-Path $target $_) }
        if ($keep) { Say ('  Your progress is kept for a later install: ' + ($keep -join ', ') + '  (Uninstall.cmd purge removes it too)') }
    }
}

# Brings the Contractor's progress and its Buckme ledger over from a LarpCity install.
function Import([string]$target) {
    Stop-IfRunning $target
    if (-not (Test-Path -LiteralPath (Join-Path $target 'scripts\contractor.luau'))) { Fail 'the Contractor is not installed on VODKA yet. Run Install.cmd first.' }
    $src = $From
    if (-not $src) { $src = Join-Path $env:LOCALAPPDATA 'CNF-Larp-Community\bin' }
    $src = $src.Trim('"')
    $pairs = @(
        @{ from = 'scripts\.data\contractor.json'; what = 'your files, hits and earnings' },
        @{ from = 'contractor-pay.ledger'; what = 'what the Contractor has paid into Buckme' }
    )
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $done = 0
    foreach ($p in $pairs) {
        $a = Join-Path $src $p.from
        $b = Join-Path $target $p.from
        if (-not (Test-Path -LiteralPath $a)) { Say "  Not found in LarpCity: $($p.from)"; continue }
        if (Test-Path -LiteralPath $b) {
            if ((Hash $a) -eq (Hash $b)) { Say "  Already the same: $($p.from)"; continue }
            Copy-Item -LiteralPath $b -Destination "$b.before-import-$stamp" -Force
        }
        New-Item -ItemType Directory -Force (Split-Path -Parent $b) | Out-Null
        Copy-Item -LiteralPath $a -Destination $b -Force
        Say "  Brought over: $($p.from)  ($($p.what))"
        $done++
    }
    Say ''
    if ($done) {
        Say "Done, from $src"
        Say 'The ledger is paid into Buckme again the first time the game starts with Buckme at the amount'
        Say 'the ledger''s first number names (15000: what the game resets Buckme to at each start).'
    } else { Say "Nothing was brought over from $src" }
}

function Set-Overlay([string]$target, [bool]$on) {
    Stop-IfRunning $target
    $ini = Join-Path $target 'vise.ini'
    if (-not (Test-Path -LiteralPath $ini)) { Fail 'there is no vise.ini beside vodka.exe. Run Install.cmd first.' }
    $value = if ($on) { 'true' } else { 'false' }
    $lines = [IO.File]::ReadAllLines($ini)
    $found = $false
    $lines = $lines | ForEach-Object { if ($_ -match '^\s*enable_overlay\s*=') { $found = $true; "enable_overlay = $value" } else { $_ } }
    if (-not $found) { $lines = @($lines) + "enable_overlay = $value" }
    [IO.File]::WriteAllText($ini, (($lines -join "`n") + "`n"), $utf8)
    Say "VISE's overlay is now $(if ($on) { 'ON' } else { 'OFF' }) in $ini"
    if ($on) {
        Say 'The Contractor''s small tracker shows on screen while a contract runs. If the game then does not'
        Say 'start, or its picture breaks, run Tracker-Overlay-Off.cmd.'
    }
}

$target = Find-Vodka
Say "VODKA: $target"
switch ($Action) {
    'Install' { Install $target }
    'Uninstall' { Uninstall $target }
    'Import' { Import $target }
    'OverlayOn' { Set-Overlay $target $true }
    'OverlayOff' { Set-Overlay $target $false }
    'Where' { }
}
