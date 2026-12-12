# Pantrywork — publishing kit (current as of v0.13.0, the roster round)

**0.13.0 is a FIVE-file release:** every payload changed, so all five files are uploaded. So were
0.12.0 and 0.11.0; 0.10.0 was one file — do not carry that older instruction forward.

Store copy for the Modrinth / CurseForge project pages. Bump this file in the same pass as
`CHANGELOG.md` and `README.md` — never one alone.

**Files to upload — ADD as new versions; never delete older ones.**

| Upload as version | File | Game version tags | Loader | Dependencies |
|---|---|---|---|---|
| `0.13.0+mc1.21.1` | `dist/0.13.0/pantrywork-0.13.0.jar` | 1.21.1 | neoforge | none |
| `0.13.0+mc1.21.x-fabric` | `dist/0.13.0/pantrywork-0.13.0-fabric.jar` | 1.21.1–1.21.11 (booted on 1.21.1, 1.21.10, 1.21.11) | fabric | Fabric API, required |
| `0.13.0+mc26-fabric` | `dist/0.13.0/pantrywork-0.13.0-fabric-mc26.jar` | 26.1.2, 26.2 | fabric | Fabric API, required |
| `0.13.0+mc26` | `dist/0.13.0/pantrywork-0.13.0-neoforge-mc26.jar` | 26.1.2, 26.2 | neoforge | none |
| `0.13.0+mc1.20.1-forge` | `dist/0.13.0/pantrywork-0.13.0-forge-mc1201.jar` | 1.20.1 | **forge** | none |

Publish: `tools\publish.ps1 -Version 0.13.0 -ChangelogFile tools\changelog-current.md` (dry-run first).
The version names above are exactly what `publish.ps1` generates (`<Version>+mc<label>[-fabric]`).
**Do not pass `-Only`** — 0.10.0 was a single-file release and used it; this one is all five legs.
**0.13.0 WENT UP BY API FOR THE FILES AND BY BROWSER FOR THE PAGES, and that split is now the
documented route (2026-12-12).** `publish.ps1` uploaded all ten files (Modrinth leg, then
`-SkipModrinth` for CurseForge) with no error. **Verified:** Modrinth by the public API — 39 → 44
versions, SHA-1 and byte size matching the staged jars, release type, game versions 1/11/2/2/1,
Fabric API on the two Fabric files only; CurseForge by the **author console** (all five `Approved`,
no duplicate rows) **and** a CDN HEAD byte-check (ids 10248040/041/044/048/049, every
`Content-Length` exact).

**THE PAT QUESTION IS SETTLED, AND THE ANSWER IS PER-SCOPE.** The stored `MODRINTH_TOKEN` **created
all five versions** and then answered **401 `invalid_credentials` to `PATCH /v2/project/rNg1wypx`**
minutes later. It holds version-create and has **no project-write scope**, and Modrinth returns the
identical error body for a missing scope as for a revoked token — so `GET /v2/user` never could
decide it. **The only sound test is the action you intend.** Until the PAT is reissued with **Write
projects**, summary / description / gallery go through a signed-in browser (which needs no token).
Note the built-in browser pane is signed in to neither store; 0.13.0's page edits were done in
Claude in Chrome.

**Fabric API, on BOTH stores:** `publish.ps1` sends **Fabric API** as a required dependency of the two
Fabric files (Modrinth project `P7dR8mSH`, `required`; CurseForge relation slug `fabric-api`,
`requiredDependency`), and both Fabric jars declare `"fabric-api": "*"` in `fabric.mod.json` (re-read
out of the staged 0.8.0 jars). Without it Fabric Loader refuses to start and names the missing
dependency (booted on the staged 0.8.0 `-fabric` jar: it refuses to start, naming `fabric-api`). The
2026-10-06 dry run (`-DryRun -SkipCurseForge`) listed it on the two Fabric files only; the CurseForge
relation was not printed (that dry run skips CurseForge). After the upload, confirm it on the live
pages (release blockers below); add it by hand where a store dropped it.

Build all five with
`./gradlew clean build -Prelease fabricJar fabricJar26 neoJar26 forgeJar1201`, then copy
`build/libs/*.jar` into `dist/0.13.0/`. The 0.13.0 payload changed on **every** loader — My
Nether's Delight's whole cut of pork brings `c:rawpork` and `c:cookedpork` back as files, adds
`bridged/foods_cooked_pork`, and rewrites the four pork tags that already existed; Twilight Forest
adds nine berries to `c:fruits`; the Forge leg gets the same delta in `forge:` spellings — so
upload all five files. Staged jars (built 2026-12-11; the same bytes are in `dist/0.13.0`; SHA-1
and size measured in this pass — every earlier staged set is superseded and must not be uploaded):
`pantrywork-0.13.0.jar` 5081D5A80014F03C59139BED3C3B1F62FE02715B, 90,339 bytes ·
`-fabric` 1983D3A1CD1A82AD0AD92E76AECBB233D487DC9E, 87,325 ·
`-fabric-mc26` 7BBE21DC9093C22EA466601B3A6054F0D9969597, 87,324 ·
`-neoforge-mc26` 046E52CCE7F538136B091C041B744BC7CF310BF8, 87,662 ·
`-forge-mc1201` 5458665D872405FF75D7CEE7BCAC21E4E180E6AD, 56,392.
The four 1.21/26.x jars each carry **154 payload files** — 115 in the `c:` namespace, 19 in
`pantrywork:` (the role and bridged tags), 16 conditional-overlay tag files in **14** overlays
(keys unchanged since 0.11.0: this release adds no new swap, so `pantrywork_gate_1..9` did not
renumber), three foreign-namespace tags and `pack.mcmeta` — byte-identical across all four and
against `src`. The Forge jar carries **112** (88 in `forge:`, 20 in `pantrywork:`, the same three
foreign tags, no overlays: pack format 15 has none). Version `0.13.0`,
authors `SapperSquad`, no email string anywhere, and no test recipe, structure template or gametest
class on any of the five. `tools\CheckReleaseJars.py dist\0.13.0` asserts every line of that
paragraph and must print ALL CLEAN before an upload (it does, 2026-12-11 and re-run 2026-12-12,
exit 0, with full payload parity 0 missing / 0 extra / 0 differing across all five jars and against
both source trees). These exact files were booted by the dedicated test servers in the 0.13.0
verification record in CLAUDE.md (each boot prints its jar's SHA-1). The
dev-server suites run the source tree, whose payload matches all five jars apart from the two
dev-only files `-Prelease` strips.
Both NeoForge jars declare the food mods as optional AFTER deps (read from the staged jars'
`neoforge.mods.toml`). The 1.21.1 jar lists **27**: farmersdelight, croptopia, pamhc2foodcore,
pamhc2crops, pamhc2trees, pamhc2foodextended, oceansdelight, ends_delight, vinery, farm_and_charm,
meadow, brewinandchewin, aquaculture, create, bountifulfares, fishofthieves, refurbished_furniture,
kaleidoscope_cookery, hearthandharvest, culturaldelights, cookscollection, rusticdelight,
hybrid_delights, biomeswevegone, **anvilcraft** (0.11.0) and — new in 0.13.0 —
**mynethersdelight** and **twilightforest**. The Forge 1.20.1 jar lists **23** — that list minus
pamhc2crops, pamhc2trees, bountifulfares and twilightforest, which have no Forge 1.20.1 jar in the
measured set. The 26.x jar lists **12**, UNCHANGED at 0.13.0 — the 1.21.1 list minus create,
bountifulfares, the three Pam's modules added at 0.9.0, the seven 0.8.0 ids, anvilcraft and both
0.13.0 additions. For anvilcraft and the older ids the reason is that no **NeoForge** 26.x build
exists (Rustic Delight has a Fabric 26.x build, which a NeoForge dep list cannot name); for the two
new ones the reason is different and worth keeping straight: **no 26.x build of either has been
measured here**. The shared modern payload does carry their entries on that leg and every one is
`required: false`, so a 26.x pack holding those mods resolves them — but a roster number on a store
page is a promise, and it moves when a jar is measured, not before. The list still names mods with
no 26.x build at all, such as Pam's and Farm & Charm, which is harmless for optional deps. Fabric
metadata carries no compat entries.

**Hearty Delight and Delightful are NOT on the roster, and that is deliberate.** Both were measured
against this release and neither adds a single payload entry — Hearty Delight's only conventional
tag is the moot `c:foods/soup`, and Delightful was taken inbound-only. What they do is *read* what
Pantrywork fills (Hearty Delight alone: 80 recipe slots into 13 of our tags). The roster number is
the optional-AFTER list, and gallery 4 renders it as "N mods bridged", so counting them there would
be a false claim of exactly the shape this page has carried before. Say "tested compatible"
anywhere they appear in prose, never "bridged".

**Also on both stores this release** (store-mirror rule): paste the new Summary and Project description
below, and replace **gallery 4 only** — the roster moves twenty-five → twenty-seven, which also
re-lays the card as a clean 9x3 grid. The banner, galleries 1–3 and the icon regenerate
byte-identical and must not be re-uploaded; `tools/GenPromo.java` throws if its roster disagrees with
`FOOD_MOD_COUNT`, so the render refusing to run is the guard working.

Fabric version range: the 1.21.x file declares `>=1.21.1 <1.22` and is tagged 1.21.1–1.21.11 from that
range; it was booted on 1.21.1, 1.21.10 and 1.21.11 (versions in between were not booted). 2026-08-08:
the same unmodified jar passed live suites on 1.21.10 (FD Refabricated + Croptopia Refabricated, incl.
cross-mod smoothie craft) and 1.21.11 (FD Refabricated; Croptopia Refabricated caps at 1.21.10).
Croptopia Refabricated uses the same `croptopia:` namespace and tag dialect (640 c: files) but a
different mod id, `croptopia-refabricated`. Since 0.7.0 that id matters: the Fabric conditions for
Croptopia-dependent swaps name both ids. The first 0.7.0 build named only `croptopia` and failed its
1.21.10 boot (5/2); the staged build passes it.

**NeoForge 26.x (new at 0.4.0):** `-neoforge-mc26` is data-only like the Fabric jars — no
modLoader declared in neoforge.mods.toml (26.x's no-code FML convention; lowcodefml is
deprecated), both `logoFile` AND `iconFile` so the icon shows on 26.1 and 26.2, MC range
`[26.1,27)`. The 1.21.x NeoForge file stays 1.21.1-only (FD proper and Pam's never shipped
past it); on 26.x the NeoForge food ecosystem is Croptopia + EpheroLib + Aquaculture 2 —
exactly what All the Mods 11 ships — and Pantrywork is verified against those.

Build the 1.21.1 NeoForge artifact with `./gradlew build -Prelease` — the plain `build` task leaves
the GameTest classes, the `pantrywork:empty` structure template, and the dev-only test recipes in the
jar. Fabric artifacts (`fabricJar`, `fabricJar26`) and `neoJar26` are data-only (no classes) with dev
content always excluded. Store version tags come from `publish.ps1`; the versions actually booted are
in the log below.

**Verification log** (every claim below was a live server boot + RCON suite, never inference):
- 2026-07/08: 1.21.1 FD+Croptopia+Pam's · 1.21.10 FD Refab + Croptopia Refab (7/7, cross-mod craft) ·
  1.21.11 FD Refab (6/6) · 26.1.2 FD Refab + Croptopia 4.3.1 (7/7, cross-mod craft) · 26.2 FD Refab (6/6).
- 2026-08-22 (0.4.0): **NeoForge 26.1.2.94** (the exact ATM11 build) solo — metadata clean,
  role tags + release purity green, required-false skip proven with Aquaculture absent ·
  **NeoForge 26.1.2.94 + Croptopia 4.3.1 + EpheroLib 1.3.0 + Aquaculture 2.9.2** (7/7: forward
  bridge, dairy/protein role chains incl. new Largemouth Bass, generated `c:fishes` union,
  negative, purity) · **NeoForge 26.2.0.64** solo (6/6) and **+ Croptopia 26.2** (5/5) ·
  **Fabric 26.1.2** FD Refab 3.6.17 + Croptopia 4.3.1 + pantrywork 0.4.0 (7/7 incl. smoothie
  craft) · **Fabric 26.2** same set (7/7 — smoothie craft newly possible on 26.2) ·
  **1.21.1 GameTests 5/5** with the full ten-mod dev set (payload-change regression).
  Note: recipe-level foreign-ingredient crafts on NeoForge-26 await FD's NeoForge port (in
  flight upstream, PR #1374) — Croptopia 26.x includes vanilla milk itself, so no honest
  bridge-craft pair exists there yet; tag-level bridging (what RecipeManager consumes) is
  fully exercised. Croptopia's 26.x port dropped its own `c:fishes`; on 26.x that dialect tag
  exists purely through Pantrywork's generated union (asserted live).
- 2026-08-29 (0.5.0): `tools/AuditRoles.ps1` green in both modes (0 seed violations, 0
  required-but-undefined refs) and proven non-vacuous by injecting a bogus required ref ·
  new `tagtest-seedfix.txt` 11/11 live (Croptopia produce still bridges; its seeds no longer
  reach `c:foods/vegetable` or `garnish`; plantable-food onion and roasted seed foods
  correctly retained) · all seven 1.21.1 RCON suites 90/90 · GameTests 5/5 ·
  `-PnoCompatMods` boot clean (0 errors, vanilla 4/4).
- 2026-08-30 (0.6.0): all TEN 1.21.1 RCON suites 126/126 (new tagtest-collisions 15/15 and
  tagtest-milkshim 11/11, whose negative asserts prove the milk shim does NOT widen to the
  six-item c:drinks/milk union) · GameTests 5/5 · `-PnoCompatMods` boot clean (0 errors,
  vanilla 5/5) · AuditRoles green incl. the new shim-containment check, proven non-vacuous by
  joining the shim to #c:foods and confirming exit 1.
- 2026-09-13 (0.7.0). **SUPERSEDED as the current release by the 0.8.0 block below** — kept as the
  record of what 0.7.0 was measured on; its SHA-1s (8DDE4467 / B884D869 / ACC303CC / C3828E60) are the
  0.7.0 jars, not the files to upload now. It in turn replaced every earlier 0.7.0
  result: those runs used builds from before the final repair round (SHA-1s 6993E4FB / F666A5AA /
  D79D4686 / 3E101DD7 and older). Every suite output classified by
  `tools/CountSuite.ps1` (an unannotated "Unknown item tag", a missing answer or a 0/0 suite counts as a
  failure; "+ N expected" = lines annotated as closed-condition probes, which must answer "Unknown item
  tag"). Clean world and fresh logs per boot, stopped via RCON, java confirmed exited; every dedicated
  server's Pantrywork jar SHA-1-checked against `dist/0.7.0` before boot.
  - **Static:** generator 88 tag files + `pack.mcmeta` (8 conditional, in 5 overlays; 11 GATE / 45
    EXCLUDE / 7 rescued PASS), re-run hash-identical · `-SelfTest` passed · AuditRoles full (556 Pantrywork
    routes judged, 14 GATE verdicts proven conditional, 79 dilution-guard pairs) and `-Minimal` (505 / 11 /
    70), every counter 0 · release jars: 126 payload files each (117 data files + `pack.mcmeta` + 8
    conditional-overlay tag files), byte-identical to source (0 missing, extra or differing; no duplicate
    entries), no test recipe, structure template or gametest class, version 0.7.0, authors SapperSquad;
    both Fabric jars declare `fabric-api`.
  - **NeoForge 1.21.1 dev boot** (every compat mod, incl. Create 6.0.10, Bountiful Fares 3.0.12, Fish of
    Thieves 21.1.2.1, Refurbished Furniture 1.0.22; runs the source tree, byte-identical to the jars'
    payload): 13 suites 391/0 — tagtest 14, multi 14, reverse 18 (Pam's Grilled Cheese & Ham from F&C
    butter + B&C wedge, and the same recipe refusing Croptopia cheese), crafttest-reverse 4, crafttest 4,
    addons 8, origins 11, letsdo 49, brewaqua 24, seedfix 10, collisions 17, milkshim 15, feedback 203 (FD
    egg sandwich from Pam's + BF eggs; bread from Pam's bakeware + Create dough; Croptopia banana nut bread
    from Create flour + FoT banana + BF walnut; the melon slice in `c:fruits`). tagtest-nofandc is 18/3 on
    this boot by design (its three "Farm & Charm absent" lines must fail while F&C is loaded) ·
    **`-PnoFarmAndCharm`**: nofandc 21/0 (bread from Croptopia dough without F&C; FD, Pam's and Create
    dough out of Croptopia's `c:doughs`), feedback 203/0 · **`-PnoCompatMods`**: tagtest-nofd 5/0 ·
    **GameTests 7/7**.
  - **NeoForge 1.21.1 dedicated server** (21.1.241, release jar): alone, tagtest-neo26 5/0 (tagtest-nofd
    4/1 there: its cake line needs the dev-only test recipe) · five mod combinations that switch the
    Pam's, Croptopia, Create and flour conditions on and off (the Farm & Charm condition was switched on
    the dev server above); S1-S4 each tagtest-gates 12/0 plus its own file, S5 its own file only: S1 FD + Meadow 5/0 · S2 + Pam's 12/0 ·
    S3 + Pam's + Croptopia 16/0 (Croptopia grilled cheese from Pam's cheese) · S4 FD + Meadow + Croptopia
    7/0 (Croptopia banana smoothie with FD milk) · S5 Create alone 6/0 + 1 expected (Create's flour out
    of `c:flour` with no flour mod installed).
  - **NeoForge 26.1.2.94** + Croptopia 4.3.1 + EpheroLib 1.3.0 + Aquaculture 2.9.2: neo26-compat 7/0,
    neo26-gates 6/0 + 4 expected; alone: tagtest-neo26 5/0 · **NeoForge 26.2.0.64** + Croptopia 4.3.1 +
    Fish of Thieves 26.2.1.1 + Refurbished 1.0.25: compat262 5/0, neo26-feedback 37/0 (Croptopia
    pineapple chicken from a FoT pineapple, banana smoothie from a FoT banana, half pineapple refused),
    neo26-gates 6/0 + 4 expected; alone: tagtest-neo26 5/0.
  - **Fabric** (Fabric Loader 0.19.3) **1.21.1** (FD Refab 3.3.3 + Croptopia 4.2.4, Fabric API 0.116.14):
    tagtest-fabric 7/0 (Croptopia banana smoothie from FD milk), fabric-gates 12/0 + 4 expected · **Fabric
    1.21.10** (FD Refab 3.4.2 + Croptopia Refabricated 0.10.0, API 0.138.4): 7/0 + 12/0 + 4 expected ·
    **Fabric 1.21.11** (FD Refab 3.6.13, API 0.141.6): tagtest-fabric-fd 9/0 · **Fabric 26.1.2** (FD Refab
    3.6.17 + Croptopia 4.3.1, API 0.155.2) and **Fabric 26.2** (same mods, API 0.156.0): 7/0 + 12/0 + 4
    expected each.
  - **Fabric 1.21.1 without Fabric API** (the staged `-fabric` jar alone): Fabric Loader refused to start
    and named the missing dependency ("requires any version of fabric-api, which is missing!"); exit code
    1, no world created.
  - Logs (all 19 boots): harness baseline only; zero lines about `pack.mcmeta`, overlays, conditional
    tags or tag loading ("Couldn't load tag", "Failed to load", "Missing data pack"), with the
    conditions on or off.
  - Not covered: the four new mods on Fabric (no Fabric harness carries them); Sinytra Connector; Quilt.
- 2026-10-06 (0.8.0, first staging). **SUPERSEDED as the current release by the 0.8.0 re-cut block
  below** — kept as the record of what that staging was measured on. The seed-rule blocker fix
  (`CHANGELOG.md` 0.8.0, "Under the hood") changed eight generated tag files, so all four jars were
  rebuilt and every result here ran bytes that are no longer the release; those four superseded jars
  were moved out of `dist/0.8.0`, and their SHA-1s are deliberately gone from this file so nothing
  stale can be uploaded. Suite outputs classified by `tools/CountSuite.ps1` (an unannotated "Unknown item tag", a
  missing answer or a 0/0 suite counts as a failure; "+ N expected" = lines annotated as closed-condition
  probes, which must answer "Unknown item tag"). Clean world and fresh logs per boot; every dedicated
  server's Pantrywork jar SHA-1-checked against `dist/0.8.0` before boot.
  - **Static:** generator 104 tag files + `pack.mcmeta` (16 conditional, in 14 overlays; 42 GATE / 66
    EXCLUDE / 11 rescued PASS), re-run hash-identical · `-SelfTest` passed · AuditRoles full (730
    Pantrywork routes judged, 46 GATE verdicts proven conditional) and `-Minimal` (672 routes, 42
    gates), both exit 0 · release jars: 144 payload files each (127 data files + `pack.mcmeta` + 16
    conditional-overlay tag files), identical across all four jars, version 0.8.0, authors SapperSquad,
    no test recipe, structure template or gametest class; both Fabric jars declare `fabric-api`.
  - **NeoForge 1.21.1 dev boot** (every compat mod, including the five new ones): 14 suites at their
    header counts, including the new `tagtest-kaleido` at 101 passed / 0 failed / 5 expected,
    `tagtest-letsdo` 50 and `tagtest-feedback` 204 (both of which moved by exactly the gate churn this
    release introduced) · **`-PnoFarmAndCharm`**: tagtest-nofandc 21/0 · **`-PnoCompatMods`**:
    tagtest-nofd 5/0 · **GameTests 7/7**.
  - **NeoForge 1.21.1 dedicated server** (21.1.241, release jar): alone, plus eleven gate scenarios
    S1–S11 that switch the Pam's, Croptopia, Create, Farm & Charm, Cook's Collection, Hearth and
    Harvest, Kaleidoscope Cookery and Rustic Delight conditions on and off at item level. 13 of the 14
    overlays get both an open and a closed proof here.
  - **NeoForge 26.1.2.94 and 26.2.0.64**, each with Croptopia (compat suites, solo boots, and
    `tagtest-neo26-gates` at 7 passed / 0 failed / 12 expected: Croptopia is the only rescuer with a
    NeoForge 26.x build, so exactly three of the fourteen overlays open there).
  - **Fabric** 1.21.1, 1.21.10, 1.21.11, 26.1.2 and 26.2: `tagtest-fabric` 7/0, `tagtest-fabric-gates`
    22 passed / 0 failed / 10 expected, `tagtest-fabric-fd` 9/0 on the 1.21.11 harness.
  - **Fabric without Fabric API** (the staged `-fabric` jar alone): Fabric Loader refuses to start and
    names the missing dependency.
  - 22 boots, 33 suite runs, all green.
  - **Publish dry run** `tools\publish.ps1 -Version 0.8.0 -ChangelogFile tools\changelog-current.md
    -DryRun -SkipCurseForge`: exit 0, all four files resolved as `0.8.0+mc1.21.1` (neoforge, 1.21.1),
    `0.8.0+mc1.21.x-fabric` (fabric, 1.21.1–1.21.11), `0.8.0+mc26-fabric` and `0.8.0+mc26` (both 26.1.2
    + 26.2), version type `release`, project `rNg1wypx`. Fabric API (`P7dR8mSH`, `required`) is on the
    two Fabric files and on neither NeoForge file. It warned again that `CURSEFORGE_PROJECT_ID` is
    `1616194` and used `1617573` instead — expected, see the hazard note at the end of this file.
  - **Not covered, stated honestly.** Cultural Delights cannot boot on `tools/neo-server-1211` at all —
    its `neoforge.mods.toml` requires NeoForge ≥ 21.1.247 and that harness deliberately stays on
    21.1.241, so the release jars players run are still proven on the older build. So CD's half of the
    `culturaldelights_or_rusticdelight` gate, Bountiful Fares' half of the two `c:flour` gates, the open
    half of the `create` gate, and Hybrid Delights' three salt bridges (its jar needs HAPI and Kotlin
    for Forge, and its salt item exists only with Hybrid Aquatic installed) are proven on the dev boot
    only. Also not covered: the five new mods on Fabric (no Fabric harness carries them); Sinytra
    Connector; Quilt.
