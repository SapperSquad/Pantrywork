# boot-neo1211.ps1 - boot the NeoForge 1.21.1 release-jar harness and run its suites.
#
#   powershell -ExecutionPolicy Bypass -File tools\boot-neo1211.ps1 -Scenario solo
#   powershell -ExecutionPolicy Bypass -File tools\boot-neo1211.ps1 -Scenario S7
#   powershell -ExecutionPolicy Bypass -File tools\boot-neo1211.ps1 -Scenario S7 -KeepRunning
#
# This harness was hand-booted through 0.10.0 and the gate matrix is THIRTEEN boots of it, each
# needing its mods/ folder rebuilt from a different jar list. Every step below is one that has
# actually gone wrong:
#   - the mods/ list came from a comment header, and went thirteen jar versions stale without
#     anything noticing. It now comes from tools/gate-scenarios.json, via the same stager
#     CheckGateScenarios.py uses, so there is exactly one copy of it.
#   - `powershell -File tools\rcon.ps1` dies with "running scripts is disabled on this system";
#     it needs -ExecutionPolicy Bypass, which is easy to drop when typing one of thirteen boots.
#   - the argfile must be win_args.txt. unix_args.txt uses ':' as its classpath separator and
#     dies with InvalidPathException: Illegal char <:>.
#   - NeoForge 1.21.1 is javafml 4 and wants JDK 21, not the machine default 26.
#   - a stale latest.log false-positives the "RCON running" wait, so logs are cleared first.
#   - a world left over from the previous scenario can hold an item from a mod that is no longer
#     installed, which logs a spurious "Tried to load invalid item" and dirties the scan.
#
# Always boots a FRESH world with the logs cleared, per the house rule for every release boot.
param(
  [Parameter(Mandatory)][string]$Scenario,
  [string]$Version,
  [string]$Jdk = 'C:\Program Files\Java\jdk-21.0.11',
  [int]$BootTimeoutSec = 240,
  [switch]$KeepRunning,
  [switch]$SkipStage
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$srv = Join-Path $root 'tools\neo-server-1211'
$neoArgs = 'libraries\net\neoforged\neoforge\21.1.241\win_args.txt'
$java = Join-Path $Jdk 'bin\java.exe'
if (-not (Test-Path $java)) { throw "JDK not found at $Jdk (pass -Jdk)" }
if (-not (Test-Path (Join-Path $srv $neoArgs))) { throw "NeoForge 21.1.241 is not installed in $srv" }

if (-not $Version) {
  $Version = (Select-String -Path (Join-Path $root 'gradle.properties') -Pattern '^mod_version\s*=\s*(\S+)').Matches[0].Groups[1].Value
}

$spec = Get-Content (Join-Path $root 'tools\gate-scenarios.json') -Raw | ConvertFrom-Json
$suites = @()
if ($Scenario -eq 'solo') {
  # The release jar ALONE. tagtest-nofd's crafter check cannot pass here - the dev test recipe
  # is stripped by -Prelease - so purity is asserted on the unconsumed input, as tagtest-neo26
  # does. That one expected failure is by design and is recorded in CLAUDE.md.
  $suites = @('tools\tagtest-neo26.txt', 'tools\tagtest-nofd.txt')
} else {
  $sc = $spec.scenarios | Where-Object { $_.name -eq $Scenario }
  if (-not $sc) { throw "No scenario '$Scenario' in tools\gate-scenarios.json" }
  $suites = $sc.suites | ForEach-Object { "tools\$_" }
}

# ---- refuse to run on top of a live server: a second server silently fails to bind RCON ----
if (Get-Process java -ErrorAction SilentlyContinue) {
  throw 'A java process is already running. Stop it (tools\rcon.ps1 -Command stop) first.'
}

# ---- mods/ : staged by the one tool that owns the jar lists ----
$mods = Join-Path $srv 'mods'
New-Item -ItemType Directory -Force $mods | Out-Null
if ($SkipStage) {
  "stage      : skipped (-SkipStage)"
} elseif ($Scenario -eq 'solo') {
  Get-ChildItem $mods -Filter *.jar | Remove-Item -Force
  $jar = Join-Path $root "dist\$Version\pantrywork-$Version.jar"
  if (-not (Test-Path $jar)) { throw "No staged release jar at $jar" }
  Copy-Item $jar $mods
  "stage      : solo, 1 jar"
} else {
  & python -I (Join-Path $root 'tools\CheckGateScenarios.py') $Scenario --stage --version $Version --apply
  if ($LASTEXITCODE -ne 0) { throw "staging $Scenario failed" }
}

$pw = Get-ChildItem $mods -Filter 'pantrywork-*.jar'
if ($pw.Count -ne 1) { throw "expected exactly one pantrywork jar in mods/, found $($pw.Count)" }
$sha = (Get-FileHash $pw[0].FullName -Algorithm SHA1).Hash

# ---- fresh world, logs cleared ----
Remove-Item -Recurse -Force (Join-Path $srv 'world'), (Join-Path $srv 'logs') -ErrorAction SilentlyContinue
Set-Content (Join-Path $srv 'eula.txt') 'eula=true' -Encoding ascii

"scenario   : $Scenario"
"pantrywork : $($pw[0].Name)  sha1 $sha"
"mods/      : $((Get-ChildItem $mods -Filter *.jar).Count) jar(s)"
"suites     : $($suites -join ', ')"

# ---- boot ----
$out = Join-Path $srv "boot-$Scenario.out"
$p = Start-Process -FilePath $java -WorkingDirectory $srv -PassThru -NoNewWindow `
     -ArgumentList '@user_jvm_args.txt', "@$neoArgs", 'nogui' `
     -RedirectStandardOutput $out -RedirectStandardError (Join-Path $srv "boot-$Scenario.err")
$log = Join-Path $srv 'logs\latest.log'
$deadline = (Get-Date).AddSeconds($BootTimeoutSec)
$up = $false
while ((Get-Date) -lt $deadline) {
  Start-Sleep -Seconds 3
  if ($p.HasExited) { break }
  if ((Test-Path $log) -and (Select-String -Path $log -Pattern 'RCON running on' -Quiet)) { $up = $true; break }
}
if (-not $up) {
  "BOOT FAILED (exited = $($p.HasExited)) - last 25 lines:"
  if (Test-Path $log) { Get-Content $log -Tail 25 } else { Get-Content $out -Tail 25 }
  exit 1
}
$done = Select-String -Path $log -Pattern 'Done \(([0-9.]+)s\)' | Select-Object -First 1
$recipes = Select-String -Path $log -Pattern 'Loaded (\d+) recipes' | Select-Object -Last 1
"boot       : up$(if ($done) { " ($($done.Matches[0].Groups[1].Value)s)" })$(if ($recipes) { ", $($recipes.Matches[0].Groups[1].Value) recipes" })"

# ---- suites ----
New-Item -ItemType Directory -Force (Join-Path $root 'run') | Out-Null
$failed = 0
foreach ($s in $suites) {
  $name = [IO.Path]::GetFileNameWithoutExtension($s)
  $o = Join-Path $root "run\$Scenario-$name.out"
  & powershell -ExecutionPolicy Bypass -File (Join-Path $root 'tools\rcon.ps1') -File (Join-Path $root $s) |
    Out-File -Encoding utf8 $o
  & powershell -ExecutionPolicy Bypass -File (Join-Path $root 'tools\CountSuite.ps1') -Suite (Join-Path $root $s) -Output $o
  if ($LASTEXITCODE -ne 0) { $failed++ }
}

# ---- log scan. Every pattern here is one that must produce ZERO lines on a clean release
# boot; the only sanctioned exception is the Kaleidoscope-without-Quark pair, which is
# upstream's own rule-1 violation and appears on any boot carrying that mod. ----
"log scan   :"
$pats = [ordered]@{
  'pack.mcmeta'           = 'pack\.mcmeta'
  'overlay'               = 'overlay'
  'pantrywork_gate'       = 'pantrywork_gate'
  'pantrywork:gated'      = 'pantrywork:gated'
  'Failed to load'        = 'Failed to load'
  'Missing data pack'     = 'Missing data pack'
  'Tried to load invalid' = 'Tried to load invalid'
  "Couldn't load tag"     = "Couldn't load tag"
  'recipe parse errors'   = 'Parsing error loading recipe'
}
foreach ($k in $pats.Keys) {
  $hits = @(Select-String -Path $log -Pattern $pats[$k])
  "  {0,-22}: {1}" -f $k, $hits.Count
  if ($hits.Count -and $k -eq "Couldn't load tag") {
    $hits | ForEach-Object { "      $($_.Line -replace '^.*?\]: ', '')" }
  }
}
$ours = @(Select-String -Path $log -Pattern 'pantrywork' | Where-Object { $_.Line -match 'ERROR|FATAL' })
"  {0,-22}: {1}" -f 'error lines naming us', $ours.Count
if ($ours.Count) { $ours | ForEach-Object { "      $($_.Line)" } }

if (-not $KeepRunning) {
  & powershell -ExecutionPolicy Bypass -File (Join-Path $root 'tools\rcon.ps1') -Command 'stop' | Out-Null
  for ($i = 0; $i -lt 30 -and -not $p.HasExited; $i++) { Start-Sleep -Seconds 1 }
  # 25575 must be free before the next scenario boots, or the second server fails to bind RCON
  # and every suite silently answers against the first one. A raw TcpClient is used rather than
  # Test-NetConnection, which is not present on every PowerShell on this machine.
  $busy = $false
  try { $c = New-Object Net.Sockets.TcpClient; $c.Connect('127.0.0.1', 25575); $busy = $true; $c.Close() } catch { }
  "stopped    : java exited = $($p.HasExited), port 25575 $(if ($busy) { 'STILL BUSY' } else { 'free' })"
}
exit $failed
