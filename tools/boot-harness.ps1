# boot-harness.ps1 - boot one of the fixed-mod-set release harnesses and run its suites.
#
#   powershell -ExecutionPolicy Bypass -File tools\boot-harness.ps1 -Harness fabric-server
#   powershell -ExecutionPolicy Bypass -File tools\boot-harness.ps1 -Harness neo-server-262
#   powershell -ExecutionPolicy Bypass -File tools\boot-harness.ps1 -Harness fabric-server -Solo
#   powershell -ExecutionPolicy Bypass -File tools\boot-harness.ps1 -Harness fabric-server -NoFabricApi
#
# The gate scenarios have tools\boot-neo1211.ps1; this is the other eight. CLAUDE.md has carried
# a prose "boot recipe for any harness" since 0.7.0 - delete logs\latest.log, launch from the
# harness dir with the right JDK, wait for `RCON running`, run the suite, send stop, scan the
# log - and a release is eight to eleven runs of it. Each step below is one that has bitten:
#   - the right JDK per line. NeoForge 1.21.1 is javafml 4 and needs 21; the 26.x harnesses and
#     the Fabric launchers need 25+. The machine default is 26, so the 1.21.1 line is the odd
#     one out and the one that fails confusingly.
#   - the right Pantrywork jar per line. Four classifiers, eight harnesses; staging -fabric into
#     a 26.x harness installs a jar whose version range excludes that MC, and staging a
#     NeoForge jar into a Fabric server leaves the mod simply absent. Taken from
#     tools\gate-scenarios.json rather than typed.
#   - a stale latest.log false-positives the readiness wait, so logs are cleared first.
#   - dedicated servers PAUSE when empty, and a paused server still answers RCON and still
#     passes tag checks while its crafters never tick - so every craft assert would pass or fail
#     vacuously. All these harnesses set pause-when-empty-seconds=-1; this verifies it rather
#     than trusting it.
#   - -Solo and -NoFabricApi move the other mods ASIDE and restore them afterwards, in a finally
#     block, because a harness left stripped silently weakens every later boot.
param(
  [Parameter(Mandatory)][string]$Harness,
  [string]$Version,
  [string[]]$Suite,
  [int]$BootTimeoutSec = 300,
  [switch]$Solo,
  [switch]$NoFabricApi,
  [switch]$KeepRunning,
  [switch]$SkipStage
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Version) {
  $Version = (Select-String -Path (Join-Path $root 'gradle.properties') -Pattern '^mod_version\s*=\s*(\S+)').Matches[0].Groups[1].Value
}
$spec = Get-Content (Join-Path $root 'tools\gate-scenarios.json') -Raw | ConvertFrom-Json
$h = $spec.harnesses | Where-Object { $_.name -eq $Harness }
if (-not $h) { throw "No harness '$Harness' in tools\gate-scenarios.json" }
$srv = Join-Path $root $h.dir
$L = $h.launch
$java = Join-Path "C:\Program Files\Java\$($L.jdk)" 'bin\java.exe'
if (-not (Test-Path $java)) { throw "JDK not found: $java" }

$clf = if ($L.classifier) { "-$($L.classifier)" } else { '' }
$jarName = "pantrywork-$Version$clf.jar"
$jarSrc = Join-Path $root "dist\$Version\$jarName"
if (-not (Test-Path $jarSrc)) { throw "No staged jar at $jarSrc" }

if (-not $Suite) { $Suite = $h.suites | ForEach-Object { "tools\$_" } }
if ($NoFabricApi) { $Suite = @() }

if (Get-Process java -ErrorAction SilentlyContinue) {
  throw 'A java process is already running. Stop it (tools\rcon.ps1 -Command stop) first.'
}

