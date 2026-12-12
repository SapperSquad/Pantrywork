# GenerateBridges.ps1 - reverse-bridge generator.
#
# Forward bridging (canonical c:foods/* tags absorbing dialect tags) is
# hand-authored in src/main/resources as optional TAG references. This
# script handles the reverse direction, which must be ITEM-level entries
# to avoid tag reference cycles: for each category, every mod's dialect
# tag gains the other sources' member items as optional entries, so e.g.
# a Croptopia recipe requiring #c:cheeses accepts Pam's cheese.
#
# Output (all under src/generated/resources):
#   data/c/tags/item/<dialect>.json              ungated entries (PASS)
#   data/pantrywork/tags/item/bridged/<name>.json enumerations for canonical tags
#   pantrywork_gate_<n>/data/pantrywork/tags/item/gated/<mods>/...  GATEd entries, one
#       overlay directory per gate set, applied only while one of <mods> is loaded
#       (tag id pantrywork:gated/<mods joined by _or_>/c/<target> or .../bridged/<name>)
#   pack.mcmeta                                  declares those overlays for NeoForge
#       ("neoforge:overlays") and Fabric ("fabric:overlays")
# Report: tools/work/bridges-report.txt
# Rerun whenever a compat jar in tools/work/jars changes. ALWAYS pass
# -ExtraJarDirs tools\work\jars-26x (0.6.0 shipped without Aquaculture 2.9.x's
# largemouth bass because a run left it out). This is no longer advice: a modern run
# that omits it now THROWS and writes nothing - see the guard below the param block.
#
# -ExtraJarDirs: additional jar directories to union in (e.g. tools\work\jars-26x
# so 26.x-only items - Croptopia 4.3.x foods, Aquaculture 2.9.x fish - join the
# bridges; on older MC lines those entries are required=false and just skip).
# tools\work\jars-12110 (Fabric 1.21.10/1.21.11 harness jars) is always scanned on top.
#
# -SelfTest: regression proof for rules that no CURRENT upstream tag exercises
# (fishofthieves:mango_pit and the FoT seeds sit only in c:seeds, so deleting the
# blacklist entry or the seed rule changes no real output). Plants those ids plus a
# "_sapling" name, an unvetted namespace, a too-cheap milk (must be EXCLUDED) and a
# quarter-bucket milk (must be GATED on Pam's in c:milk) into the tags, generates
# into a TEMP directory (src/generated and the report are never touched), and exits
# nonzero if any plant leaks, a gate or exclusion is wrong in the written files or
# pack.mcmeta, or the plants never reached a union at all (a vacuous pass).
#
# COST FLOORS. Every entry this script writes is judged by tools/CostFloor.ps1 against
# the data in tools/cost-floors.json (item costs; each tag's floor per defining mod):
#   PASS    -> the ungated file
#   GATE    -> an overlay applied only while a rescuing mod is loaded
#   EXCLUDE -> dropped, logged in the report with every floor ratio
# An emit target with no cost-floors.json entry, an item with no cost, or a scanned
# jar that defines a judged tag without a declared floor STOPS the run (nothing is
# written): stale floors must be fixed, never guessed. The gate mechanism (pack
# overlays, not conditions inside tag files, which every loader ignores) was proven
# live on NeoForge 1.21.1/26.1.2/26.2 and Fabric 1.21.1/1.21.11/26.2 on 2026-09-13.
param([string[]]$ExtraJarDirs = @(), [switch]$SelfTest,
      [ValidateSet('modern', 'forge1201')][string]$Platform = 'modern',
      [switch]$NoExtra26x, [string]$JarsDir = '')
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem
. (Join-Path $PSScriptRoot 'CostFloor.ps1')
$root = Split-Path $PSScriptRoot -Parent
# powershell -File passes "a,b" as ONE string: split it
$ExtraJarDirs = @($ExtraJarDirs | ForEach-Object { $_ -split ',' } | Where-Object { $_ })

