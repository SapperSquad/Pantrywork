# CostFloor.ps1 - the cost-floor rule, shared by GenerateBridges.ps1 and AuditRoles.ps1.
# Dot-source it:  . (Join-Path $PSScriptRoot 'CostFloor.ps1')
#
# The DATA lives in tools/cost-floors.json (item costs, per-tag floors per defining mod).
# This file only holds the rule, so the generator (which writes the tags) and the audit
# (which walks every resolved path, hand-authored refs included) can never disagree on it.
#
# THE RULE (SapperSquad, 2026-09-13: "apply the cost floor strictly, everywhere"):
#   cost(X)    cheapest route to make X, in the base unit of its category, counting yields,
#              containers not returned and side ingredients (see cost-floors.json "conventions").
#   floor(M,T) cheapest item defining mod M itself lists in tag T (directly or via its own refs).
#   An injected item X may be up to TOLERANCE (1.5x) cheaper than a floor.
#   Judged per defining mod, not on the union:
#     PASS     within tolerance of every defining mod's floor
#     GATE     too cheap for some defining mods, but some rescuer N (floor(N,T) <= 1.5 x cost(X))
#              exists: emit only while any rescuer is loaded (N's own recipes already accept an
#              equally cheap item upstream, so nothing new is diluted)
#     EXCLUDE  too cheap and no defining mod rescues it
#   Two gates are always satisfied and therefore PASS:
#     self-rescue        X's own mod is a rescuer (X only exists while that mod is loaded)
#     dependency-rescue  a rescuer is a hard dependency of X's mod ("dependencies" in the data)
#     platform           the platform convention tags ("neoforge" key) are a rescuer
#
# ONE ITEM, MORE THAN ONE SUBSTANCE (0.13.0). A cost is a claim about ONE substance, so an item
# carries one unit - and an item costed in another unit is deliberately UNKNOWN in this tag,
# never silently defaulted (that is the tofish rule). But a mod may file one item into two
# families that measure DIFFERENT substances, and then one unit cannot say what the item is.
# My Nether's Delight files mynethersdelight:ghasta in BOTH c:foods/pasta (wheat) and
# c:foods/raw_fish (fish): a ghast drop is 0 grain AND 0 fish, and either single row left the
# other family UNKNOWN and stopped the run. So an item may declare "alsoCosts": one extra cost
# per FURTHER unit, each with its own why. It states more, never less: every unit still has to
# be written down, and a unit nobody declared is still UNKNOWN rather than defaulted.

function ConvertTo-CostNumber($v) {
  if ($null -eq $v) { return $null }
  if ($v -is [string]) {
    if ($v -match '^\s*([0-9.]+)\s*/\s*([0-9.]+)\s*$') { return [double]$matches[1] / [double]$matches[2] }
    return [double]$v
  }
  return [double]$v
}

# One item cost entry: its own unit, plus any further units declared in "alsoCosts".
function ConvertTo-ItemEntry($v) {
  $e = @{ cost = (ConvertTo-CostNumber $v.cost); unit = $v.unit; why = $v.why; also = @{} }
  if ($v.alsoCosts) {
    foreach ($a in $v.alsoCosts.PSObject.Properties) {
      $e.also[$a.Name] = @{ cost = (ConvertTo-CostNumber $a.Value.cost); why = $a.Value.why }
    }
  }
  return $e
}

# The strictest (lowest) declared floor on a judged tag, or $null if it declares none that
# resolve. Used by the stricter-referrer guard, which compares two tags rather than an item
# against one tag.
function Get-StrictestFloor($data, [string]$tagId) {
  if (-not $data.tags.ContainsKey($tagId)) { return $null }
  $t = $data.tags[$tagId]
  if ($t.moot) { return $null }
  $best = $null
  foreach ($m in $t.floors.Keys) {
    $c = $t.floors[$m].cost
    if ($null -eq $c) { continue }
    if ($null -eq $best -or $c -lt $best) { $best = $c }
  }
  return $best
}

function Format-Cost([double]$c) {
  if ($c -eq 0) { return '0' }
  foreach ($d in 2, 3, 4, 6, 8, 9, 12, 14, 16) {
    $n = $c * $d
    if ([math]::Abs($n - [math]::Round($n)) -lt 1e-9 -and [math]::Round($n) -ne $d -and $c -lt 1) { return "$([math]::Round($n))/$d" }
  }
  return ('{0:0.###}' -f $c)
}

