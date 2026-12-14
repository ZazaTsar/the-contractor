# Builds contractor.luau (tab-indented) and lib\contractor_font.luau (with the Drug Dealer
# mod's letters spliced in) from the templates beside this script, into .\out.
# -Reference: the Drug Dealer mod's drug_menu.luau (in that mod's bin\scripts), for the letters.
param([Parameter(Mandatory = $true)][string]$Reference)
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$utf8 = New-Object System.Text.UTF8Encoding($false)
$out = Join-Path $here 'out'
New-Item -ItemType Directory -Force (Join-Path $out 'lib') | Out-Null

$fontLines = ([IO.File]::ReadAllLines($Reference, $utf8))[90..101]
if ($fontLines[0] -notmatch '^local FONT = "\\z$' -or $fontLines[11].Trim() -ne '"') { throw 'the reference file no longer has its font on lines 91 to 102' }
$mark = 'local FONT = "@@FONT@@"'

$font = [IO.File]::ReadAllText((Join-Path $here 'contractor_font.template.luau'), $utf8)
if ($font.IndexOf($mark) -lt 0) { throw 'font placeholder missing' }
$font = $font.Replace($mark, ($fontLines -join "`n"))
[IO.File]::WriteAllText((Join-Path $out 'lib\contractor_font.luau'), $font, $utf8)

# Comment-only lines after the file's opening block are left out of the installed script (VISE
# allows 65,536 bytes); the template keeps them.
$started = $false; $inConfig = $false
$lines = [IO.File]::ReadAllLines((Join-Path $here 'contractor.template.luau'), $utf8) | Where-Object {
    if ($_ -notmatch '^\s*(--|$)') { $script:started = $true; return $true }
    -not $script:started
} | ForEach-Object {
    $m = [regex]::Match($_, '^( {4})+')
    $line = if ($m.Success) { ("`t" * ($m.Length / 4)) + $_.Substring($m.Length) } else { $_ }
    # An end-of-line comment goes too, outside CONFIG, where the line has no string with "--".
    if ($_ -match '^local CONFIG = \{') { $script:inConfig = $true } elseif ($script:inConfig -and $_ -match '^\}') { $script:inConfig = $false }
    $i = $line.IndexOf('--')
    if (-not $script:inConfig -and $i -gt 0 -and $line.Substring(0, $i) -notmatch '["''\[]') { $line = $line.Substring(0, $i) }
    $line.TrimEnd()
}
$main = ($lines -join "`n") + "`n"
if ($main.IndexOf('@@') -ge 0) { throw 'a placeholder is left in the main script' }
[IO.File]::WriteAllText((Join-Path $out 'contractor.luau'), $main, $utf8)

"contractor.luau: $($utf8.GetByteCount($main)) bytes of 65536, $($lines.Count) lines"
"lib\contractor_font.luau: $($utf8.GetByteCount($font)) bytes"