# A modern run that forgets -ExtraJarDirs tools\work\jars-26x silently SHRINKS the
# published payload: the 26.x-only items (Aquaculture 2.9.x fish, Croptopia 4.3.x foods)
# have no source jar, so they are dropped rather than written required=false. It costs
# nothing at generation time and is invisible in the exit code - the run reports exit 0
# and a plausible verdict count. This has happened twice: 0.6.0 SHIPPED without
# Aquaculture's largemouth bass, and the 0.10.0 gate run dropped it from c:fishes,
# c:raw_fishes and c:rawfish again (caught only by `git status src/generated`). The
# header has warned about it in prose since 0.6.0, which was evidently not enough, so
# it is now enforced. -NoExtra26x is the deliberate opt-out.
#
# forge1201 is exempt: jars-26x holds 1.21/26.x jars whose tags live at the SINGULAR
# tags/item path, which a 1.20.1 scan correctly ignores, so they contribute nothing there.
if ($Platform -eq 'modern' -and -not $NoExtra26x) {
  $x26 = Join-Path $root 'tools\work\jars-26x'
  $named = @($ExtraJarDirs | Where-Object { $_ -replace '/', '\' -match 'jars-26x\\?$' })
  if ((Test-Path $x26) -and $named.Count -eq 0) {
    throw ("A modern run must include the 26.x jars or it silently drops their items " +
           "from the payload (0.6.0 shipped without Aquaculture's largemouth bass this way). " +
           "Re-run as:`n" +
           "  powershell -File tools\GenerateBridges.ps1 -ExtraJarDirs 'tools\work\jars-26x'" +
           $(if ($SelfTest) { ' -SelfTest' } else { '' }) + "`n" +
           "Pass -NoExtra26x only if you deliberately want the payload without them, and " +
           "check `git status src/generated` afterwards either way.")
  }
}
# -SelfTest is a MODERN-leg instrument and always was: its plants are Pam's/Croptopia/Fish of
# Thieves items, and its assertions expect pack overlays, which 1.20.1 has none of (gates are
# dropped there, see $gateDropped). Run on forge1201 it generated fine and then reported eleven
# failures about missing Pam's milk files and missing overlays - none of them real, all of them
# the modern suite asked of the wrong leg. The documented forge command has no -SelfTest; say so
# rather than letting the run look broken (0.13.0, after doing exactly this by mistake).
if ($SelfTest -and $Platform -ne 'modern') {
  throw ("-SelfTest is modern-only: its plants and its overlay assertions do not exist on " +
         "$Platform. Run the leg plainly:`n  powershell -File tools\GenerateBridges.ps1 -Platform $Platform")
}
# PLATFORM TARGETING. 'modern' is 1.21+: shared namespace c:, singular tags/item.
# 'forge1201' is Minecraft 1.20.1 on Forge, where the shared food vocabulary is forge: and
# the path is PLURAL tags/items - a singular path is silently dead there, exactly as a plural
# one is on 1.21. Measured 2026-11-04 across 21 1.20.1 jars: 1608 forge: item-tag files
# against 63 c:, and every one of the 1541 on the plural path (docs/FORGE-1201.md).
# The resolution core needs no fork: shared-namespace tags are keyed by BARE PATH, so only
# the edges below change. Cost-floor keys keep their c: spelling - they are judgments about
# what a food IS, not about which namespace a loader spells it in.
$SharedNs = if ($Platform -eq 'forge1201') { 'forge' } else { 'c' }
$TagSeg   = if ($Platform -eq 'forge1201') { 'items' } else { 'item' }
# -JarsDir overrides the primary set so a measurement pass can regenerate from a PARKED
# jar set without renaming directories under the generator. GATE 2 in docs/PLAN-0.11.0.md
# requires attributing every line of the payload diff to one cause, which means generating
# the same payload from the old jars and the new ones and diffing those two runs - not
# diffing one run against a commit that also carries rule changes. Default is unchanged.
$jarsDir = if ($JarsDir) { if ([System.IO.Path]::IsPathRooted($JarsDir)) { $JarsDir } else { Join-Path $root $JarsDir } }
           elseif ($Platform -eq 'forge1201') { Join-Path $root "tools\work\jars-1201" }
           else { Join-Path $root "tools\work\jars" }
if (-not (Test-Path $jarsDir)) { throw "jar set not found: $jarsDir" }
$genRoot = if ($Platform -eq 'forge1201') { Join-Path $root "src\generated\forge1201" }
           else { Join-Path $root "src\generated\resources" }
$reportFile = if ($Platform -eq 'forge1201') { Join-Path $root "tools\work\bridges-report-forge1201.txt" }
              else { Join-Path $root "tools\work\bridges-report.txt" }
if ($SelfTest) {
  # Keep this directory name SHORT. The longest generated path is
  # <root>\pantrywork_gate_<n>\data\pantrywork\tags\item\gated\<mods joined by _or_>\c\<tag>.json,
  # and the gate key alone can exceed 95 chars (the c:flour gate names five rescuer mods). The old
  # name here - "pantrywork-selftest-" plus a full 32-char GUID - added 52 chars on top of %TEMP%
  # and pushed that path past what PS 5.1's Get-ChildItem can enumerate, so -SelfTest died with
  # DirectoryNotFound on the gate_2 directory while the same payload generated fine into the repo
  # (measured 2026-11-03, when Pam's Food Extended became the fifth rescuer on that gate). 8 hex
  # chars are plenty of uniqueness for a directory that is deleted at the end of the run.
  $selfTestDir = Join-Path ([IO.Path]::GetTempPath()) ("pw-st-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
  $genRoot = Join-Path $selfTestDir "resources"
  $reportFile = Join-Path $selfTestDir "report.txt"
  New-Item -ItemType Directory -Force $genRoot | Out-Null
}
$outDir = Join-Path $genRoot "data\$SharedNs\tags\$TagSeg"
$bridgedDir = Join-Path $genRoot "data\pantrywork\tags\$TagSeg\bridged"
# entries a GATE would have shipped conditionally, dropped because this platform has no
# pack overlays to gate them with (see the pack.mcmeta section)
$gateDropped = New-Object System.Collections.ArrayList

$costData = Read-CostData $root $Platform
if ($costData.problems.Count) { "cost-floors.json is inconsistent:"; $costData.problems | ForEach-Object { "  $_" }; exit 1 }

# --- gather every item-tag definition from all sources ---
$tagEntries = @{}   # tagPath -> [System.Collections.ArrayList] of entry ids (strings, '#'-prefixed for tag refs)
function Add-TagFile($tagPath, $json) {
  $parsed = ConvertFrom-Json $json
  if (-not $tagEntries.ContainsKey($tagPath)) { $tagEntries[$tagPath] = New-Object System.Collections.ArrayList }
  foreach ($v in $parsed.values) {
    $id = if ($v -is [string]) { $v } else { $v.id }
    [void]$tagEntries[$tagPath].Add($id)
  }
}
# "ns:path" -> set of mod ids whose jar ships that tag file (the tag's defining mods)
$definers = @{}

# Namespaces we have actually opened and examined: every mod that ships
# assets/<ns>/lang inside a scanned jar, plus vanilla. Upstream tags routinely
# list optional ids for mods nobody here has looked at (Bountiful Fares'
# c:coconuts names natures_spirit:coconut and wilderwild:coconut; its
# c:foods/oranges names atmospheric:blood_orange). That is the mod's own call
# inside its own tag - but copying those ids into OTHER mods' tags would vouch
# for items we never checked are food, not seeds, not blocks, and not cheap.
# Only vetted namespaces cross a bridge; the rest are dropped and logged
# ("dropped unvetted") in the report.
$vettedNs = New-Object System.Collections.Generic.HashSet[string]
[void]$vettedNs.Add('minecraft')
function Test-IsUnvetted($id) { return -not $vettedNs.Contains(($id -split ':')[0]) }

# Own-mod seed/food filing, for Test-IsSeed's third rule (0.8.0 blocker B1). Filled by
# Add-OwnFiledEntries (CostFloor.ps1, shared with AuditRoles.ps1) while the jars are scanned:
# an item lands in $ownSeedFiled when the jar that OWNS its namespace lists it directly in a
# planting tag, and in $ownFoodFiled when that jar lists it directly in a food-evidence c: tag.
$ownSeedFiled = New-Object System.Collections.Generic.HashSet[string]
$ownFoodFiled = New-Object System.Collections.Generic.HashSet[string]

# The platform convention tags come from the NeoForge build gradle.properties pins
# (Resolve-PlatformNeoJar in CostFloor.ps1, shared with AuditRoles.ps1 so the two can never
# read different platform jars). Until 0.8.0 this was a hardcoded 21.1.241 path.
$platformNeo = Resolve-PlatformNeoJar $root
$neoforgeJar = $platformNeo.path
$sources = @($neoforgeJar) + (Get-ChildItem $jarsDir -Filter "*.jar" | ForEach-Object FullName)
# tools/work/jars-12110 (the Fabric 1.21.10 / 1.21.11 harness compat jars: Croptopia Refabricated,
# FD Refabricated 3.4.2 and 3.6.13) is ALWAYS scanned, so the documented command
# (-ExtraJarDirs tools\work\jars-26x) cannot silently leave it out. It is how the Croptopia
# Refabricated mod id reaches definer coverage (review CF-2: the Fabric croptopia gate never
# opened on 1.21.10 and no scanned jar could have caught it).
$scanDirs = @()
foreach ($d in (@($ExtraJarDirs) + @('tools\work\jars-12110'))) {
  $dir = if ([IO.Path]::IsPathRooted($d)) { $d } else { Join-Path $root $d }
  $full = [IO.Path]::GetFullPath($dir).TrimEnd('\')
  if ($scanDirs -contains $full) { continue }
  if ($d -eq 'tools\work\jars-12110' -and -not (Test-Path $full)) { continue }
  $scanDirs += $full
  $sources += (Get-ChildItem $full -Filter "*.jar" | ForEach-Object FullName)
}
foreach ($jar in $sources) {
  $zip = [IO.Compression.ZipFile]::OpenRead($jar)
  $modIds = @(Get-JarModIds $zip)
  # definers use the canonical id (an alias such as croptopia-refabricated counts as croptopia)
  $primaryMod = if ($modIds.Count) { Resolve-ModAlias $costData $modIds[0] } else { [IO.Path]::GetFileNameWithoutExtension($jar) }
  # the namespaces THIS jar owns: its [[mods]] ids (canonical and alias) plus every
  # assets/<ns>/lang it ships. Add-OwnFiledEntries uses it to ignore any tag entry naming
  # another mod's item, so only a mod's own classification of its own item counts.
  $jarNs = New-Object System.Collections.Generic.HashSet[string]
  foreach ($m in $modIds) { [void]$jarNs.Add($m); [void]$jarNs.Add((Resolve-ModAlias $costData $m)) }
  foreach ($e in $zip.Entries) {
    if ($e.FullName -match '^assets/([^/]+)/lang/[^/]+\.json$') { [void]$vettedNs.Add($matches[1]); [void]$jarNs.Add($matches[1]) }
  }
  # c: tags keyed by bare path ("foods/cheese"); every other namespace keyed
  # "ns:path" ("brewinandchewin:foods/cheese_wedge") so a food mod that files
  # its items behind its own tag (not a c: tag) can still be followed by a
  # canonical tag that references it. minecraft: tags are skipped as noise for the
  # unions, but they are still read for the own-mod seed/food filing above
  # (minecraft:villager_plantable_seeds is one of the planting signals).
  foreach ($e in ($zip.Entries | Where-Object { $_.FullName -match ('^data/[^/]+/tags/' + $TagSeg + '/.+\.json' + '$') })) {
    $ns = ($e.FullName -split '/')[1]
    $r = New-Object IO.StreamReader($e.Open()); $json = $r.ReadToEnd(); $r.Close()
    $path = $e.FullName -replace ('^data/' + $ns + '/tags/' + $TagSeg + '/'),'' -replace '\.json$',''
    # Tag IDENTITY is always recorded in the c: spelling, whatever namespace the line
    # actually uses. Everything downstream reasons about identity - cost-floor keys, the
    # floor-definer check, the planting/food-evidence tag rules - so normalising here is what
    # lets one set of judgments serve both platforms. Only reading and writing use $SharedNs.
    $tid = if ($ns -eq $SharedNs) { "c:$path" } else { "${ns}:$path" }
    Add-OwnFiledEntries $tid (ConvertFrom-Json $json).values $jarNs $ownSeedFiled $ownFoodFiled
    if ($ns -eq 'minecraft') { continue }
    $key = if ($ns -eq $SharedNs) { $path } else { $tid }
    Add-TagFile $key $json
    if (-not $definers.ContainsKey($tid)) { $definers[$tid] = New-Object System.Collections.Generic.HashSet[string] }
    [void]$definers[$tid].Add($primaryMod)
  }
  $zip.Dispose()
}
# our hand-authored canonical tags participate in resolution too
$handRoot = Join-Path $root "src\main\resources\data\c\tags\item"
Get-ChildItem $handRoot -Recurse -Filter "*.json" | ForEach-Object {
  $rel = $_.FullName.Substring($handRoot.Length + 1) -replace '\\','/' -replace '\.json$',''
  $txt = Get-Content $_.FullName -Raw
  # The hand-authored layer is written ONCE, in the c: spelling, and stays the single source
  # of truth. On a forge1201 run its refs are retargeted so a "#c:rawfish" finds the
  # forge:rawfish the 1.20.1 jars actually ship.
  if ($SharedNs -ne 'c') { $txt = $txt -replace '"#c:', ('"#' + $SharedNs + ':') }
  Add-TagFile $rel $txt
}

# --- transitive resolution: tagPath -> set of item ids ---
# Items already in a tag WITHOUT depending on a mod other than the tag's own definers.
#
# Needed because the two obvious readings are both wrong. Counting only literal entries misses
# a mod that files its items behind its own sub-tag - Rustic Delight keeps its bell-pepper
# slices in forge:vegetables/bell_pepper and references that from forge:vegetables - so we
# re-inject what the tag already holds, which in game adds nothing but makes Pantrywork the
# author of a path it did not create. Following EVERY reference is worse: on 1.20.1 it made
# farm_and_charm:strawberry look already-present in forge:fruits when only Croptopia's chain
# delivered it, so we skipped injecting it and its membership silently became conditional on
# Croptopia - which AuditRoles check 6 caught.
#
# So a reference is followed only when the referenced tag shares a defining mod with the tag we
# are filling. The same mod's own sub-tag counts; another mod's contribution does not.
function Resolve-TagOwned($tagPath, $visited, $owners) {
  $items = New-Object System.Collections.Generic.HashSet[string]
  if ($visited.Contains($tagPath) -or -not $tagEntries.ContainsKey($tagPath)) { return ,$items }
  [void]$visited.Add($tagPath)
  foreach ($id in $tagEntries[$tagPath]) {
    if ($id.StartsWith('#')) {
      $ref = $id.Substring(1)
      $key = if ($ref.StartsWith("${SharedNs}:")) { $ref.Substring($SharedNs.Length + 1) } else { $ref }
      $refOwners = if ($definers.ContainsKey((TagIdOf $key))) { $definers[(TagIdOf $key)] } else { $null }
      # EVERY definer of the referenced tag must also define the parent, not merely one of
      # them. Overlap is not enough: forge:strawberries is defined by Croptopia AND Farm &
      # Charm, so following it from forge:fruits (which Croptopia defines) dragged in Farm &
      # Charm's strawberry as though it were already present - and skipping its injection made
      # that bridge conditional on Croptopia being installed. A sub-tag only its parent's own
      # definers write, like Rustic Delight's forge:vegetables/bell_pepper, is safe to follow.
      $ownedWholly = $false
      if ($refOwners) {
        $ownedWholly = $true
        foreach ($o in $refOwners) { if ($owners -notcontains $o) { $ownedWholly = $false; break } }
      }
      if ($ownedWholly) { foreach ($i in (Resolve-TagOwned $key $visited $owners)) { [void]$items.Add($i) } }
    } else {
      [void]$items.Add($id)
    }
  }
  return ,$items
}
function TagIdOf($key) { if ($key -like '*:*') { return $key } else { return "c:$key" } }
function Resolve-Tag($tagPath, $visited) {
  $items = New-Object System.Collections.Generic.HashSet[string]
  if ($visited.Contains($tagPath) -or -not $tagEntries.ContainsKey($tagPath)) { return ,$items }
  [void]$visited.Add($tagPath)
  foreach ($id in $tagEntries[$tagPath]) {
    if ($id.StartsWith('#')) {
      $ref = $id.Substring(1)
      # c: tags are keyed by bare path; every other namespace keeps its "ns:path"
      # key, so both a "#c:foods/cheese" and a "#brewinandchewin:foods/cheese_wedge"
      # reference resolve to the items behind them.
      $key = if ($ref.StartsWith("${SharedNs}:")) { $ref.Substring($SharedNs.Length + 1) } else { $ref }
      foreach ($i in (Resolve-Tag $key $visited)) { [void]$items.Add($i) }
    } else {
      [void]$items.Add($id)
    }
  }
  return ,$items
}

# Never injected anywhere, and never enumerated into pantrywork:bridged/*.
#   - Items the target mods plausibly excluded on purpose (poison food,
#     golden-tier items). Principle: bridges widen ingredient pools, they don't
#     re-litigate another mod's exclusions.
#   - Non-food BLOCK items that upstream produce tags file next to the food:
#     Pam's c:fruits/melon holds the melon BLOCK and c:vegetables/pumpkin the
#     pumpkin BLOCK. Legitimate inside Pam's own tags; copied into
#     c:foods/fruit / c:foods/vegetable (0.6.0 did exactly that) they are bugs.
#   - bountifulfares:coconut is the palm SAPLING block item, with no food
#     component. BF files it in its own c:coconuts and Croptopia's c:fruits pulls
#     that in upstream (a datapack cannot subtract it) - we never spread it
#     further. BF's edible coconut_half has no counterpart in any other mod.
#   - create:honeyed_apple: a processed treat Create files as c:foods/fruit, same
#     precedent as golden_apple - not a raw fruit for another mod's recipe.
#   - create:chocolate_glazed_berries (0.8.0 review M3): the same item class as
#     honeyed_apple - a candied treat Create files in its own c:foods/berry - and it
#     reached Croptopia's c:fruits only because Rustic Delight's c:foods/fruit
#     references #c:foods/berry. Blacklisted for the same reason as its sibling.
#   - biomeswevegone:soul_fruit (0.8.0, SapperSquad's decision): a DEBUFF food. Its
#     FoodProperties are nutrition 4 / saturation 0.35 plus
#     effect(new MobEffectInstance(MobEffects.BLINDNESS, 40), 1.0f) - read out of
#     BWGItems.lambda$static$16 in the 2.6.2 NeoForge jar, with the invokedynamic ->
#     BootstrapMethods -> lambda mapping checked (soul_fruit is BSM #17, i.e.
#     lambda$static$16; baobab_fruit, green_apple and yucca_fruit were read the same way
#     and carry NO effect). BYG files it in its own c:foods/fruit, which the 'fruits'
#     category reads, so without this line it would be emitted into Croptopia's c:fruits
#     and from there satisfy Pam's fruit punch / fruit salad / trail mix, Croptopia's
#     fruit smoothie / fruit cake and Rustic Delight's beignet / sweet salad - 7 recipes
#     into which a cost floor cannot see, because the floor measures PROCESSING EFFORT and
#     has no concept of a debuff (soul_fruit is a gathered drop, so it costs exactly the
#     1 produce the c:fruits floor wants: x1.00 PASS). Measured, not assumed: BWGItems
#     builds its FoodProperties with a MobEffectInstance of MobEffects.BLINDNESS, and
#     BWGMiscConfig$SOUL_FRUIT exposes ALLOW_SOUL_FRUIT_BLINDNESS / SOUL_FRUIT_BLINDNESS /
#     SOUL_FRUIT_BLINDNESS_RANGE, so a player can configure the debuff away - this denial
#     is written for the default, the same way the cost model is. Same precedent as
#     minecraft:golden_apple and create:honeyed_apple above: bridges widen ingredient
#     pools, they do not re-litigate another mod's exclusions - and no other mod put a
#     blindness food in its fruit slots. BYG's own blueberry_pie / green_apple_pie name
#     their fruit by exact item id, so nothing of BYG's own is affected either way.
#   - fishofthieves:mango_pit: a planting seed. Test-IsSeed's third rule now also
#     catches it (FoT files it in its own c:seeds and in no food tag of its own), but
#     the entry stays: it is the one id -SelfTest plants to prove the blacklist itself
#     is live, and the blacklist is checked before the seed rule in every category.
#   - Brewin' & Chewin' ripe cheese WHEELS: food-less BlockItems (BnCItems builds
#     them as new BlockItem(..., stacksTo(16)) with no .food()). 0.1.0-0.7.0 copied
#     them into c:cheese / c:cheeses and reached c:foods/cheese through a hand ref.
#     The wedges cut from them are the food and still cross.
$blacklist = @('minecraft:pufferfish', 'minecraft:golden_apple',
               'minecraft:enchanted_golden_apple', 'minecraft:golden_carrot',
               'minecraft:melon', 'minecraft:pumpkin',
               'bountifulfares:coconut', 'create:honeyed_apple',
               'create:chocolate_glazed_berries',
               'biomeswevegone:soul_fruit',
               'fishofthieves:mango_pit',
               'brewinandchewin:flaxen_cheese_wheel', 'brewinandchewin:scarlet_cheese_wheel')

# Croptopia files its seeds INTO its produce tags (c:vegetables holds both
# lettuce and lettuce_seed). That is fine inside Croptopia, but a seed in a food
# tag would let a seed satisfy a food recipe. Seeds never cross a bridge.
#
# Identify planting seeds by what the ecosystem TAGS them as, not by their name:
# a name rule on "_seeds" wrongly condemns croptopia:roasted_pumpkin_seeds and
# roasted_sunflower_seeds, which are real edible foods. c:seeds is the mods' own
# classification and gets this right. The name pattern is kept only for saplings
# and singular "_seed", which no mod uses for a food item.
$seedSet = New-Object System.Collections.Generic.HashSet[string]
foreach ($seedTag in @('seeds', 'seeds/', 'villager_plantable_seeds')) {
  foreach ($i in (Resolve-Tag $seedTag (New-Object System.Collections.Generic.HashSet[string]))) { [void]$seedSet.Add($i) }
}
# ===== Test-IsSeed: KEEP THIS BLOCK BYTE-IDENTICAL IN GenerateBridges.ps1 AND AuditRoles.ps1 =====
# No single signal is sufficient, so three rules are combined:
#   1. a name ending "_seed"/"_sapling" is unambiguous; no mod ships food named that.
#   2. "_seeds" is ambiguous (croptopia:roasted_pumpkin_seeds and roasted_sunflower_seeds
#      are real food), so it only counts as a seed when the ecosystem ALSO files it in c:seeds.
#   3. 0.8.0 (blocker B1): a name rule cannot see "corn_kernels", "avocado_pit", "kernels",
#      "wild_rice" or "sweet_berry_pips" at all, and culturaldelights:corn_kernels and
#      hearthandharvest:corn_kernels shipped inside c:crops/corn, c:foods/corn and the whole
#      grain family because of it. For those the item's OWN mod is the authority: a mod that
#      files its own item in a planting tag (c:seeds, c:seeds/<crop>,
#      minecraft:villager_plantable_seeds) and in NO food tag of its own has called it seed
#      stock. Both halves are measured from the jars - Add-OwnFiledEntries,
#      Test-IsPlantingTag and Test-IsFoodEvidenceTag in CostFloor.ps1.
# Plain c:seeds membership is still not sufficient on its own, and rule 3's second half is what
# keeps every plantable FOOD bridging, out of its own mod's own files: farm_and_charm:onion
# (c:vegetables + c:crops/onion), farmersdelight:rice and kaleidoscope_cookery:rice
# (c:crops/rice, c:crops/grain, c:grain/rice), hearthandharvest:peanut and its red/green grapes
# (c:foods, c:foods/fruit, c:foods/berry, c:nuts, c:fruits/grape), rusticdelight:coffee_beans
# (c:crops/coffee). Croptopia's roasted seeds are in no planting tag at all, so no rule sees them.
function Test-IsSeed($id) {
  if ($id -match '_seed$|_sapling$') { return $true }
  if ($id -match '_seeds$' -and $seedSet.Contains($id)) { return $true }
  if ($ownSeedFiled.Contains($id) -and -not $ownFoodFiled.Contains($id)) { return $true }
  return $false
}
# ===== end of the shared Test-IsSeed block =====

# -SelfTest plants: each of the first four is caught by exactly one rule - the
# blacklist (mango_pit), the c:seeds half of Test-IsSeed (pineapple_seeds), the name
# half (a vetted-namespace "_sapling"), and the vetted-namespace filter (an unscanned
# mod). The two milk plants exercise the cost floor: a 1/100-bucket milk no defining
# mod rescues (EXCLUDE everywhere) and a 1/4-bucket milk that only Pam's 1/8 fresh
# milk rescues in c:milk (GATE pamhc2foodcore) and only Croptopia in c:milks.
$selfTestPlants = @('fishofthieves:mango_pit', 'fishofthieves:pineapple_seeds', 'croptopia:selftest_sapling', 'selftestunvetted:fake_fruit', 'croptopia:selftest_milk_drop')
$selfTestGatePlant = 'farmersdelight:selftest_quarter_milk'
if ($SelfTest) {
  foreach ($k in @('fruits', 'fruits/mango', 'fruits/pineapple')) {
    if (-not $tagEntries.ContainsKey($k)) { $tagEntries[$k] = New-Object System.Collections.ArrayList }
    foreach ($p in $selfTestPlants[0..3]) { [void]$tagEntries[$k].Add($p) }
  }
  # exercise the c:seeds half even if Fish of Thieves ever stops filing it there
  [void]$seedSet.Add('fishofthieves:pineapple_seeds')
  # planted into c:drinks/milk: a source of the milk union but not an emit target, so
  # the plants are candidates for c:milk / c:milks rather than "already listed there"
  [void]$tagEntries['drinks/milk'].Add('croptopia:selftest_milk_drop')
  [void]$tagEntries['drinks/milk'].Add($selfTestGatePlant)
  $costData.items['croptopia:selftest_milk_drop'] = @{ cost = 0.01; unit = 'milk_bucket'; why = 'self-test plant' }
  $costData.items[$selfTestGatePlant] = @{ cost = 0.25; unit = 'milk_bucket'; why = 'self-test plant' }
}

# --- categories: dialect tags that mean the same thing.
# 'emit' lists the tags that receive injections: other mods' dialect tags, plus the
# c:foods/<name> tags Bountiful Fares defines as ITS dialect (c:foods/corn,
# c:foods/oranges, ...). Emits are ITEM entries only, never tag references to other
# mods' tags, so the one-directional rule holds: our hand-authored canonical tags
# reference dialect tags, and nothing we write makes a dialect tag reference back.
# (The only refs we emit point at our own pantrywork:gated/* item lists.)
# 'extra' names items that sit in no tag the category reads (a mod that tags
# nothing, or a fruit only filed under a generic parent).
#
# What each emit target may receive is decided by the cost floors in
# tools/cost-floors.json, not here. The reasons behind the numbers (yields read from
# the jars' recipes) live next to each item there; the tricky ones:
#   - Milk splits by container class: bucket 1, Farmer's Delight bottle 1/4, Pam's
#     fresh milk 1/8, Croptopia bottle 1/16, soy milk no milk at all.
#   - Farmer's Delight's knife makes 2 per whole item (porkchop -> 2 bacon, beef -> 2
#     minced_beef, chicken -> 2 chicken_cuts, mutton -> 2 mutton_chops, cod/salmon -> 2
#     slices, the cooked items -> 2 cooked cuts; bacon, patty and cuts then cook 1:1).
#     Farm & Charm's mincer makes 2 bacon / 3 chicken_parts per animal, but minced_beef
#     and lamb_ham 1:1. Ocean's Delight cuts 6 fugu slices per pufferfish and 9 elder
#     guardian slices per slab.
#   - Aquaculture 2.7.21 fillets (FishWeightHandler.registerFishData, weight config off
#     by default): atlantic_halibut 14, pacific_halibut 12, capitaine/arapaima/tuna 10,
#     atlantic_cod/catfish 6, gar/bayad/minecraft:cod 4, muskellunge/tambaqui/
#     red_grouper 3, most others 2, and exactly 1 for atlantic_herring, boulti,
#     synodontis, bluegill, perch and piranha. The cheapest fillet is 1/14 of a fish.
#   - Pam's toast is half a bread + half a butter (skillet -> 2) against Croptopia's
#     whole-bread toast: out of Croptopia's c:toasts (SapperSquad, 2026-09-13).
#   - Refurbished's toast (6 per bread), bread_slice and jams are in no category at
#     all, so no rule is needed to keep them out.
$categories = @(
  @{ name='cheese';         tags=@('cheeses','cheese','foods/cheese');                extra=@('refurbished_furniture:cheese');      emit=@('cheeses','cheese') },
  # CHOCOLATE (0.11.0, D1). The cheese problem untouched until now: four mods ship a plain
  # chocolate bar under three tag spellings with ZERO references between them, and the two
  # spellings players actually use have 32 readers between them - c:chocolates 5 (all
  # Croptopia) and c:chocolatebar 27 (Pam Extended 22, Core 5). The canonical c:foods/chocolate
  # (CORRECTED 2026-12-05: this said 61 and 34. The 34 was never a measurement and it shipped in
  # the 0.11.0 changelog; tools/CountReaders.py measures it, and the 27 beside it was right.)
  # has 0 readers and is judged moot, so it is a SOURCE only, exactly like foods/cheese: both
  # hearthandharvest and create define it, and their bars flow out of it into the spellings that
  # are consumed. Cost-ordered, the four bars are croptopia 0.3125, Pam 1, create 1.35, H&H 2.45,
  # so the dearer bars reach the cheaper tags and Croptopia's 3.2x-cheaper bar does NOT reach
  # c:chocolatebar - the cost floor working as designed, not an oversight.
  #
  # DELIBERATELY NOT IN THIS CATEGORY: Pam's cocoa family (c:cocoapowder, c:crops/cocoabeans) is
  # a different step at a different cost, powder is not a bar; create:chocolate_bucket is LIQUID
  # chocolate (c:buckets/chocolate, also moot); and the ~43 derived dishes across the roster
  # (chocolate cake, pie, muffin, pudding, milk, ice cream, Pam Extended's flavoured bars) are
  # foods CONTAINING chocolate, not chocolate. Pam's own c:chocolatebar holds only the plain bar,
  # so following upstream is also the test: never add an item that mod's own author declined to tag.
  # AnvilCraft's three bars are named as 'extra' because that mod files them in its c:foods
  # CATCH-ALL and in no chocolate tag at all, on either of its lines - so no source reaches them.
  # That is not an author declining to tag them (the test applied to Pam's flavoured bars): it is a
  # mod that does not participate in the vocabulary, which is the case Pantrywork exists for.
  # chocolate_white carries no cocoa_liquor, so it is white chocolate in the real sense; it is
  # included because AnvilCraft treats all three as one family, and it is the single most
  # reversible judgment in D2 - drop this one id to exclude it.
  @{ name='chocolate';      tags=@('chocolates','chocolatebar','foods/chocolate');     extra=@('anvilcraft:chocolate','anvilcraft:chocolate_black','anvilcraft:chocolate_white'); emit=@('chocolates','chocolatebar') },
  @{ name='dough';          tags=@('doughs','dough','foods/dough');                   extra=@('refurbished_furniture:dough');       emit=@('doughs','dough') },
  @{ name='butter';         tags=@('butters','butter','foods/butter');                emit=@('butters','butter') },
  @{ name='milk';           tags=@('milks','milk','drinks/milk');                     emit=@('milks','milk') },
  # CREAM (0.11.0, D2). Not viable before AnvilCraft joined the roster: c:cream was a ONE-MOD tag
  # (Pam's, via its own c:cream -> #c:cream/cream) and the only other cream on the shelf,
  # croptopia:whipping_cream, is 0.015625 against Pam's 0.125 - 8x below the floor on a 1.5x
  # tolerance, with Croptopia filing it in no tag at all so nothing can rescue it. A bridge then
  # wrote an empty file. anvilcraft-neoforge-1.21.1-1.5.5 defines c:foods/cream with its own cream
  # at 1/4, which is DEARER than Pam's, so it passes into c:cream and the bridge finally pays:
  # c:cream has 36 readers (Pam's Extended 35, Core 1), the most of any tag in this family.
  # Both are emit targets because both are read - c:foods/cream has 3, all AnvilCraft's own - but
  # the traffic is one-way on cost: Pam's 1/8 cream is 2x too cheap for AnvilCraft's floor.
  # The 1.20.1 AnvilCraft jar (1.4.0) defines no cream tag, so this is a modern-leg gain.
  @{ name='cream';          tags=@('cream','foods/cream');                            emit=@('cream','foods/cream') },
  # hybrid_delights:salt is in NO tag at all (that jar ships only c:tools/knife), so it is named here;
  # the jar itself is staged in tools/work/jars because Test-IsUnvetted applies to 'extra' ids too.
  #
  # c:dusts/salt (0.8.0 item 7) is the third salt dialect and the one with the most readers: 36
  # recipes (Hearth and Harvest 25, Cultural Delights 7, Cook's Collection 4) against c:salt's 17
  # (Pam's) and c:salts' 46-63 (Croptopia + Meadow). It is defined by Cook's (cookscollection:salt),
  # CD (the same id, optional) and H&H (its own 1/32 salt). THE TRAP: Cook's c:salt and c:salts are
  # literally "#c:dusts/salt", so every entry here is also reachable from those two tags and has to
  # survive their floors - the audit's check 7 judges it there as well. It does survive, and not by
  # luck: the only route in is through Cook's OWN "#c:dusts/salt" reference, which puts
  # cookscollection on the path, and cookscollection's chased floor in both tags is H&H's 1/32 -
  # the cheapest salt in the scanned set - so cookscollection rescues anything this tag can hold.
  @{ name='salt';           tags=@('salts','salt','dusts/salt');                      extra=@('refurbished_furniture:sea_salt','hybrid_delights:salt');    emit=@('salts','salt','dusts/salt') },
  # c:cooking_oil (Cook's Collection / Cultural Delights) joins the UNION but is never an emit target:
  # it has 2 readers and already references Rustic Delight's own tag, so an injection there is a no-op.
  # Reading it is how hearthandharvest / cookscollection / rusticdelight oils reach Pam's c:cookingoil
  # (all three PASS) and c:olive_oils (only Cook's 4-sunflower oil passes Croptopia's 2-olive floor).
  @{ name='oil';            tags=@('olive_oils','cookingoil','cooking_oil');          emit=@('olive_oils','cookingoil') },
  @{ name='stock';          tags=@('stock');  extra=@('farmersdelight:bone_broth');   emit=@('stock') },
  @{ name='pasta';          tags=@('pasta','foods/pasta');                            emit=@('pasta') },
  # Three dialects collide on the meats: FD/official `foods/raw_pork`, Pam's
  # concatenated `rawpork`, and Let's Do Farm & Charm's flat-underscored
  # `raw_pork`. All three names get the union, judged against each tag's own floor:
  # Pam's lists whole vanilla items only; Farm & Charm's c:raw_pork / raw_chicken /
  # cooked_pork / cooked_beef / cooked_chicken already hold its own cuts and dishes.
  @{ name='raw_pork';       tags=@('rawpork','raw_pork','foods/raw_pork');            emit=@('rawpork','raw_pork') },
  @{ name='raw_beef';       tags=@('rawbeef','raw_beef','beef_replacements','foods/raw_beef');   emit=@('rawbeef','raw_beef','beef_replacements') },
  @{ name='raw_chicken';    tags=@('rawchicken','raw_chicken','chicken_replacements','foods/raw_chicken'); emit=@('rawchicken','raw_chicken','chicken_replacements') },
  @{ name='raw_mutton';     tags=@('rawmutton','raw_mutton','foods/raw_mutton');      emit=@('rawmutton','raw_mutton') },
  @{ name='raw_bacon';      tags=@('raw_bacon','foods/raw_bacon');                    emit=@('raw_bacon') },
  @{ name='cooked_pork';    tags=@('cookedpork','cooked_pork','foods/cooked_pork');   emit=@('cookedpork','cooked_pork') },
  @{ name='cooked_beef';    tags=@('cookedbeef','cooked_beef','foods/cooked_beef');   emit=@('cookedbeef','cooked_beef') },
  @{ name='cooked_chicken'; tags=@('cookedchicken','cooked_chicken','foods/cooked_chicken'); emit=@('cookedchicken','cooked_chicken') },
  @{ name='cooked_mutton';  tags=@('cookedmutton','cooked_mutton','foods/cooked_mutton'); emit=@('cookedmutton','cooked_mutton') },
  @{ name='raw_fish';       tags=@('rawfish','fishes','raw_fishes','foods/raw_fish'); emit=@('rawfish','fishes','raw_fishes') },
  @{ name='cooked_fish';    tags=@('cookedfish','cooked_fishes','foods/cooked_fish'); emit=@('cookedfish','cooked_fishes') },
  # c:foods/tomato and c:foods/onion became emit targets in 0.8.0: Rustic Delight overrides Farmer's
  # Delight's baked_cod_stew and fried_rice and narrows their tomato/onion slots to those two FD tags,
  # which nothing but FD ever fills, so Croptopia's and Farm & Charm's tomato and onion were invisible.
  @{ name='tomato';         tags=@('tomatoes','crops/tomato','foods/tomato');         emit=@('tomatoes','crops/tomato','foods/tomato') },
  @{ name='onion';          tags=@('onions','crops/onion','foods/onion');             emit=@('onions','crops/onion','foods/onion') },
  # c:foods/cabbage and c:foods/leafy_green (0.8.0) are Farmer's Delight's own canonical names, and
  # FD's leafy_green is literally #c:foods/cabbage - so no reference carried Croptopia / Farm & Charm
  # cabbage and lettuce into them. Emitting both makes the bridge independent of FD's own chain, the
  # same reason c:flour became an emit target in 0.7.0.
  #
  # foods/leafy_green IS AN EMIT TARGET BUT NOT A SOURCE, since 0.11.0. It used to be both, on the
  # stated assumption that FD fills it alone and fills it with exactly #c:foods/cabbage, which made
  # leafy_green and cabbage synonyms and the conflation harmless. hearthandharvest 1.4.3 falsified
  # that: it also defines c:foods/leafy_green, as exactly [hearthandharvest:hops]. Read as a cabbage
  # SOURCE that put hops into c:cabbage, c:crops/cabbage and c:foods/cabbage - hops is not a cabbage,
  # and no guard catches it, because hops is a real food that clears the floor (1 produce). Only
  # reading the GATE 2 diff caught it.
  #
  # The containment is one-way: every cabbage and lettuce IS a leafy green, so injecting the cabbage
  # union INTO foods/leafy_green stays correct, while reading foods/leafy_green back out does not.
  # Upstream's own hops stays where upstream put it and we propagate it nowhere.
  @{ name='cabbage';        tags=@('cabbage','crops/cabbage','foods/cabbage');        emit=@('cabbage','crops/cabbage','foods/cabbage','foods/leafy_green') },
  @{ name='strawberry';     tags=@('strawberries','strawberry');                      emit=@('strawberries','strawberry') },

  # --- collisions found by auditing every c: tag the bundled mods define ---
  # Note what is deliberately ABSENT as an emit target: c:caramel, c:bread and
  # c:egg are declared by two or more mods with the same members, so they merge
  # at load and need no bridge. c:flour and c:crops/corn used to be on this list
  # too; since 0.7.0 they ARE emitted, because Create's and Refurbished's flour
  # and Bountiful Fares' maize reach them through no mod's own reference (Create
  # flour only reached c:flour when Farm & Charm happened to be installed).
  #
  # Cereals: Croptopia files them under grain/<crop>, Farm & Charm under
  # grains/<crop>s, Farmer's Delight under crops/grain. All three mean cereal.
  @{ name='grain';          tags=@('grain','grains','crops/grain');                   emit=@('grain','grains','crops/grain') },
  @{ name='barley';         tags=@('barley','grain/barley','grains/barleys');         emit=@('grain/barley','grains/barleys') },
  @{ name='oat';            tags=@('oat','grain/oat','grains/oats');                  emit=@('grain/oat','grains/oats') },
  # Bountiful Fares files maize ONLY under c:foods/corn, a name no consumer reads.
  # foods/corn joins both the union and the emits: maize reaches c:crops/corn (and,
  # through Croptopia's own refs, c:corn and c:grain), and Croptopia/F&C corn
  # reaches BF's recipes. croptopia:corn_seed rides in via c:corn and is dropped by
  # Test-IsSeed; bountifulfares:maize_seeds is in no corn tag.
  @{ name='corn';           tags=@('corn','crops/corn','grain/corn','grains/corn','foods/corn'); emit=@('grain/corn','grains/corn','crops/corn','foods/corn') },
  # Croptopia writes snake_case where Pam's concatenates - same juice, two names.
  @{ name='apple_juice';    tags=@('apple_juices','juices/apple_juice','juices/applejuice'); emit=@('juices/apple_juice','juices/applejuice') },
  @{ name='melon_juice';    tags=@('melon_juices','juices/melon_juice','juices/melonjuice'); emit=@('juices/melon_juice','juices/melonjuice') },
  # Croptopia c:toasts vs Pam's c:toast; Croptopia c:ground_pork vs Pam's nested tag.
  @{ name='toast';          tags=@('toast','toasts','toast/toast');                   emit=@('toast','toasts') },
  @{ name='ground_pork';    tags=@('ground_pork','groundmeats/groundpork');           emit=@('ground_pork','groundmeats/groundpork') },
  # We already pull c:cookies into c:foods/cookie; this is the return direction.
  @{ name='cookie';         tags=@('cookies','cookies/cookie','foods/cookie');        emit=@('cookies') },
  # Croptopia, Pam's and BF each declare c:flour directly, but Create's flour lives
  # in c:flours and Refurbished's in no tag at all. Farm & Charm's c:flour ->
  # #c:flours ref was the only link, so without F&C Create's never reached a Pam's or
  # Croptopia recipe. Both names are emitted.
  # foods/flour added 0.11.0 (D2). AnvilCraft is the only mod that defines it, and on the modern
  # leg it is where that mod puts its flour: anvilcraft-neoforge-1.21.1-1.5.5 files
  # anvilcraft:flour into c:foods/flour and c:flour/wheat and has DROPPED plain c:flour, which the
  # 1.20.1 jar (1.4.0) still dual-publishes. Without this source its flour reaches nothing, which
  # is exactly the half of the player report that was right - and c:flour has 94 readers
  # (`python -I tools\CountReaders.py c:flour`), the third-largest tag in the project behind
  # c:dough 132 and c:crops/onion 120, so this is still the single largest bridge in D2.
  # This line said "292 readers, more than any other tag in the project" until 0.12.0: wrong
  # twice over, and the same unmeasured 292 that reached all ten store pages at 0.11.0. The
  # measured 94 sat four lines below it the whole time. Quote CountReaders.py, never arithmetic.
  # flours/wheat added 0.12.0, as a SOURCE only. Kaleidoscope Cookery 1.7.0 moved its flour
  # out of c:flours and into c:flours/wheat, so from 0.11.0 kaleidoscope_cookery:flour sat in
  # NO Pantrywork-bridged tag at all - it reached none of c:flour (94 readers), c:flours or
  # c:foods/flour, having been in c:flours through 0.10.0. Proven in game on dev boot 2, not
  # inferred. Adding the path as a source cannot tighten anything: floors are declared per
  # EMIT TARGET from that target's definers, and KC defines none of the three targets, so it
  # states no floor on any of them. The only new union member is kaleidoscope_cookery:flour -
  # create:wheat_flour and hearthandharvest:flour are in that leaf too but already arrive via
  # c:flours. Emitting INTO flours/wheat is the reciprocal half and is deliberately separate:
  # it asserts the item IS wheat flour, and this family is not uniformly wheat.
  # BOTH wheat leaves are sources, because the two legs spell it differently and the first cut
  # of this fix only added the plural one and silently left the Forge leg still broken:
  #   modern   KC 1.7.0 files its flour in c:floursS/wheat     (anvilcraft uses c:flour/wheat)
  #   1.20.1   KC 1.7.0 files it in forge:flour/wheat, singular, alongside create and anvilcraft
  # Adding only `flours/wheat` fixed modern and changed nothing on forge - the payload diff was
  # empty, which looked like "correctly unaffected" and was actually the bug surviving. Each leaf
  # is a no-op on the leg that does not use it, so naming both is free.
  @{ name='flour';          tags=@('flour','flours','flour/flour','foods/flour','flours/wheat','flour/wheat'); extra=@('refurbished_furniture:wheat_flour'); emit=@('flours','flour','foods/flour') },
  # FLOUR, WHEAT LEAF (half two of the c:flours/wheat fix). The flour category above emits its
  # whole union, and that union is NOT uniformly wheat: Pam's flouritem is '1 c:flour_plants'
  # (potato, apple, acorn, 20-odd more), Croptopia's is '2 flourable grain', Bountiful Fares' is
  # '1 wheat OR maize'. Emitting that union into a wheat leaf would assert something false, and
  # THE COST FLOOR CANNOT CATCH IT - Croptopia's 2 and Pam's 1 are DEARER than the floor, so both
  # would sail through. Price is not identity.
  #
  # So this is a separate, narrow category whose SOURCES are the two wheat leaves themselves, and
  # its union is therefore the identity filter: upstream has already curated these tags to wheat,
  # and every member is provably wheat by its own recipe - create:wheat_flour (milling wheat),
  # hearthandharvest:flour (cutting board, 1 wheat -> 2), kaleidoscope_cookery:flour (millstone,
  # 1 wheat -> 1), anvilcraft:flour (item_crush of #c:crops/wheat). H&H drawing that line for us
  # is visible in its own files: flour goes in the leaf, corn_meal stays in the parent c:flours.
  # The one 'extra' is refurbished_furniture:wheat_flour, in no shared tag at all (the same reason
  # the flour category has to name it) and 3 wheat in a bowl by its own recipe.
  #
  # BOTH LEAVES ARE EMITTED INTO although each is dead on one leg, because the legs spell it the
  # other way round: on 1.21 c:flours/wheat has 5 readers (Create 3, KC 2) and c:flour/wheat has
  # 0; on 1.20.1 forge:flour/wheat has the 5 and forge:flours/wheat has 0. One category serves
  # both legs, so the unread spelling on each leg is the price of the read one - the same
  # reciprocity already recorded for c:foods/flour in cost-floors.json.
  #
  # NOT included, and worth saying: farm_and_charm:flour IS provably wheat (mincer, 1 wheat -> 4)
  # but at 1/4 it is four times too cheap against KC's floor of 1, so the floor excludes it -
  # correctly, since letting it in would buy every wheat recipe at a quarter price.
  @{ name='flour_wheat';    tags=@('flours/wheat','flour/wheat');                     extra=@('refurbished_furniture:wheat_flour'); emit=@('flours/wheat','flour/wheat') },
  @{ name='rice_grain';     tags=@('rice','crops/rice');                              emit=@('rice') },
  @{ name='vegetables';     tags=@('vegetables','foods/vegetable');                   emit=@('vegetables') },
  @{ name='fruits';         tags=@('fruits','foods/fruit');                           emit=@('fruits') },

  # --- per-fruit leaf tags (0.7.0) ---
  # Croptopia's c:<fruit>s tags reference c:fruits/<fruit>, so emitting into the
  # leaf reaches every Croptopia recipe for that fruit. Bountiful Fares names the
  # same fruits c:foods/<fruit>s. Fish of Thieves files its fruit only under the
  # generic c:foods/fruit + c:fruits/sweet, so its per-fruit members are named via
  # 'extra' - and ONLY whole fruit: half_pineapple (a portion) and raw_mango
  # (unripe) stay generic-fruit only; mango_pit is a seed (blacklisted).
  @{ name='banana';         tags=@('bananas','fruits/banana','crops/banana');         extra=@('fishofthieves:banana');  emit=@('fruits/banana') },
  @{ name='coconut';        tags=@('coconuts','fruits/coconut','crops/coconut');      extra=@('fishofthieves:coconut'); emit=@('fruits/coconut') },
  @{ name='mango';          tags=@('mangos','fruits/mango','crops/mango');            extra=@('fishofthieves:mango');   emit=@('fruits/mango') },
  @{ name='pineapple';      tags=@('pineapples','fruits/pineapple','crops/pineapple'); extra=@('fishofthieves:pineapple','fishofthieves:crownless_pineapple'); emit=@('fruits/pineapple') },
  @{ name='orange';         tags=@('oranges','fruits/orange','foods/oranges');        emit=@('fruits/orange','foods/oranges') },
  @{ name='lemon';          tags=@('lemons','fruits/lemon','foods/lemons');           emit=@('fruits/lemon','foods/lemons') },
  @{ name='plum';           tags=@('plums','fruits/plum','foods/plums');              emit=@('fruits/plum','foods/plums') },
  @{ name='elderberry';     tags=@('elderberries','fruits/elderberry','foods/elderberries'); emit=@('fruits/elderberry','foods/elderberries') },
  # --- blueberry (0.8.0, sixth player report) ---
  # Croptopia and Hearth and Harvest ALREADY interoperate both ways and nothing here changes
  # that: Croptopia's own c:blueberries references #c:fruits/blueberry, which H&H fills with
  # its own blueberries, so each mod's berry is already in the other's recipes. The mod that
  # is missing is Oh The Biomes We've Gone: its blueberries sit in its OWN c:foods/berry
  # (sole member), minecraft:fox_food, biomeswevegone:dye/makes_blue and
  # sereneseasons:summer_crops, and in no blueberry dialect at all. Named via 'extra' for
  # exactly that reason, like Fish of Thieves' fruit.
  # THE REAL FIX IS `c:fruits/blueberry` - 5 Hearth and Harvest readers (blueberry_muffin,
  # blueberry_pie, cooking/blueberry_jam, stomping/blueberry_juice, blueberry_crate) plus,
  # through Croptopia's own ref above, its 3 c:blueberries readers (blueberry_jam,
  # blueberry_seed, shaped_scones). The `blueberries` emit is BELT AND BRACES, not a recipe
  # fix: every Croptopia build that reads c:blueberries also carries that #c:fruits/blueberry
  # reference, so nothing new is unlocked by it - it only stops the bridge depending on
  # Croptopia's own reference, the same reason c:flour and c:foods/cabbage became emit targets.
  # DO NOT ADD `c:blueberry` (SINGULAR). It is Croptopia's SEED tag - its file is
  # [croptopia:blueberry_seed, #c:seeds/blueberry] - exactly like c:strawberry. It has zero
  # recipe readers, and so do c:crops/blueberry, c:seeds/blueberry, c:blueberry_seeds,
  # c:blueberry_jams, c:jams/blueberry_jam and c:storage_blocks/blueberry (measured over all
  # 38 scanned jars), so an injection into any of them would be a no-op. c:crops/blueberry is
  # read here only as a union SOURCE, for the same reason crops/banana and crops/mango are.
  @{ name='blueberry';      tags=@('blueberries','fruits/blueberry','crops/blueberry'); extra=@('biomeswevegone:blueberries'); emit=@('fruits/blueberry','blueberries') },
  # A walnut is a nut to Croptopia (c:nuts/walnut) - follow that, not a fruit tag.
  @{ name='walnut';         tags=@('walnuts','nuts/walnut','foods/walnuts');          emit=@('nuts/walnut','foods/walnuts') },

  # --- Brewin' & Chewin' preserves into Pam's per-flavour jelly slots (0.7.0) ---
  # B&C's preserves are untagged. They cost MORE than Pam's jelly (3 fruit + sugar
  # in a cooking pot, bottle returned, vs Pam's juice-of-2 + sugar), so this is the
  # safe direction. Refurbished's jams (1 berry in a frying pan, no sugar) are
  # never added anywhere.
  @{ name='sweetberry_jelly'; tags=@('jellies/sweetberryjelly'); extra=@('brewinandchewin:sweet_berry_jam');      emit=@('jellies/sweetberryjelly') },
  @{ name='glowberry_jelly';  tags=@('jellies/glowberryjelly');  extra=@('brewinandchewin:glow_berry_marmalade'); emit=@('jellies/glowberryjelly') },
  @{ name='apple_jelly';      tags=@('jellies/applejelly');      extra=@('brewinandchewin:apple_jelly');          emit=@('jellies/applejelly') }
)

# --- forward sanitization -------------------------------------------------
# Some canonical tags cannot simply reference the dialect tags they bridge, because
# a datapack tag reference cannot subtract members:
#   - produce tags that mix planting seeds in with the food (Croptopia's c:vegetables
#     holds lettuce AND lettuce_seed), and Pam's melon/pumpkin blocks;
#   - dialect tags holding items below the canonical tag's cost floor (Croptopia's
#     1/16 bottle in c:milks, Farm & Charm's 1/15-wheat dough in c:doughs, its 1/45-
#     wheat farmers_bread in c:bread, its 1/9-chicken roasted_chicken in c:cooked_chicken).
# For these we enumerate item-by-item into `pantrywork:bridged/<name>`, judged
# against the canonical tag named in 'judgeAs', and the hand-authored canonical file
# references `#pantrywork:bridged/<name>`. The same enumeration drops blacklisted
# blocks and unvetted namespaces.
#
# Cost of doing it this way: an item added by a future version of the upstream mod
# is not picked up until this generator is re-run (and needs a cost in
# cost-floors.json before it can be). That is the accepted trade - a stale entry is
# invisible, a seed or a too-cheap item in a food recipe is a bug. The hand-authored
# canonical files must NOT also reference these source tags, or what was dropped
# comes straight back in through that reference.
#
# Why `pantrywork:bridged/<name>` and not the canonical file itself: two files at the
# same path inside one jar cannot merge the way two datapacks can - Gradle rightly
# refuses to package a duplicate - and the canonical file stays hand-authored.
# The role tags (pantrywork:food_component/*) reference the dialect tags directly
# where they need the full membership (starch -> #c:pasta, #c:bread): a role is our
# own classification, not a recipe slot with a floor.
$forwardSanitized = @(
  @{ target = 'vegetable';            sources = @('vegetables');                     judgeAs = 'c:foods/vegetable' },
  @{ target = 'fruit';                sources = @('fruits', 'strawberries');         judgeAs = 'c:foods/fruit' },
  @{ target = 'drinks_milk';          sources = @('milk', 'milks');                  judgeAs = 'c:drinks/milk' },
  # Refurbished's dough is in no upstream tag (the dough category names it via 'extra'),
  # so it is named here too, or c:foods/dough would lose it with the old #c:doughs ref
  @{ target = 'foods_dough';          sources = @('doughs', 'dough');                judgeAs = 'c:foods/dough'; extra = @('refurbished_furniture:dough') },
  @{ target = 'foods_pasta';          sources = @('pasta');                          judgeAs = 'c:foods/pasta' },
  @{ target = 'foods_bread';          sources = @('bread');                          judgeAs = 'c:foods/bread' },
  @{ target = 'foods_cooked_chicken'; sources = @('cookedchicken', 'cooked_chicken'); judgeAs = 'c:foods/cooked_chicken' },
  # 0.8.0: the raw side of the chicken, for the same reason - Kaleidoscope Cookery lists ONLY the whole
  # vanilla chicken in its own c:foods/raw_chicken (its 1/3 cut small meats live in c:raw_meats), so that
  # tag's floor is a whole chicken and Farm & Charm's 1/3 chicken_parts has to be gated on Farmer's Delight.
  @{ target = 'foods_raw_chicken'; sources = @('rawchicken', 'raw_chicken', 'chicken_replacements'); judgeAs = 'c:foods/raw_chicken' },
  # 0.9.0: the other three raw meats, for exactly the reason the rule exists. Pam's Food Extended files
  # four tofu meat analogues (tofeak / tofiken / tofutton / tofacon) into Pam's OWN c:rawbeef, c:rawpork
  # and c:rawmutton. Each is mixing bowl + firm tofu + soy sauce + a flavouring, and firm tofu is a
  # pressed soybean, so the chain contains no meat at any step and each costs 0 meat. The hand files used
  # to carry a live '#c:rawbeef' / '#c:rawpork' / '#c:rawmutton' ref, which delivered all four into the
  # canonical tags - and on into c:foods/raw_meat - unconditionally and free, under every real floor
  # (Farmer's Delight 1/2, Kaleidoscope Cookery 1/3, the platform's whole 1). AuditRoles check 7 caught it
  # as six EXCLUDE failures. Enumerating the dialects here judges every member instead, so the analogues
  # are dropped and the real meats keep their verdicts. Chicken was already done at 0.8.0, above.
  # Tradeoff taken knowingly, the same one 0.8.0 took for chicken and the OPPOSITE of the raw_fishes entry
  # below: a full enumeration means an UNSCANNED mod's raw beef sitting in c:rawbeef or c:raw_beef no longer
  # reaches the canonical tag on its own - it has to be added to tools/work/jars and judged first. Nothing
  # is lost from the current set (the report shows 2 members each and zero dropped unvetted), and letting an
  # unjudged item through is the dilution hole the cost floor exists to close. The fish entry keeps live refs
  # instead only because minecraft:pufferfish reaches c:foods/raw_fish through c:rawfish/c:fishes.
  @{ target = 'foods_raw_beef';   sources = @('rawbeef', 'raw_beef');     judgeAs = 'c:foods/raw_beef' },
  @{ target = 'foods_raw_pork';   sources = @('rawpork', 'raw_pork');     judgeAs = 'c:foods/raw_pork' },
  # 0.13.0: the COOKED side of the pork, for the same reason, and found by the same guard. The raw
  # side was enumerated at 0.9.0 and the cooked side was left on live '#c:cookedpork' /
  # '#c:cooked_pork' refs under the invariant stated for raw_fishes above: "nothing dropped here may
  # come back via those refs - re-check this line if a future jar moves a cheap cut into them".
  # My Nether's Delight's 1.20.1 backport is that jar. It defines forge:cooked_pork as
  # #forge:cooked_hoglin -> #mynethersdelight:cooked_hoglin, and that compat tag lists
  # nethersdelight:hoglin_sirloin - an item of the ORIGINAL Nether's Delight, which is on no shelf
  # of ours. The generator dropped it unvetted, as it does every foreign id; the live ref then
  # carried it into the canonical tag anyway, with no cost and so no verdict. AuditRoles check 7
  # caught it as one FAIL UNKNOWN, which is the fourth time the walk-every-path audit has caught
  # what the generator's own candidate list could not see. Enumerating judges every member instead.
  # Same tradeoff as its three siblings, taken knowingly: an UNSCANNED mod's cooked pork sitting in
  # c:cookedpork or c:cooked_pork no longer reaches the canonical tag on its own - it has to be
  # added to tools/work/jars and judged first. Nothing is lost from the current set.
  @{ target = 'foods_cooked_pork'; sources = @('cookedpork', 'cooked_pork'); judgeAs = 'c:foods/cooked_pork' },
  @{ target = 'foods_raw_mutton'; sources = @('rawmutton', 'raw_mutton'); judgeAs = 'c:foods/raw_mutton' },
  # 0.8.0, then WIDENED at 0.9.0. It began as a deliberate partial: only the c:raw_fishes dialect was
  # enumerated, because Kaleidoscope Cookery's sashimi is 1/3 of a fish (chopping board, 1 cod -> 3) and
  # reached c:raw_fishes through KC's own ref to its c:foods/tropical_fish, so a hand ref from
  # c:foods/raw_fish straight to #c:raw_fishes delivered it unconditionally, below the platform's own
  # whole-cod floor. The hand file kept LIVE #c:rawfish and #c:fishes refs, under this invariant:
  # "nothing dropped here may come back via those two refs - re-check this line if a future jar moves a
  # cheap cut into c:rawfish/c:fishes". Pam's Food Extended is exactly that jar. It files its 0-cost
  # tofish (mixing bowl + firm tofu + soy sauce + kelp -> 2, no fish at any step) into its OWN c:rawfish,
  # so the live ref carried it straight into the canonical tag for free - the invariant violated by the
  # case it warned about. So all three fish dialects are enumerated now and the hand file holds neither
  # live ref. Nothing vanilla is lost: the PLATFORM's own c:foods/raw_fish lists cod, salmon,
  # tropical_fish AND pufferfish directly (read out of neoforge-21.1.247-universal.jar), so the live refs
  # were never what delivered them. The container keeps the name 'raw_fishes' on purpose even though it
  # now covers all three dialects: eight test suites assert the tag id
  # pantrywork:bridged/raw_fishes, and a rename would invalidate them for nothing.
  @{ target = 'raw_fishes'; sources = @('raw_fishes', 'rawfish', 'fishes'); judgeAs = 'c:foods/raw_fish' }
)

# ============================================================================
# Plan everything in memory first; nothing on disk changes unless the plan is clean.
# ============================================================================
$utf8NoBom = New-Object Text.UTF8Encoding($false)
$report = New-Object Text.StringBuilder
$verdictLog = New-Object System.Collections.ArrayList
$problems = New-Object System.Collections.ArrayList
$planFiles = [ordered]@{}      # path relative to $genRoot -> @{ items = [...]; refs = [...] }
$gateSets = @{}                # gate key -> sorted gate mod ids
$unvettedTotal = New-Object System.Collections.Generic.HashSet[string]

# Judges candidate items for one target. Returns pass (ids), gated (key -> ids), and
# writes GATE / EXCLUDE / rescued-PASS lines into the report.
function Split-ByVerdict([string]$judgeTag, $candidates, [string]$label) {
  $res = @{ pass = New-Object System.Collections.ArrayList; gated = [ordered]@{} }
  foreach ($x in ($candidates | Sort-Object)) {
    $v = Get-CostVerdict $costData $judgeTag $x
    switch ($v.verdict) {
      'PASS'     { [void]$res.pass.Add($x); if ($v.detail -match 'rescued|rescues') { [void]$verdictLog.Add("PASS     $label <- $x : $($v.detail)") } }
      'MOOT'     { [void]$res.pass.Add($x) }
      'GATE'     {
        $key = Get-GateKey $v.gates
        $gateSets[$key] = $v.gates
        if (-not $res.gated.Contains($key)) { $res.gated[$key] = New-Object System.Collections.ArrayList }
        [void]$res.gated[$key].Add($x)
        [void]$verdictLog.Add("GATE     $label <- $x [only with $($v.gates -join ' or ')] : $($v.detail)")
      }
      'EXCLUDE'  { [void]$verdictLog.Add("EXCLUDE  $label <- $x : $($v.detail)") }
      default    { [void]$problems.Add("$($v.verdict): $label <- $x : $($v.detail)") }
    }
  }
  return $res
}

# Adds a base file plus one overlay file per gate set to the plan.
function Add-PlannedTag([string]$baseRel, [string]$gatedPathPrefix, $split) {
  $refs = @()
  foreach ($key in $split.gated.Keys) {
    # MINECRAFT 1.20.1 HAS NO PACK OVERLAYS, so a GATEd entry cannot be shipped conditionally
    # there: vanilla gained overlays in 1.20.2 (pack format 18) and NeoForge's conditional
    # variety is 1.20.5+, while 1.20.1 is format 15. Shipping these UNconditionally would put
    # an item below the floor into a tag whenever its rescuer is absent, which is the whole
    # thing the floor exists to stop - so they are dropped instead. Dropping is the safe
    # direction: the item is simply not bridged on that line, and the report names each one.
    if ($Platform -eq 'forge1201') {
      foreach ($gi in $split.gated[$key]) { [void]$gateDropped.Add("$gatedPathPrefix <- $gi (would need: $key)") }
      continue
    }
    # The tag id carries the gate key (tag ids are global: two gate sets on one target need
    # distinct ids). The overlay DIRECTORY gets a short numbered name once every gate set
    # is known - "<gate:key>" is resolved in the write loop.
    $refs += "#pantrywork:gated/$key/$gatedPathPrefix"
    $overlayRel = "<gate:$key>\data\pantrywork\tags\$TagSeg\gated\$key\$($gatedPathPrefix -replace '/','\').json"
    $planFiles[$overlayRel] = @{ items = @($split.gated[$key]); refs = @() }
  }
  if ($split.pass.Count -eq 0 -and $refs.Count -eq 0) { return $false }
  $planFiles[$baseRel] = @{ items = @($split.pass); refs = $refs }
  return $true
}

[void]$report.AppendLine("=== platform convention tags ===")
[void]$report.AppendLine("  neoforge $($platformNeo.version)$(if ($platformNeo.exact) { " (the gradle.properties pin)" } else { " (gradle.properties pins $($platformNeo.pinned); that build is not in the gradle cache, so the newest cached build on the same line was used)" })")
[void]$report.AppendLine("")

foreach ($cat in $categories) {
  $union = New-Object System.Collections.Generic.HashSet[string]
  foreach ($t in $cat.tags) {
    foreach ($i in (Resolve-Tag $t (New-Object System.Collections.Generic.HashSet[string]))) { [void]$union.Add($i) }
  }
  if ($cat.extra) { foreach ($i in $cat.extra) { [void]$union.Add($i) } }
  $blocked = @($blacklist | Where-Object { $union.Contains($_) })
  foreach ($b in $blacklist) { [void]$union.Remove($b) }
  # Seeds removed from a CATEGORY union used to be invisible in the report (only the
  # forward-sanitized section logged them), which is how 0.8.0's two corn kernels could
  # ship without anyone reading a line about them. Logged per category since the B1 fix.
  $seedsDropped = @($union | Where-Object { Test-IsSeed $_ } | Sort-Object)
  foreach ($s in $seedsDropped) { [void]$union.Remove($s) }
  $unvetted = @($union | Where-Object { Test-IsUnvetted $_ } | Sort-Object)
  foreach ($u in $unvetted) { [void]$union.Remove($u); [void]$unvettedTotal.Add($u) }
  [void]$report.AppendLine("[$($cat.name)] union: $(($union | Sort-Object) -join ', ')")
  if ($blocked.Count) { [void]$report.AppendLine("  blacklisted: $($blocked -join ', ')") }
  if ($seedsDropped.Count) { [void]$report.AppendLine("  dropped seeds: $($seedsDropped -join ', ')") }
  if ($unvetted.Count) { [void]$report.AppendLine("  dropped unvetted: $($unvetted -join ', ')") }
  foreach ($t in $cat.emit) {
    if (-not $tagEntries.ContainsKey($t)) { [void]$report.AppendLine("  $t : tag not defined by any source, skipped"); continue }
    # Skip only items the target tag lists DIRECTLY. Skipping everything the tag
    # merely reaches (0.6.0 did) made a bridge depend on a third mod's reference:
    # croptopia:dough reached Pam's c:dough only through Farm & Charm's
    # c:dough -> #c:doughs, so uninstalling F&C silently broke Croptopia dough in
    # Pam's recipes. A duplicate entry costs nothing (tag loading de-duplicates).
    # Items already in the tag, which are never re-injected.
    #
    # BOTH PLATFORMS resolve references here, under the "already present" rule: follow a
    # reference only when EVERY definer of the referenced tag also defines the parent. A mod
    # that files items behind its own sub-tag (Rustic Delight keeps its bell-pepper slices in
    # forge:vegetables/bell_pepper and references that from forge:vegetables) leaves them out
    # of the literal list, so without this we re-inject what the tag already holds. In game
    # that adds nothing; on paper it makes Pantrywork the author of a path it did not create,
    # and the dilution guard rightly reports it against us.
    #
    # 1.21 ran on the LITERAL entry list until 0.11.0. The rule was written for the forge1201
    # port and deliberately not switched on here, because it rewrites 62 files of a PUBLISHED
    # payload and moves the verdicts - a decision about a shipped build, not a porting detail
    # (docs/FORGE-1201.md: "do not slip it in with the port"). 0.11.0 is the regeneration
    # release that closes it, as a changelog entry rather than a silent change. Leaving it open
    # meant the two platforms judged the same item by different rules, which is a bug report
    # nobody can reproduce.
    #
    # What moves is ATTRIBUTION, not reach: every item this now skips is one the target tag
    # already reaches through its own definers' references, so no recipe loses an ingredient.
    # The "every definer" half is what keeps that true - following a reference that only SOME
    # definers write would make our skip depend on a third mod staying installed, which is how
    # 0.6.0 broke Croptopia dough in Pam's recipes when Farm & Charm was uninstalled.
    $direct = New-Object System.Collections.Generic.HashSet[string]
    $owners = if ($definers.ContainsKey("c:$t")) { @($definers["c:$t"]) } else { @() }
    foreach ($x in (Resolve-TagOwned $t (New-Object System.Collections.Generic.HashSet[string]) $owners)) { [void]$direct.Add($x) }
    $candidates = @($union | Where-Object { -not $direct.Contains($_) })
    if ($candidates.Count -eq 0) { [void]$report.AppendLine("  c:$t : nothing to inject"); continue }
    $split = Split-ByVerdict "c:$t" $candidates "c:$t"
    $gatedIds = @(); foreach ($k in $split.gated.Keys) { $gatedIds += $split.gated[$k] }
    $excluded = @($candidates | Where-Object { $split.pass -notcontains $_ -and $gatedIds -notcontains $_ } | Sort-Object)
    if ($excluded.Count) { [void]$report.AppendLine("  c:$t : EXCLUDED below the cost floor: $($excluded -join ', ')") }
    $wrote = Add-PlannedTag "data\$SharedNs\tags\$TagSeg\$($t -replace '/','\').json" "c/$t" $split
    if (-not $wrote) { [void]$report.AppendLine("  c:$t : nothing to inject"); continue }
    if ($split.pass.Count) { [void]$report.AppendLine("  c:$t += $(($split.pass | Sort-Object) -join ', ')") }
    foreach ($k in $split.gated.Keys) { [void]$report.AppendLine("  c:$t += (GATED, only with $($gateSets[$k] -join ' or ')) $($split.gated[$k] -join ', ')") }
  }
  [void]$report.AppendLine("")
}

[void]$report.AppendLine("=== forward-sanitized (pantrywork:bridged/*) ===")
foreach ($fs in $forwardSanitized) {
  $members = New-Object System.Collections.Generic.HashSet[string]
  foreach ($s in $fs.sources) {
    foreach ($i in (Resolve-Tag $s (New-Object System.Collections.Generic.HashSet[string]))) { [void]$members.Add($i) }
  }
  if ($fs.extra) { foreach ($i in $fs.extra) { [void]$members.Add($i) } }
  $dropped = @($members | Where-Object { Test-IsSeed $_ } | Sort-Object)
  foreach ($d in $dropped) { [void]$members.Remove($d) }
  $blocked = @($blacklist | Where-Object { $members.Contains($_) })
  foreach ($b in $blacklist) { [void]$members.Remove($b) }
  $unvetted = @($members | Where-Object { Test-IsUnvetted $_ } | Sort-Object)
  foreach ($u in $unvetted) { [void]$members.Remove($u); [void]$unvettedTotal.Add($u) }
  if ($members.Count -eq 0) { [void]$report.AppendLine("  pantrywork:bridged/$($fs.target) : no members resolved, skipped"); continue }
  $label = "pantrywork:bridged/$($fs.target) ($($fs.judgeAs))"
  $split = Split-ByVerdict $fs.judgeAs @($members) $label
  $gatedIds = @(); foreach ($k in $split.gated.Keys) { $gatedIds += $split.gated[$k] }
  $excluded = @($members | Where-Object { $split.pass -notcontains $_ -and $gatedIds -notcontains $_ } | Sort-Object)
  [void](Add-PlannedTag "data\pantrywork\tags\$TagSeg\bridged\$($fs.target).json" "bridged/$($fs.target)" $split)
  [void]$report.AppendLine("  pantrywork:bridged/$($fs.target) <- $($split.pass.Count) items from $($fs.sources -join ', ') (judged as $($fs.judgeAs)); dropped $($dropped.Count) seed(s): $($dropped -join ', ')")
  if ($blocked.Count) { [void]$report.AppendLine("    blacklisted: $($blocked -join ', ')") }
  if ($unvetted.Count) { [void]$report.AppendLine("    dropped unvetted: $($unvetted -join ', ')") }
  if ($excluded.Count) { [void]$report.AppendLine("    EXCLUDED below the cost floor: $($excluded -join ', ')") }
  foreach ($k in $split.gated.Keys) { [void]$report.AppendLine("    GATED, only with $($gateSets[$k] -join ' or '): $($split.gated[$k] -join ', ')") }
}
[void]$report.AppendLine("")

# --- defining-mod coverage: a scanned jar that defines a judged tag must have a floor ---
[void]$report.AppendLine("=== defining mods per judged tag (scanned jars) ===")
foreach ($tid in ($costData.tags.Keys | Sort-Object)) {
  $t = $costData.tags[$tid]
  if ($t.moot) { continue }
  $mods = if ($definers.ContainsKey($tid)) { @($definers[$tid] | Sort-Object) } else { @() }
  foreach ($p in (Test-DefinerCoverage $costData $tid $mods)) { [void]$problems.Add("STALE FLOORS: $p") }
  foreach ($p in (Test-FloorDefiners $costData $tid $mods)) { [void]$problems.Add("FICTIONAL FLOOR: $p") }
  $undetected = @($t.floors.Keys | Where-Object { $mods -notcontains $_ })
  $note = if ($undetected.Count) { "   (declared but in no scanned jar: $($undetected -join ', '))" } else { '' }
  [void]$report.AppendLine("  ${tid}: $($mods -join ', ')$note")
}
[void]$report.AppendLine("")

# --- pack.mcmeta: one conditional overlay per gate set, for both loaders ---
# Overlay directories are numbered in sorted gate-key order (pantrywork_gate_1, _2, ...).
# Naming them after every mod id AND repeating that key in the tag path pushed generated
# paths past Windows' 260-character MAX_PATH as soon as the tree was copied one level
# deeper than the repo. pack.mcmeta shows each directory's mods next to its name.
$gateKeys = if ($Platform -eq 'forge1201') { @() } else { @($gateSets.Keys | Sort-Object) }
$dirOf = @{}; $gateIndex = 0
foreach ($key in $gateKeys) { $gateIndex++; $dirOf[$key] = "pantrywork_gate_$gateIndex" }
$neoEntries = @(); $fabEntries = @()
foreach ($key in $gateKeys) {
  $mods = @($gateSets[$key])
  $dir = $dirOf[$key]
  if ($dir -notmatch '^[-_a-zA-Z0-9.]+$') { [void]$problems.Add("overlay directory name '$dir' is not a legal pack overlay name"); continue }
  # Each loader's condition names the canonical rescuers plus that loader's aliases (modAliases in
  # cost-floors.json): on Fabric a croptopia gate must also open for croptopia-refabricated.
  $neoMods = @(Get-LoaderModIds $costData $mods 'neoforge')
  $fabMods = @(Get-LoaderModIds $costData $mods 'fabric')
  $neoParts = @($neoMods | ForEach-Object { '{ "type": "neoforge:mod_loaded", "modid": "' + $_ + '" }' })
  $fabValues = (@($fabMods | ForEach-Object { '"' + $_ + '"' }) -join ', ')
  $neoCond = if ($neoMods.Count -eq 1) { $neoParts[0] } else { '{ "type": "neoforge:or", "values": [ ' + ($neoParts -join ', ') + ' ] }' }
  $fabCond = if ($fabMods.Count -eq 1) { '{ "condition": "fabric:all_mods_loaded", "values": [' + $fabValues + '] }' } else { '{ "condition": "fabric:any_mods_loaded", "values": [' + $fabValues + '] }' }
  $neoEntries += "      {`n        ""neoforge:conditions"": [ $neoCond ],`n        ""formats"": [48, 1000],`n        ""min_format"": 48,`n        ""max_format"": 1000,`n        ""directory"": ""$dir""`n      }"
  $fabEntries += "      {`n        ""directory"": ""$dir"",`n        ""condition"": $fabCond`n      }"
}
# The "pack" section is mandatory: Fabric reads a jar's own pack.mcmeta whenever one
# exists, and vanilla drops a pack whose metadata has no "pack" section. The vanilla
# "overlays" key is unconditional and must never be used here.
if ($Platform -eq 'forge1201') {
  # 1.20.1 is pack_format 15. supported_formats / min_format / max_format are later additions,
  # and there is no overlay mechanism at all on this line, so this is the minimum the game
  # accepts and the only thing it would read.
  $mcmeta = "{`n  ""pack"": {`n    ""description"": ""Pantrywork"",`n    ""pack_format"": 15`n  }`n}`n"
} else {
  $mcmeta = "{`n  ""pack"": {`n    ""description"": ""Pantrywork"",`n    ""pack_format"": 48,`n    ""supported_formats"": [48, 1000],`n    ""min_format"": 48,`n    ""max_format"": 1000`n  },`n" +
          "  ""neoforge:overlays"": {`n    ""entries"": [`n$($neoEntries -join ",`n")`n    ]`n  },`n" +
          "  ""fabric:overlays"": {`n    ""entries"": [`n$($fabEntries -join ",`n")`n    ]`n  }`n}`n"
}

[void]$report.AppendLine("=== COST-FLOOR VERDICTS (tolerance $($costData.tolerance)x; ratio = floor / cost; every GATE and EXCLUDE, and every PASS that needed a rescue) ===")
foreach ($l in ($verdictLog | Sort-Object -Unique)) { [void]$report.AppendLine("  $l") }
if ($gateKeys.Count -eq 0) { [void]$report.AppendLine("  overlays: none") }
if ($gateDropped.Count) {
  [void]$report.AppendLine("  DROPPED - this platform has no pack overlays, so these conditional swaps cannot ship:")
  foreach ($g in ($gateDropped | Sort-Object -Unique)) { [void]$report.AppendLine("    $g") }
}
foreach ($key in $gateKeys) { [void]$report.AppendLine("  overlay $($dirOf[$key]) (tags pantrywork:gated/$key/...) applies while any of these is loaded: $($gateSets[$key] -join ', ')") }
[void]$report.AppendLine("")
[void]$report.AppendLine("=== vetted namespaces (assets/<ns>/lang in a scanned jar, + minecraft) ===")
[void]$report.AppendLine("  $(($vettedNs | Sort-Object) -join ', ')")
[void]$report.AppendLine("  dropped unvetted (all categories): $(if ($unvettedTotal.Count) { ($unvettedTotal | Sort-Object) -join ', ' } else { 'none' })")

if ($problems.Count) {
  "GENERATION STOPPED - nothing was written ($($problems.Count) problem(s)):"
  $problems | Sort-Object -Unique | ForEach-Object { "  $_" }
  if ($SelfTest) { Remove-Item $selfTestDir -Recurse -Force }
  exit 1
}

# --- write the plan ---
# forge1201 writes ONE self-contained tree (generated + translated hand layer), so the whole
# root is cleared: leaving last run's translated hand files in place makes the collision check
# fire against the generator's own previous output.
if ($Platform -eq 'forge1201' -and (Test-Path $genRoot)) { Remove-Item $genRoot -Recurse -Force }
if (Test-Path $outDir) { Remove-Item $outDir -Recurse -Force }
if (Test-Path $bridgedDir) { Remove-Item $bridgedDir -Recurse -Force }
Get-ChildItem $genRoot -Directory -Filter 'pantrywork_gate_*' -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item $_.FullName -Recurse -Force }
foreach ($rel in $planFiles.Keys) {
  $f = $planFiles[$rel]
  $lines = @($f.items | Sort-Object | ForEach-Object { "    { ""id"": ""$_"", ""required"": false }" })
  $lines += @($f.refs | Sort-Object | ForEach-Object { "    { ""id"": ""$_"", ""required"": false }" })
  $outRel = $rel
  if ($rel -match '^<gate:([^>]+)>(.*)$') { $outRel = $dirOf[$matches[1]] + $matches[2] }
  $full = Join-Path $genRoot $outRel
  New-Item -ItemType Directory -Force (Split-Path $full) | Out-Null
  [IO.File]::WriteAllText($full, "{`n  ""values"": [`n$($lines -join ",`n")`n  ]`n}`n", $utf8NoBom)
}
[IO.File]::WriteAllText((Join-Path $genRoot 'pack.mcmeta'), $mcmeta, $utf8NoBom)

# --- forge1201 only: the hand-authored layer, translated in beside the generated one ---
# The 1.21 jars take src/main (hand) and src/generated/resources (generated) and let gradle
# merge them. The Forge jar is built from THIS directory alone, so the hand layer is written
# here too: data/c/... becomes data/forge/..., every tags/item becomes tags/items, and c: ids
# inside the files are retargeted. src/main stays the single source of truth - nothing below
# is hand-maintained, and a stale copy cannot drift because it is rewritten every run.
if ($Platform -eq 'forge1201') {
  $srcMain = Join-Path $root "src\main\resources\data"
  $handWritten = 0; $handSkipped = @()
  foreach ($f in (Get-ChildItem $srcMain -Recurse -File -Filter '*.json')) {
    $rel = $f.FullName.Substring($srcMain.Length + 1)
    $parts = $rel -split '\\'
    # only tag files travel: the test recipe and the gametest structure are dev-only and
    # -Prelease strips them from the 1.21 jars anyway
    if ($parts.Length -lt 4 -or $parts[1] -ne 'tags' -or $parts[2] -notin @('item', 'items')) {
      $handSkipped += $rel; continue
    }
    $ns = if ($parts[0] -eq 'c') { $SharedNs } else { $parts[0] }
    $rest = ($parts[3..($parts.Length - 1)]) -join '\'
    $dest = Join-Path $genRoot ("data\$ns\tags\$TagSeg\$rest")
    if (Test-Path $dest) {
      [void]$problems.Add("HAND/GENERATED COLLISION: $rel would overwrite a generated file at $dest")
      continue
    }
    New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
    $txt = (Get-Content $f.FullName -Raw) -replace '"#c:', ('"#' + $SharedNs + ':')
    [IO.File]::WriteAllText($dest, $txt, $utf8NoBom)
    $handWritten++
  }
  if ($problems.Count) {
    "GENERATION STOPPED while translating the hand layer:"; $problems | ForEach-Object { "  $_" }; exit 1
  }
  "Translated $handWritten hand-authored tag files into $genRoot (skipped $($handSkipped.Count) non-tag: $($handSkipped -join ', '))"
  [void]$report.AppendLine("=== hand-authored layer, translated for this platform ===")
  [void]$report.AppendLine("  $handWritten tag files rewritten from src/main into data/$SharedNs|<ns>/tags/$TagSeg")
  [void]$report.AppendLine("  skipped (not tag files): $($handSkipped -join ', ')")
}

[IO.File]::WriteAllText($reportFile, $report.ToString(), $utf8NoBom)
"Wrote $($planFiles.Count) tag files ($(@($planFiles.Keys | Where-Object { $_ -like '<gate:*' }).Count) gated, in $($gateKeys.Count) overlays) + pack.mcmeta to $genRoot"
"Verdicts: $(@($verdictLog | Where-Object { $_ -like 'GATE*' }).Count) GATE, $(@($verdictLog | Where-Object { $_ -like 'EXCLUDE*' }).Count) EXCLUDE, $(@($verdictLog | Where-Object { $_ -like 'PASS*' }).Count) rescued PASS"
"Report: $reportFile"

if ($SelfTest) {
  $problems = New-Object System.Collections.ArrayList
  $reportText = [IO.File]::ReadAllText($reportFile)
  function Read-Rel($rel) { $p = Join-Path $genRoot $rel; if (Test-Path $p) { return [IO.File]::ReadAllText($p) } else { return $null } }
  # 1. nothing planted may reach ANY emitted file
  foreach ($f in Get-ChildItem $genRoot -Recurse -File) {
    $txt = [IO.File]::ReadAllText($f.FullName)
    foreach ($p in $selfTestPlants) {
      if ($txt.Contains("""$p""")) { [void]$problems.Add("LEAK: $p in $($f.FullName.Substring($genRoot.Length + 1))") }
    }
  }
  # 2. the plants must actually have been seen, or a pass proves nothing: the blacklist
  #    and vetted-namespace filters log per category, the seed rule per bridged/* file,
  #    the cost floor in the verdict section
  if ($reportText -notmatch 'blacklisted: [^\r\n]*fishofthieves:mango_pit') { [void]$problems.Add("VACUOUS: mango_pit never reached a union (report has no 'blacklisted' line for it)") }
  if ($reportText -notmatch 'dropped unvetted: [^\r\n]*selftestunvetted:fake_fruit') { [void]$problems.Add("VACUOUS: the unvetted plant never reached a union") }
  if ($reportText -notmatch 'bridged/fruit <- [^\r\n]*croptopia:selftest_sapling') { [void]$problems.Add("VACUOUS: the sapling plant was not dropped as a seed from bridged/fruit") }
  if ($reportText -notmatch 'bridged/fruit <- [^\r\n]*fishofthieves:pineapple_seeds') { [void]$problems.Add("VACUOUS: pineapple_seeds was not dropped as a seed from bridged/fruit") }
  if ($reportText -notmatch 'EXCLUDE  c:milk <- croptopia:selftest_milk_drop') { [void]$problems.Add("VACUOUS: the 1/100-bucket milk plant was never judged EXCLUDE in c:milk") }
  if ($reportText -notmatch 'GATE     c:milk <- farmersdelight:selftest_quarter_milk \[only with pamhc2foodcore\]') { [void]$problems.Add("VACUOUS/WRONG: the 1/4-bucket milk plant was not judged GATE pamhc2foodcore in c:milk") }
  # 0.13.0: the c:rawpork exclusion, asserted in the REPORT rather than inferred from a file.
  # Pam's whole-porkchop floor fails every real bacon on the shelf, so c:rawpork has nothing to
  # inject and no file is written - and the $mustNot entry below, which only ever checked that
  # farmersdelight:bacon was ABSENT from that file, had quietly become unfalsifiable: a file that
  # does not exist contains nothing. It failed as MISSING instead, which is the vacuity guard
  # firing on a legitimately empty tag rather than on a real regression.
  if ($reportText -notmatch 'EXCLUDE  c:rawpork <- farmersdelight:bacon') { [void]$problems.Add("VACUOUS/WRONG: farmersdelight:bacon was not judged EXCLUDE in c:rawpork") }
  # review CF-3: a dual-route item costed on its plant route (croptopia:ground_pork, 0 meat)
  if ($reportText -notmatch 'EXCLUDE  c:groundmeats/groundpork <- croptopia:ground_pork') { [void]$problems.Add("VACUOUS/WRONG: croptopia:ground_pork was not judged EXCLUDE in c:groundmeats/groundpork") }
  # 3. exclusions and gates hold in the WRITTEN files (base file vs overlay)
  $mustNot = @(
    @{ rel = 'data\c\tags\item\milk.json';        ids = @('croptopia:milk_bottle', 'croptopia:soy_milk', 'farmersdelight:milk_bottle', $selfTestGatePlant) },
    @{ rel = 'data\c\tags\item\milks.json';       ids = @('farmersdelight:milk_bottle', 'pamhc2foodcore:freshmilkitem', $selfTestGatePlant) },
    @{ rel = 'data\pantrywork\tags\item\bridged\drinks_milk.json'; ids = @('croptopia:milk_bottle', 'croptopia:soy_milk', 'pamhc2foodcore:freshmilkitem') },
    @{ rel = 'data\c\tags\item\cheese.json';      ids = @('croptopia:cheese', 'brewinandchewin:flaxen_cheese_wheel', 'brewinandchewin:scarlet_cheese_wheel') },
    # emptyOk: every candidate is excluded, so this file is correctly not written at all. The
    # EXCLUDE assertion above is what proves that now; this entry still guards the day some
    # pork passes the floor again and the file comes back.
    @{ rel = 'data\c\tags\item\rawpork.json';     ids = @('farmersdelight:bacon'); emptyOk = $true }
  )
  foreach ($c in $mustNot) {
    $txt = Read-Rel $c.rel
    if ($null -eq $txt) {
      if (-not $c.emptyOk) { [void]$problems.Add("MISSING: $($c.rel) was not generated") }
      continue
    }
    foreach ($id in $c.ids) { if ($txt.Contains("""$id""")) { [void]$problems.Add("NOT GATED/EXCLUDED: $id is in the ungated $($c.rel)") } }
  }
  # an EXCLUDE may not survive in ANY file for that target, gated overlays included
  foreach ($x in @(@{ t = 'toasts'; id = 'pamhc2foodcore:toastitem' }, @{ t = 'olive_oils'; id = 'pamhc2foodcore:cookingoilitem' }, @{ t = 'groundmeats/groundpork'; id = 'croptopia:ground_pork' })) {
    foreach ($f in Get-ChildItem $genRoot -Recurse -File -Filter "$(Split-Path $x.t -Leaf)*.json") {
      if ([IO.File]::ReadAllText($f.FullName).Contains("""$($x.id)""")) { [void]$problems.Add("DILUTION: $($x.id) in $($f.FullName.Substring($genRoot.Length + 1))") }
    }
    foreach ($f in Get-ChildItem $genRoot -Recurse -File | Where-Object { $_.FullName -match "gated\\[^\\]+\\c\\$($x.t -replace '/', '\\')\.json$" }) {
      if ([IO.File]::ReadAllText($f.FullName).Contains("""$($x.id)""")) { [void]$problems.Add("DILUTION (gated): $($x.id) in $($f.FullName.Substring($genRoot.Length + 1))") }
    }
  }
  # the Pam's-only overlay is found by its declared condition, never by guessing its number
  $pm = ConvertFrom-Json (Read-Rel 'pack.mcmeta')
  $pamDir = @($pm.'fabric:overlays'.entries | Where-Object { (@($_.condition.values) -join ',') -eq 'pamhc2foodcore' } | ForEach-Object { $_.directory })
  $milkBase = Read-Rel 'data\c\tags\item\milk.json'
  if ($milkBase -and -not $milkBase.Contains('"#pantrywork:gated/pamhc2foodcore/c/milk"')) { [void]$problems.Add("GATE REF MISSING: milk.json does not reference #pantrywork:gated/pamhc2foodcore/c/milk") }
  if ($pamDir.Count -ne 1) { [void]$problems.Add("pack.mcmeta: expected exactly one fabric overlay conditioned on pamhc2foodcore alone, found $($pamDir.Count)"); $pamDir = @('pantrywork_gate_missing') }
  $milkGate = Read-Rel "$($pamDir[0])\data\pantrywork\tags\item\gated\pamhc2foodcore\c\milk.json"
  if ($null -eq $milkGate) { [void]$problems.Add("GATE FILE MISSING: $($pamDir[0])/data/pantrywork/tags/item/gated/pamhc2foodcore/c/milk.json") }
  else { foreach ($id in @('farmersdelight:milk_bottle', $selfTestGatePlant)) { if (-not $milkGate.Contains("""$id""")) { [void]$problems.Add("GATE FILE: $id missing from the pamhc2foodcore c:milk overlay") } } }
  # 4. pack.mcmeta declares every overlay directory on disk, for both loaders, with matching mods
  if (-not $pm.pack -or $pm.pack.pack_format -ne 48) { [void]$problems.Add("pack.mcmeta: missing or wrong 'pack' section") }
  if ($pm.PSObject.Properties.Name -contains 'overlays') { [void]$problems.Add("pack.mcmeta: uses the unconditional vanilla 'overlays' key") }
  $onDisk = @(Get-ChildItem $genRoot -Directory -Filter 'pantrywork_gate_*' | ForEach-Object Name | Sort-Object)
  $neoDirs = @($pm.'neoforge:overlays'.entries | ForEach-Object directory | Sort-Object)
  $fabDirs = @($pm.'fabric:overlays'.entries | ForEach-Object directory | Sort-Object)
  if (($onDisk -join ',') -ne ($neoDirs -join ',') -or ($onDisk -join ',') -ne ($fabDirs -join ',')) { [void]$problems.Add("pack.mcmeta overlays differ from disk: disk [$($onDisk -join ',')] neoforge [$($neoDirs -join ',')] fabric [$($fabDirs -join ',')]") }
  $neoPam = @($pm.'neoforge:overlays'.entries | Where-Object { $_.directory -eq $pamDir[0] })
  if ($neoPam.Count -ne 1 -or $neoPam[0].'neoforge:conditions'[0].type -ne 'neoforge:mod_loaded' -or $neoPam[0].'neoforge:conditions'[0].modid -ne 'pamhc2foodcore') { [void]$problems.Add("pack.mcmeta: neoforge overlay for pamhc2foodcore is missing or has the wrong condition") }
  $fabPam = @($pm.'fabric:overlays'.entries | Where-Object { $_.directory -eq $pamDir[0] })
  if ($fabPam.Count -ne 1 -or (@($fabPam[0].condition.values) -join ',') -ne 'pamhc2foodcore') { [void]$problems.Add("pack.mcmeta: fabric overlay for pamhc2foodcore is missing or has the wrong condition") }
  # 5. review CF-2: each Fabric condition names the NeoForge rescuers plus their Fabric aliases
  #    (croptopia -> croptopia-refabricated), with any_mods_loaded when it names more than one id;
  #    NeoForge conditions never name a Fabric-only alias. Non-vacuous: some gate names the alias.
  $sawAlias = $false
  foreach ($en in $pm.'neoforge:overlays'.entries) {
    $c = $en.'neoforge:conditions'[0]
    $neoIds = @(if ($c.type -eq 'neoforge:mod_loaded') { $c.modid } else { $c.values | ForEach-Object { $_.modid } })
    $fe = @($pm.'fabric:overlays'.entries | Where-Object { $_.directory -eq $en.directory })
    if ($fe.Count -ne 1) { continue }
    $want = @(Get-LoaderModIds $costData $neoIds 'fabric' | Sort-Object)
    $got = @($fe[0].condition.values | Sort-Object)
    if (($want -join ',') -ne ($got -join ',')) { [void]$problems.Add("pack.mcmeta: fabric overlay $($en.directory) names [$($got -join ',')], expected [$($want -join ',')]") }
    if ($got.Count -gt 1 -and $fe[0].condition.condition -ne 'fabric:any_mods_loaded') { [void]$problems.Add("pack.mcmeta: fabric overlay $($en.directory) names $($got.Count) mods with $($fe[0].condition.condition), expected fabric:any_mods_loaded") }
    if ($got -contains 'croptopia-refabricated') { $sawAlias = $true }
    if ($neoIds -contains 'croptopia-refabricated') { [void]$problems.Add("pack.mcmeta: neoforge overlay $($en.directory) names the Fabric-only alias croptopia-refabricated") }
  }
  if (-not $sawAlias) { [void]$problems.Add("VACUOUS: no fabric overlay names croptopia-refabricated (the croptopia gate would never open on Fabric 1.21.10)") }
  Remove-Item $selfTestDir -Recurse -Force
  if ($problems.Count) { "SELF-TEST FAILED ($($problems.Count))"; $problems | ForEach-Object { "  $_" }; exit 1 }
  "SELF-TEST PASSED: $($selfTestPlants.Count) planted ids reached the unions and none leaked; the cost-floor plants were EXCLUDED and GATED as derived; exclusions and gates hold in the written files and pack.mcmeta"
  exit 0
}