# Parses cost-floors.json into plain hashtables. Fails loudly on internal inconsistency
# (an item listed with a unit other than the tag's, a floor item with no cost).
function Read-CostData($root, [string]$Platform = 'modern') {
  $path = Join-Path $root 'tools\cost-floors.json'
  $j = ConvertFrom-Json ([IO.File]::ReadAllText($path))
  $data = @{ tolerance = [double]$j.tolerance; items = @{}; tags = @{}; dependencies = @{}; aliases = @{}; problems = New-Object System.Collections.ArrayList }
  if ($j.modAliases) {
    foreach ($p in $j.modAliases.PSObject.Properties) {
      if (@('fabric', 'neoforge', 'any') -notcontains $p.Value.loader) { [void]$data.problems.Add("modAliases.$($p.Name): loader must be fabric, neoforge or any") }
      $data.aliases[$p.Name] = @{ as = $p.Value.as; loader = $p.Value.loader; why = $p.Value.why }
    }
  }
  foreach ($p in $j.items.PSObject.Properties) {
    $data.items[$p.Name] = ConvertTo-ItemEntry $p.Value
  }
  foreach ($p in $j.dependencies.PSObject.Properties) { $data.dependencies[$p.Name] = @($p.Value) }
  foreach ($p in $j.tags.PSObject.Properties) {
    $t = $p.Value
    $entry = @{ id = $p.Name; unit = $t.unit; moot = $t.moot; floors = [ordered]@{}; default = (ConvertTo-CostNumber $t.default); note = $t.note; nofloor = @{} }
    if ($t.floors) {
      foreach ($f in $t.floors.PSObject.Properties) {
        $v = $f.Value
        if ($v -is [string]) { $entry.floors[$f.Name] = @{ item = $v; cost = $null; why = $null } }
        elseif ($null -ne $v.none) { $entry.nofloor[$f.Name] = $v.none }
        else { $entry.floors[$f.Name] = @{ item = $v.item; cost = (ConvertTo-CostNumber $v.cost); why = $v.why; unscanned = $v.unscanned } }
      }
    }
    $data.tags[$p.Name] = $entry
  }
  # PLATFORM OVERLAY. The base data describes the 1.21 ecosystem. Another Minecraft line ships
  # different VERSIONS of the same mods - and some of those mods not at all - so a floor that is
  # real on 1.21 can be genuinely absent on 1.20.1. That is SCOPE, not fiction, and it is stated
  # here rather than by weakening the base with "unscanned", which would also excuse the floor on
  # 1.21 where it must keep failing.
  #   tags.<tag>.<mod>  a floor spec in any of the base's three forms; JSON null REMOVES the
  #                     base floor for that mod on this platform
  #   items.<id>        an item cost that applies only on this platform (recipes differ between
  #                     mod versions, so a 1.20.1 cost must never silently become a 1.21 one)
  if ($Platform -and $Platform -ne 'modern') {
    $ov = if ($j.platformFloors) { $j.platformFloors.$Platform } else { $null }
    if ($null -eq $ov) {
      [void]$data.problems.Add("platformFloors has no section for platform '$Platform'")
    } else {
      foreach ($p in $ov.items.PSObject.Properties) {
        $data.items[$p.Name] = ConvertTo-ItemEntry $p.Value
      }
      foreach ($p in $ov.tags.PSObject.Properties) {
        if (-not $data.tags.ContainsKey($p.Name)) {
          [void]$data.problems.Add("platformFloors.${Platform}.tags: $($p.Name) is not a judged tag"); continue
        }
        $entry = $data.tags[$p.Name]
        foreach ($f in $p.Value.PSObject.Properties) {
          $v = $f.Value
          if ($null -eq $v) { $entry.floors.Remove($f.Name); $entry.nofloor.Remove($f.Name); continue }
          if ($v -is [string]) { $entry.floors[$f.Name] = @{ item = $v; cost = $null; why = $null } }
          elseif ($null -ne $v.none) { $entry.floors.Remove($f.Name); $entry.nofloor[$f.Name] = $v.none }
          else { $entry.floors[$f.Name] = @{ item = $v.item; cost = (ConvertTo-CostNumber $v.cost); why = $v.why; unscanned = $v.unscanned } }
        }
      }
    }
  }
  # Every unit an item claims must be a declared unit, stated once, with a cost and a why.
  # Checked AFTER the platform overlay, because the overlay replaces whole item entries.
  $validUnits = @($j.units.PSObject.Properties.Name)
  foreach ($k in @($data.items.Keys)) {
    $it = $data.items[$k]
    if ($validUnits -notcontains $it.unit) { [void]$data.problems.Add("items.${k}: unit '$($it.unit)' is not declared in units") }
    foreach ($u in @($it.also.Keys)) {
      if ($u -eq $it.unit) { [void]$data.problems.Add("items.${k}.alsoCosts: repeats its own unit '$u'") }
      elseif ($validUnits -notcontains $u) { [void]$data.problems.Add("items.${k}.alsoCosts: unit '$u' is not declared in units") }
      if ($null -eq $it.also[$u].cost) { [void]$data.problems.Add("items.${k}.alsoCosts.${u}: no cost") }
      if (-not $it.also[$u].why) { [void]$data.problems.Add("items.${k}.alsoCosts.${u}: no why - a second unit is a second judgment and says why") }
    }
  }
  # resolve floor costs and check units
  foreach ($t in $data.tags.Values) {
    if ($t.moot) { continue }
    if (-not $t.unit) { [void]$data.problems.Add("$($t.id): judged tag has no unit"); continue }
    foreach ($m in @($t.floors.Keys)) {
      $f = $t.floors[$m]
      if ($null -eq $f.cost) {
        $c = Get-ItemCost $data $t $f.item
        if ($null -eq $c) { [void]$data.problems.Add("$($t.id): floor item $($f.item) (for $m) has no cost and the tag has no default") }
        $f.cost = $c
      }
    }
    # A judged tag with no floor at all EXCLUDES NOTHING - everything passes it. That must be
    # an error on every platform. Relaxing it for non-modern platforms (briefly, 2026-11-05) let
    # four canonical tags lose every floor on forge1201 and silently accept diluting items; the
    # hand-kept dilution table in AuditRoles caught it, which is exactly why that table does not
    # read this file. A tag whose every floor is a {"none"} declaration is still legitimate.
    if ($t.floors.Count -eq 0 -and $t.nofloor.Count -eq 0) {
      [void]$data.problems.Add("$($t.id): judged tag declares no floors")
    }
  }
  return $data
}

