# boot-forge1201.ps1 - boot the Forge 1.20.1 harness and run a suite against it.
#
#   powershell -File tools\boot-forge1201.ps1 -Scenario solo
#   powershell -File tools\boot-forge1201.ps1 -Scenario compat
#   powershell -File tools\boot-forge1201.ps1 -Scenario control   # compat set, Pantrywork removed
#
# Why this harness needs a script when the NeoForge/Fabric ones are hand-booted:
#   - Forge 1.20.1 is javafml 47 and will not start on the machine's default JDK 26. It needs
#     JDK 21 passed explicitly (1.20.1 is nominally a Java 17 line; 21 is what is installed here
#     and boots clean).
#   - Forge takes its classpath from an @argfile under libraries/, not from a single server jar.
#   - 1.20.1 has no `execute if items` and no minecraft:crafter, so tag membership is asserted
#     through predicates that have to be copied into world/datapacks before the world loads
#     (tools/testpack-1201). Forgetting that copy makes every probe answer nothing, which reads
#     as 300+ failures - so the copy belongs in the script, not in a checklist.
#
# Always boots a FRESH world with the logs cleared, per the house rule for every release boot.
param(
  [Parameter(Mandatory)][ValidateSet('solo', 'compat', 'control')][string]$Scenario,
  [string]$Suite,
  [string]$Jdk = 'C:\Program Files\Java\jdk-21.0.11',
  [int]$BootTimeoutSec = 180,
  [switch]$KeepRunning
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$srv = Join-Path $root 'tools\forge-server-1201'
$jars = Join-Path $root 'tools\work\jars-1201'
$forgeArgs = 'libraries\net\minecraftforge\forge\1.20.1-47.4.28\win_args.txt'
$java = Join-Path $Jdk 'bin\java.exe'
if (-not (Test-Path $java)) { throw "JDK not found at $Jdk (pass -Jdk)" }
if (-not (Test-Path (Join-Path $srv $forgeArgs))) {
  throw "Forge is not installed in $srv. Run the installer first:`n" +
        "  java -jar forge-1.20.1-47.4.28-installer.jar --installServer `"$srv`""
}

# The roster is DERIVED: every jar in tools/work/jars-1201 except the ones tools/gate-scenarios.json
# excludes, each with the reason it cannot boot. This used to be an 18-name hardcoded list and it
# drifted exactly the way the gate-scenario headers did: after the 0.11.0 refresh it still named
# Kaleidoscope Cookery 1.6.0 (the jar is now 1.7.0, so the compat boot died on a missing file),
# and it had never gained AnvilCraft or Create, both of which joined this leg during 0.11.0. A
# hardcoded list of filenames is a second copy of the jar set, and the second copy is the one
# nobody updates.
$spec = Get-Content (Join-Path $root 'tools\gate-scenarios.json') -Raw | ConvertFrom-Json
$excluded = $spec.forge1201.excluded.PSObject.Properties.Name
$compatJars = Get-ChildItem $jars -Filter *.jar | Where-Object { $excluded -notcontains $_.Name } |
              Sort-Object Name | Select-Object -ExpandProperty Name
if ($compatJars.Count -lt 15) { throw "derived roster is only $($compatJars.Count) jars - check tools\work\jars-1201" }

if (-not $Suite) {
  $Suite = switch ($Scenario) {
    'solo'    { 'tools\tagtest-forge1201.txt' }
    'compat'  { 'tools\tagtest-forge1201-compat.txt' }
    'control' { '' }
  }
}

# ---- refuse to run on top of a live server: the port tells the truth ----
if (Get-Process java -ErrorAction SilentlyContinue) {
  throw 'A java process is already running. Stop it (tools\rcon.ps1 -Command stop) first.'
}

# ---- mods/ ----
$mods = Join-Path $srv 'mods'
Remove-Item -Recurse -Force $mods -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $mods | Out-Null
# The STAGED jar, not whatever is in build\libs. boot-harness.ps1 and boot-neo1211.ps1 both
# boot out of dist\<version>, and this one did not, so a release boot could prove a different
# artifact from the one the release gate checked and the one that gets uploaded. It also made
# the driver fail outright whenever build/ had been cleared - which the documented fix for
# Gradle's "Failed to clean up stale outputs" tells you to do. dist\ is the artifact of record;
# build\libs is a fallback for a dev loop that has not staged yet.
$version = (Select-String -Path (Join-Path $root 'gradle.properties') -Pattern '^mod_version\s*=\s*(\S+)').Matches[0].Groups[1].Value
$jar = Get-Item (Join-Path $root "dist\$version\pantrywork-$version-forge-mc1201.jar") -ErrorAction SilentlyContinue
if (-not $jar) {
  $jar = Get-ChildItem (Join-Path $root 'build\libs') -Filter 'pantrywork-*-forge-mc1201.jar' -ErrorAction SilentlyContinue |
         Sort-Object LastWriteTime -Descending | Select-Object -First 1
}
if (-not $jar) { throw "No pantrywork-$version-forge-mc1201.jar in dist\$version or build\libs - run: gradlew forgeJar1201" }
if ($Scenario -ne 'control') { Copy-Item $jar.FullName $mods }
if ($Scenario -ne 'solo') {
  foreach ($f in $compatJars) {
    $p = Join-Path $jars $f
    if (-not (Test-Path $p)) { throw "Missing roster jar: $p (see jars-1201\SOURCES.md)" }
    Copy-Item $p $mods
  }
}

# ---- fresh world, logs cleared, probe pack in place BEFORE the world loads ----
Remove-Item -Recurse -Force (Join-Path $srv 'world'), (Join-Path $srv 'logs') -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force (Join-Path $srv 'world\datapacks') | Out-Null
Copy-Item -Recurse (Join-Path $root 'tools\testpack-1201') (Join-Path $srv 'world\datapacks\pwtest')
Set-Content (Join-Path $srv 'eula.txt') 'eula=true' -Encoding ascii

$sha = (Get-FileHash $jar.FullName -Algorithm SHA1).Hash.Substring(0, 8)
"scenario   : $Scenario"
"jar        : $($jar.Name)  sha1 $sha$(if ($Scenario -eq 'control') { '  (NOT installed - control boot)' })"
"mods/      : $((Get-ChildItem $mods).Count) files"
"jdk        : $Jdk"

# ---- boot ----
$log = Join-Path $srv "boot-$Scenario.out"
$p = Start-Process -FilePath $java -WorkingDirectory $srv -PassThru -NoNewWindow `
     -ArgumentList '@user_jvm_args.txt', "@$forgeArgs", 'nogui' `
     -RedirectStandardOutput $log -RedirectStandardError (Join-Path $srv "boot-$Scenario.err")
$deadline = (Get-Date).AddSeconds($BootTimeoutSec)
$up = $false
while ((Get-Date) -lt $deadline) {
  Start-Sleep -Seconds 3
  if ($p.HasExited) { break }
  if ((Test-Path $log) -and (Select-String -Path $log -Pattern 'RCON running on' -Quiet)) { $up = $true; break }
}
if (-not $up) {
  "BOOT FAILED - last 20 lines of $log :"
  Get-Content $log -Tail 20
  exit 1
}
$done = (Select-String -Path $log -Pattern 'Done \(([0-9.]+)s\)' | Select-Object -First 1)
"boot       : up ($($done.Matches[0].Groups[1].Value)s)"

# ---- log scan: everything here is upstream and is proven so by -Scenario control ----
$cats = [ordered]@{
  'TagLoader missing-ref' = "Couldn't load tag"
  'recipe parse errors'   = 'Parsing error loading recipe'
  'empty data file'       = "Couldn't parse data file"
  'loot_tables elements'  = "Couldn't parse element loot_tables"
}
foreach ($k in $cats.Keys) {
  $n = @(Select-String -Path $log -Pattern ([regex]::Escape($cats[$k]))).Count
  "  {0,-22}: {1}" -f $k, $n
}
$ours = @(Select-String -Path $log -Pattern 'pantrywork' |
          Where-Object { $_.Line -match 'ERROR|FATAL' })
"  {0,-22}: {1}" -f 'error lines naming us', $ours.Count
if ($ours.Count) { $ours | ForEach-Object { "      $($_.Line)" } }

# ---- suite ----
if ($Suite) {
  $out = Join-Path $root ("run\forge1201-$Scenario.out")
  New-Item -ItemType Directory -Force (Join-Path $root 'run') | Out-Null
  & powershell -ExecutionPolicy Bypass -File (Join-Path $root 'tools\rcon.ps1') -File (Join-Path $root $Suite) |
    Out-File -Encoding utf8 $out
  & powershell -ExecutionPolicy Bypass -File (Join-Path $root 'tools\CountSuite.ps1') -Suite (Join-Path $root $Suite) -Output $out
  $suiteExit = $LASTEXITCODE
} else {
  "suite      : none for this scenario"
  $suiteExit = 0
}

if (-not $KeepRunning) {
  & powershell -ExecutionPolicy Bypass -File (Join-Path $root 'tools\rcon.ps1') -Command 'stop' | Out-Null
  for ($i = 0; $i -lt 20 -and -not $p.HasExited; $i++) { Start-Sleep -Seconds 1 }
  "stopped    : java exited = $($p.HasExited)"
}
exit $suiteExit