- 2026-10-06 (0.8.0 re-cut #1, SHA-1s CF295036 / D8D31300 / EBB90AB3 / CFF8781E). **SUPERSEDED as
  the current release by the 2026-10-07 blueberry block below** — the blueberry bridge added two
  generated tag files, so those four jars were rebuilt again and every result here ran bytes that
  are no longer shipped. Their SHA-1s are kept only so an uploaded file can be identified; the jars
  themselves were moved out of `dist/0.8.0`.
  The seed-rule blocker fix dropped Cultural Delights' and Hearth and Harvest's corn
  kernels and `create:chocolate_glazed_berries` from eight generated tag files, which changed every
  jar's bytes, so the entire matrix was re-run on the new ones and nothing is carried over from the
  block above. Suite outputs classified by `tools/CountSuite.ps1` (an unannotated "Unknown item tag",
  a missing answer or a 0/0 suite counts as a failure; "+ N expected" = lines annotated as
  closed-condition probes, which must answer "Unknown item tag"). Clean world and fresh logs per
  boot, stopped via RCON, java confirmed exited and port 25575 free between boots; every dedicated
  server's Pantrywork jar SHA-1-checked against `dist/0.8.0` before boot.
  - **Static:** generator 104 tag files + `pack.mcmeta` (16 conditional, in 14 overlays; 42 GATE / 66
    EXCLUDE / 11 rescued PASS — unchanged by the fix, which dropped three silent PASSes), re-run
    hash-identical · `-SelfTest` passed · AuditRoles full (127 tags, 14 overlays, **713** Pantrywork
    routes judged, 46 GATE verdicts proven conditional, 102 dilution-guard pairs) and `-Minimal`
    (**657** routes, 42 gates, 94 pairs), every counter 0 and both exit 0 — the first staging's 730 /
    672 fell by exactly the 17 (tag, item) pairs the three dropped entries accounted for · both tools
    report the platform convention tags from `neoforge 21.1.247`, the `gradle.properties` pin ·
    release jars: 144 payload files each (127 data files + `pack.mcmeta` + 16 conditional-overlay tag
    files), identical across all four jars, version 0.8.0, authors SapperSquad, no test recipe,
    structure template or gametest class; both Fabric jars declare `fabric-api`; and a direct byte
    scan confirms no jar contains the string `corn_kernels` or `chocolate_glazed_berries`.
  - **NeoForge 1.21.1 dev boot** (every compat mod, including the five new ones; 4 boots, 18 suite
    runs): full `runServer` 14 suites 548/0 — tagtest 14, multi 14, reverse 18, crafttest-reverse 4,
    crafttest 4, addons 8, origins 11, letsdo 50, brewaqua 24, seedfix 10, collisions 17, milkshim 15,
    feedback 204, **tagtest-kaleido 155 + 5 expected** — plus tagtest-nofandc 18/3, which is by design
    on this boot (its three "Farm & Charm absent" lines must fail while F&C is loaded) ·
    **`-PnoFarmAndCharm`**: nofandc 21/0, feedback 204/0 · **`-PnoCompatMods`**: tagtest-nofd 5/0 ·
    **GameTests 7/7**.
  - **NeoForge 1.21.1 dedicated server** (21.1.241, release jar; 12 boots, 17 suite runs): alone,
    tagtest-neo26 5/0 and tagtest-nofd 4/1 — the one documented failure in the whole matrix: that
    suite's cake line needs the dev-only test recipe `-Prelease` strips · then eleven gate scenarios
    S1–S11, one clean boot each, switching the Pam's, Croptopia, Create, Farm & Charm, Cook's
    Collection, Hearth and Harvest, Kaleidoscope Cookery and Rustic Delight conditions on and off at
    item level: `tagtest-gates` 19/0 + 7 expected on each of S1–S4, plus s1 7/0 + 4, s2 15/0 + 4,
    s3 18/0 + 1, s4 9/0 + 1, s5 6/0 + 5, s6 30/0 + 5, s7 16/0 + 4, s8 19/0 + 3, s9 20/0 + 3,
    s10 7/0 + 3, s11 17/0 + 3. 13 of the 14 overlays get both an open and a closed proof here.
  - **NeoForge 26.1.2.94** (ATM11's exact build) + Croptopia: neo26-compat 7/0 and
    `tagtest-neo26-gates` 7/0 + 12 expected; alone: tagtest-neo26 5/0 · **NeoForge 26.2.0.64** +
    Croptopia: compat262 5/0, neo26-feedback 37/0, neo26-gates 7/0 + 12 expected; alone:
    tagtest-neo26 5/0. Croptopia is the only rescuer with a NeoForge 26.x build, so exactly three of
    the fourteen overlays open on those harnesses.
  - **Fabric** (Fabric Loader 0.19.3, five harnesses): **1.21.1**, **1.21.10**, **26.1.2** and
    **26.2** each tagtest-fabric 7/0 and `tagtest-fabric-gates` 22/0 + 10 expected · **1.21.11**
    `tagtest-fabric-fd` 9/0 (the other two suites are scoped by their own headers against a harness
    with a Croptopia build, and this one has none).
  - **Fabric without Fabric API** (the `-fabric` jar alone): Fabric Loader refused to start and named
    `fabric-api`; exit code 1, no world created.
  - 22 release boots, 33 suite runs, every one at its documented count (the single exception is the
    documented tagtest-nofd cake line above), on top of the 4 dev boots.
  - **Publish dry run** `tools\publish.ps1 -Version 0.8.0 -ChangelogFile tools\changelog-current.md
    -DryRun -SkipCurseForge`, re-run on these jars: exit 0, all four files resolved as
    `0.8.0+mc1.21.1` (neoforge, 1.21.1), `0.8.0+mc1.21.x-fabric` (fabric, every version 1.21.1
    through 1.21.11), `0.8.0+mc26-fabric` and `0.8.0+mc26` (both 26.1.2 + 26.2), version type
    `release`, project `rNg1wypx`. Fabric API (`P7dR8mSH`, `required`) is on the two Fabric files and
    on neither NeoForge file. It warned again that `CURSEFORGE_PROJECT_ID` is `1616194` and used
    `1617573` instead — expected, see the hazard note at the end of this file.
  - **Not covered, stated honestly.** Cultural Delights cannot boot on `tools/neo-server-1211` at all —
    its `neoforge.mods.toml` requires NeoForge ≥ 21.1.247 and that harness deliberately stays on
    21.1.241, so the release jars players run are still proven on the older build. So CD's half of the
    `culturaldelights_or_rusticdelight` gate and its four 1/2 cuts, Bountiful Fares' half of the two
    `c:flour` gates, the open half of the `create` gate, and Hybrid Delights' three salt bridges (its
    jar needs HAPI and Kotlin for Forge, and its salt item exists only with Hybrid Aquatic installed)
    are proven on the dev boot only — Rustic Delight stands in for Cultural Delights on the release
    matrix. Also not covered: the five new mods on Fabric (no Fabric harness carries them); Sinytra
    Connector; Quilt.
- 2026-10-07 (0.8.0 re-cut #2 — the blueberry bridge; the four jars listed at the top of this file).
  **This is the current release.** The sixth player report (Oh The Biomes We've Gone blueberries)
  added two generated tag files and four entries to a third, so all four jars were rebuilt and the
  whole matrix was re-run on the new bytes; nothing is carried over from the block above except the
  dev-boot results, which run the source tree, and that tree is byte-identical to these jars
  (measured below). Suite outputs classified by `tools/CountSuite.ps1` (an unannotated "Unknown item
  tag", a missing answer or a 0/0 suite counts as a failure; "+ N expected" = lines annotated as
  closed-condition probes, which must answer "Unknown item tag"). Fresh world and fresh logs per
  boot, stopped via RCON, java confirmed exited and port 25575 free between boots; every harness's
  Pantrywork jar SHA-1-checked against `dist/0.8.0` first.
  - **Static:** generator (documented command) **106 tag files** + `pack.mcmeta` (16 conditional, in
    14 overlays; 42 GATE / 66 EXCLUDE / 11 rescued PASS — unchanged, the blueberry work needed no new
    verdict), re-run byte-stable · `-SelfTest` passed · AuditRoles full (**720** Pantrywork routes
    judged, 46 GATE verdicts proven conditional) and `-Minimal` (**664** routes, 42 gates), every
    counter 0 and both exit 0 · release jars: **146 payload files each** (129 data files +
    `pack.mcmeta` + 16 conditional-overlay tag files) — re-measured file by file against the
    regenerated source tree, **0 missing, 0 extra, 0 differing on all four jars**, the only two source
    files absent from each being the dev-only test recipe and gametest structure that `-Prelease`
    strips, which is the point · `biomeswevegone` appears in exactly 3 payload files per jar
    (`c/tags/item/blueberries.json`, `fruits.json`, `fruits/blueberry.json`) and in the 1.21.1
    `neoforge.mods.toml`, nowhere else.
  - **NeoForge 1.21.1 dedicated server** (21.1.241, release jar **E61935B3**; 13 boots, 18 suite
    runs): alone, tagtest-neo26 5/0 and tagtest-nofd 4/1 — the one documented failure in the whole
    matrix, that suite's cake line needing the dev-only test recipe `-Prelease` strips · then **twelve
    gate scenarios S1–S12**, one clean boot each: `tagtest-gates` 19/0 + 7 expected on each of S1–S4,
    plus s1 7/0 + 4, s2 15/0 + 4, s3 18/0 + 1, s4 9/0 + 1, s5 6/0 + 5, s6 30/0 + 5, s7 16/0 + 4,
    s8 19/0 + 3, s9 20/0 + 3, s10 7/0 + 3, s11 17/0 + 3, and **s12 27/0 + 3**.
    **S12 is new and is the blueberry scenario** — Farmer's Delight + Hearth and Harvest + Croptopia
    + EpheroLib + Oh The Biomes We've Gone 2.6.2 and its four hard deps (TerraBlender, CorgiLib, Oh
    The Trees You'll Grow, GeckoLib). BYG's NeoForge floor is 21.1.173, so unlike Cultural Delights it
    can boot on this harness. It proves the bridge with **two real crafts** (Hearth and Harvest's
    blueberry crate from nine BYG berries; Croptopia's blueberry jam from one — three ingredients on
    purpose, because a lone BYG berry is ambiguous with BYG's own one-slot blue-dye recipe), the
    `soul_fruit` exclusion (out of `c:fruits` and `pantrywork:bridged/fruit`, still in BYG's own
    `c:foods/fruit`), and the `c:blueberry`-is-a-seed-tag negative.
  - **NeoForge 26.1.2.94** (ATM11's exact build, jar **1E2615AF**) + Croptopia: neo26-compat 7/0 and
    `tagtest-neo26-gates` 7/0 + 12 expected; alone: tagtest-neo26 5/0 · **NeoForge 26.2.0.64** (same
    jar) + Croptopia: compat262 5/0, neo26-feedback 37/0, neo26-gates 7/0 + 12 expected; alone:
    tagtest-neo26 5/0.
  - **Fabric** (Fabric Loader 0.19.3, five harnesses): **1.21.1**, **1.21.10** (jar **0728AF65**),
    **26.1.2** and **26.2** (jar **EB67143E**) each tagtest-fabric 7/0 and `tagtest-fabric-gates`
    22/0 + 10 expected · **1.21.11** `tagtest-fabric-fd` 9/0.
  - **Fabric without Fabric API** (the shipped `-fabric` jar `0728AF65` alone, scratch copy of the
    1.21.1 harness): "Mod resolution failed", "Incompatible mods found!", "Mod 'Pantrywork'
    (pantrywork) 0.8.0 requires any version of fabric-api, which is missing!", and **no world
    directory created**.
  - **23 release boots, 34 suite runs**, every one at its documented count (the single exception is
    the documented tagtest-nofd cake line above), on top of the 4 dev boots recorded in the block
    above, whose source tree is byte-identical to these jars.
  - **Log scan, all 23 boots:** zero lines matching `pack.mcmeta`, `overlay`, `pantrywork_gate`,
    `pantrywork:gated`, "Failed to load", "Missing data pack", "Tried to load invalid" or "Couldn't
    load tag" — **except** exactly two lines on each of the three Kaleidoscope-Cookery scenarios
    (S7, S9, S10), the documented upstream Quark baseline. S12's scan is clean, so adding BYG and
    four library mods introduced nothing.
  - **Publish dry run** `tools\publish.ps1 -Version 0.8.0 -ChangelogFile tools\changelog-current.md
    -DryRun -SkipCurseForge`, re-run on these jars and this changelog: exit 0, all four files
    resolved as `0.8.0+mc1.21.1` (neoforge, 1.21.1), `0.8.0+mc1.21.x-fabric` (fabric, every version
    1.21.1 through 1.21.11), `0.8.0+mc26-fabric` and `0.8.0+mc26` (both 26.1.2 + 26.2), version type
    `release`, project `rNg1wypx`. Fabric API (`P7dR8mSH`, `required`) is on the two Fabric files and
    on neither NeoForge file. It warned again that `CURSEFORGE_PROJECT_ID` is `1616194` and used
    `1617573` instead — expected, see the hazard note at the end of this file.
  - **Not covered, stated honestly.** Everything in the block above still applies (Cultural Delights
    cannot boot on `tools/neo-server-1211`; Bountiful Fares' half of the two `c:flour` gates; the open
    half of the `create` gate; Hybrid Delights' three salt bridges — all dev-boot-only). New with the
    blueberry work: **no Fabric harness carries BYG**, so the Fabric side of the blueberry bridge is
    proven by the data and by S12, not by a Fabric boot — the same status as Rustic Delight and Hybrid
    Delights. BYG does publish Fabric builds (Modrinth lists 2.6.2-Fabric for 1.21.1, 4.2.2 for
    1.21.10 and 4.3.x/4.4.x for 1.21.11) and **no 26.x build on any loader**, so on the two 26.x files
    the blueberry entries are simply inert. Only the 1.21.1 Fabric build is the same 2.6.2 whose tags
    were read here; the 4.x builds were not inspected.
- **2026-10-08 — 0.8.0 PUBLISHED to both stores.** `tools\publish.ps1 -Version 0.8.0
  -ChangelogFile tools\changelog-current.md` exit 0: four files to Modrinth (`0.8.0+mc1.21.1`,
  `+mc1.21.x-fabric`, `+mc26-fabric`, `+mc26`) and four to CurseForge, all eight in one run, no
  duplicates — the Modrinth version list reads exactly four 0.8.0 rows whose SHA-1s are E61935B3 /
  0728AF65 / EB67143E / 1E2615AF, and all four CurseForge files show **Approved**. Store copy moved
  in the same pass per the mirror rule: Summary and Project description via
  `PATCH /v2/project/rNg1wypx` (204) on Modrinth and the General + Description tabs on CurseForge,
  gallery 4 replaced on both. Both public pages read back correct.
  **Three gotchas worth keeping:**
  1. **The Modrinth summary field is capped at 256 characters** and the first 0.8.0 draft was 295.
     CurseForge's is also 256 (its field shows a live counter; the final line measures 246).
  2. **PS 5.1 `Invoke-RestMethod` decodes Modrinth's JSON as Latin-1** (Modrinth sends
     `application/json` with no charset), so em dashes and the 🍞 come back as `â€”` / `ðŸž` and the
     page looks corrupted when it is not. Verify with an explicit UTF-8 decode of the raw bytes
     before "fixing" anything — the live text was correct both times this looked wrong.
  3. Modrinth's project GET is cached ~20s after a write; a read-back straight after a gallery POST
     will show the old list.
Version roadmap: no 1.20.x (pre-`c:`-unification). When FD's NeoForge 26.x port lands
(PR #1374 / Refabricated `neoforge/26.1` branch), boot it on the neo-26 harnesses and add the
craft-level assert to `tagtest-neo26-compat.txt`.

## 0.12.0 — verification record (2026-12-06)

Five jars in `dist/0.12.0`, SHA-1s in the header block above; each boot prints the SHA-1 of the jar
it staged, so the record is tied to these bytes. `tools/CheckReleaseJars.py dist\0.12.0` prints
**ALL CLEAN**, and both generator legs regenerate the payload with **zero drift**.

| leg | boots | result |
|---|---|---|
| NeoForge 1.21.1 (`tools/neo-server-1211`, pinned 21.1.241) | 13 | solo neo26 5/0 + nofd 4/1 *(the cake line, by design)*; S1–S4 gates **19/0+7** each, plus s1 7/0+4, s2 15/0+4, s3 18/0+1, s4 9/0+1; **s5 20/0+6**, s6 39/0+5, s7 21/0+4, s8 19/0+3, **s9 25/0+4**, **s10 13/0+3**, s11 16/0+3, s12 27/0+3 |
| Fabric (5 harnesses) | 6 | `tagtest-fabric` 7/0 + `fabric-gates` **22/0+10** on four of them; `-12111` `tagtest-fabric-fd` 7/0; the no-Fabric-API boot **refused**, "Mod resolution failed", no world created, harness restored |
| NeoForge 26.x | 4 | 2612: compat 7/0, gates 7/0+12, solo 5/0 · 262: compat262 5/0, feedback 36/0, gates 7/0+12, solo 5/0 |
| Forge 1.20.1 | 2 | solo **50/0** · compat **358/0** |
| dev (`runServer`, 11,077 recipes) | 1 | 16 suites green: tagtest 14/0, multi 14/0, reverse 18/0, crafttest-reverse 4/0, crafttest 4/0, addons 8/0, origins 11/0, letsdo 51/0, brewaqua 24/0, seedfix 10/0, collisions 17/0, milkshim 15/0, feedback 204/0, **kaleido 223/0+5**, nofandc 18/3 *(by design)*, pams 119/0 |

Log scans clean on all of them — zero hits on `pack.mcmeta` / `overlay` / `pantrywork_gate` /
`pantrywork:gated` / "Failed to load" / "Missing data pack" / "Tried to load invalid", and the only
"Couldn't load tag" lines are the documented Kaleidoscope-without-Quark pair. **No `ERROR`/`FATAL`
line on any boot names Pantrywork.**

**The three suite counts that moved are the point of this release.** s5 16→20, s9 20→25 and s10
7→13 are new assertions, not drift: before them, **every entry 0.12.0 adds was asserted nowhere on
a release jar.** `--predict` reported ALL CLEAN the whole time, because a guard can ask whether a
present entry is justified and never whether one is missing — the same root cause as the 0.11.0
cooking-oil omission. The flour swap now gets both halves on separate boots: S9 proves it CLOSED
(no rescuer present, so Kaleidoscope's flour must stay out of `c:flour`) and S10 proves it OPEN
with Farm & Charm installed, same item, same swap.

**Two gaps this pass found in the matrix itself, both now closed:**

1. **The Forge leg had been verified on the wrong bytes.** Its suite outputs predated the 0.12.0
   jars by a day, and the leg was assumed to "carry over" because the jar looked unchanged. It was
   not: the Forge payload gained both wheat-leaf files and a rewritten `flours.json`. Re-booted on
   the real jar: solo 50/0, compat **358/0** (348 at 0.11.0 — the 0.12.0 commit added ten Forge
   assertions and the leg had never run them). Jar SHA-1s are **not** reproducible across rebuilds,
   so "the jar is byte-identical" is never the check; compare payload entries.
2. **Five suites carried no expected count anywhere**, so a count could only be judged against
   CLAUDE.md prose. `tagtest-neo26-feedback` reporting 36 took a trip through git history to
   confirm it was a deliberate 0.11.0 removal and not a regression. All five now carry an
   `# Expected:` header, and `tagtest-kaleido`'s header — which said 212 while the file held 223 —
   is corrected with the reason it rotted: CountSuite reports its own tally and never reads the
   header.

## 0.11.0 — verification record (2026-12-03/04)

Five jars in `dist/0.11.0`. **Every count was derived on paper before the boot that produced it, and
every boot matched** — `tools/CheckGateScenarios.py --predict` does that derivation from
`tools/gate-scenarios.json`, which is now the single machine-readable source for the jar sets.

| leg | boots | result |
|---|---|---|
| NeoForge 1.21.1 (`tools/neo-server-1211`, pinned 21.1.241) | 13 | solo neo26 5/0 + nofd 4/1 *(the cake line, by design)*; S1–S4 gates **19/0+7** each, plus s1 7/0+4, s2 15/0+4, s3 18/0+1, s4 9/0+1; s5 16/0+6, **s6 39/0+5**, **s7 21/0+4**, s8 19/0+3, s9 20/0+3, s10 7/0+3, s11 16/0+3, s12 27/0+3 |
| Fabric (5 harnesses) | 6 | `tagtest-fabric` 7/0 + `fabric-gates` **22/0+10** on four of them; `-12111` `tagtest-fabric-fd` 7/0; the no-Fabric-API boot **refused**, "Mod resolution failed", no world created, harness restored |
| NeoForge 26.x | 4 | 2612: compat 7/0, gates 7/0+12, solo 5/0 · 262: compat262 5/0, **feedback 36/0**, gates 7/0+12, solo 5/0 |
| Forge 1.20.1 | 3 | solo **50/0** · compat **348/0** over 84 tags with 20 roster mods · control: byte-identical error set, **32 for 32** |

Log scans clean on all of them — zero hits on `pack.mcmeta` / `overlay` / `pantrywork_gate` /
`pantrywork:gated` / "Failed to load" / "Missing data pack" / "Tried to load invalid", and the only
"Couldn't load tag" lines are the documented Kaleidoscope-without-Quark pair. **No `ERROR`/`FATAL`
line on any boot names Pantrywork.**

**Re-verified 2026-12-04 after the cooking-oil fix**, which landed during the Phase 6 store-copy
audit and changed two tag files in all five jars (proven by entry-level diff against the first cut:
`+0 -0 ~2` on each, nothing else):

| boot | result |
|---|---|
| dev full, Cultural Delights leg, 11,077 recipes | **`tagtest-kaleido` 207/0+5** — the four new oil assertions, up from 203 — plus feedback 204/0, pams 119/0, reverse 18/0, tagtest 14/0 |
| neo-1211 solo | neo26 5/0 + nofd 4/1, log clean |
| neo-1211 S6 | 39/0+5, unchanged |
| Forge solo | **50/0** |
| Forge compat | **348/0**, 32-error baseline, 0 naming us |

The other twenty boots were not repeated, and the reason is stated rather than assumed: the added id
is `culturaldelights:cooking_oil`, Cultural Delights cannot run on any of those harnesses, and the
entry is `required: false`, so no assertion on them can move. `CheckNegatives.py` (0 of 362
contradicted), `CheckGateScenarios.py --predict` (ALL CLEAN) and `CheckReleaseJars.py` (ALL CLEAN)
were all re-run against the rebuilt jars.

Static gates, both platforms, every counter zero, `AuditRoles.ps1` exit 0 on each:
`seed/sapling 0 · missing required refs 0 · shim containment 0 · cost-floor 0 · non-food 0 ·
dilution 0 · third-mod 0 · stricter-referrer 0`. **684** Pantrywork (tag, item) routes judged on the
modern leg (682 before the oil fix — the two new entries were cost-checked like any other), 44 GATE
verdicts proven conditional on a rescuing mod on every path; 433 routes on `forge1201`.

New instrument this release: **`tools/CheckHandTags.py`**, which set-checks the three hand-authored
foreign-namespace tags against the generated payload and fails when one falls behind. It is
mutation-proven — run against the payload as it stood before the fix, it names both missing entries
and exits 1.

## 0.9.0 — verification record (2026-11-03)

Four jars in `dist/0.9.0`, staged into all eight harness mods folders (the 0.8.0 jars moved to
scratch, not deleted). SHA-1s:
`pantrywork-0.9.0.jar` **26302D0887306C04FDBB6869FCA0F803AE9F8360** ·
`-fabric` **31DCC8922B39721C3D1D5A115992D700C9A9D5E9** ·
`-fabric-mc26` **843A48F62C0421F9695B66FD4DD20E6537E6EAEC** ·
`-neoforge-mc26` **6056F2EA136B01199A183A4D01A4AF3526EEF10E**.
These are the REBUILD of 2026-11-04. The first cut (D03A9021 / 46626DF6 / 4FA521B0 / C34D0B34)
carried a cost-floor leak and **must not be uploaded** — see "The rebuild" below.

**151 payload files** per jar (134 data + `pack.mcmeta` + 16 overlay tag files, 14 overlays),
identical across the four and matching the source tree except the two dev-only files
`-Prelease` strips. **24** optional AFTER deps in the 1.21.1 jar (was 21: added `pamhc2crops`,
`pamhc2trees`, `pamhc2foodextended`); the 26.x jar is unchanged at **12**, since none of the
three has a 26.x build. Version `0.9.0`, authors `SapperSquad`.

Static gates: generator exit 0 and byte-stable on re-run, `-SelfTest` PASSED, `AuditRoles.ps1`
full and `-Minimal` both exit 0 with every counter at 0.

**27 boots, every suite at its documented count, zero regressions.** 4 dev (full `runServer`
9742 recipes with 15 suites plus the new `tagtest-pams` **119/0**; `-PnoFarmAndCharm`;
`-PnoCompatMods`; `runGameTestServer` 7/7) and 23 release (neo-server-1211 solo + the full
S1–S12 gate matrix; neo-server-2612 and -262 compat, gates and solo; all five Fabric harnesses;
and the no-Fabric-API boot, which refuses to start and names `fabric-api`). The full table is in
`CLAUDE.md` under "0.9.0 BOOT MATRIX 2026-11-03".

**The rebuild (2026-11-04).** Writing up `docs/TAXONOMY.md` turned up a cost-floor leak in the
first 0.9.0 cut: Pam's Food Extended's `rawtofishitem` — a plant analogue made from one pressed
soybean, no fish at any step — had no row in `tools/cost-floors.json`, so it fell through to the
fish tags' `default: 1`, was priced as a whole cod, and shipped into `c:rawfish`, `c:fishes`,
`c:raw_fishes` and canonical `c:foods/raw_fish`. Fixed with a 0-fish cost row and by routing
`c:foods/raw_fish` through the judged enumeration the three raw meats already use. The payload
difference between the two builds is **5 entries in 4 of the 151 files**, and the only item that
leaves any tag anywhere is that one. Re-verified on the new bytes: all static gates, then **the
entire 27-boot matrix re-run on the rebuilt jars on 2026-11-04** — 4 dev (full `runServer` 9742
recipes with all 16 suites, `-PnoFarmAndCharm`, `-PnoCompatMods`, GameTests 7/7) and 23 release
(neo-server-1211 solo + S1–S12; neo-server-2612 and -262 compat, gates and solo; all five Fabric
harnesses; and the no-Fabric-API boot, which refuses to start and names `fabric-api`). Every suite
at its documented count, zero regressions, and the log scan clean on all 27 apart from the
documented KC-without-Quark pair on the three Kaleidoscope scenarios and the dev boots carrying it.
**No result in this record rests on the superseded first cut.**

**Store-copy audit for this release** (the 0.8.0 pass found three claims that had been false on
the live pages since 0.1.0, so this is now a standing step):
- The roster count moved 21 → 24 in the summary, in gallery 4 (`FOOD_MOD_COUNT`, which the
  render refuses to disagree with) and in the mod list below. The count IS the 1.21.1 jar's
  optional-AFTER list, re-counted out of the built jar: 24.
- **Do not claim Pantrywork bridges Pam's Food Extended's items.** It bridges none of them —
  725 of its 871 items carry no `c:` tag at all, and the rest are tofu/soy analogues the cost
  floor excludes. Its value is the other direction: 743 of its recipe ingredient slots now
  accept other mods' food. Phrase it as inbound, which is what the boots proved.
- The two crafts quoted anywhere in copy must be ones a suite actually performs. For 0.9.0 those
  are `tagtest-pams.txt` phase F: fried onions from Croptopia's onion + Cultural Delights'
  butter, and cheese on toast from Croptopia's toast + Meadow's cheese slice.

## RELEASE BLOCKERS — clear these before first upload

- [x] **0.12.0: the jar audit passes.** `python tools\CheckReleaseJars.py dist\0.12.0`
      prints **ALL CLEAN** on all five jars (2026-12-06): version `0.12.0` on each, rosters
      25 / 12 / 22, **151** payload files on the four 1.21/26.x jars and **110** on the Forge one,
      payload parity byte-for-byte across the legs and against both source trees (0 missing /
      0 extra / 0 differing), 14 overlay directories still keyed `pantrywork_gate_1..9`, no test
      recipe / structure template / gametest class, authors exactly `SapperSquad` and **no
      email-shaped string in any entry**. Run it again if anything is rebuilt; it is the gate.
- [x] **0.12.0: both generator legs regenerate with zero drift** (2026-12-06, exit 0 each):
      modern 111 tag files / 45 GATE / 86 EXCLUDE / 4 rescued PASS, forge1201 70 / 23 / 64 / 25,
      and `git status` over `src/generated` + `src/main/resources` is empty. The staged jars are
      therefore the same payload the source tree produces.
- [x] **0.12.0: the full boot matrix is green** — 25 release boots plus the dev boot. See the
      0.12.0 verification record above, including the two matrix gaps it closed (the Forge leg had
      been verified on pre-0.12.0 bytes; five suites carried no expected count at all).
- [x] **0.12.0: the Modrinth PAT question is MOOT - SapperSquad chose the browser for both
      stores (2026-12-08).** A fresh token was minted and still answers 401 `invalid_credentials`
      on `GET /v2/user` - but **that proves nothing either way**, and the earlier reading of it
      here was unsound. Modrinth returns the *same* `invalid_credentials` for a token missing the
      endpoint's scope as for a dead one, and `/v2/user` needs **Read user**, which an
      upload-only PAT does not carry. The decisive probe is a write against the live project, so
      it was deliberately not run. If a future pass wants the API leg back, mint the PAT with
      **Read user** alongside **Create versions**: without it there is no non-destructive way to
      test a Modrinth token at all. The browser needs no token.
- [x] **0.12.0: the store changelog had NEVER BEEN WRITTEN until the publish pass began.**
      `tools/changelog-current.md` still held 0.11.0's text on 2026-12-08, so an upload at any
      point in the two days before that would have put **0.11.0's changelog on 0.12.0's five
      files, on ten pages**. Written now (6.3 KB, ASCII-only); 0.11.0's archived to
      `tools/changelog-0.11.0.md`. Worth keeping, because the failure was invisible: **a complete
      verification record is not the same as a ready release.** Every boot was green, every
      document current, the jars staged and audited - while the one artefact players actually read
      did not exist. Before any upload, check that `head -1 tools/changelog-current.md` names the
      version being published.
- [x] **0.12.0: the store prose was audited against the jars, and four figures had moved.**
      `c:` tag total 111 -> **113** and dialect 75 -> **77** (exactly the two new wheat-leaf
      files; the counting method was validated first by reproducing 0.11.0's stated 111 / 36 / 75
      off that jar), Forge compat `348 across 84 tags` -> **358 across 86** (both measured, the
      tag count off the suite's own `pwtest:` predicates), and **"five other mods' oils" -> "six"**
      in the opening hook, stale since 0.11.0 added Cultural Delights' oil and caught only by
      reading the shipped `kaleidoscope_cookery:oil` tag, which holds exactly 6 foreign oils.
      **One figure remains unverifiable and was NOT changed: the "70 reverse bridges".**
      `GenerateBridges.ps1` is the reverse-bridge generator but reports no such count, and no
      derivation for it exists anywhere in the repo - so it is the next instance of "a count that
      lives in prose cannot be checked". Left at 70 rather than guessed at 71. Make it emit one.
- [x] **0.12.0 Modrinth: PUBLISHED 2026-12-08.** All five versions created through the browser
      wizard (no token needed) and verified against the staged jars with the public version API:
      **every file's SHA-1 matches `dist/0.12.0`**, the changelog is byte-identical on all five
      (6,313 chars), and Fabric API `P7dR8mSH/required` sits on exactly the two Fabric files and is
      absent on the other three. Summary needed no change (247 chars, already identical).
      Description replaced and read back **byte-identical to the kit**, 11,613 chars, zero line
      differences. **The live body was diffed against the kit before writing and differed in
      exactly this release's five intended changes - no drift had accumulated since 0.11.0.**
- [ ] **NEW MODRINTH HAZARD: the upload wizard AUTO-DETECTS game versions, and over-reaches.**
      It infers them from the loader's version range, and it was wrong on three of the five files.
      The NeoForge 1.21.1 jar came up tagged **1.21.1 through 1.21.11**, and both 26.x files came up
      carrying **26.3, 26.1.1 and 26.1** on top of the right pair - including a 26.3 that nothing has
      ever booted. Only the Fabric 1.21.x and Forge files were detected correctly. The wizard is now
      Files -> Metadata -> Details; on Metadata hit **Edit** beside the versions, **Clear all**, then
      pick by hand, and re-read the chips before Add details. **Accepting the detected set would
      have claimed support this project has never tested on any of three files.**
- [x] **0.12.0 CurseForge: PUBLISHED 2026-12-08 - the copy AND all five files.**
      Description replaced and verified **after a full page reload** - all five corrections live,
      both old strings gone, and the Forge verification paragraph still present, so the gap that
      opened at 0.10.0 has not reappeared. Summary verified byte-identical to the kit at 247 chars.
      **Source tab still reads `github.com/SapperSquad/Pantrywork`** - the 0.11.0 fix held; check it
      again next release anyway. **No gallery work on either store this release**: gallery 4 is the
      only count-bearing card, the roster is unchanged at 25, and `git status promo/` is clean, so
      no PNG changed and nothing needs a human.
      **The files went up on SapperSquad's own run of this command** (a permission rule blocked it
      from the session both times, so this leg is his to run - budget for that):
      `powershell -ExecutionPolicy Bypass -File tools\publish.ps1 -Version 0.12.0 -ChangelogFile tools\changelog-current.md -SkipModrinth`
      **Give him the `cd` and a log redirect, not the bare command** - the first run died before the
      script ran at all, because the Run button types into whatever directory the shell is already
      in and `-File tools\publish.ps1` then does not resolve. This form works and leaves something
      to read afterwards:
      `cd "C:\Users\alexh\Documents\Minecraft Projects\Pantrywork"; powershell -ExecutionPolicy Bypass -File tools\publish.ps1 -Version 0.12.0 -ChangelogFile tools\changelog-current.md -SkipModrinth > tools\work\cf-<version>-upload.log`
      (PS 5.1 wrote that log as UTF-16LE, so read it with `cat`/`Get-Content`, not a byte grep.)
      Verified per file in the author console: Release type, right loader, **NeoForge 1.21.1 tagged
      1.21.1 ALONE** (the exact over-reach Modrinth's wizard committed), the 0.12.0 changelog on
      every file, and Fabric API `Required Dependency` on the two Fabric files and nowhere else.
      Its `-DryRun` passed completely first: project **1617573** (correctly ignoring
      `CURSEFORGE_PROJECT_ID`, which still holds **Reel Rivals' 1616194**), all five jar checks
      matching their rows, game versions resolving 1/1, 11/11, 2/2, 2/2 and 1/1, and the Fabric API
      relation on the two Fabric files only. Browser upload of a CF jar is still impossible.
      **Two CF editor notes from this pass.** The description page carries **two
      `.tiptap.ProseMirror` nodes** - one empty, one holding the body - so select by content length,
      never by index, exactly as the 0.11.0 note warned. And the format dropdown was already on
      **Markdown**, which is what makes a paste safe; check it every time, because one rich-editor
      Submit flips it to WYSIWYG and a markdown paste would then write literal `**` onto the page.
- [x] **A CURSEFORGE PUBLISH CANNOT BE VERIFIED FROM THE PUBLIC FILES PAGE. Learned 0.12.0.**
      That page does not list a file while CurseForge is still scanning it, and it is cached per
      edge node, so it both lags and flaps: within ten minutes it read **34 results with no 0.12.0**,
      then **35 with one**, then 34 again - while all five files were Approved in the author console
      and serving from the CDN. `api.cfwidget.com` was no better; it answered 34 and "latest 0.11.0"
      long after the files were live. **Reading that page cost a false negative**: the session told
      SapperSquad the upload had never happened, he ran it again, and CurseForge took a second
      upload of every file. Use these two instead, both authoritative:
      1. **The author console**, `https://authors.curseforge.com/#/projects/1617573/files`, which
         shows a per-file **status** - Processing / Approved / Rejected - and the real upload time.
      2. **A HEAD against the CDN**, which proves the bytes are being served without downloading
         them: `curl -sLI https://edge.forgecdn.net/files/<first-4-of-id>/<last-3-of-id>/<jar>`
         and compare `Content-Length` to the staged jar. All five matched exactly
         (88784 / 86502 / 86501 / 86838 / 55332).
- [x] **A DOUBLE RUN IS SELF-CORRECTING ON CURSEFORGE, AND THE CONTROL IS ARCHIVE, NOT DELETE.**
      The accidental second upload produced ten 0.12.0 files - five Approved, five Processing - and
      **CurseForge rejected the whole duplicate set within four minutes**, leaving five `Rejected`
      rows that the public page never shows. Nothing had to be cleaned up. Worth knowing before
      panicking, and worth knowing that the per-row control CurseForge offers is **Archive file**
      (status-filterable, file kept) - there is no delete, so a genuine duplicate is hidden, not
      destroyed.
- [x] **Checked and NOTHING to fix on either store: the 0.11.0 `c:flours/wheat` figure is correct
      live.** All ten pages read "read by five recipes and already holds three mods' flours"
      (verified 2026-12-06: Modrinth via the public `GET /v2/project/rNg1wypx/version`, all five
      changelogs 10,494 chars; CurseForge by fetching all five file pages in-page, ids 10047107 /
      10047110 / 10047112 / 10047113 / 10047114, all 10,285 chars). **The error was in the repo's
      own `CHANGELOG.md`**, which said 6 readers and "holds only its own flour" — both wrong, both
      now fixed. Worth keeping: `CHANGELOG.md` and the store text (`tools/changelog-current.md`)
      are **different documents**, and only the store one is audited against the jars before a
      release — so the repo file is the one that silently drifts. Audit both, or diff them.

- [x] **0.11.0: the jar audit is now a tool, and it passes.** `python tools\CheckReleaseJars.py
      dist\0.11.0` prints **ALL CLEAN** on all five jars (2026-12-04, against the post-oil-fix
      rebuild): version `0.11.0` on each, rosters 25 / 12 / 22, 149 payload files on the four
      1.21/26.x jars and 108 on the Forge one, payload parity byte-for-byte across the legs and
      against `src`, no test recipe / structure template / gametest class, authors exactly
      `SapperSquad` and **no email-shaped string in any entry**. Run it again if anything is rebuilt;
      it is the gate, not a formality.
- [x] **0.11.0 Modrinth: PUBLISHED 2026-12-04.** All five files uploaded (34 versions on the
      project now), each file's SHA-1 read back and matched against `dist/0.11.0`; Fabric API
      `required` on exactly the two Fabric files and absent on the other three. Summary and
      description PATCHed and read back **byte-identical** to the kit. Gallery 4 replaced:
      `2ECD7BA9` uploaded as **"Twenty-five mods bridged"** and featured, the old
      "Twenty-four mods bridged" (`CE7A4FD8`) deleted by its `_350.webp` url, reads back as five
      images with the new one featured. **Before the write, the live body was diffed against the
      kit and differed in exactly this release's intended changes — no drift had accumulated since
      0.10.0.**
- [x] **0.11.0 CurseForge: files, summary, description, Source — PUBLISHED 2026-12-04.** All five
      files uploaded and auto-tagged with the right MC versions and loaders (they sit in the normal
      *Under Review* queue for a while). Summary now reads twenty-five; description replaced and
      verified after a reload; the public page serves all of it. **Two drifts were found and fixed
      while there** — see the next two entries.
- [x] **0.11.0 CurseForge images: DONE 2026-12-04.** SapperSquad uploaded both by hand (the only
      part of either store that still needs a person); titles were then set from here and verified
      after a reload. Both replaced in place — new attachment ids `2335/694` and `2335/695`, five
      images total, no stale card left behind. Each was downloaded from the CDN and **looked at**
      to confirm the right version went up: gallery 4 reads "Twenty-five mods bridged", and the
      banner now reads **"The food-mod interop layer - NeoForge, Fabric & Forge"**, closing the
      two-loader claim that had been live there since 0.10.0 — by then on a project whose Forge
      1.20.1 file had reached **757** downloads.
      **Why a person is still needed:** with the Add media dialog open the page contains **no
      `input[type=file]` at all** and `window.showOpenFilePicker` is present, so `file_upload` has
      nothing to target. Third release running.
      **The captions needed fixing afterwards, and that is the normal case** — they came up as
      "25 mods" and "Banner" against Modrinth's "Twenty-five mods bridged" and "One cheese. Every
      recipe.", which is live cross-store drift of exactly the kind the mirror rule is for. All
      five captions now match on both stores. Mechanics that mattered: the editor opens on the
      image you clicked (not at 1/N any more) and pages with the circular arrows; the Title input's
      reported bounding-box centre is **wrong by ~22px** — clicking it missed twice, so click then
      assert `document.activeElement` before typing; select with `ctrl+End` then
      `ctrl+shift+Home`, never `ctrl+a`; and **Apply needs the button's own `.click()` from JS**,
      after which it prints "Edit successful" but does **not** close the dialog.
- [x] **0.11.0 CurseForge was missing a whole paragraph, since 0.10.0.** Its "Verified, not assumed"
      section had the opening paragraph and then jumped straight to the closer: **the entire Forge
      1.20.1 verification paragraph was absent** (the one with the 50 / 338 / 83 / 31 numbers). That
      is why a marker check for the *old* copy found three strings missing from CF that were present
      on Modrinth. The full replace restored it. A surgical per-line edit would have preserved the
      gap — which is the argument against "surgical" as a blanket rule, and for generating the
      unwrapped body instead (below).
- [x] **0.11.0 CurseForge Source tab said "The source code is not publicly available"** while
      Modrinth linked `github.com/SapperSquad/Pantrywork` (public, HTTP 200). Set to GitHub +
      `SapperSquad/Pantrywork`, which CF normalises to the full URL. Exactly the drift recorded on
      Coinkeep; it had reached this project too. **Check this tab every release.**
- [x] **0.11.0: Fabric API confirmed on the two new Fabric files** via the Modrinth version API
      (`P7dR8mSH / required` on `0.11.0+mc1.21.x-fabric` and `0.11.0+mc26-fabric`, absent on the
      three others). On CurseForge the only place it renders is
      `authors.curseforge.com/#/projects/1617573/files/<fileId>` → *Related Projects*; `publish.ps1`
      sends the relation with every Fabric upload.
- [x] **`pantrywork:test/universal_sandwich` must not ship.** Verified 2026-07-19 against a fresh
      `-Prelease` build: jar audit found 0 matches for universal_sandwich / recipe/test / gametest /
      .nbt; the real data files are intact. Re-verify on every release build. Last re-verified
      2026-11-04 (0.9.0, the staged SHA-1s above, the rebuild): all four jars hold the same 151 payload
      files (134 data files + `pack.mcmeta` + 16 conditional-overlay tag files), with no test recipe,
      structure template or gametest class. (0.8.0 block, superseded: 146 payload files, same result.)
      **0.10.0 (the Forge 1.20.1 jar, SHA-1 `04870274482D21048055BB0F4F86C4244BA2FF93`): re-verified 2026-11-06** —
      107 payload files (106 data + `pack.mcmeta`), 0 classes, and 0 matches for
      universal_sandwich / recipe/test / gametest / .nbt.
- [x] **Fabric API is a required dependency of both Fabric files, on BOTH stores (from 0.7.0).**
      `publish.ps1` sends it (Modrinth project `P7dR8mSH`, `required`; CurseForge relation slug
      `fabric-api`, `requiredDependency`) and both Fabric jars declare `"fabric-api": "*"` in
      `fabric.mod.json` — re-read out of the staged 0.8.0 jars in this pass.
      **Confirmed live 2026-10-08, and the earlier doubt is now explained.** Modrinth: the version
      API shows `P7dR8mSH / required` on `0.8.0+mc1.21.x-fabric` and `0.8.0+mc26-fabric`, and on
      neither NeoForge file. CurseForge: **it is there, but no public page renders it.** The file
      page shows only name/uploader/size/loader/versions, and *Relations → Dependencies* on the
      project page says "Dependencies (0)" because that tab is **project-level only**. Per-file
      relations live in the authors UI at
      `authors.curseforge.com/#/projects/1617573/files/<fileId>` → *Related Projects (Dependencies)*,
      which reads **Fabric API / Required Dependency** on file 9095774 (Fabric 1.21.x) and 9095775
      (Fabric 26), and "There are no relations for this project" on 9095773 (NeoForge 1.21.1) —
      exactly the right scoping. **Do not "fix" this by adding a project-level relation:** that would
      apply to the NeoForge files too and tell NeoForge users to install Fabric API. Re-check the
      same three author pages each release.
- [x] **0.9.0 Modrinth: gallery 4 replaced.** Done 2026-11-04 via the API — new card uploaded
      (`ce7a4fd8…`, featured) and the old `Twenty-one mods bridged` (`b61d16d4…`) deleted with
      `DELETE ?url=` using the **`_350.webp`** url. Reads back as five images, twenty-four featured.
- [x] **0.9.0 CurseForge: gallery 4 — DONE.** Confirmed on the live Media tab 2026-11-06: the card
      reads **"Twenty-four mods bridged"**, five cards total. SapperSquad did it by hand at some
      point after the 0.9.0 pass. The original note is kept below because the dialog limitation it
      describes is still real and bit again at 0.10.0.
- [ ] ~~**0.9.0 CurseForge: gallery 4 still needs replacing — NEEDS A HUMAN.**~~ (superseded by the line above) Everything else on CF
      is synced (all four files, summary, description). The image cannot be scripted any more: the
      **Add media** dialog now uses the File System Access API, so it contains no `input[type=file]`
      for `file_upload` to target, and a synthetic drop is ignored (27 DragEvents carrying a real
      `File`, dispatched from the "Upload or Drag Image" tile up through every ancestor to
      `document`/`window`, changed nothing). Do it by hand:
      **Media → Add media → Upload or Drag Image →** pick
      `promo/gallery-4-supported-mods.png`; then hover/click the new card to set the Title to
      **"Twenty-four mods bridged"**, star it as Feature Media, and delete the old
      "Twenty-one mods bridged" card. Banner and galleries 1–3 are byte-identical to the live ones —
      do not re-upload them.
- [x] **0.8.0: gallery 4 was replaced on BOTH stores.** It was the only image that changed at 0.8.0, and it
      carries the mod count (now twenty-one). The banner and gallery 2 regenerate byte-identical, so leave
      them alone. Done 2026-10-08: Modrinth via the gallery API (new card featured, the old
      "Fourteen mods bridged" deleted — note `DELETE ?url=` wants the **`_350.webp`** url from the
      listing, not `raw_url`, which 400s); CurseForge via the Media tab (uploaded, retitled
      "Twenty-one mods bridged", Feature Media starred, description set, old card deleted). Both
      galleries read back as five images with the twenty-one-mod card present.
- [x] **Branding: DECIDED — Pantrywork** (SapperSquad, 2026-07-19). Mod id `pantrywork` locked and carried
      through code/data/tools/docs the same day; GameTests re-verified green under the new id.
- [x] Confirm the `-PnoCompatMods` boot is green — it is the regression test proving every cross-mod
      reference is optional, which is the mod's central promise. Verified 2026-07-19 on a fresh
      world: zero errors, vanilla tag suite 5/5, tag recipe still resolves. (Wipe `run/world` first —
      stale test chests holding modded items log a harmless ItemStack error that muddies the read.)

---

## Summary (the short-description field)

**The count is "twenty-seven" at 0.13.0** (My Nether's Delight and Twilight Forest joined).
Summary is one field for the whole page, and 27 is what the 1.21.1 file bridges. The Forge file's
23 is stated in the description and the changelog, which is where a per-file difference belongs.
The count lives in **three** places and they move together: this line, `FOOD_MOD_COUNT` in
`tools/GenPromo.java`, and the Supported list below. The jars are the source of truth —
`CheckReleaseJars.py` reads 27 / 12 / 23 out of them. **Hearty Delight and Delightful do not count
here**: they add no payload entry, so they are tested compatibility, not bridges.

**HARD LIMIT 256 CHARACTERS on Modrinth** — the API rejects a longer one. Measure before pasting;
the first 0.8.0 draft was 295 and would have failed. The line below is **248**, measured at 0.13.0
(twenty-five -> twenty-seven added one character; re-measure on every roster change).

> The ore dictionary that food mods never got. Bridges twenty-seven mods — Farmer's Delight, Croptopia,
> Pam's, the Let's Do series and more — into one shared tag vocabulary, so one mod's cheese, salt or
> oil works in another's recipes at a fair price.

---

## Project description (paste into the body)

# 🍞 One cheese. Every recipe.

Croptopia has cheese. Pam's has cheese. Meadow has cheese. Brewin' & Chewin' has cheese. **None of
them are the same cheese** — they all tag their food, in four incompatible
naming dialects that never reference each other. So the recipe that wants cheese takes exactly one
of them, and your pack quietly runs parallel food economies that never touch. Kaleidoscope Cookery's
wok will not even light unless you hand it *its* cooking oil, with six other mods' oils sitting
in the same chest.

Pantrywork fixes that. It is pure data: a tag layer that bridges those dialects into the official
NeoForge / Farmer's Delight `c:foods/*` convention, then adds a second layer describing what an
ingredient *does*. No blocks, no items, no gameplay changes. Just recipes that finally work.

**NeoForge** on Minecraft 1.21.1 and 26.1–26.2, **Fabric** on 1.21.1–1.21.11 and 26.1–26.2 (Fabric
needs Fabric API), and **Forge** on 1.20.1. The 1.20.1 file bridges 23 of the 27 mods and leaves out
the swaps that need a conditional overlay, because that version has none — the
"Forge 1.20.1" section below says exactly which, and the changelog says it again.

## 🏷️ Two layers

**Identity** — `c:foods/*`. Extends the built-in convention and translates the others into it.
Croptopia's plural dialect (`c:cheeses`), Pam's concatenated dialect (`c:rawpork`), and Farm &
Charm's underscored dialect (`c:raw_pork`) all resolve to canonical names (`c:foods/cheese`,
`c:foods/raw_pork`). Bridges run in **both** directions: **74** of those mods' own dialect tags gain
the other mods' equivalent items, so their *own* recipes accept foreign ingredients — Meadow's
cheese recipes take Brewin' & Chewin' cheese, Pam's fish recipes take an Aquaculture catch, and
Croptopia's pineapple recipes take a Fish of Thieves pineapple. The file writes **115** `c:` tags in
all: **79** in the mods' own dialects, those 74 among them, and **36** canonical `c:foods/*` names
like `c:foods/corn` and `c:foods/oranges`.

Where a mod reads a tag of its own instead of a shared one, Pantrywork writes that tag. Kaleidoscope
Cookery's wok checks `#kaleidoscope_cookery:oil` before it will cook, so six mods' cooking oils now
prime it — and that is the gate in front of all 225 of its wok recipes.

And where a mod grows food but files it in no shared tag at all, Pantrywork files it. Oh The Biomes
We've Gone's blueberries sat in its own berry tag and in no blueberry tag anywhere, so no other mod
could see them; they now reach Hearth and Harvest's seven blueberry recipes and Croptopia's three.

**Fair swaps only.** An item Pantrywork adds to a recipe tag may be at most 1.5x cheaper than the
cheapest thing each mod that defines that tag already puts there, counting how it is made (a
16-per-bucket milk bottle costs a sixteenth of a bucket). When only some of those mods accept
something that cheap, the swap is added only while one of them is installed (a conditional pack
overlay, which the game applies only while that mod is loaded). So a milk bottle never
fills a recipe written for a bucket, a bacon strip never counts as a whole porkchop in Pam's recipes,
and Refurbished Furniture's six-per-loaf toast stays out of other mods' recipes. The check covers what
Pantrywork adds; what each mod lists in its own tags is its own call. Version 0.7.0 removed or made
conditional every older swap that failed it, and its changelog lists them all; 0.8.0 removed nothing,
and its changelog lists the two swaps that gained a condition and the three conditions that got easier
to satisfy. 0.9.0 removed five: Pam's Food Extended files five tofu analogues in its raw beef, pork,
mutton and fish tags, and each one is a pressed soybean, so none of them reaches a canonical meat or
fish tag through Pantrywork any more. In the same pass four canonical tags — raw beef, raw pork, raw
mutton and raw fish — stopped pointing at a whole dialect and now list their members, which is what
let the tofu in; the members themselves are unchanged.

**Role** — `pantrywork:food_component/{protein, starch, dairy, garnish, liquid_base, sweetener}`.
Tags-of-tags over the identity layer, describing function rather than identity. Author one recipe
against `#pantrywork:food_component/protein` and it accepts vanilla steak, Farmer's Delight bacon,
and anything a future mod tags — without you shipping an update. Roles describe what an ingredient
does, not what it costs: `dairy` holds milk bottles and plant milk next to buckets.

## 🔌 No food mod required

Every cross-mod reference is `required: false`. Install Pantrywork with all the supported mods, one
of them, or none — it loads clean either way and simply bridges whatever it finds. On Fabric,
**Fabric API** is required: it is what loads mod data, and without it Fabric Loader refuses to start and
names the missing dependency.

**Server-side only** — drop it on the server and every player benefits, no client install needed.
Works in singleplayer too (your game runs an internal server; just install it normally).

Supported: **Farmer's Delight** (incl. Refabricated on Fabric) · **Croptopia** (incl. Croptopia
Refabricated) · **Pam's HarvestCraft 2 — all four modules: Food Core, Crops, Trees and Food Extended** ·
**Ocean's Delight** (full identity module) ·
**End's Delight** (parent joins) · **[Let's Do] Vinery, Farm & Charm, Meadow** ·
**Aquaculture 2** · **Brewin' & Chewin'** · **Create** · **Bountiful Fares** · **Fish of Thieves** ·
**MrCrayfish's Furniture Mod: Refurbished** · **Kaleidoscope Cookery** · **Hearth and Harvest** ·
**Cultural Delights** · **Cook's Collection** · **Rustic Delight** · **Hybrid Delights** ·
**AnvilCraft** (a tech mod, here for the flour, cream and three chocolates it makes) ·
**Oh The Biomes We've Gone** (a worldgen mod, here for the four fruits it grows) ·
**My Nether's Delight** (its hoglin loin is the first whole cut of pork on the shelf — the raw and
cooked pork tags only have anything in them because of it) ·
**Twilight Forest** (1.21.1; here for nine berries, not for its meats, which it already files
correctly itself) ·
**Origins** (carnivore/vegetarian diet tags).

**Also tested, and compatible without being bridged: Hearty Delight and Delightful.** Neither adds
anything to the shared vocabulary — they file their own food in tags nothing else reads — but both
*read* it heavily. Hearty Delight's recipes alone make 80 ingredient lookups into 13 of the tags
this mod fills, so they accept the rest of the roster's onions, milk, eggs, dough, beef and bread
once Pantrywork is installed.

## 🔧 On Forge 1.20.1

There is a Forge 1.20.1 file, and it is a real port rather than a repackage — on that version the
shared vocabulary is `forge:` instead of `c:`, and the tag files live in a differently named folder,
so every file in the payload is rebuilt. The food mods there have the same problem and the same
four dialects, with cheese, milk and onion each spelled several incompatible ways and barely a
cross-reference between them. The sharpest case: Hearth and Harvest files its cheese in
`forge:foods/cheese`, a tag **nothing else on that version defines or reads** — its own 8 recipes
are the only ones that can see it — so its cheese is invisible to Pam's and Meadow's cheese recipes
until something bridges it.

Two things are smaller than on 1.21.1, and worth knowing before you install it. It bridges **23**
of the 27 mods — Pam's Crops and Trees have no Forge 1.20.1 build, Bountiful Fares is Fabric-only
there, and no Twilight Forest 1.20.1 build was measured for this release. And **21** swaps that 1.21 ships *conditionally* are left out: some substitutions
are only fair when a particular mod is installed, 1.21 handles that with a conditional pack
overlay, and Minecraft 1.20.1 does not have those. Rather than ship them unconditionally and let an
underpriced item into your recipes, this file leaves them out — cheese, dough, milk, salt, flour,
sashimi and a set of cut vegetables each lose one entry or a few. The practical difference, measured
on a running server: with Farm & Charm installed, the 1.21 files unify seven doughs in Croptopia's
dough tag and this one unifies two.

Everything else is the same mod, including the fair-swap rule and the price checks behind it, which
were re-read from the 1.20.1 recipes rather than assumed unchanged.

## 🧑‍🍳 For pack makers

Stop writing one recipe per food mod. Target a role tag and the recipe covers every mod your
players have installed, plus the ones they install later.

## 🛠️ For mod authors

`PantryworkTagKeys` (the **1.21.1 NeoForge jar only** — the Fabric, 26.x and Forge 1.20.1 files
are pure data with no classes) exposes the role tags and the most-asked-for identity tags —
cheese, butter, dough, cooked rice, flour — as compile-time constants, so you can reference the
taxonomy without hardcoding strings or taking a dependency on the mods being bridged. Anything else
in the layer is a plain `c:` tag id you can write directly.

## ✅ Verified, not assumed

Every bridge claimed here was checked on a running server, not inferred — recipe *counts* are read
out of the mods' own files, but whether a swap works is always measured. The supported mods are loaded
together and the bridges are exercised for real — Pam's own Grilled Cheese & Ham crafted with
Farm & Charm butter and Brewin' & Chewin' cheese (and refused with Croptopia's cheaper cheese);
Farmer's Delight's egg sandwich made from Pam's and Bountiful Fares eggs; Croptopia's pineapple
chicken made from a Fish of Thieves pineapple on NeoForge 26.2; Croptopia's banana smoothie made
with Farmer's Delight milk; Hearth and Harvest's blueberry crate and Croptopia's blueberry jam made
from Oh The Biomes We've Gone berries; and, new at 0.9.0, two of Pam's Food Extended recipes built
entirely out of other mods' food — fried onions from Croptopia's onion and Cultural Delights' butter,
and cheese on toast from Croptopia's toast and Meadow's cheese slice. New at 0.11.0: Hearth and
Harvest's two cheese slices answering to Pam's and Croptopia's cheese tags on a release-jar boot,
and Kaleidoscope Cookery's wok tag answering to all six foreign cooking oils on a boot carrying
every supported mod. New at 0.13.0: the resurrected pork tags, the sausage split, every excluded ghast item by name, the Twilight Forest berries, and Hearty Delight's harvest roast actually crafted from one of Pam's scallions — twenty-six assertions on one six-mod boot. At 0.12.0: Kaleidoscope Cookery's flour answering to the shared flour tags again, and the wheat leaf proven both open and closed by the same swap on two separate release-jar boots. The Fabric build is booted on 1.21.1, 1.21.10, 1.21.11, 26.1.2 and 26.2;
the NeoForge builds on 1.21.1, 26.1.2 and 26.2 — the 26.1.2 boot on the exact NeoForge build All the
Mods 11 ships, alongside its Croptopia and Aquaculture 2. Separate runs boot it with **none** of the
supported mods installed, with Farm & Charm removed, and with and without the mods the conditional
swaps depend on — thirteen such combinations on the 1.21.1 release jar alone, which prove
**all fourteen** conditions both open and closed. Two mods cannot appear in any of
those runs, and that is said here rather than left to imply otherwise: the harness is pinned to an
older NeoForge build on purpose, so the file is proven on a build players actually run, and
**Cultural Delights** and **Bountiful Fares** both require newer ones. Their entries, and Hybrid
Delights' salt, are proven on the development boot instead. Automated
GameTests cover role tags, cross-mod identity, reverse bridges, cost floors, and recipe resolution
through `RecipeManager`.

**Forge 1.20.1** is held to the same standard on its own dedicated server: the file alone passes 50
tag assertions with a log that carries no errors at all, and with 19 of the roster mods loaded
it passes 376 across 89 tags. A third boot runs that identical mod set with Pantrywork removed, so
the 35 errors those mods log are proven to be theirs and not ours — the two lists come back
identical. On that version the assertions are tag membership rather than crafts (1.20.1 has neither
the command nor the block the craft tests use), and the suite was shown able to fail by rebuilding
the file with 1.21's folder name: 39 of the 50 assertions fail, which is every one that asserts
presence.

Where something *cannot* be fixed with tags, the changelog says so rather than implying otherwise:
a recipe that names an exact item id cannot be widened by any datapack, and several of the supported
mods do exactly that.

---

## Gallery upload plan

**Art complete (2026-07-19), generated by `tools/GenPromo.java`** — regenerate with
`java tools/GenPromo.java` from the project root; never hand-edit the PNGs. Composed from the
bridged mods' real item textures (extracted to `tools/work/tex/`; re-extract from
`tools/work/jars/` if missing).

**0.4.0: no art changes needed** — the roster is still ten mods, four dialects, both loaders;
no card carries a Minecraft-version claim (checked `GenPromo.java` headline strings 2026-08-22).

**0.9.0: replace gallery 4 on BOTH stores. Nothing else.** Regenerated 2026-11-03 with
`java tools/GenPromo.java` (JDK 21) after `FOOD_MOD_COUNT` went 21 → 24 and the roster gained its
three Pam's rows. Every PNG was re-hashed against the 0.8.0 commit afterwards and **only
`gallery-4-supported-mods.png` changed** — B61D16D4 → CE7A4FD8. The banner (6464C0DC), gallery 1
(33EEC10C), gallery 2 (8E75C1B0), gallery 3 (72811F90) and the icon (B4D3454C) are byte-identical to
what is already live, so their claims are untouched and they must not be re-uploaded.
- Gallery 4 is now **three rows of eight** (was 7/7/7). Headline: "Twenty-four mods bridged."
- The three new icons are real item textures: Crops' corn and Trees' banana, both items Pantrywork
  genuinely bridges, and Food Extended's sushi. **The sushi is an identifying icon, not a bridge
  claim** — Pantrywork bridges none of Food Extended's own items. Its roster row is earned the other
  way round, as the biggest consumer of what the other mods supply; the comment beside the row says
  so, and the store copy says "inbound" for the same reason.
- Gallery 2's craft is unchanged and still true (tagtest-reverse.txt Craft B — Pam's Grilled Cheese
  & Ham from F&C butter and B&C cheese). 0.9.0 touched no item in it: the tofu exclusions are all
  Food Extended items, and the four sanitized canonical tags kept every member they had.
- Gallery 1's "Four dialects" still holds — Pam's three new modules speak the SAME concatenated
  dialect as Food Core, which is exactly why this release needed no new machinery.
- The card was opened and read after the run: 24 tiles, no label collision, no overflow, and the
  footer line still gives Origins its own credit outside the count.

**0.8.0: replaced gallery 4 on BOTH stores. Nothing else.** Regenerated 2026-10-06 with
`java tools/GenPromo.java` (JDK 21) after `FOOD_MOD_COUNT` went 14 → 20 and the roster gained its six
new rows, then **regenerated again 2026-10-07** when the blueberry work took the count to 21. Every
PNG was re-hashed after each run and **only `gallery-4-supported-mods.png` changed** — SHA-1 prefixes
now: banner `6464C0DC`, gallery 1 `33EEC10C`, gallery 2 `8E75C1B0`, gallery 3 `72811F90`, gallery 4
`B61D16D4`, icon `B4D3454C`; `git status promo/` lists gallery 4 alone as modified against 0.7.0.
The icon, banner, gallery 1, gallery 2 and gallery 3 are byte-identical to what is already live, so
their claims are untouched and they must not be re-uploaded.
- Gallery 4 is now **three full rows (7/7/7)** instead of two of seven: the slot size and row pitch
  shrank to fit, and each row is centred on its own count. The
  render enforces this — a label that would run into the next row or into the footer line throws, as
  does a roster that disagrees with `FOOD_MOD_COUNT`. Headline: "Twenty-one mods bridged."
- The seven new icons are the real item textures of items 0.8.0 actually bridges: Kaleidoscope Cookery's
  fried egg, Hearth and Harvest's butter, Cultural Delights' avocado, Cook's Collection's lemon, Rustic
  Delight's red bell pepper, Hybrid Delights' salt and Oh The Biomes We've Gone's blueberries.
  Extracted into `tools/work/tex/` from the jars in `tools/work/jars/` in the same pass.
- **A judgment, not arithmetic:** Oh The Biomes We've Gone is a *worldgen* mod that happens to grow
  food. It is counted because the headline number is the 1.21.1 jar's optional-AFTER list and
  Pantrywork does bridge four of its fruits — but it is not a cooking mod, and the comment beside its
  roster row says so. If that reads wrong on the live page, drop it from the toml and the roster
  together; the render refuses to let the two disagree.
- Gallery 2's craft is unchanged and still true (tagtest-reverse.txt Craft B); gallery 1's "Four
  dialects" is unchanged and still true — 0.8.0's new mods are Farmer's Delight addons using FD's own
  naming, and the new shared salt tag (`c:dusts/salt`) is a fifth *tag name*, not a fifth naming
  dialect. The banner's four cheeses still all reach `#c:foods/cheese`.
- All three regenerated PNGs that carry content claims (banner, gallery 2, gallery 4) were opened and
  read after the run: no label collision, no overflow, no text running off a card.

**0.7.0: replaced the banner, gallery 2 and gallery 4 on BOTH stores.**
- Gallery 4 lists fourteen mods (headline derived from `FOOD_MOD_COUNT`; the render fails if the
  roster disagrees). Its Brewin' & Chewin' icon is a cheese wedge, since the wheels are not food.
- Gallery 2 showed Croptopia butter/cheese + FD bacon in Pam's Grilled Cheese & Ham, which the 0.7.0
  cost floors made untrue. It now shows the verified craft (F&C butter + B&C cheese wedge + vanilla
  bread and porkchop), headlined "Three mods and vanilla. One sandwich.", and its footer says "No food
  mod required." instead of "Zero hard dependencies." (the Fabric files need Fabric API).
- The banner's Brewin' & Chewin' cheese is now the wedge too; every cheese it shows still reaches
  `#c:foods/cheese` (Croptopia's through its own `c:cheeses`).
- Icon, gallery 1 and gallery 3 are unchanged and their claims hold (four dialects; the protein role
  is unchanged). Every label is measured against its space at render time (`fitOrFail`).
- Re-checked 2026-09-13 against the staged jars (banner, gallery 2 and gallery 4 viewed; no
  regeneration needed). Gallery 4 shows fourteen mods (`FOOD_MOD_COUNT = 14`, the Supported list above
  minus Origins, which has its own footer line). Gallery 2's craft is tagtest-reverse.txt Craft B (Pam's
  skillet, vanilla bread, F&C butter, B&C flaxen cheese wedge, vanilla porkchop), which crafted on the
  dev boot (reverse 18/0, kill 2 entities); "No food mod required." holds on both loaders, since
  Fabric API is not a food mod. The banner's four cheeses (Croptopia cheese, Pam's cheese, Meadow
  cheese slice, B&C flaxen wedge) all resolve into `#c:foods/cheese` with the 0.7.0 data, with the
  conditional overlays on or off.

| File | Caption | Status at 0.9.0 |
|---|---|---|
| `promo/icon-512.png` | Project icon: pantry shelf | unchanged (byte-identical, B4D3454C) |
| `promo/banner-1920x640.png` | Four mods' cheeses converging into one tag, over the derived loader line | unchanged at 0.11.0 (byte-identical, **1F1466B4**) — but **CurseForge still needs it**, see below |
| `promo/gallery-1-one-tag.png` | The two layers: identity tags bridging four dialects, role tags on top | unchanged (byte-identical, 33EEC10C) |
| `promo/gallery-2-four-mod-craft.png` | Pam's Grilled Cheese & Ham crafted with Farm & Charm butter and Brewin' & Chewin' cheese | unchanged (byte-identical, 8E75C1B0). The file name keeps "four-mod" so upload scripts and links still match |
| `promo/gallery-3-role-tags.png` | Recipe JSON targeting `#pantrywork:food_component/protein`, beside the items it accepts | unchanged (byte-identical, 72811F90) |
| `promo/gallery-4-supported-mods.png` | All twenty-five bridged mods, with the "install all, some, or none" promise | **REPLACE** — was twenty-four mods (CE7A4FD8); now **2ECD7BA9** |

**The banner hash above was stale in this table and is corrected here.** It read 6464C0DC, which
is the 0.9.0 banner; the 0.10.0 pass regenerated it (commit `cb8620e`) because the old one claimed
"NeoForge & Fabric" on a release whose whole point was shipping a Forge file, and the loader line is
derived from the metadata templates now. The file on disk has hashed 1F1466B4 since then.

**CARRY-OVER, and it is a false claim on a live page: CurseForge never got that new banner.**
0.10.0's notes say "the new banner is live on Modrinth, old card deleted" and stop there — CurseForge
was left showing the two-loader banner, and its Forge 1.20.1 file has since passed 673 downloads. So
on CurseForge this pass uploads **two** images, not one: gallery 4 **and** the banner. Expect the
Media-tab trap recorded at 0.10.0 — `file_upload` reports success against the react-mde file input on
the Description tab, so check `insideDialog` before believing it worked. This is exactly what the
store-mirror rule exists to prevent, and it still took a release and a half to notice.

**Gallery uploads are manual.** The Modrinth PAT used by `publish.ps1` carries version scopes only
(create/delete versions); the gallery API returns 401 without project-edit scope. CurseForge has no
public gallery API at all. Either upload on each site by hand, or issue a PAT with project-edit
scope if you want this scripted later.

**Counts baked into the art** (`FOOD_MOD_COUNT`, `DIALECT_COUNT` in `tools/GenPromo.java`, plus the
headline strings): re-check these every time a compat module ships — images can't be grepped, so a
stale count survives silently. This release is the proof: "Three dialects" was wrong the moment
Farm & Charm landed.

No card states a Minecraft version. Three cards carry content claims that go stale: gallery 4 states
the bridged-mod count ("Twenty-four mods bridged", derived from `FOOD_MOD_COUNT`) and the roster; gallery
2 shows one specific craft, which must be a craft a suite performs (tagtest-reverse.txt Craft B), and
says "No food mod required."; the banner shows four cheeses reaching `#c:foods/cheese`. Re-check them
every release — images can't be grepped and go stale invisibly. `FOOD_MOD_COUNT` must equal the number
of optional AFTER deps in `src/main/templates/META-INF/neoforge.mods.toml` (Origins is a consumer, not
a bridged food mod, and has the card's footer line to itself): **24 at 0.9.0**, checked both ways in
this pass — counted out of the BUILT jar's `neoforge.mods.toml`, not the template.

---

## Changelog for the uploads

> **0.13.0 - the roster round: two more mods bridged, two more tested, and the pork tags are back
> from the dead.** Paste-ready body in `tools/changelog-current.md` (0.12.0's body is in
> `tools/changelog-0.12.0.md`). **My Nether's Delight** is the whole payload change: its hoglin
> loin is the first WHOLE cut of pork on the shelf, so `c:rawpork` and `c:cookedpork` — which
> 0.12.0 did not emit at all, every pork being a 1/2 or 1/3 cut under Pam's whole-porkchop floor —
> exist again. Its sausages do not clear that floor and still reach `c:raw_pork` / `c:cooked_pork`
> at FD's and Kaleidoscope's 1/2 and 1/3: one mod, two verdicts, decided by the cut. Its whole
> ghast line is EXCLUDED (a free drop carrying no grain), and two thirds of it would have passed
> **silently**, because a tag with a `default` does not fail closed. **Twilight Forest** joins on
> 1.21.1 for nine berries into `c:fruits` — not for its meats, which it already files correctly.
> **Hearty Delight and Delightful add no payload entry and are NOT on the roster**: tested
> compatibility, said that way. Roster **25 -> 27** on 1.21.1 and 22 -> 23 on Forge; **26.x stays
> 12** until a 26.x jar of each is measured. No new gate key, so `pantrywork_gate_1..9` did not
> renumber. 26 release boots plus four dev boots; Forge solo 50/0 and compat **376/0 over 89
> tags** (+18 assertions, 12 of them My Nether's Delight probes); and a new scenario S13 asserts
> every entry this release adds — 26/0 — finishing with Hearty Delight's harvest roast actually
> crafted from one of Pam's scallions.

> **0.11.0 — The shelf moved on, and one mod's headline cheese had been left behind.** Paste-ready
> body in `tools/changelog-current.md` (0.10.0's body moved to `tools/changelog-0.10.0.md`). Eleven
> refreshed roster mods; **Hearth and Harvest's cheese bridging on 1.21 at last**, closing the
> platform divergence, at a price that lands on Meadow's cheese slice to the digit; the wok lighting
> on a **seventh** oil after Cultural Delights grew one, with the "every guard asks whether an entry
> is justified, none can ask whether one is missing" lesson said plainly; Cultural Delights' lemon
> and salt, Vinery's dialect migration, Farm & Charm's wholesale move to `c:foods/*` and its own
> de-listing of composite dishes; **AnvilCraft joining, roster 25**; the **chocolate** family (32
> recipes gain sight of each other's bars) and **cream** (which only pays because AnvilCraft's is
> *dearer*); the **hops fix**, stated as a shipped bug rather than an averted one; D3's 233
> attribution removals with 233/233 reach proven by a second implementation; the `c:flours/wheat`
> gap left open **and said so**; the Forge file at 22 of 25 and 21 dropped conditional swaps, seven
> doughs against two; the boot matrix with all fourteen conditions now proven both ways; and a
> correction of 0.10.0's own "Create needs a library" claim.
>
> **0.10.0 — Forge 1.20.1, and an answer that had been wrong since August.** Paste-ready body in
> `tools/changelog-0.10.0.md` (0.9.0's body is in `tools/changelog-0.9.0.md`): the fifth file and
> what it is; why the refusal was wrong, with the
> number that disproves it (FD's 1.20 branch declares 64 `forge:` tags; 957 `forge:` item-tag files
> and 336 food tag paths across the nineteen 1.20.1 jars); the roster being 21 not 24 and why; the
> Hearth and Harvest cheese case and the wok lighting on six mods' oil; **the 19 dropped conditional
> swaps, named by family, with the measured dough consequence (two, not six)**; no
> `PantryworkTagKeys`; the boot numbers and the mutation that proves the suite can fail; and the
> three things tags cannot fix on that version.

> **0.9.0 — The rest of Pam's HarvestCraft, and a free lunch taken off the menu.** Paste-ready body
> in `tools/changelog-current.md`: Pam's HarvestCraft 2 Crops, Trees and Food Extended, taking the
> roster to 24; Crops' and Trees' ~250 items landing in tag families the pack already reads, with
> Pam's two-level dialect growing the family tags by itself; **Food Extended as the release's point —
> 743 of its 3,472 tag-read ingredient slots now accept other mods' food**, stated as inbound because
> Pantrywork bridges none of its items; the two crafts that prove it (fried onions from Croptopia's
> onion + Cultural Delights' butter, cheese on toast from Croptopia's toast + Meadow's cheese slice);
> five tofu analogues excluded and four canonical tags sanitized, with the members unchanged; the
> tofish fix, said plainly to have been caught before release; what tags cannot fix; and the two
> upstream Pam's bugs.
>
> **0.8.0 — Six more mods, and the wok finally lights.** (shipped 2026-10-08) Paste-ready body in
> `tools/changelog-current.md`: Kaleidoscope Cookery, Hearth and Harvest, Cultural Delights (+ Cook's
> Collection), Rustic Delight and Hybrid Delights; the wok oil tag that gates all 225 of Kaleidoscope's
> wok recipes; Hybrid Delights' salt into 75 recipes and a fifth salt spelling bridged into 36; oils
> and butter into Pam's, Croptopia's and Rustic Delight's slots; **Oh The Biomes We've Gone's
> blueberries into the shared blueberry tag, 8 recipes across Hearth and Harvest and Croptopia, with
> the soul-fruit exclusion stated plainly**; four unreported gaps (cabbage, leafy
> greens, onion, tomato, bell peppers); nothing removed, two swaps newly conditional and three
> conditions widened, each with its reason; what tags cannot fix (including, explicitly, the Cultural
> Delights ↔ Hearth and Harvest butter complaint); and three upstream bugs worth filing.
>
> **0.7.0 — Four more mods, cooked eggs, and swaps that have to be fair.** (shipped 2026-09-14) Was in
> `tools/changelog-current.md`: Create, Bountiful Fares, Fish of Thieves and Refurbished Furniture;
> cooked eggs; four shipped-bug fixes including the `c:milk` dilution and the non-food cheese wheels;
> the cost-floor rule stated exactly (1.5x, per defining mod, conditional swaps); the full list of swaps
> that stopped working or became conditional; and the Fabric API requirement.
>
> **0.4.0 — NeoForge comes to Minecraft 26.x.** See `tools/changelog-current.md` for the
> paste-ready body (new NeoForge 26.1–26.2 jar verified on ATM11's exact build alongside its
> food mods; Largemouth Bass in the fish bridges; smoothie craft verified on Fabric 26.2).
>
> **0.2.0 — Minecraft 26.x support.** (shipped 2026-08-08)
>
> **0.1.0 — Initial release.** A shared tag vocabulary for food mods, for NeoForge and Fabric on
> Minecraft 1.21.1 (the Fabric jar is pure data — no code, no Fabric API requirement). *Corrected
> 2026-09-13: on Fabric, mod data is loaded by Fabric API, so it has always been needed. From 0.7.0 the
> Fabric files declare it, and without it Fabric Loader refuses to start and names the missing
> dependency.*
> - Identity layer extending the official `c:foods/*` convention, bridging Croptopia's and
>   Pam's HarvestCraft 2's tag dialects into it.
> - Role layer: `pantrywork:food_component/{protein, starch, dairy, garnish, liquid_base, sweetener}`
>   as tags-of-tags over the identity layer.
> - Reverse bridges: 24 dialect tags gain other mods' equivalent items, so Croptopia's and Pam's
>   own recipes accept foreign ingredients.
> - Compat modules for Farmer's Delight, Croptopia, Pam's HC2 Food Core, Ocean's Delight,
>   End's Delight, and Origins.
> - `PantryworkTagKeys` API class for downstream mods.
> - Every cross-mod entry is optional — any subset of the supported mods works.

---

## Platform facts

- Modrinth: **LIVE** — project id `rNg1wypx`, slug `pantrywork`, 1,159 downloads / 8 versions as
  of 2026-08-22 (the 26.x Fabric file is the most-downloaded 0.3.0 artifact: 364). The
  `MODRINTH_PROJECT_ID` env var is set on this machine; `publish.ps1` picks it up.
- CurseForge: **LIVE** — project id `1617573` (env vars `CURSEFORGE_PROJECT_ID`/`_TOKEN` were
  setx'd at the 0.2.0 publish; tokens rotated after. publish.ps1 skips CF when unset).
- Minecraft: 1.21.1 — Pantrywork's own declared NeoForge range is `[21.1.0,)` and is unchanged at
  0.8.0; the release jar is still booted on 21.1.241, the build `tools/neo-server-1211` deliberately
  keeps. What needs a newer NeoForge is the *compat mods*, not Pantrywork: FD 1.3.2 ≥ 21.1.219,
  Croptopia ≥ 21.1.80, Rustic Delight and Hybrid Delights ≥ 21.1.219, and **Cultural Delights 0.18.x
  ≥ 21.1.247** (which is why the dev pin moved there) ·
  26.1–26.2 (NeoForge 26.1+, data-only jar) ·
  Fabric loader 0.14+ (data-only jar) **+ Fabric API**: mod data packs are loaded by Fabric API's
  resource loader, which also applies the conditional overlays. Both Fabric jars declare
  `"fabric-api": "*"` and `publish.ps1` sends it as a required dependency (see the top of this file).
  Booted 2026-09-13: without Fabric API, Fabric Loader refuses to start and names the missing dependency.
- Minecraft 1.20.1 (**Forge** 47+, data-only jar, from 0.10.0): declared range
  `[1.20.1,1.20.2)`, `META-INF/mods.toml` with `modLoader = "lowcodefml"` and
  `mandatory = true|false`. Tag it for the **forge** loader only — NeoForge 1.20.1 was never
  tested and must not be claimed. 21 optional AFTER deps, not 24: `pamhc2crops` and `pamhc2trees`
  have no 1.20.1 build (javafml `[49,)` vs the 47 Forge supplies, measured) and `bountifulfares`
  is Fabric-only there.
- Categories: `library`, `utility`, `food` — this is a library first; listing it under food/farming
  alone buries it for the pack makers who are the actual audience.
- Environment: client **optional**, server **required** — pure data (tags/recipes) that runs on the
  logical server and syncs to clients. Server-only install works for multiplayer; a client install
  is how singleplayer gets it (integrated server); a client joining a modded server needs nothing.
- License: split policy (SapperSquad, 2026-07-28) — **All Rights Reserved** on the Modrinth/CurseForge
  listing (`mod_license`/jar metadata match), **MIT** LICENSE in the GitHub repo. Authors who
  want to depend on or extend the taxonomy work from the MIT source.
- Platforms that received the 0.3.0 release: **Modrinth + CurseForge**, three files each
  (published 2026-08-09, single clean publish.ps1 run). **0.7.0 published 2026-09-14 to both stores**
  (commit `33ac9ff`): four files each via one clean `publish.ps1` run; Modrinth verified live (four
  versions, SHA-1s match `dist/0.7.0`, Fabric API `P7dR8mSH` required on both Fabric files). Same pass:
  summary + description replaced on both stores (Modrinth via the API, CurseForge via the authors
  portal), banner / gallery 2 / gallery 4 replaced on both, the old three deleted, and every gallery
  image titled and captioned identically on both stores (Modrinth's two-layers card had carried the
  banner's caption; fixed). **0.8.0 was published to both stores on 2026-10-08** —
  four files each; the full record and its three gotchas are in the release log above. (This
  paragraph read "built, verified and staged … NOT yet published" until 2026-11-03: it described the
  pre-publish state and the publish pass did not come back to it. Audit this section against the
  release log every release — a stale "not yet published" line here is the same failure mode as the
  three store claims the 0.8.0 audit found had been false on the live pages since 0.1.0.)

## Forge 1.20.1 — the fifth file (0.10.0)

**Greenlit 2026-11-04 by SapperSquad after the measurement disproved the refusal; built, booted and
suite-tested 2026-11-05/06.** It goes up as a **fifth file on this same project**, not a new page
(SapperSquad's call). The four 1.21.1 / 26.x files stay at 0.9.0 and are **not** re-uploaded — their
bytes are unchanged, and the modern payload was re-verified byte-identical after every edit the port
needed. So 0.10.0 is a one-file release.

| | value | read from |
|---|---|---|
| upload version | `0.10.0+mc1.20.1-forge` | `publish.ps1`'s `<Version>+mc<label>` shape |
| game version tag | 1.20.1 | |
| loader tag | **forge** only | NeoForge 1.20.1 untested — do not tick it |
| dependencies | none | every cross-mod entry is `required = false` |
| payload | 107 files (106 data + `pack.mcmeta`), 0 classes | the built jar |
| `pack.mcmeta` | bare `pack_format: 15`, no overlay section | the built jar |
| metadata | `META-INF/mods.toml`, `lowcodefml`, `loaderVersion = "[47,)"`, MC `[1.20.1,1.20.2)` | the built jar |
| optional AFTER deps | **21** | the built jar |

**Before uploading, two things are genuinely not done yet** — neither is a copy question:

- [x] **`tools/publish.ps1` has a forge leg (added 2026-11-06).** Fifth `$files` row — Modrinth
      loader slug `forge`, CurseForge loader `Forge`, label `1.20.1`, no dependencies. **Dry-run
      verified** (read-only GETs; `-DryRun` never reaches the upload POST): CurseForge resolves
      `Forge` → **7498** and Minecraft `1.20.1` → **9990**, 1/1 game versions, nothing unresolved;
      Modrinth emits `version_number` `0.10.0+mc1.20.1-forge`, `loaders ['forge']`,
      `game_versions ['1.20.1']`, `dependencies []`. The four published version ids are
      **unchanged** by the change — re-checked in the same dry run: `0.9.0+mc1.21.1`,
      `0.9.0+mc1.21.x-fabric`, `0.9.0+mc26-fabric`, `0.9.0+mc26`.
      Publish this one file with **`-Only forge`**:
      ```
      powershell -File tools\publish.ps1 -Version 0.10.0 -ChangelogFile tools\changelog-current.md -Only forge -DryRun
      ```
      Re-run the dry run immediately before the real publish — CurseForge mints new ids over time,
      and the resolver warns and skips rather than guessing.
- [x] **Bumped and rebuilt at `0.10.0` (2026-11-06).** `gradle.properties` `mod_version=0.10.0`;
      `gradlew forgeJar1201` → **`pantrywork-0.10.0-forge-mc1201.jar`, 54,037 bytes, SHA-1
      `04870274482D21048055BB0F4F86C4244BA2FF93`**, staged in `dist/0.10.0/`. All three scenarios re-run on
      those exact bytes and all static gates re-run — see the 0.10.0 verification record below.
      `publish.ps1`'s jar check, which refused the 0.9.0 jar under this version, now reports
      `META-INF/mods.toml, version 0.10.0 - matches this row`.

**Everything is staged and dry-run clean. The only thing left is the upload itself, which needs
SapperSquad's explicit go** (and the store-mirror rule: both stores in the same pass).

### 0.10.0 — verification record (2026-11-06)

One jar, `dist/0.10.0/pantrywork-0.10.0-forge-mc1201.jar`, **54,037 bytes**, SHA-1
**04870274482D21048055BB0F4F86C4244BA2FF93**. 107 payload files (106 data + `pack.mcmeta`), 0 classes, 0
singular `tags/item` paths, 0 test recipes / structure templates / gametest classes, 21 optional
AFTER deps, version `0.10.0`, authors `SapperSquad`.

**The bump changed the version string and nothing else, proven rather than assumed.** Both builds
were hashed entry by entry: of 110 non-empty zip entries, **exactly one differs —
`META-INF/mods.toml`**. Nothing added, nothing removed, every payload file byte-identical to the
0.9.0-built jar that the earlier boots ran. The suites and probe pack regenerate byte-identical
from it too (`git status tools/` clean), which is the generator keying off payload content rather
than a filename.

Re-run on the staged bytes anyway, because the house rule is to test the artifact and not its
ancestor:

| scenario | mods/ | result |
|---|---|---|
| solo | 1 | **50 passed / 0 failed**, and 0 errors of any class in the log |
| compat | 19 | **338 passed / 0 failed** |
| control | 18 (Pantrywork removed) | same 31 upstream errors, 16 / 6 / 4 / 5 |

`ERROR`/`FATAL` lines naming `pantrywork`: **0 in all three.** Static gates: generator `forge1201`
exit 0 (19 GATE / 63 EXCLUDE / 21 rescued PASS), generator modern exit 0 and **byte-identical**
(42 / 91 / 12, `git status src/generated` clean), `-SelfTest` PASSED, and `AuditRoles.ps1` exit 0
in all three modes (full, `-Minimal`, `-Platform forge1201`).

**The modern gate run must be `-ExtraJarDirs 'tools\work\jars-26x'`.** This pass forgot it the
first time and the run silently dropped `aquaculture:largemouth_bass` from `c:fishes`,
`c:raw_fishes` and `c:rawfish` - exit 0, plausible verdict counts, a smaller payload. It is the
same mistake that shipped in 0.6.0. The generator now **throws** on a modern run without it
(`-NoExtra26x` to opt out), so it cannot recur; the three files are back to byte-identical and
largemouth bass is present in all three. The four modern jars were not rebuilt, so no published
byte was ever at risk - but this is why `git status src/generated` is part of the gate and not a
formality.

**Pre-upload dry run clean on both stores** (`-Only forge -DryRun`): jar check passes, Modrinth
`0.10.0+mc1.20.1-forge` / `loaders ['forge']` / `game_versions ['1.20.1']` / `dependencies []` /
project `rNg1wypx`, CurseForge project `1617573` with `Forge` → 7498, MC `1.20.1` → 9990,
Client/Server → 9638 / 9639, 1/1 versions resolved and nothing dropped.

### 0.10.0 — PUBLISHED 2026-11-07 (both stores)

Pushed to GitHub first (`6d0efa6..829ae44`, 6 commits), then one `publish.ps1 -Only forge` run sent
the single file to both stores. Jar check passed on the way out
(`META-INF/mods.toml, version 0.10.0 - matches this row`).

**Modrinth — fully done, verified live.**
- Version `0.10.0+mc1.20.1-forge`: loader `forge`, game version `1.20.1`, no dependencies, SHA-1
  `04870274482d21048055bb0f4f86c4244ba2ff93`, 54,037 bytes. 29 versions on the project, and the four
  0.9.0 files are untouched. The project now lists loaders **fabric, forge, neoforge** and game
  version **1.20.1**.
- Description replaced via `PATCH /v2/project/rNg1wypx` (204). Read back byte-identical to the kit
  at 10,526 chars. Before the update the live body differed from the kit in **only** the 2 lines
  this release changed — no drift had accumulated since 0.9.0.
- **Banner replaced** (see below for why it needed to be). New card uploaded via
  `POST /v2/project/{id}/gallery` with the old title and description preserved
  ("One cheese. Every recipe." / "Four mods' cheeses, one shared tag."), then the stale card deleted
  with `DELETE ?url=` using the **`_350.webp`** url, exactly as the 0.8.0 note says. Reads back as
  five cards with "Twenty-four mods bridged" still featured.
- **Gotcha, new:** the Modrinth project endpoint is **CDN-cached**, and a read immediately after a
  gallery write returns the OLD gallery — both calls had returned 204 and the gallery still looked
  untouched. Add a cache-buster (`?cb=<epoch>` plus `Cache-Control: no-cache`) when verifying, or
  you will think a successful write failed and redo it. The description PATCH, by contrast, read
  back immediately.

**CurseForge — file and description done, banner still manual.**
- File uploaded and visible in the authors portal as **Pantrywork 0.10.0 (Forge 1.20.1)**, tagged
  `1.20.1` + Client + Server + Forge, status **Processing**. That is CF's normal approval queue, not
  an error: the public files page still showed 0.9.0 as newest while it sat there. Check it has
  flipped to **Approved** before telling anyone the Forge build is out.
- Description saved through the authors portal and **verified after a reload** (9,842 chars, stale
  platform line gone, all three edits present).
- **CF's description is stored UNWRAPPED** — 41 long lines where Modrinth's is hard-wrapped at ~100
  columns, same text otherwise. So do **not** paste the kit body into CurseForge: apply the
  release's changes surgically to what is already there (anchor on an exact sentence, assert it
  occurs once, replace). Pasting the kit would reflow all 41 paragraphs and bury the real diff.
- **The banner on CurseForge is NOT updated.** Instructions below.

- [ ] **0.10.0 CurseForge: replace the banner by hand.** Gallery card **"One cheese. Every recipe."**
      still shows the old subtitle *"The food-mod interop layer - NeoForge & Fabric"*, which the
      Forge file makes false. Do it at
      `authors.curseforge.com/#/projects/1617573/media` → **Add media → Upload or Drag Image** →
      pick `promo/banner-1920x640.png` (SHA-1 `1F1466B4B93A…`, 182,678 bytes); then title it
      **"One cheese. Every recipe."**, description **"Four mods' cheeses, one shared tag."**, and
      delete the old card. The other four images are byte-identical to the live ones — do not
      re-upload them.
      **Why it cannot be scripted, re-checked 2026-11-06:** the Add media dialog calls
      `showOpenFilePicker` (File System Access API) and has **no file input of its own**.
      **The trap:** the page does contain exactly one `input[type=file]`, and it is NOT the
      dialog's — it belongs to the react-mde markdown editor on the Description tab
      (`LABEL.image-tip`, `accept="image/*"`, class `image-input`). `file_upload` targets it
      happily and **reports "Uploaded 1 file(s)" while nothing reaches the gallery.** Check
      `insideDialog` before believing an upload worked here.

**The four 1.21.1 / 26.x jars were deliberately NOT rebuilt.** Their published bytes are the 0.9.0
ones in `dist/0.9.0`, they stay live at 0.9.0, and `-Only forge` is what keeps this release to the
one file. Building them at `mod_version=0.10.0` would produce artifacts that were never published
and must not be uploaded.

### What is different from the four modern files, and must be said rather than implied

1. **The roster is 21, not 24.** `pamhc2crops` and `pamhc2trees` have **no Forge 1.20.1 build at
   all** — their only 1.20.x builds declare javafml `[49,)` and 1.20.1 supplies 47, measured by
   trying to boot them — and `bountifulfares` is Fabric-only on 1.20.1. The project-level summary
   stays at "twenty-four" because that is what the 1.21.1 file bridges and the summary is one field
   for the whole page; the per-file difference belongs in the description and the changelog, where it
   now is. **Do not quietly change one without the other.**
2. **19 conditional swaps are dropped.** 1.20.1 has no pack overlays (vanilla gained them in 1.20.2,
   format 18; the conditional kind is later still; 1.20.1 is format 15), so a swap that is only fair
   alongside a rescuing mod cannot be shipped conditionally and is left out instead. By family:
   Pam's cheese (needed Croptopia) · four cheap doughs — Create, FD, Kaleidoscope, Pam's (needed
   Farm & Charm) · three milk bottles — FD, H&H goat, Pam's fresh (needed Croptopia) · three salts
   (needed Cook's Collection, or Croptopia, or H&H) · H&H flour and corn meal (needed Bountiful
   Fares, Create or Farm & Charm) · FD's cabbage leaf · Farm & Charm's chicken parts ·
   Kaleidoscope's sashimi.
3. **The one place that is observable in game, measured on the compat boot:** with Farm & Charm
   installed, the 1.21 file unifies **six** doughs in Croptopia's `doughs` tag; on 1.20.1 that tag
   holds **two**. (`forge:dough` holds all six on both.) Upstream compounds it — Croptopia 4.0.1's
   `forge:doughs → #forge:dough` edge is optional and sits in a cycle with Kaleidoscope's reverse
   edge, so the game drops it silently. Asserted as a negative in the compat suite with the reason
   attached, so delivering it later is a deliberate, visible change.
4. **No `PantryworkTagKeys`.** The API class compiles against 1.21.1 MC types, so the 1.20.1 file is
   tags and nothing else — same as the Fabric and 26.x files.
5. **Price judgments were re-derived, not copied.** 39 floors and 4 item costs were read out of
   1.20.1 recipes because the mods are at different versions there (FD 1.3.4 not 1.3.2, Cultural
   Delights 0.16.7 not 0.18.1, Croptopia 4.0.1 not 4.2.4); 89 floors are scoped out as not applying.
   Never assume a 1.21 floor carries across.

### Verification record (2026-11-06)

Its own harness: `tools/forge-server-1201` (Forge 1.20.1-47.4.28), driven by
`tools/boot-forge1201.ps1`. The suites are generated by `tools/GenForge1201Suites.py` — re-derive,
never hand-edit.

| scenario | mods/ | result |
|---|---|---|
| `-Scenario solo` | the forge jar alone | **50 passed / 0 failed**, log with 0 errors of any class |
| `-Scenario compat` | + 18 jars (16 roster mods + 2 libraries) | **338 passed / 0 failed** over 83 tags |
| `-Scenario control` | the same 18, Pantrywork REMOVED | upstream error set **byte-identical**, 31 for 31 |

The compat count moved **314 → 338** on 2026-11-06: the generator had been filtering probes to
tags in the `forge:` namespace, which silently excluded the three mod-namespaced tags the payload
also writes — `kaleidoscope_cookery:oil`, `rusticdelight:cooking_oil` and `origins:meat`. The
first is the gate in front of all 225 of Kaleidoscope's wok recipes, i.e. the single claim 0.8.0
was built on, with no coverage on this line. Now asserted: six mods' oils reach the wok tag.

`ERROR`/`FATAL` lines naming `pantrywork`: **0 in all three.** Generator and `AuditRoles.ps1` both
exit 0 on `-Platform forge1201`, every counter 0 including the new stricter-referrer check.

**The suite is mutation-proven on this port's central hazard.** Rebuild the jar with 1.21's singular
`data/<ns>/tags/item/` instead of 1.20.1's plural `tags/items/`, nothing else changed: **39 failed /
11 passed** — every positive collapses, exactly the negatives survive. That is the argument for the
positives; the negatives alone would have called a completely dead payload green.

**On 1.20.1 the assertions are tag membership, not crafts.** `execute if items` and
`minecraft:crafter` are both 1.21, so the 1.21 copy's craft claims **must not be transplanted onto
this file**. What a 1.20.1 boot proves is that the item is in the tag the recipe reads — which is
what `RecipeManager` consumes, but it is a weaker sentence and the copy says the weaker sentence.

**Five of the 21 were not in the boot:** Create, Fish of Thieves, Refurbished Furniture, Hybrid
Delights and Oh The Biomes We've Gone each need a further library mod to start, which was not
fetched. Their items are in the payload (the generator read their own 1.20.1 jars) but no boot
exercised them, and the changelog says so. Adding them means fetching their libraries and re-running
both generator phases.

### The Forge paragraph is IN the description above

It sits in "## Project description" between "No food mod required" and "For pack makers", so
pasting the body carries it. Do not keep a second copy down here - a copy that is not pasted is a
copy that goes stale, which is how three claims stayed false on the live pages from 0.1.0 to 0.8.0.

### The Forge 1.20.1 reply, now that it ships (paste-ready)

Replaces the refusal that stood here until 2026-11-04. A player asked on 2026-11-01.

> Good news — there's a Forge 1.20.1 file now, and I owe you a correction: the answer you got
> before was wrong, not just cautious. I'd said 1.20.1 has no food tags to extend, because the
> `forge:` namespace only documents five crops. That's true of the platform and false of the mods —
> Farmer's Delight's 1.20 branch declares 64 `forge:` tags of its own, in the same shape it later
> rebuilt under `c:`, and across the nineteen 1.20.1 jars I read there are 957 `forge:` item-tag
> files. I'd quoted the documentation instead of reading the jars.
>
> Two honest caveats on the 1.20.1 file. It bridges 21 of the 24 mods — Pam's Crops and Trees have
> no Forge 1.20.1 build at all, and Bountiful Fares is Fabric-only there. And 19 of the swaps are
> left out, because some are only fair when a particular mod is installed, 1.21 ships those as a
> conditional overlay, and 1.20.1 doesn't have overlays. Concretely: with Farm & Charm installed the
> 1.21 file unifies six doughs in Croptopia's dough tag, and the 1.20.1 one unifies two.
>
> Everything else is there, and it's tested on a Forge 1.20.1 server rather than assumed — including
> Kaleidoscope's wok, which now lights on five other mods' cooking oil as well as its own.

### Why no Forge build? — the superseded answer, kept as the lesson

**The old "paste as-is" refusal has been deleted on purpose.** It was a ready-made answer telling
players a build was impossible, and the build now exists; keeping it where it could be pasted was the
hazard. The full account of what it claimed and why it was wrong is in `docs/FORGE-1201.md`
("Why the old refusal was wrong"), and the lesson is one line:

> It quoted the `forge:` crop set the **platform** documents (beetroot, carrot, nether wart, potato,
> wheat) and concluded there was no food vocabulary to extend. The **mods** had extended `forge:`
> themselves, exactly as they later extended `c:`. The project's own standing rule — measure the
> jars, do not quote the docs — would have caught it, and this was the one claim that never got
> measured. The old answer even flagged its own gap ("nobody has proven that *no* 1.20.1 Forge mod
> reads `c:` tags") and that gap is precisely where it was wrong.

## How the stores were actually driven at 0.11.0 (the recorded technique had gone stale)

**CurseForge replaced react-mde with TipTap/ProseMirror.** Every note about "the Markdown-mode
textarea" is obsolete: `document.querySelectorAll('textarea')` returns **nothing** on the
Description tab now. The editor is `div.tiptap.ProseMirror[contenteditable]`, one `<p>` per source
line, with a Markdown/visual toggle. What works:

1. `tools/ExtractStoreCopy.py --description --unwrapped -o <file>` — CF stores the body **unwrapped**,
   one long line per paragraph, and the kit is wrapped at ~100 columns. Pasting the wrapped form
   reflows all of it and buries the next release's real diff. The flag emits CF's shape, and it is
   proven safe: the wrapped and unwrapped bodies are **identical block-for-block** (26 blocks each)
   once whitespace is collapsed.
2. `Set-Clipboard` the text, then in the editor: **`ctrl+End`, `ctrl+shift+Home`, `ctrl+v`.** Never
   `ctrl+a` — it has typed a literal "a" when focus had not settled. Verify the selection length
   before pasting (it read 9,890 chars here) and the character count after.
3. **Save via the button's own `.click()` from JS**, then **reload and re-verify**. The save bar
   stays on screen after a successful save, so it is not a failure signal.
4. Marker-string checks beat eyeballing: assert every NEW string is present *and* every OLD string
   is gone, before and after. That is what caught the missing Forge paragraph.

**Hash-matching a live CF image against `promo/` does not work — CF re-encodes on upload.** The
banner came back 85,242 bytes against our 250,879, so the SHA-1s differ even when the picture is the
same. Identify a live image by **downloading it from `media.forgecdn.net` and looking at it**.

**MUI controls:** a `.MuiSelect-select` combobox ignores a JS `.click()` and needs a real
coordinate click to open; once the listbox is up, the option inside it takes `.click()` fine. Plain
MUI text inputs are React-controlled, so set them with the native value setter plus `input` and
`change` events:
`Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set.call(el, v)`.

**Modrinth needs no browser at all** — `PATCH /v2/project/{id}` for summary + body, and the gallery
API for images. **Read it back with Python, not PowerShell:** PS 5.1 `Invoke-RestMethod` decodes the
JSON as Latin-1, so every em-dash and emoji comes back mangled and a correct page looks broken. The
same trap bites `ExtractStoreCopy.py --summary` piped through a console, which is why it writes with
`-o` instead.

**Correction, 2026-12-05: Modrinth needed the browser after all.** `MODRINTH_TOKEN` now answers
`401 invalid_credentials` on *every* endpoint, `GET /v2/user` included - one day after that same
token uploaded five files and PATCHed the description. It is expired or rotated, not merely
unscoped. The API route above is still the right one, but only with a live PAT; the browser route
below needs none.

## Correcting a published changelog, 2026-12-05 (five files on each store)

Two numbers in the 0.11.0 changelog were wrong - `c:flour` readers given as 292 when it is **94**,
and the chocolate family's 61 recipes when it is **32** - and the body had already shipped to ten
live pages. The repair is worth recording, because **the selection technique recorded above is now
stale on both stores and fails silently, in two different ways**.

**Modrinth, by browser:** version page -> the **Edit** icon button -> **Edit details** -> a modal
holding a **CodeMirror 6** editor (`.cm-content[data-language="markdown"]`, raw markdown) ->
**Save changes**, which answers with a *Project version saved* toast.

**CurseForge, by browser:** `authors.curseforge.com/#/projects/1617573/files/<fileId>` -> the
Changelog box (TipTap/ProseMirror, format dropdown reading *Markdown*, holding the raw markdown as
literal text) -> **Submit**, which redirects to the files list on success.

**`ctrl+End` -> `ctrl+shift+Home` no longer selects the document, on EITHER store**, and it reports
no error when it fails:

- On Modrinth's CodeMirror it under-selected, and the paste left a **16,755-character hybrid** of
  old and new - 66 lines where there should be 42, the old `**61**` still in it and the corrected
  body welded on after.
- On CurseForge's ProseMirror it selected **nothing**, and the paste appended: **52 paragraphs**
  where there should be 26, both copies whole, `292` and `94` both present.

**`ctrl+a` is what works now**, and on both stores it scopes to the focused editor - proven rather
than assumed: `ctrl+a` then `ctrl+c` inside the Modrinth editor copied out exactly that editor's
own document and nothing of the page around it. This **reverses the "never `ctrl+a`" rule** written
at 0.11.0; that rule dates from when the Home/End selection still worked.

**CodeMirror 6 is virtualized, so reading it from the DOM lies.** Only the lines near the viewport
exist as elements: `.cm-content` reported an `innerText` of 1,281 characters for a 10,296-character
document, and even a scroll-and-collect sweep came back wrong (27 "unique" lines totalling more
text than the document holds). The honest read is to select the document and **copy it out**, then
diff locally - which is how the hybrid above was caught *before* it was saved. Height is not a
check either: the same editor measured 3,672px before and 6,001px after, purely from re-measuring.

**CurseForge's editors are not positionally stable.**
`document.querySelectorAll('.tiptap.ProseMirror')` puts the changelog at **index 1** on an
edit-form load and at **index 0** after a save-and-return, the other editor being empty. Indexing
by position read the empty one once and nearly reported a wiped changelog. Pick the editor by
content length.

**CurseForge re-serializes markdown through its rich editor**, so a CF changelog cannot be compared
byte-for-byte with the kit after one round trip: `*is*` comes back `_is_`, and `- item` comes back
`*   item`. Fourteen of twenty-six lines differ that way, +20 characters, and **the render is
unchanged** - an edited file and an untouched one both show 41 `<strong>` elements and no literal
asterisks. Compare the rendered page, not the source.

**What was verified, and the one thing that lagged.** Modrinth: all five versions read back
**byte-identical** to `tools/changelog-current.md` through the public API. CurseForge: all five
editors hashed to the same normalised SHA-1 (`0c841b9d...`, non-blank lines joined) *before*
Submit, and the public file pages were then read for the corrected numbers. Four were right within
a minute; the Forge 1.20.1 page kept serving `292` for a quarter of an hour, and `?cb=` does not
bust it. **`legacy.curseforge.com` has its own cache** and served the corrected text immediately,
which is how the save was proven real rather than hoped for. The one page that lagged was also the
only one loaded on `www` *before* its edit - warming a stale entry is self-inflicted, so read the
public page after the edit, not before.

### Second pass, same day: CurseForge had flipped the editor to WYSIWYG

A third false claim in the same changelog needed the same ten pages done again, and CurseForge
behaved differently the second time **because of the first**.

**Submitting through the rich editor changes the stored changelog type.** At 0.11.0 the file was
uploaded with `changelogType: markdown` and the editor opened on the raw markdown source with the
format dropdown reading *Markdown*. After one Submit from that editor, the same page reopens in
**WYSIWYG** with the content already rendered - 41 `<strong>`, no asterisks. Pasting markdown into
that mode would write literal `**` onto the public page. **Set the dropdown back to Markdown
first**, then paste; the editor returns to raw source and the save round-trips exactly as before.

**Three mechanical traps, all of which bit on the first file of the second pass:**

- **The format dropdown is a `.MuiSelect-select`** - a JS `.click()` does nothing, it needs a real
  coordinate click - and **its position moves from file to file** (measured at four different
  heights across the five). Read its bounding box and click that, never a remembered coordinate.
  The option inside the opened listbox takes `.click()` fine.
- **Clicking a remembered point put the cursor in the toolbar's Paragraph menu, not the editor**,
  and `ctrl+a` then selected *the entire page*. Nothing was pasted, which was luck rather than
  design. **Assert `document.activeElement.classList.contains('ProseMirror')` after the click and
  before any key** - as a throwing step, so the batch stops instead of typing into the wrong place.
- `scrollIntoView({block:'center'})` does **not** reliably centre the editor on this page; measure
  the rect *after* scrolling and derive the click point from it.

**The pre-Submit hash guard is what makes this safe to batch.** Normalise the editor's `innerText`
(drop blank lines, join with `
`), SHA-1 it in the page, and throw unless it equals the kit's -
then click Submit in the same batch. Every one of the five answered
`5970644c cb60e9a7 b7969d7e a8779edc abff3498` before being sent.

**Verify on `legacy.curseforge.com`, not `www`.** All five read back with the corrected sentence
and 41 `<strong>` apiece, no literal asterisks, while `www` was still serving stale copies.

## Publish-time hazard: the store-id env vars are GLOBAL

`MODRINTH_PROJECT_ID` / `CURSEFORGE_PROJECT_ID` are user-wide on this machine and
shared by every mod, so whichever project published most recently owns them. At
the 0.5.0 publish `CURSEFORGE_PROJECT_ID` had drifted to `1616194` — a different
project — and all four CurseForge uploads were aimed at the wrong mod. They failed
only because that project rejects the NeoForge loader id (error 1009); had it
accepted, Pantrywork's jars would have been published onto another mod's page.

`tools/publish.ps1` now bakes in Pantrywork's own ids (Modrinth `rNg1wypx`,
CurseForge `1617573`, both verified against the live pages) and warns when an env
var disagrees. Do not "fix" the env var for Pantrywork — that just breaks whichever
project set it. Pass `-CurseForgeProjectId` / `-ModrinthProjectId` for a one-off. The 2026-09-13 dry
run warned again: `CURSEFORGE_PROJECT_ID` was `1616194`, and the script used `1617573`. The 2026-10-06
0.8.0 dry run is recorded in the verification log above.