# cost of an item inside a judged tag: its own entry (unit must match), else the tag default
function Get-ItemCost($data, $tag, $itemId) {
  if ($data.items.ContainsKey($itemId)) {
    $it = $data.items[$itemId]
    if ($it.unit -ne $tag.unit) {
      # an item may state a FURTHER unit explicitly; anything undeclared stays unknown and is
      # never silently defaulted, whether or not the tag has one (that is the tofish rule)
      if ($it.also -and $it.also.ContainsKey($tag.unit)) { return $it.also[$tag.unit].cost }
      return $null
    }
    return $it.cost
  }
  return $tag.default
}

# Verdict for one (tag, item). Returns a hashtable:
#   verdict  PASS | GATE | EXCLUDE | MOOT | UNJUDGED | UNKNOWN
#   gates    rescuer mod ids (GATE only), sorted
#   detail   one-line explanation with every floor ratio (floor / cost)
function Get-CostVerdict($data, [string]$tagId, [string]$itemId) {
  if (-not $data.tags.ContainsKey($tagId)) { return @{ verdict = 'UNJUDGED'; gates = @(); detail = "$tagId has no entry in cost-floors.json" } }
  $t = $data.tags[$tagId]
  if ($t.moot) { return @{ verdict = 'MOOT'; gates = @(); detail = "moot: $($t.moot)" } }
  $cost = Get-ItemCost $data $t $itemId
  if ($null -eq $cost) {
    $why = if ($data.items.ContainsKey($itemId)) { "costed in unit '$($data.items[$itemId].unit)', tag unit is '$($t.unit)'" } else { "no cost entry and $tagId has no default" }
    return @{ verdict = 'UNKNOWN'; gates = @(); detail = "$itemId in ${tagId}: $why" }
  }
  $tol = $data.tolerance
  $ok = New-Object System.Collections.ArrayList; $bad = New-Object System.Collections.ArrayList; $parts = @()
  foreach ($m in $t.floors.Keys) {
    $fc = $t.floors[$m].cost
    $pass = ($fc -le $tol * $cost + 1e-9)
    $ratio = if ($cost -eq 0) { if ($fc -eq 0) { '1.00' } else { 'inf' } } else { '{0:0.00}' -f ($fc / $cost) }
    $parts += "$m $(Format-Cost $fc) (x$ratio $(if ($pass) {'ok'} else {'FAIL'}))"
    if ($pass) { [void]$ok.Add($m) } else { [void]$bad.Add($m) }
  }
  $detail = "cost $(Format-Cost $cost) $($t.unit); floors: $($parts -join ', ')"
  if ($bad.Count -eq 0) { return @{ verdict = 'PASS'; gates = @(); detail = $detail } }
  if ($ok.Count -eq 0) { return @{ verdict = 'EXCLUDE'; gates = @(); detail = $detail } }
  $ns = ($itemId -split ':')[0]
  if ($ok -contains 'neoforge') { return @{ verdict = 'PASS'; gates = @(); detail = "$detail; platform floor rescues" } }
  if ($ok -contains $ns) { return @{ verdict = 'PASS'; gates = @(); detail = "$detail; self-rescued ($ns is a rescuer and $itemId exists only with it)" } }
  if ($data.dependencies.ContainsKey($ns)) {
    $dep = @($data.dependencies[$ns] | Where-Object { $ok -contains $_ })
    if ($dep.Count) { return @{ verdict = 'PASS'; gates = @(); detail = "$detail; dependency-rescued ($ns requires $($dep -join ', '))" } }
  }
  return @{ verdict = 'GATE'; gates = @($ok | Sort-Object); detail = $detail }
}