$mods = Join-Path $srv 'mods'
$aside = Join-Path $srv 'mods-aside'
$movedAside = $false
try {
  # ---- mods/ ----
  if (-not $SkipStage) {
    Get-ChildItem $mods -Filter 'pantrywork-*.jar' | Remove-Item -Force
    Copy-Item $jarSrc $mods
  }
  if ($Solo -or $NoFabricApi) {
    # Everything except our own jar goes aside. -NoFabricApi additionally proves the Fabric
    # jar REFUSES to start without Fabric API, which is how it must behave: mod data (overlays
    # included) is loaded by Fabric API's resource loader, and an earlier build without that
    # declaration started with Pantrywork listed but completely inert.
    New-Item -ItemType Directory -Force $aside | Out-Null
    Get-ChildItem $mods -Filter *.jar | Where-Object { $_.Name -notlike 'pantrywork-*' } |
      ForEach-Object { Move-Item $_.FullName $aside -Force }
    $movedAside = $true
  }
  $present = Get-ChildItem $mods -Filter *.jar

  # ---- pause-when-empty must be off, or crafter asserts are vacuous ----
  $props = Join-Path $srv 'server.properties'
  $pause = (Select-String -Path $props -Pattern '^pause-when-empty-seconds\s*=\s*(-?\d+)' -ErrorAction SilentlyContinue)
  # Absent is CORRECT on a 1.21.1 server: pause-when-empty-seconds arrived in 1.21.2, so the
  # two 1.21.1 harnesses have nothing to set and never pause. Every 1.21.10+ harness sets -1.
  $pauseVal = if ($pause) { $pause.Matches[0].Groups[1].Value }
              else { 'absent (the property is 1.21.2+; a 1.21.1 server never pauses)' }

  Remove-Item -Recurse -Force (Join-Path $srv 'world'), (Join-Path $srv 'logs') -ErrorAction SilentlyContinue
  Set-Content (Join-Path $srv 'eula.txt') 'eula=true' -Encoding ascii

  "harness    : $Harness  ($($L.kind), $($L.jdk))"
  "pantrywork : $jarName  sha1 $((Get-FileHash $jarSrc -Algorithm SHA1).Hash)"
  "mods/      : $($present.Count) jar(s)$(if ($movedAside) { "  ($((Get-ChildItem $aside -Filter *.jar).Count) moved aside)" })"
  "pause-when-empty-seconds = $pauseVal"
  "suites     : $(if ($Suite) { $Suite -join ', ' } else { '(none - boot behaviour only)' })"

  # ---- boot ----
  $out = Join-Path $srv "boot.out"
  $args = if ($L.kind -eq 'fabric') { @('-Xmx2G', '-jar', $L.serverJar, 'nogui') }
          else { @('@user_jvm_args.txt', "@$($L.argfile -replace '/','\')", 'nogui') }
  $p = Start-Process -FilePath $java -WorkingDirectory $srv -PassThru -NoNewWindow `
       -ArgumentList $args -RedirectStandardOutput $out -RedirectStandardError (Join-Path $srv 'boot.err')
  $log = Join-Path $srv 'logs\latest.log'
  $deadline = (Get-Date).AddSeconds($BootTimeoutSec)
  $up = $false
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 3
    if ($p.HasExited) { break }
    if ((Test-Path $log) -and (Select-String -Path $log -Pattern 'RCON running on' -Quiet)) { $up = $true; break }
  }

  if ($NoFabricApi) {
    # The expected outcome is a REFUSAL: exit non-zero, no world directory created.
    $worldMade = Test-Path (Join-Path $srv 'world')
    $txt = if (Test-Path $log) { Get-Content $log -Raw } else { '' }
    $txt += if (Test-Path $out) { Get-Content $out -Raw } else { '' }
    "exited     : $($p.HasExited)$(if ($p.HasExited) { " (code $($p.ExitCode))" })"
    "world made : $worldMade"
    foreach ($needle in @('Mod resolution failed', 'Incompatible mods found', 'fabric-api')) {
      "  {0,-26}: {1}" -f $needle, ($txt -match [regex]::Escape($needle))
    }
    if ($up -or $worldMade) { "UNEXPECTED: the server came up without Fabric API"; exit 1 }
    "refused as required"
    exit 0
  }

  if (-not $up) {
    "BOOT FAILED (exited = $($p.HasExited)) - last 25 lines:"
    if (Test-Path $log) { Get-Content $log -Tail 25 } else { Get-Content $out -Tail 25 }
    exit 1
  }
  $done = Select-String -Path $log -Pattern 'Done \(([0-9.]+)s\)' | Select-Object -First 1
  $rec = Select-String -Path $log -Pattern 'Loaded (\d+) recipes' | Select-Object -Last 1
  "boot       : up$(if ($done) { " ($($done.Matches[0].Groups[1].Value)s)" })$(if ($rec) { ", $($rec.Matches[0].Groups[1].Value) recipes" })"

  # ---- suites ----
  New-Item -ItemType Directory -Force (Join-Path $root 'run') | Out-Null
  $failed = 0
  foreach ($s in $Suite) {
    $name = [IO.Path]::GetFileNameWithoutExtension($s)
    $o = Join-Path $root "run\$Harness-$name.out"
    & powershell -ExecutionPolicy Bypass -File (Join-Path $root 'tools\rcon.ps1') -File (Join-Path $root $s) |
      Out-File -Encoding utf8 $o
    & powershell -ExecutionPolicy Bypass -File (Join-Path $root 'tools\CountSuite.ps1') -Suite (Join-Path $root $s) -Output $o
    if ($LASTEXITCODE -ne 0) { $failed++ }
  }

  # ---- log scan ----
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
  }
  foreach ($k in $pats.Keys) {
    $hits = @(Select-String -Path $log -Pattern $pats[$k])
    "  {0,-22}: {1}" -f $k, $hits.Count
    if ($hits.Count) { $hits | Select-Object -First 4 | ForEach-Object { "      $($_.Line -replace '^.*?\]: ', '')" } }
  }
  $ours = @(Select-String -Path $log -Pattern 'pantrywork' | Where-Object { $_.Line -match 'ERROR|FATAL' })
  "  {0,-22}: {1}" -f 'error lines naming us', $ours.Count
  if ($ours.Count) { $ours | ForEach-Object { "      $($_.Line)" } }

  if (-not $KeepRunning) {
    & powershell -ExecutionPolicy Bypass -File (Join-Path $root 'tools\rcon.ps1') -Command 'stop' | Out-Null
    for ($i = 0; $i -lt 30 -and -not $p.HasExited; $i++) { Start-Sleep -Seconds 1 }
    "stopped    : java exited = $($p.HasExited)"
  }
  exit $failed
}
finally {
  # A harness left stripped silently weakens every later boot, so this runs even on a throw.
  if ($movedAside -and (Test-Path $aside)) {
    Get-ChildItem $aside -Filter *.jar | ForEach-Object { Move-Item $_.FullName $mods -Force }
    Remove-Item $aside -Recurse -Force -ErrorAction SilentlyContinue
    "restored   : mods/ back to $((Get-ChildItem $mods -Filter *.jar).Count) jar(s)"
  }
}
