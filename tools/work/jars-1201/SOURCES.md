# Forge 1.20.1 compat-target jars — provenance and what loads

Downloaded for the Forge 1.20.1 port's measurement and boot testing. **Never redistributed** -
every jar under `tools/work/` is gitignored, as is `tools/forge-server-1201/`.

**THIS FILE, though, is tracked**, by a deliberate negation in `.gitignore`. It is provenance
text, not a jar, and CLAUDE.md cites it as the roster-provenance record - which a gitignored
file cannot be. So it is in the repo while the jars it describes are not: a fresh clone gets
the sizes, the SHA-1s, the re-fetch URLs and the measured reason each excluded jar cannot load,
and has to fetch the jars themselves. Keep it that way; do not let a jar in beside it.

The 21 jars dated 2026-11-04 were fetched during the measurement pass that reversed the
"1.20.1 is impossible" refusal (see `docs/FORGE-1201.md`); their download URLs were not recorded
at the time, so each is identified below by size and SHA-1 instead. The two dated 2026-11-06
were added for boot testing and carry full provenance.

## Loads on Forge 1.20.1 — the jars `tools/boot-forge1201.ps1 -Scenario compat` uses

The live set is **DERIVED**, never listed: every jar in this directory except the ones
`tools/gate-scenarios.json` excludes. As of 2026-12-12 that is **22 jars, 19 of them roster
mods** (the other three are architectury and epherolib, which are libraries, and
heartydelight, which is here inbound-only and bridges nothing).

The table below is the ORIGINAL 18 as fetched; later additions and replacements are in the
dated sections further down, so read it as provenance and not as the current set.

| Jar | Bytes | SHA-1 (first 12) |
|---|---|---|
| FarmersDelight-1.20.1-1.3.4.jar | 3311051 | 26F615FD35F6 |
| BrewinAndChewin-1.20.1-3.2.1.jar | 1206255 | B11A91386EF9 |
| cookscollection-0.6.1.jar | 423924 | 1981B12D1769 |
| culturaldelights-0.16.7.jar | 267386 | 20288317274A |
| ends_delight-2.6.1+forge.1.20.1.jar | 264014 | 92158881934F |
| hearthandharvest-1.20.1-1.4.3.jar | 3173220 | 551B74281039 |
| oceansdelight-1.0.2-1.20.jar | 90353 | 32AF985453BD |
| rusticdelight-forge-1.20.1-1.7.0.jar | 1069222 | BCA9ADF60B59 |
| kaleidoscopecookery-1.6.0-forge+mc1.20.1.jar | 3607215 | E44B450AA485 |
| pamhc2foodcore-1.20.4-1.0.5.jar | 911489 | 7FAFD6A0C669 |
| pamhc2foodextended-1.20.4-1.0.1.jar | 2062882 | 5939DF90EC02 |
| Aquaculture-1.20.1-2.5.7.jar | 601839 | 308A0E92401E |
| Croptopia-1.20.1-FORGE-4.0.1.jar | 2155802 | DDEC955CEA11 |
| letsdo-farm_and_charm-forge-1.0.14.jar | 2328624 | 4DB017C18FFF |
| letsdo-meadow-forge-1.3.25.jar | 2676511 | DA7D934FF35F |
| letsdo-vinery-forge-1.4.41.jar | 2041283 | 68ED3FA9524B |
| **EpheroLib-1.20.1-FORGE-1.2.0.jar** | 745878 | 8AB2A138B0EA |
| **architectury-9.2.14-forge.jar** | 580602 | A52918A500FF |

The last two were added 2026-11-06, and their full provenance **is** recorded — re-fetch with:

| Jar | Source | Full SHA-1 |
|---|---|---|
| EpheroLib-1.20.1-FORGE-1.2.0.jar | Modrinth CDN, project `epherolib` (DIIgdJzf), version `vZWRmjl2` | `8ab2a138b0ead12541bbd2cc1e56df075f32099d` |
| architectury-9.2.14-forge.jar | Modrinth CDN, project `architectury-api` (lhGA9TYQ), version `1MKTLiiG` | `a52918a500ff421180a1cbd1a0cabee712134ec4` |

They are libraries, not food mods: EpheroLib is Croptopia's hard dep and Architectury is the
hard dep of all three Let's Do mods. Without them those four jars abort the Forge load, which is
why the compat harness was 12 jars before and 18 after. Croptopia and Farm & Charm matter most
of the four — they are the two mods in the third-mod strawberry rule that `forge:fruits` is
asserted against in `tools/tagtest-forge1201-compat.txt` section 4.

## Present but NOT loadable — kept for the generator, excluded from the harness

The generator and the audit read this whole directory (they only need the tag files), so these
stay. The exclusion list is NOT kept here: it lives in `tools/gate-scenarios.json` under
`forge1201.excluded`, one entry per jar with its reason, and both `boot-forge1201.ps1` and
`GenForge1201Suites.py` derive from it. **Four** jars, re-read from that file and re-hashed
2026-12-12:

| Jar | Bytes | SHA-1 | Why it is not in the harness |
|---|---|---|---|
| Oh-The-Biomes-Weve-Gone-Forge-1.8.3.jar | 19072021 | 5E68E0034417 | requires `terrablender`, `corgilib`, `ohthetreesyoullgrow`, `geckolib` |
| fish_of_thieves-mc1.20.1-v3.4.1-forge.jar | 2423646 | 5FC31E81E4C8 | requires `yet_another_config_lib_v3` |
| hybrid_delights-forge-1.20.1-1.3.3.jar | 1260296 | F252B6F8A12B | requires `hapi` |
| refurbished_furniture-forge-1.20.1-1.0.20.jar | 6689588 | FFB68135B88B | requires `framework` |

**`create-1.20.1-6.0.8.jar` used to head this table and does not belong here: it LOADS.** It
bundles flywheel, Ponder, Registrate and mixinextras via jarjar and its only other dependency
(`jei`) is optional — corrected during the 0.11.0 refresh, in the note at the foot of this file,
but the row stayed. It is in the harness today. The OTBWG and Fish of Thieves rows were also
still naming the superseded 1.8.2 and 3.4.0 jars.

Adding any of the four means fetching its libraries first and re-running both generator phases.

**The `absent:` lines are NOT all from these four.** Measured 2026-12-12, phase 2 rejected **16 of
201** candidate items, and they break down three ways — worth knowing, because the old text here
claimed all sixteen came from the excluded mods:

- **12 from the four above**, as expected: `fishofthieves` 6, `refurbished_furniture` 4,
  `biomeswevegone` 1, `hybrid_delights` 1.
- **3 from mods with no jar in this directory at all** — `bountifulfares:cooked_egg`,
  `frycooks_delight:canola_oil`, `miners_delight:glow_squid`. These reach the candidate list
  because another mod's tag file names them, which is the whole reason the existence pass exists.
- **1 whose mod DOES load, and whose reference is OURS**: `culturaldelights:cooking_oil`.
  Culturaldelights is in the harness, but the **0.16.7** build on this shelf ships no oil item at
  all (0 entries naming `cooking_oil`, no lang key); `cooking_oil` exists only in the modern
  **0.19.8** jar the other leg carries. The reference is Pantrywork's own bridge entry in
  `kaleidoscope_cookery:oil` and `rusticdelight:cooking_oil`, where it is correctly
  `"required": false`, so the game skips it and the existence pass drops it. That is the per-leg
  version policy working as designed, not a gap - if culturaldelights ever backports the item to
  1.20.1, the bridge already carries it.

## Pam's HarvestCraft 2: Crops and Trees have NO Forge 1.20.1 build (measured 2026-11-06)

Worth writing down because the store page and the 1.21.1 roster both suggest otherwise, and
because it is the cause of 16 of the 31 upstream errors on the compat boot.

Modrinth lists `pams-harvestcraft-2-crops` and `pams-harvestcraft-2-trees` for 1.20.4 and
1.21.1 only. The 1.20.4 Forge builds (Crops 1.0.4, Trees 1.0.3) were fetched and tried, and
Forge **refused** them:

```
Missing language javafml version [49,) wanted by pamhc2trees-1.20.4-1.0.3.jar, found 47
Missing language javafml version [49,) wanted by pamhc2crops-1.20.4-1.0.4.jar, found 47
... Error during pre-loading phase / LoadingFailedException
```

`loaderVersion` across the four Pam's jars, read out of each `META-INF/mods.toml`:

| Jar | loaderVersion | loads on Forge 1.20.1 (javafml 47)? |
|---|---|---|
| pamhc2foodcore-1.20.4-1.0.5.jar | `[40,)` | yes |
| pamhc2foodextended-1.20.4-1.0.1.jar | `[40,)` | yes |
| pamhc2crops-1.20.4-1.0.4.jar | `[49,)` | **no** |
| pamhc2trees-1.20.4-1.0.3.jar | `[49,)` | **no** |

Both unloadable jars were deleted again rather than left here to be re-added by mistake.

Consequence: on 1.20.1, Food Extended can never have its siblings, and its own tag files
reference their items as **bare required strings**. So 16 of its tags fail to load on any
1.20.1 install that carries it — `forge:berries` and its 11 leaves, `forge:citrusfruits` and its
3. This is upstream's own rule-1 violation (the same class as the KC-without-Quark baseline in
CLAUDE.md), it happens with Pantrywork removed, and **no Pantrywork tag references any of the
16** — checked explicitly, 0 refs. It is also why `pamhc2crops`/`pamhc2trees` are correctly
absent from the optional-dependency list in `src/forge1201/templates/META-INF/mods.toml`.

Refreshed 2026-12-02 for 0.11.0 (`docs/PLAN-0.11.0.md` Phase 1). **Three** stale, not the two the
plan predicted - Oh The Biomes We've Gone had shipped 1.8.3 on 2026-11-28 and was missed because the
project's Modrinth slug did not resolve during the audit. Superseded jars are parked in
`tools/work/jars-1201-prev-0.10.0/`.