# Every jar that defines a judged tag must be declared in its floors (or as {"none": why}).
# A defining mod the data does not know about means the floors are stale - fail, don't guess.
function Test-DefinerCoverage($data, [string]$tagId, $definerMods) {
  $problems = @()
  if (-not $data.tags.ContainsKey($tagId)) { return $problems }
  $t = $data.tags[$tagId]
  if ($t.moot) { return $problems }
  foreach ($m in ($definerMods | Sort-Object -Unique)) {
    if (-not $t.floors.Contains($m) -and -not $t.nofloor.ContainsKey($m)) {
      $problems += "${tagId}: defined by '$m' in a scanned jar, but cost-floors.json declares no floor for it"
    }
  }
  return $problems
}

# Every DECLARED floor must belong to a mod that some scanned jar shows defining the tag. A floor
# for a mod that defines the tag in no scanned jar is fictional, and it is worse than stale: the
# self-rescue rule turns it into a free PASS for that mod's own items. That is exactly how
# Farmer's Delight's 1/4 bottle stayed in c:foods/milk through the first cost-floor pass (no
# scanned FD jar for a line with a reader of the tag defined it). A deliberate exception must
# say why in an "unscanned" field on the floor entry.
function Test-FloorDefiners($data, [string]$tagId, $definerMods) {
  $problems = @()
  if (-not $data.tags.ContainsKey($tagId)) { return $problems }
  $t = $data.tags[$tagId]
  if ($t.moot) { return $problems }
  foreach ($m in $t.floors.Keys) {
    if (@($definerMods) -contains $m) { continue }
    if ($t.floors[$m].unscanned) { continue }
    $problems += "${tagId}: declares a floor for '$m', but no scanned jar of '$m' defines the tag (a floor nobody defines rescues that mod's items for free); remove it, or give the floor an ""unscanned"" reason"
  }
  return $problems
}

# Mod-id aliases ("modAliases" in cost-floors.json): a build of a mod published under another id
# on one loader (Croptopia Refabricated = croptopia-refabricated on Fabric 1.21.10, same recipes and
# tags as croptopia). Floors, definers and gates use the canonical id; a gate's overlay CONDITION
# must name every alias for that loader, or the overlay never opens there.
function Resolve-ModAlias($data, [string]$modId) {
  if ($data.aliases.ContainsKey($modId)) { return $data.aliases[$modId].as }
  return $modId
}
function Get-LoaderModIds($data, $mods, [string]$loader) {
  $out = New-Object System.Collections.ArrayList
  foreach ($m in @($mods)) {
    if (-not $out.Contains($m)) { [void]$out.Add($m) }
    foreach ($a in ($data.aliases.Keys | Sort-Object)) {
      $al = $data.aliases[$a]
      if ($al.as -eq $m -and ($al.loader -eq $loader -or $al.loader -eq 'any') -and -not $out.Contains($a)) { [void]$out.Add($a) }
    }
  }
  return @($out)
}

