# Compat-target jars — provenance

Every jar under `tools/work/` is gitignored and **never redistributed**. THIS FILE, though, is
tracked, by a deliberate negation in `.gitignore`, as is its sibling `jars-1201/SOURCES.md`:
provenance text is not a jar, and CLAUDE.md cites this file for the re-fetch instructions, which a
gitignored file cannot supply. A fresh clone gets the sizes, the SHA-1s and the download URLs, and
fetches the jars itself. Keep it that way; do not let a jar in beside it.

Downloaded 2026-07-19 for dev-run testing:

| Jar | Source | Notes |
|---|---|---|
| FarmersDelight-1.21.1-1.3.2.jar | Modrinth CDN (project R2OftAxM, version GbNuOZ4S) | also resolved via Modrinth maven in build.gradle |
| croptopia-neoforge-1.21.1-4.2.4.jar | CurseForge CDN, project 415438, file 7958876 | requires EpheroLib; NeoForge floor 21.1.80 |
| EpheroLib-1.21.1-NEO-FORGE-1.2.0.jar | Modrinth CDN (project DIIgdJzf, version irMqtqYp) | Croptopia's required lib |
| pamhc2foodcore-NEOFORGE-1.21.1-1.0.4.jar | CurseForge CDN, project pams-harvestcraft-2-food-core, file 6919485 | no extra deps |
| oceansdelight-neoforge-1.0.4-1.21.1.jar | Modrinth CDN (DGiq4ZSW, ja5Qg1xw) | FD addon; ships no c: tags |
| ends_delight-2.6.1+neoforge.1.21.1.jar | Modrinth CDN (yHN0njMr, YTApg6Hl) | FD addon; self-tags c:foods/* |
| origins-0.3.jar | Modrinth CDN (origins-neoforge, latest 1.21.1) | diet-compat testing; needs Jupiter, NeoForge >= 21.1.228 |
| jupiter-2.3.7-1.21.1-neoforge.jar | Modrinth CDN (jupiter) | Origins' required lib |

Added 2026-09-13 for 0.7.0 (player-requested compat targets + their required libs):

| Jar | Source | Notes |
|---|---|---|
| create-1.21.1-6.0.10.jar | Modrinth CDN (project LNytGWDc, version UjX6dr61) | bundles Ponder 1.0.82, Flywheel 1.0.6, Registrate via jarjar; NeoForge floor 21.1.219 |
| bountifulfares-neoforge-1.21.1-3.0.12.jar | Modrinth CDN (project YgrSDjlb, version mobA3Cfl) | requires NexusLib >= 1.1.5; NeoForge floor 21.1.219 |
| nexuslib-neoforge-1.21.1-1.1.5.jar | Modrinth CDN (project bgDhVmqz, version 6oD2aKnX) | Bountiful Fares' required lib; NeoForge floor 21.1.206 |
| fish_of_thieves-mc1.21.1-v21.1.2.1-neoforge.jar | Modrinth CDN (project BzOTnuqM, version OP0UGzId) | requires Cloth Config >= 15.0; NeoForge floor 21.1.186; bundles mixinconstraints |
| cloth-config-15.0.140-neoforge.jar | Modrinth CDN (project 9s6osm5g, version izKINKFg) | Fish of Thieves' required lib |
| refurbished_furniture-neoforge-1.21.1-1.0.22.jar | CurseForge CDN, project 897116, file 7473565 | requires Framework >= 0.13.10 |
| framework-neoforge-1.21.1-0.13.11.jar | CurseForge CDN, project 549225, file 7530361 | Refurbished Furniture's required lib |

Added 2026-10-06 for 0.8.0 (five Farmer's Delight addons a player reported as incompatible, + their
required libs). Every SHA-1 below was verified against the Modrinth CDN file the API reports for that
version id; all nine load on NeoForge 1.21.1 and none of the five food mods has a NeoForge 26.x build
(checked per project: KC neoforge 1.21/1.21.1 only, H&H 1.20.1/1.21.1, CD 1.21.1, Cook's 1.21.1,
RD 1.20.1/1.21/1.21.1 — RD's 26.1-26.3 builds are Fabric-only, HD 1.21.1), so `src/neoforge26` is
untouched:

| Jar | Source | Notes |
|---|---|---|
| kaleidoscopecookery-1.6.0-neoforge+mc1.21.1.jar | Modrinth CDN (project v17FatAc, version g8w0b2ly) | SHA-1 9093e830c91a8f2e19eca7dda78713f0bbc21327; deps neoforge >= 21 + minecraft only (KubeJS optional); has mixins + an access transformer + enumExtensions |
| hearthandharvest-1.21.1-1.3.4.jar | Modrinth CDN (project 8EEEXOzj, version 7nTyt27O) | SHA-1 73d08be2ccccb38a74c7c684338e860f63e47792; requires farmersdelight >= 1.3.0; NeoForge floor 21.1.0; mixins + enumExtensions |
| culturaldelights-1.21.1-0.18.1.jar | Modrinth CDN (project YttyNOFA, version jL5hP1qm) | SHA-1 0be069977520f620e9ff771399430e79b51c3640; requires cookscollection >= 0.5.0 AND farmersdelight >= 1.3.0; **NeoForge floor 21.1.247 — which is why `neo_version` in gradle.properties was raised to 21.1.247 for 0.8.0. `tools/neo-server-1211` deliberately stays on 21.1.241, so this jar can never join a scenario there** |
| cookscollection-0.6.1.jar | Modrinth CDN (project QC7N8ljN, version z1YUDQXH) | SHA-1 46a4ec47cdb021ee2ecf9fdb5f54f7a6b6dc15dd; Cultural Delights' hard dep and the owner of `cookscollection:cooking_oil`; requires farmersdelight >= 1.2.3 (declared with the legacy `mandatory=true` key); NeoForge floor 21.1.160 |
| rusticdelight-neoforge-1.21-1.7.1.jar | Modrinth CDN (project foa4fGIH, version sAaG4pSA) | SHA-1 697df889af0cec1823cf5330fca62bf7f6e5037f; requires farmersdelight >= 1.3.1; NeoForge floor 21.1.219; `thirst` optional |
| hybrid_delights-neoforge-1.21.1-1.3.1.jar | Modrinth CDN (project WR49BBCu, version Xn5jgrRp) | SHA-1 b9673b4ced767789960028bc4e60d28d6fc74a36; `modLoader = "kotlinforforge"`; requires hapi >= 1.0.0 + farmersdelight (soft-pin "1.21.1-1.3.2", bare Maven spec so any version is accepted); NeoForge floor 21.1.219; hybrid_aquatic optional (its salt chain needs it) |
| hapi-neoforge-1.21.1-1.1.3.jar | Modrinth CDN (project yv9f5EAG, version 4HsWNhJz) | SHA-1 18a1da3fba0b84ab6a17c74081feb2dd4aff2475; Hybrid Delights' required lib. Also `modLoader = "kotlinforforge"`, and requires **geckolib >= 4.7.4**; NeoForge floor 21.1.150; defines no `c:` tag |
| geckolib-neoforge-1.21.1-4.9.3.jar | Modrinth CDN (project 8BmcQJ2H, version Grwn5rUB) | SHA-1 5cfe835472a5c5457ae9ac192d9d7b317454d5ac; HAPI's required lib (transitive); NeoForge floor 21.1.150; mixins + AT; defines no `c:` tag |
| kotlinforforge-5.12.0-all.jar | Modrinth CDN (project ordsPcFz, version uhJhCT7X) | SHA-1 d10d062caf1aad9aec82d7852f2fee1781735c1f; language provider for HD + HAPI. The outer jar is `FMLModType: LIBRARY` with NO neoforge.mods.toml — kfflang/kfflib/kffmod + the Kotlin stdlib are nested under `META-INF/jarjar/`. Defines no `c:` tag |

Added 2026-10-06 for 0.8.0, second wave (a sixth player report: "blueberries from biomes you'll go are
incompatible with any other modded blueberry"). The mod the player meant is **Oh The Biomes We've Gone**
(mod id `biomeswevegone`) — the older *Biomes You'll Go* (`byg`) stops at MC 1.19.4 and was never a
candidate. Every SHA-1 below was verified by asking the Modrinth API for the version that owns that
hash (`/v2/version_file/<sha1>`), which answered with the project, version id and official filename for
all four; the filenames here are Modrinth's own. BYG has **no 26.x build on any loader** (its 340
Modrinth versions cover 1.21.1/1.21.4/1.21.8/1.21.10/1.21.11 on fabric, forge, neoforge and quilt and
stop there), so `src/neoforge26` is untouched again and the bridge is inert on both 26.x jars:

| Jar | Source | Notes |
|---|---|---|
| Oh-The-Biomes-Weve-Gone-NeoForge-2.6.2.jar | Modrinth CDN (project NTi7d3Xc `oh-the-biomes-weve-gone`, version IaGaE5Tq) | SHA-1 09e5372e2d03fd68d5e9403ed7238d75efacaf52; 20.5 MB, the heaviest jar on this classpath (worldgen + mixins), which is why it and its three libs sit behind `-PnoByg` in build.gradle; requires terrablender >= 4.1.0.0, corgilib >= 5.0.0.2, ohthetreesyoullgrow >= 5.0.10 and geckolib >= 4.6; NeoForge floor 21.1.173 (so it CAN boot on tools/neo-server-1211's 21.1.241, unlike Cultural Delights). Singular `tags/item`, no `forge:` namespace. Its only judged `c:` tags are c:foods, c:foods/fruit and c:foods/soup, all three already `moot`, so it adds no cost floor |
| TerraBlender-neoforge-1.21.1-4.1.0.8.jar | Modrinth CDN (project kkmrDlKT, version 6e8GCrLb) | SHA-1 744394d979b422be560babf9df7a6800ede9ac5b; BYG's required lib; ships ZERO item tags |
| Corgilib-NeoForge-1.21.1-5.0.0.9.jar | Modrinth CDN (project ziOp6EO8, version nqrTa84r) | SHA-1 6699f876f9e10f936910055f7fe1a283d8bb9e0f; BYG's required lib; ships ZERO item tags |
| Oh-The-Trees-Youll-Grow-neoforge-1.21.1-5.3.4.jar | Modrinth CDN (project g8NOG5OR, version xxyD5Q7t) | SHA-1 4e7810b12c2796226deb95ea279fb766f034fd29; BYG's required lib (Modrinth marks it `server_only`); ships ZERO item tags |

BYG's fourth hard dep, **geckolib >= 4.6**, is already staged above for Hybrid Delights
(geckolib-neoforge-1.21.1-4.9.3.jar; 4.9.3 satisfies the floor). Because it is now a hard dep of BOTH
stacks (HAPI needs >= 4.7.4, BYG needs >= 4.6), build.gradle declares it OUTSIDE both flags and drops it
only when `-PnoHybridDelights` and `-PnoByg` are both passed — otherwise `-PnoHybridDelights` alone
would have taken GeckoLib away from BYG.

26.2 counterparts used for the NeoForge 26.2 smoke test are NOT kept here (session scratchpad only):
fish_of_thieves-mc26.2-v26.2.1.1-neoforge (Modrinth MhVFbQqd) + cloth-config-26.2.155 (Modrinth zErG1kOw),
refurbished_furniture-neoforge-26.2-1.0.25 (CurseForge file 8403607) + framework-neoforge-26.2-0.13.26
(CurseForge file 8403586). Croptopia/EpheroLib 26.2 are in `tools/work/jars-26x`.

## Coverage gap, stated rather than implied (checked 2026-10-07)

Every jar in this directory was re-hashed and matched against this file. The 13 added in the 0.7.0
and 0.8.0 waves above carry a SHA-1 here and all 13 match. The older jars predate the convention:
15 are named with their source but carry **no SHA-1**, and six are not named at all. Their measured
SHA-1s, recorded now so a swapped jar cannot pass unnoticed — provenance for these six was never
written down and is **not** reconstructed here:

| Jar | SHA-1 | Provenance |
|---|---|---|
| Aquaculture-1.21.1-2.7.21.jar | 93c2043c6a5cfbfbfba93321d044bc61d8a6547b | unrecorded |
| architectury-13.0.11-neoforge.jar | 008656a0702801174b8ec245ed7aad1921d6e9f1 | unrecorded (Let's Do required lib) |
| BrewinAndChewin-neoforge-4.5.0+1.21.1.jar | bc86c776779b16dec386f4b667ff46d9e2ecb88d | unrecorded |
| letsdo-farm_and_charm-neoforge-1.1.23.jar | 92febd01301604d4f4a9a3c5b1188b1ac8250edc | unrecorded |
| letsdo-meadow-neoforge-1.4.8.jar | a203a4b5180a55a3c97d32acf6299579ea45ad9f | unrecorded |
| letsdo-vinery-neoforge-1.5.3.jar | e920dbb720c2c010c45b137d195a5cc72a9afdd2 | unrecorded |

This is dev tooling only — nothing here ships — so it is a hygiene gap, not a release blocker. Fill
it the next time any of these six is re-downloaded, which is the only moment provenance is knowable.

Fabric-side jars live in `tools/fabric-server/mods` (downloaded 2026-07-19):
fabric-api 0.116.14 (Modrinth), FarmersDelight Refabricated 1.21.1-3.3.3
(Modrinth), croptopia-fabric-1.21.1-4.2.4 (CurseForge CDN, file 7958878),
EpheroLib-FABRIC-1.2.0 (Modrinth), plus the Fabric server launcher from
meta.fabricmc.net (loader 0.19.3 / installer 1.1.2).

## Added 2026-11-01 — the other three Pam's HarvestCraft 2 modules (BRIDGED in 0.9.0)

Downloaded to answer a player request to "add all of Pam's mods", and **bridged in 0.9.0 on
2026-11-03**: all three are in build.gradle's dev set and in the 1.21.1 toml template (21 → 24
optional AFTER deps). Food Core 1.0.4 was re-checked against CurseForge the same day and is
still the newest 1.21.1 NeoForge build. The measurements below are what the jars said and are
kept as the record of how the floors were derived.

| Jar | SHA-1 | Source |
|---|---|---|
| pamhc2crops-NEOFORGE-1.21.1-1.0.9.jar | 2a735b24c61a0007fe98de6cc2dc5d5fff4915a2 | CurseForge CDN, project pams-harvestcraft-2-crops (361385), file 8064883 |
| pamhc2trees-NEOFORGE-1.21.1-1.0.9.jar | 85d54e1d4d32f669d3f183945dc813360263ca91 | CurseForge CDN, project pams-harvestcraft-2-trees (365460), file 7847533 |
| pamhc2foodextended-NEOFORGE-1.21.1-1.0.0.jar | 0cf7f668fdedef93446f33215484913991185102 | CurseForge CDN, project pams-harvestcraft-2-food-extended (402231), file 6221521 |

Measured from the jars, 2026-11-01:

- All three ship `c:` tags and **none files anything into `c:foods/*`** — the same dialect shape
  as Food Core, so no new architecture. `c:` item-tag files: Crops **424**, Trees **139**,
  Food Extended **393** (Food Core has 196).
- Pam's dialect is two-level: `c:<family>` is pure references to `c:<family>/<leaf>`, and each
  leaf holds exactly ONE item. That is why so few items touch judged tags.
- Judged tags each jar DEFINES (every one needs a floor row or the generator stops):
  Crops **14**, Trees **8**, Food Extended **31** = **53**.
- Items needing a new cost row: Crops **9** (cabbage, corn, onion, tomato, blueberry,
  elderberry, pineapple, barley, oats — all `...item`), Trees **6** (banana, lemon, mango,
  orange, plum, walnut), Food Extended **0**. Total **15**.
- Food Extended contributes **zero** own items to judged tags: its judged tags are umbrellas over
  its own UN-judged leaves (silken-tofu butter/cheese, the tofu meat analogues, sesame/mushroom
  oil) plus five Food Core items already costed.
- Reach: of Crops' 197 tagged items **193** already sit in families Pantrywork bridges, and Trees
  **47 of 48**. Food Extended is the outlier — **725 of its 871 items are in no `c:` tag at all**
  (the prepared dishes), so no tag work can reach them. Say that plainly in store copy rather
  than implying "all of Pam's" is covered.
- **Seed rule needs no change, verified item by item.** Every Crops produce item is in
  `minecraft:villager_plantable_seeds` (you plant the food itself) and `oatsitem` is also in
  `c:seeds/oat` — but all 15 are also in their own mod's food tags, so `Test-IsSeed` rule 3
  correctly does not fire, and none of the names ends in `_seed`/`_seeds`/`_sapling`. This is a
  live trap for any future Pam's item that is NOT in one of its own food tags: read the
  generator's "dropped seeds:" line.
- No extra libraries, and each declares only `neoforge [21.1.0,)` + `minecraft [1.21.1,1.22)`.
  All three are therefore eligible for tools/neo-server-1211 (21.1.241), unlike Cultural Delights.
- **None of the three declares a dependency on the others or on Food Core**, although the
  Food Extended store page says it requires Crops and Trees. Expect possible RecipeManager parse
  errors in the Cook's-Collection-pizza mould (Food Extended's 1.21.1 build is 1.0.0 against
  Crops/Trees 1.0.9) — measure on the first boot, do not assume.

Refreshed 2026-12-02 for 0.11.0 (`docs/PLAN-0.11.0.md` Phase 1). Twelve roster mods had moved on,
four of them before 0.10.0 even shipped. Every SHA-1 and byte count below was verified against what
the Modrinth API declared for that version id at download time, and **this time the download URL is
recorded** - the 0.10.0 pass had to fall back to size+hash because URLs were not kept. The
superseded jars are parked in `tools/work/jars-prev-0.10.0/` so GATE 2 can bisect by restoring them
one mod at a time; that directory is a SIBLING of this one on purpose, because GenerateBridges.ps1
globs `*.jar` non-recursively in this directory only.

| Jar | replaced | Bytes | SHA-1 (first 12) | Download URL |
|---|---|---|---|---|
| FarmersDelight-1.21.1-1.3.4.jar | 1.3.2 | 3160490 | 27675DDFCB8C | `https://cdn.modrinth.com/data/R2OftAxM/versions/XTVZDOol/FarmersDelight-1.21.1-1.3.4.jar` |
| bountifulfares-neoforge-1.21.1-3.0.13.jar | 3.0.12 | 4322580 | 56CB8A97CB06 | `https://cdn.modrinth.com/data/YgrSDjlb/versions/w8uM2PS4/bountifulfares-neoforge-1.21.1-3.0.13.jar` |
| hybrid_delights-neoforge-1.21.1-1.3.4.jar | 1.3.1 | 654389 | D60DF194A0D2 | `https://cdn.modrinth.com/data/WR49BBCu/versions/1DAyQvzr/hybrid_delights-neoforge-1.21.1-1.3.4.jar` |
| letsdo-vinery-neoforge-1.5.6.jar | 1.5.3 (beta) | 2570708 | 2E2866BA9ABD | `https://cdn.modrinth.com/data/1DWmBJVA/versions/NmoLFrhq/letsdo-vinery-neoforge-1.5.6.jar` |
| hearthandharvest-1.21.1-1.4.3.jar | 1.3.4 | 2906843 | 5E67BA0A79A4 | `https://cdn.modrinth.com/data/8EEEXOzj/versions/hOEbGYD8/hearthandharvest-1.21.1-1.4.3.jar` |
| Aquaculture-1.21.1-2.7.22.jar | 2.7.21 | 608905 | 972B0AB7F0F0 | `https://cdn.modrinth.com/data/Vl1uNAuy/versions/EVDXfAI9/Aquaculture-1.21.1-2.7.22.jar` |
| culturaldelights-1.21.1-0.19.8.jar | 0.18.1 | 1004043 | E4F9FBD0476C | `https://cdn.modrinth.com/data/YttyNOFA/versions/LYCtSz7r/culturaldelights-1.21.1-0.19.8.jar` |
| letsdo-meadow-neoforge-1.4.11.jar | 1.4.8 | 2294688 | EE0620BA0938 | `https://cdn.modrinth.com/data/ra7o6Sl7/versions/7Vh0PDaP/letsdo-meadow-neoforge-1.4.11.jar` |
| kaleidoscopecookery-1.7.0-neoforge+mc1.21.1.jar | 1.6.0 | 3696498 | E2AE2226F5FC | `https://cdn.modrinth.com/data/v17FatAc/versions/COtTVhOl/kaleidoscopecookery-1.7.0-neoforge%2Bmc1.21.1.jar` |
| Oh-The-Biomes-Weve-Gone-NeoForge-2.6.4.jar | 2.6.2 | 20512921 | C234C80C67B9 | `https://cdn.modrinth.com/data/NTi7d3Xc/versions/NRxM0osj/Oh-The-Biomes-Weve-Gone-NeoForge-2.6.4.jar` |
| fish_of_thieves-mc1.21.1-v21.1.3.1-neoforge.jar | 21.1.2.1 | 1898597 | 531796C877EB | `https://cdn.modrinth.com/data/BzOTnuqM/versions/qYikfFY0/fish_of_thieves-mc1.21.1-v21.1.3.1-neoforge.jar` |
| letsdo-farm_and_charm-neoforge-1.1.30.jar | 1.1.23 | 2875644 | B9682783EBA4 | `https://cdn.modrinth.com/data/HJetCzWo/versions/MHwqmUI6/letsdo-farm_and_charm-neoforge-1.1.30.jar` |

Libraries, refreshed in the same pass. **None of these carries a food tag, so none of them moves the
payload** - they are here because four of the refreshed mods raised or changed a library floor, and a
missing library breaks the boot matrix (Phase 5) much later with an error that points at the library
instead of at the refresh:

| Jar | replaced | Bytes | SHA-1 (first 12) | Download URL |
|---|---|---|---|---|
| Oh-The-Trees-Youll-Grow-neoforge-1.21.1-5.3.6.jar | 5.3.4 | 176815 | 634FB85DD22D | `https://cdn.modrinth.com/data/g8NOG5OR/versions/7zqZzoiq/Oh-The-Trees-Youll-Grow-neoforge-1.21.1-5.3.6.jar` |
| nexuslib-neoforge-1.21.1-1.2.2.jar | 1.1.5 | 180071 | 75F85C9595DE | `https://cdn.modrinth.com/data/bgDhVmqz/versions/y8nzE8x2/nexuslib-neoforge-1.21.1-1.2.2.jar` |
| yet_another_config_lib_v3-3.8.2+1.21.1-neoforge.jar | NEW | 1118651 | FE270C9F6E0A | `https://cdn.modrinth.com/data/1eAoo2KR/versions/7TVdVtxF/yet_another_config_lib_v3-3.8.2%2B1.21.1-neoforge.jar` |
| letsdo-foundation-neoforge-1.1.0.jar | NEW | 784047 | 48EE531FE683 | `https://cdn.modrinth.com/data/fUmGbGfK/versions/eJNr3phb/letsdo-foundation-neoforge-1.1.0.jar` |

Why each library moved:

- **Oh The Trees You'll Grow 5.3.4 -> 5.3.6** - OTBWG 2.6.4 raised its floor to `[5.3.5,)`. Taking
  OTBWG without this would have left a jar that cannot load.
- **NexusLib 1.1.5 -> 1.2.2** - Bountiful Fares 3.0.13 raised its floor to `[1.2.0,)`.
- **YetAnotherConfigLib 3.8.2, new** - Fish of Thieves 21.1.3.1 **swapped** `cloth_config` for
  `yet_another_config_lib_v3 [3.8,)`. `cloth-config-15.0.140-neoforge.jar` is now required by
  nothing in this directory; it is kept because it ships no tags and costs nothing, but it is no
  longer load-bearing.
- **[Let's Do] Foundation 1.1.0, new** - Meadow 1.4.11 added a required dep on a mod whose **id** is
  `foundation`. Two Modrinth projects answer to that name; the right one was settled by reading
  `modId` out of the jar rather than by matching the title, and the other candidate has no 1.21.1
  NeoForge build at all.

Run `python -I tools/CheckJarSet.py tools/work/jars` after any change here. It fails on a duplicate
mod id (two builds of one mod get their tags unioned, measuring a mod that does not exist) and on an
unsatisfied required dependency, and it understands the three things that make a satisfied
dependency look broken: jarjar bundling, `${file.jarVersion}` placeholders, and bare Maven
versions being soft requirements.

## Added 2026-12-11 — the 0.13.0 roster round (modern leg)

`edge.forgecdn.net` returns **403** for both CurseForge projects below; `mediafilez.forgecdn.net`
serves them, same path shape (`files/<id div 1000>/<id mod 1000>/<name>`). The 0.12.0 notes name
`edge` as *the* CurseForge CDN host, and it is not universal — try `mediafilez` before concluding a
CurseForge fetch is blocked.

| Jar | Source | SHA-1 | Notes |
|---|---|---|---|
| MyNethersDelight-1.21.1-1.10.4.1.jar | Modrinth CDN (project `O53VhQoZ`, version `SGFJBL5q`) | `9c54439d…ff35`, verified against Modrinth's declared hash | requires Farmer's Delight; optional Miner's Delight / Brewin' & Chewin' / Farmer's Respite. **The whole payload change of this release is this jar's** |
| twilightforest-1.21.1-4.8.3345-universal.jar | CurseForge CDN, project 227639, file 7797302 | `9cfd4154…b580`, computed | no required deps. 27 MB and 983 item models on the dev classpath — the heaviest jar in this set by an order of magnitude |
| heartydelight-neoforge-1.21.1-0.3.2.jar | CurseForge CDN, project 1847765, file 10094345 | `d4dfd28e…e192`, computed | requires Farmer's Delight. **Contributes nothing to the payload** (its only conventional tag is `c:foods/soup`, which is moot): it is here because its 66 recipes make 80 reads of 13 tags Pantrywork writes, so the whole roster flows INTO it. Scanned so the claim is measured, not assumed |

**Not added, measured and declined** (full reasoning in `docs/DECISIONS-0.13.0.md`): Delightful
(`Delightful-1.20.1-3.8.1.jar`, SHA-1 `4fff8803…647a`) — a compat hub whose 86 uncosted items
belong to ~18 mods that are not on this shelf, so bridging its dialect means scanning eighteen more
jars; taken inbound-only, which needs no jar here. Toasty's Stardew Delight
(`stardew_delight-1.0.2-neoforge-1.21.1.jar`, SHA-1 `3428d19c…02d2`) — nothing in the canonical
axis. My Nether's Delight's Fabric build (`mynethersdelight-3.2.0-fabric+1.21.1.jar`, SHA-1
`400a3d6f…45fe`) was fetched to check the 26.x story and is a DIFFERENT mod version line (3.2.0);
this set tracks the NeoForge 1.21.1 build per the version policy below.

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