| Jar | replaced | Bytes | SHA-1 (first 12) | Download URL |
|---|---|---|---|---|
| kaleidoscopecookery-1.7.0-forge+mc1.20.1.jar | 1.6.0 | 3809464 | C3ADE9E9D0A5 | `https://cdn.modrinth.com/data/v17FatAc/versions/Jtm73Mqn/kaleidoscopecookery-1.7.0-forge%2Bmc1.20.1.jar` |
| fish_of_thieves-mc1.20.1-v3.4.1-forge.jar | 3.4.0 | 2423646 | 5FC31E81E4C8 | `https://cdn.modrinth.com/data/BzOTnuqM/versions/JjBF0nQo/fish_of_thieves-mc1.20.1-v3.4.1-forge.jar` |
| Oh-The-Biomes-Weve-Gone-Forge-1.8.3.jar | 1.8.2 | 19072021 | 5E68E0034417 | `https://cdn.modrinth.com/data/NTi7d3Xc/versions/XVIwgA4K/Oh-The-Biomes-Weve-Gone-Forge-1.8.3.jar` |

No library moved on this leg: OTBWG 1.8.3 declares the same dependency set as 1.8.2, and Fish of
Thieves 3.4.1 declares the same as 3.4.0 (this leg's Fish of Thieves already wanted
`yet_another_config_lib_v3`, so the 1.21.1 leg's cloth-config -> YACL swap is this leg catching up,
not a new divergence).

One correction to `docs/PLAN-0.11.0.md` section 5.3 while measuring this set: of the five mods listed
as never boot-exercised on 1.20.1 for want of a library, **Create is not one of them**.
`create-1.20.1-6.0.8.jar` bundles flywheel 1.0.5, Ponder 1.0.91, Registrate and mixinextras via
jarjar, and its only other dependency, `jei`, is optional. Create has indeed never been booted here,
but not for the reason given - and that reason is repeated in the store copy, so it is a Phase 6
audit item. The other four need, measured from their own metadata: Hybrid Delights `hapi [1.1.3,)`,
Refurbished Furniture `framework [0.7.15,)`, Fish of Thieves `yet_another_config_lib_v3 [3.6,)` -
one jar each - and OTBWG four (`terrablender`, `corgilib`, `ohthetreesyoullgrow`, `geckolib`). So
three single-jar wins, not the two the plan estimated.

## Added 2026-12-11 — the 0.13.0 roster round (Forge 1.20.1 leg)

| Jar | Source | SHA-1 | Notes |
|---|---|---|---|
| MyNethersDelight-1.20.1-1.10.4-backport.1.jar | Modrinth CDN (project `O53VhQoZ`, version `pOBasFQT`) | `66131338…9de6`, verified | requires Farmer's Delight. **Disagrees with its own 1.21.1 build about which tags it defines**: on this leg it files its food in the `forge:` dialect (`forge:cooked_pork`, `forge:raw_pork`, `forge:raw_fishes`, `forge:dough`, `forge:pasta`, `forge:eggs`) where the 1.21.1 jar has moved to canonical `c:foods/*`. It also refs `nethersdelight:*` ids — the original Nether's Delight, which is not on this shelf. The fourth mod found to disagree across legs, after Farm & Charm, Create and AnvilCraft |
| heartydelight-forge-1.20.1-0.3.2.jar | CurseForge CDN, project 1847765, file 10094344 | `2773164b…f5af`, computed | requires Farmer's Delight. Contributes nothing to the payload on this leg either; present for the same inbound reason as on the modern leg |

`edge.forgecdn.net` 403s for project 1847765; `mediafilez.forgecdn.net` serves it.

Hearty Delight ships **7 files across every leg Pantrywork publishes** (Fabric 1.20.1/1.21.1/26.1–26.3,
NeoForge 1.21.1, Forge 1.20.1), which is rarer than its 267 downloads suggest. An earlier note in this
session had it as 26.3-only; that was the CurseForge search page showing only its newest file.

## Version policy — DECIDED 0.11.0 (D4): latest per platform

This set tracks the **newest upstream build available for this leg's Minecraft version**. The other
leg's set does the same for its own version, so the two legs legitimately hold different versions of
the same mod — that is the policy, not drift. Where that changes what a mod defines, the difference
is scoped in `platformFloors` in `tools/cost-floors.json`, and the full reasoning (including why a
constraint-shaped floor is carried over while a rescuer-shaped one is dropped) is in
`docs/FORGE-1201.md` under "Version policy per leg".

Consequence to respect when reading anything below: **a fact measured from a jar in this directory
is a fact about that jar, not about the mod.** Name the jar. 0.11.0 found three mods where the two
legs disagree about which tags the mod even defines — Farm & Charm (1.1.30 vs 1.0.14), Create
(6.0.10 vs 6.0.8) and AnvilCraft (1.5.5 vs 1.4.0).