# Gate key / overlay directory naming (shared so the audit can parse what the generator wrote)
function Get-GateKey($gates) { return (($gates | Sort-Object) -join '_or_') }

# SEED CLASSIFICATION - the two tag classifiers behind Test-IsSeed's third rule, here so the
# generator and the audit cannot disagree on them (0.8.0 blocker B1: culturaldelights:corn_kernels
# and hearthandharvest:corn_kernels are planting seeds whose names match neither "_seed" nor
# "_seeds", so the first two rules missed them and they shipped inside c:crops/corn, c:foods/corn
# and the whole grain family through Croptopia's c:corn -> #c:seeds/corn reference).
#
# The third rule asks the item's OWN mod what its own item is: a mod that files its item in a
# planting tag and in no food tag of its own has classified it as seed stock, not as food.
# Both halves are measured from the jars, never from the item's name.
#
# PLANTING tags: c:seeds, every c:seeds/<crop> leaf, and minecraft:villager_plantable_seeds.
function Test-IsPlantingTag([string]$tagId) {
  return ($tagId -eq 'c:seeds' -or $tagId -like 'c:seeds/*' -or $tagId -eq 'minecraft:villager_plantable_seeds')
}
# FOOD-EVIDENCE tags: only the c: convention namespace counts as a food classification. A mod's
# private tags (hearthandharvest:crow_food, kaleidoscope_cookery:cookery_mod_seeds, diet:grains,
# sereneseasons:summer_crops) and the vanilla feed tags (minecraft:chicken_food, parrot_food) are
# not statements about human food, and three c: tags are excluded because the jars show they are
# not either:
#   c:seeds, c:seeds/*                 planting, by definition
#   c:crops (BARE)                     a mixed "plantable crop item" bag: Bountiful Fares' own
#                                      c:crops lists maize_seeds, hoary_seeds, leek_seeds,
#                                      lapisberry_seeds, sweet_berry_pips and tea_berries beside
#                                      its maize and leek, and Hearth and Harvest's lists cotton.
#                                      c:crops/<crop> IS food evidence (Cultural Delights'
#                                      c:crops/corn is its corn_cob, Rustic Delight's
#                                      c:crops/coffee is its coffee_beans).
#   c:animal_foods                     animal feed: Hearth and Harvest's own file is
#                                      [corn, corn_kernels, universal_feed].
function Test-IsFoodEvidenceTag([string]$tagId) {
  if (-not $tagId.StartsWith('c:')) { return $false }
  if (Test-IsPlantingTag $tagId) { return $false }
  if ($tagId -eq 'c:crops' -or $tagId -eq 'c:animal_foods') { return $false }
  return $true
}
# Records one tag file's DIRECT item entries into the two own-mod sets. $ownNs is the namespaces
# the scanning jar owns (its [[mods]] ids plus every assets/<ns>/lang it ships): an entry only
# counts when the jar that declares the tag owns the item's namespace, so Croptopia listing
# #c:seeds/corn - or any third mod listing someone else's item - can neither condemn nor rescue it.
# No scanned jar ships assets/minecraft/lang and the platform jar's mod id is 'neoforge', so
# vanilla items have no own-mod filing at all; every vanilla planting seed is already caught by
# the name rules ("_seed"/"_seeds" + c:seeds).
function Add-OwnFiledEntries([string]$tagId, $values, $ownNs, $seedOut, $foodOut) {
  $plant = Test-IsPlantingTag $tagId
  $food = Test-IsFoodEvidenceTag $tagId
  if (-not ($plant -or $food)) { return }
  foreach ($v in $values) {
    $id = if ($v -is [string]) { $v } else { $v.id }
    if ([string]::IsNullOrEmpty($id) -or $id.StartsWith('#')) { continue }
    if (-not $ownNs.Contains(($id -split ':')[0])) { continue }
    if ($plant) { [void]$seedOut.Add($id) } else { [void]$foodOut.Add($id) }
  }
}

# PLATFORM CONVENTION TAGS. #c:seeds, #c:foods/*, #c:buckets/milk and the rest of the
# NeoForge convention set live in the NeoForge universal jar in the gradle cache. Both
# GenerateBridges.ps1 (which derives the unions and the seed set from them) and
# AuditRoles.ps1 (which resolves them) must read the SAME jar, and it must be the build
# gradle.properties actually pins - 0.8.0 bumped neo_version 21.1.241 -> 21.1.247 while the
# generator still named 21.1.241 in a hardcoded path and the audit took whatever jar the
# cache listed first (21.1.235), so "the platform" meant two different things in one pass.
# Resolution order: the pinned neo_version if its jar is cached, else the newest cached
# build on the pin's own MC line (21.1.x for a 21.1.247 pin; a pin is normally downloaded
# only by a gradle run, and this script must not need one).
# Returns @{ path; version; pinned; exact }. Throws if nothing on that line is cached.
function Resolve-PlatformNeoJar($root) {
  $pinned = $null
  $props = Join-Path $root 'gradle.properties'
  if (Test-Path $props) {
    foreach ($line in (Get-Content $props)) {
      if ($line -match '^\s*neo_version\s*=\s*([^\s#]+)') { $pinned = $matches[1]; break }
    }
  }
  $cacheRoot = "$env:USERPROFILE\.gradle\caches\modules-2\files-2.1\net.neoforged\neoforge"
  if (-not (Test-Path $cacheRoot)) { throw "Resolve-PlatformNeoJar: no NeoForge in the gradle cache ($cacheRoot)" }
  $findUniversal = {
    param($ver)
    $d = Join-Path $cacheRoot $ver
    if (-not (Test-Path $d)) { return $null }
    return (Get-ChildItem $d -Recurse -Filter "neoforge-$ver-universal.jar" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName)
  }
  if ($pinned) {
    $p = & $findUniversal $pinned
    if ($p) { return @{ path = $p; version = $pinned; pinned = $pinned; exact = $true } }
  }
  $prefix = if ($pinned -and $pinned -match '^(\d+)\.(\d+)\.') { "$($matches[1]).$($matches[2])." } else { '' }
  $cands = @(Get-ChildItem $cacheRoot -Directory |
             Where-Object { $_.Name.StartsWith($prefix) -and $_.Name -match '^\d+(\.\d+)+$' } |
             Sort-Object { [version]$_.Name } -Descending | ForEach-Object Name)
  foreach ($v in $cands) {
    $p = & $findUniversal $v
    if ($p) { return @{ path = $p; version = $v; pinned = $pinned; exact = $false } }
  }
  throw "Resolve-PlatformNeoJar: gradle.properties pins neo_version=$pinned but no neoforge-$prefix*-universal.jar is in the gradle cache ($cacheRoot)"
}

# modId of a jar: the FIRST [[mods]] entry of META-INF/neoforge.mods.toml, or fabric.mod.json "id".
# Dependency blocks also carry modId= lines, so only [[mods]] sections count.
function Get-JarModIds($zip) {
  $ids = @()
  foreach ($e in $zip.Entries) {
    # Forge on 1.20.1 names this file META-INF/mods.toml; NeoForge renamed it to
    # neoforge.mods.toml for 1.21. Same TOML shape, so one reader serves both. Without the
    # 1.20.1 spelling every Forge jar falls back to its FILENAME as the mod id, which makes
    # every declared floor look fictional and every definer look undeclared (418 phantom
    # problems on the first forge1201 run, 2026-11-04).
    if ($e.FullName -eq 'META-INF/neoforge.mods.toml' -or $e.FullName -eq 'META-INF/mods.toml') {
      $r = New-Object IO.StreamReader($e.Open()); $txt = $r.ReadToEnd(); $r.Close()
      $section = ''
      foreach ($line in ($txt -split "`n")) {
        $l = $line.Trim()
        if ($l -match '^\[\[?([^\]]+)\]\]?') { $section = $matches[1].Trim(); continue }
        if ($section -eq 'mods' -and $l -match '^modId\s*=\s*"([^"]+)"') { $ids += $matches[1] }
      }
    }
    elseif ($e.FullName -eq 'fabric.mod.json') {
      $r = New-Object IO.StreamReader($e.Open()); $txt = $r.ReadToEnd(); $r.Close()
      try { $ids += (ConvertFrom-Json $txt).id } catch { }
    }
  }
  return @($ids | Select-Object -Unique)
}
