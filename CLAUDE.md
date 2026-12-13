# Pantrywork

Cross-mod food interoperability layer for NeoForge 1.21.1. Mod id
`pantrywork`, package `com.pantrywork`. The payload is data (tag JSONs in
`src/main/resources/data`), not code — see `docs/TAXONOMY.md` for the
design (identity axis extends `c:foods/*`; role axis
`pantrywork:food_component/*`; dialect bridging via optional tag refs).

## Build / run

Requires JDK 21 — pinned machine-wide via `~/.gradle/gradle.properties`
(`org.gradle.java.home`), same as PhytoForge.

```
./gradlew build                       # NeoForge 1.21.1 jar in build/libs
./gradlew fabricJar                   # Fabric 1.21.x jar (data-only, no classes)
./gradlew fabricJar26                 # Fabric 26.x jar (same payload, 26.x version range)
./gradlew neoJar26                    # NeoForge 26.1-26.2 jar (data-only; template in src/neoforge26)
./gradlew clean build -Prelease fabricJar fabricJar26 neoJar26   # RELEASE: all four, then stage into dist/<version>/
./gradlew runServer                   # headless dev server + every compat mod in build.gradle's dependencies block (see below)
./gradlew runServer -PnoCompatMods    # boot-matrix run: no compat mods loaded
./gradlew runServer -PnoFarmAndCharm  # every compat mod EXCEPT Let's Do Farm & Charm (tagtest-nofandc.txt)
./gradlew runServer -PnoHybridDelights  # drop Hybrid Delights (+ HAPI, Kotlin for Forge) for boot stability
./gradlew runServer -PnoByg           # drop Oh The Biomes We've Gone + TerraBlender/CorgiLib/OhTheTrees
```

`-PnoHybridDelights` and `-PnoByg` are dev conveniences, not test modes: the full boot carries
both mod groups and is the one `tagtest-kaleido.txt` is scoped to. **GeckoLib sits in
`if (!noHybridDelights || !noByg)`** because it is a hard dep of BOTH — inside either block
alone, the other mod group would fail to load silently. `-PnoByg` has never actually been
booted; the full boot with BYG and its three libraries came up normally and moved no suite.

NeoForge 26.x metadata gotchas (learned live 2026-08-22): omit `modLoader`/`loaderVersion`
entirely for a no-code jar (lowcodefml still works but warns deprecated); ship BOTH
`logoFile` and `iconFile` (26.1 only knows the former, 26.2 deprecates it — coexistence is
the sanctioned span pattern and silences the warning since 26.2.0.62).

Fabric side: the jar is the same data wrapped in `fabric.mod.json`
(template in `src/fabric/templates`; dev content always excluded). Test
harness: `tools/fabric-server` (Fabric launcher + fabric-api + FD
Refabricated + Croptopia Fabric + EpheroLib, RCON preconfigured same
port/password) with suite `tools/tagtest-fabric.txt` — boot with
`java -Xmx2G -jar fabric-server-1.21.1.jar nogui` from that directory.

NeoForge pin is 21.1.247 (NOT PhytoForge's 21.1.72). Floors in the dev set:
Cultural Delights 0.18.x requires >= 21.1.247 (the reason for the 0.8.0 bump from
21.1.241), Rustic Delight and Hybrid Delights >= 21.1.219, FD 1.3.2 >= 21.1.219,
Croptopia >= 21.1.80. The SHIPPED range is unchanged (neo_version_range=[21.1.0,));
tools/neo-server-1211 deliberately stays on 21.1.241 so the release jar is still
proven on the older build players run.

Compat mods come from two places (see `dependencies` in build.gradle):
Modrinth maven (FD) and local jars in `tools/work/jars/` (CurseForge-only
mods; re-fetch instructions in `tools/work/jars/SOURCES.md`). The full dev set:
FD, Croptopia+EpheroLib, Pam's Food Core, Ocean's Delight, End's Delight,
Origins+Jupiter, Let's Do Vinery/Meadow/Farm & Charm+Architectury, Brewin' &
Chewin', Aquaculture 2, since 0.7.0 Create 6.0.10, Bountiful Fares
3.0.12+NexusLib, Fish of Thieves 21.1.2.1+Cloth Config and Refurbished
Furniture 1.0.22+Framework, and since 0.8.0 Kaleidoscope Cookery 1.6.0, Hearth
and Harvest 1.3.4, Cultural Delights 0.18.1 + Cook's Collection 0.6.1, Rustic
Delight 1.7.1, Hybrid Delights 1.3.1 (+ HAPI, Kotlin for Forge) and Oh The Biomes
We've Gone 2.6.2 (+ TerraBlender 4.1.0.8, CorgiLib 5.0.0.9, Oh The Trees You'll
Grow 5.3.4, GeckoLib 4.9.3), and since 0.9.0 the other three Pam's
HarvestCraft 2 modules: Crops 1.0.9, Trees 1.0.9 and Food Extended 1.0.0 (that IS the newest
1.21.1 NeoForge build of Food Extended - only two were ever published for this line, while
Crops and Trees are on 1.0.9). None declares a dependency on the others or on Food Core
despite the store page saying Food Extended requires Crops and Trees, none needs an extra
library, and each declares only neoforge [21.1.0,), so unlike Cultural Delights all three are
eligible for tools/neo-server-1211. Farm & Charm is listed on its own so
`-PnoFarmAndCharm` can drop it; the neoforge.mods.toml templates declare every
food mod as an optional AFTER dep: **24** ids in the 1.21.1 template since 0.9.0 (which added pamhc2crops, pamhc2trees and
pamhc2foodextended; 0.8.0 had added
kaleidoscope_cookery, hearthandharvest, culturaldelights, cookscollection,
rusticdelight, hybrid_delights and biomeswevegone), 12 in the 26.x one
(the 1.21.1 list minus create, bountifulfares, the THREE 0.9.0 Pam's ids and ALL SEVEN of the 0.8.0 ids — none of
those eight has a 26.x build. It still names Pam's, Farm & Charm, Meadow and the other
mods with no 26.x build, which is harmless for optional deps. Counted out of the staged
jars' neoforge.mods.toml each release; `FOOD_MOD_COUNT` in tools/GenPromo.java must
equal the 1.21.1 number, and the promo render throws if its roster disagrees).

## 0.9.0 - the rest of Pam's HarvestCraft (2026-11-03)

Added Pam's HarvestCraft 2 Crops, Trees and Food Extended from a player request. Shape of the
work, so nobody re-derives it: all three ship `c:` tags (424 / 139 / 393 item-tag files) and
**none files anything into `c:foods/*`** - the identical dialect shape to Food Core, so this
needed no new machinery. Pam's dialect is two-level (`c:<family>` is pure refs to
`c:<family>/<leaf>`, each leaf holds exactly ONE item), which is why so few items touch judged
tags: **53 floor rows and 9 item costs**, not the hundreds the item counts suggest.

Four things worth keeping:

- **The seed rule needed no change and proved itself.** Pam's Crops plants its FOOD items, so
  every one of its produce items is in `minecraft:villager_plantable_seeds` and `oatsitem` is
  also in `c:seeds/oat`; its real seeds are named `...seeditem`, matching neither the `_seed` nor
  the `_seeds` name rule. The third signal added at 0.8.0 dropped all 16 real seeds on its own
  and kept every produce item. Read the report's "dropped seeds:" lines on any future Pam's jar
  bump - a Pam's produce item that is NOT in one of its own mod's food tags would be eaten.
- **A plant analogue is never a floor, and on a tag where it is the ONLY member the mod declares
  `{"none"}`.** Food Extended lists silken tofu in `c:butter`/`c:cheese`, soy milk in `c:milk`,
  firm tofu in `c:groundmeats` and four tofu meats in `c:rawbeef`/`c:rawpork`/`c:rawmutton`/
  `c:rawfish`. All cost 0, so naming one as the floor would set a 0 floor that rescues every item
  for free - the degenerate-floor hole `Test-FloorDefiners` exists to catch. Nine tags take
  `{"none"}`, the same shape as Farmer's Delight on `c:foods/milk`.
- **A mod that lists only items it does not own states no floor.** On twelve more tags Food
  Extended re-declares the tag with exactly one member that is a `pamhc2foodcore` item. Counting
  it made Food Extended a redundant rescuer (it can never open a gate Food Core does not), and on
  `c:flour` that fifth rescuer grew the overlay directory to 238 chars - 22 under MAX_PATH - and
  broke `-SelfTest` outright. Both judgments are written up in `tools/cost-floors.json`.
- **MAX_PATH is close, and the gate key is what eats it.** The overlay DIRECTORIES are already
  numbered (`pantrywork_gate_<n>`) for this reason, but the tag id inside still spells out every
  rescuer, and a datapack tag id IS its file path. Longest generated path is now **216 chars**
  (44 of headroom). `-SelfTest` generates into `%TEMP%` under a deliberately SHORT directory name
  (`pw-st-<8 hex>`) - it used to use a 32-char GUID and died with DirectoryNotFound the moment
  that gate gained a fifth mod. If a gate ever legitimately needs 5+ rescuers, the fix is to
  shorten the gate key scheme, which changes tag ids pack makers can reference - a design call,
  not a mechanical one.

**A TAG DEFAULT CAN RESCUE AN UNCOSTED ITEM, AND ONE DID (found 2026-11-04, writing up
TAXONOMY).** `pamhc2foodextended:rawtofishitem` is the sixth analogue and the same recipe as the
four meat ones (mixing bowl + firm tofu + soy sauce + kelp -> 2, no fish at any step). The Food
Extended plant-analogue judgment in cost-floors.json already NAMED tofish among the 0-cost
analogues whose routes "resolve to EXCLUDE, which is the intended outcome" - but **the item row was
never written**. The fish tags carry `default: 1` (FC2-4), so tofish inherited the price of a whole
cod, PASSed every fish floor, and shipped into c:rawfish, c:fishes, c:raw_fishes and - through the
hand file's live `#c:rawfish` ref - canonical c:foods/raw_fish. A free plant item satisfying every
fish recipe in three dialects, in the first 0.9.0 build.
- **This is the one place in the cost model where a missing row fails OPEN.** An uncosted item in a
  tag with no default STOPS the generator; an uncosted item in a tag WITH a default passes in
  silence. A default is right for raw gathered produce and wrong for a processed item. When adding
  any analogue or processed food, write the row even if a default would cover it.
- **A judgment naming an item is not a row costing it.** The prose and the data disagreed for a
  whole release cycle and nothing compared them. Neither audit caught this: check 7 re-derives the
  verdict from the same data, so it agreed.
- Nothing in any suite mentions tofish - `tagtest-pams.txt` phase D covers the meat and dairy
  analogues and missed the fish one. If that suite is ever extended, start there.
- Fix: one 0-fish item row, and the 0.8.0 `raw_fishes` forward-sanitized entry widened from
  `@('raw_fishes')` to `@('raw_fishes','rawfish','fishes')` with the hand file's two live refs
  removed. That retired the 0.8.0 invariant whose own comment said "re-check this line if a future
  jar moves a cheap cut into c:rawfish/c:fishes" - Food Extended was that jar. The container keeps
  the name `bridged/raw_fishes` deliberately: EIGHT suites assert that tag id.
- Membership effect, resolved item by item over every scanned jar plus the platform: tofish leaves
  c:foods/raw_fish (56 members -> 55), c:fishes and c:raw_fishes, and we no longer add it to
  c:rawfish where Food Extended's own file keeps it. **Nothing else anywhere changed.** All 27
  Aquaculture fish, Fish of Thieves' ten and minecraft:pufferfish are listed DIRECTLY by their own
  mods (read out of neoforge-21.1.247-universal.jar for pufferfish), so the live refs were never
  what delivered them.

Canonical `c:foods/raw_beef`, `raw_pork` and `raw_mutton` now route through
`pantrywork:bridged/foods_raw_*` enumerations instead of live `#c:rawbeef` / `#c:raw_beef` refs
(raw chicken already did since 0.8.0) - a live ref handed Food Extended's tofu a free pass into
the canonical tags, which AuditRoles check 7 caught as six EXCLUDE failures. Tradeoff taken
knowingly: an UNSCANNED mod's raw beef in those dialects no longer reaches the canonical tag by
itself. The `raw_fishes` entry deliberately does the opposite and says why.

**Food Extended is on the roster for the opposite reason to every other mod.** Pantrywork
bridges none of its own items - 725 of its 871 items are in no `c:` tag at all and the rest are
analogues the floor excludes. It earns its place as a CONSUMER: 887 recipes, 3472 tag reads
against only 178 exact-item reads, and **743 of those reads land in 31 tags Pantrywork writes**
(c:dough 105, c:crops/onion 74, c:toast 64, c:cheese 61, c:cookingoil 51, c:butter 50,
c:rawpork 46, c:flour 31, c:salt 31 ...). Keep that straight in store copy: its value is inbound.

**STATUS: built, statically verified and FULLY BOOT-TESTED 2026-11-03.** Static first:
generator exit 0 (111 tag files, 16 gated in 14 overlays, 42 GATE / 87 EXCLUDE / 12 rescued
PASS), re-run byte-stable, `-SelfTest` PASSED, AuditRoles full and `-Minimal` both exit 0 with
every counter 0. Promo re-rendered at 24 mods (8/8/8) and read. Four jars at 0.9.0, **151
payload files** each (134 data + pack.mcmeta + 16 overlay), 0 missing / 0 extra / 0 differing
across the four and against src apart from the two dev-only files `-Prelease` strips; 24
optional AFTER deps, authors SapperSquad.

**REBUILT 2026-11-04 for the tofish fix (below). The CURRENT jars are:**
`pantrywork-0.9.0.jar` **26302D0887306C04FDBB6869FCA0F803AE9F8360**, -fabric
**31DCC8922B39721C3D1D5A115992D700C9A9D5E9**, -fabric-mc26
**843A48F62C0421F9695B66FD4DD20E6537E6EAEC**, -neoforge-mc26
**6056F2EA136B01199A183A4D01A4AF3526EEF10E**. Staged in dist/0.9.0 and in all eight harness mods
folders; the superseded first-cut jars (D03A9021 / 46626DF6 / 4FA521B0 / C34D0B34, which is what
the 27-boot matrix below ran on) are in scratch, not deleted.

**0.9.0 BOOT MATRIX 2026-11-03 - 4 dev boots + 23 release boots, EVERY suite at its documented
count, zero regressions.** Fresh world + deleted latest.log/debug.log before every boot, stopped
via RCON, java confirmed exited and 25575 free between boots, every suite classified with
tools\CountSuite.ps1.
DEV, 4 boots: full `runServer` (**9742 recipes** - Pam's three modules add ~1141) tagtest 14/0,
multi 14/0, reverse 18/0, crafttest-reverse 4/0, crafttest 4/0, addons 8/0, origins 11/0, letsdo
50/0, brewaqua 24/0, seedfix 10/0, collisions 17/0, milkshim 15/0, feedback 204/0, kaleido 212/0
+ 5 expected, nofandc 18/3 (the three documented open-gate `unless #c:doughs` lines) and the NEW
**tagtest-pams 119/0 + 0 expected**; `-PnoFarmAndCharm` (9572) nofandc 21/0 + feedback 204/0;
`-PnoCompatMods` (1291) tagtest-nofd 5/0; `runGameTestServer` "All 7 required tests passed".
RELEASE, 23 boots: neo-server-1211 (21.1.241, D03A9021) solo tagtest-neo26 5/0 + tagtest-nofd
4/1 (the cake line, by design - the dev recipe is stripped); S1-S4 each tagtest-gates **19/0 + 7
expected** plus s1 7/0+4, s2 15/0+4, s3 18/0+1, s4 9/0+1; S5 6/0+5; S6 30/0+5; S7 16/0+4; S8
19/0+3; S9 20/0+3; S10 7/0+3; S11 17/0+3; S12 27/0+3. neo-server-2612 (26.1.2.94, C34D0B34):
neo26-compat 7/0, neo26-gates 7/0 + 12 expected, solo neo26 5/0. neo-server-262 (26.2.0.64,
C34D0B34): compat262 5/0, neo26-feedback 37/0, neo26-gates 7/0 + 12 expected, solo neo26 5/0.
Fabric (Loader 0.19.3): fabric-server 1.21.1, -12110, -2612 and -262 each tagtest-fabric 7/0 +
**fabric-gates 22/0 + 10 expected** (46626DF6 on the 1.21.x harnesses, 4FA521B0 on the 26.x
ones); -12111 tagtest-fabric-fd 9/0. No-Fabric-API boot (fabric-server with its other mods moved
aside, the dist -fabric jar alone): exit 1, "Mod resolution failed", "Incompatible mods found!",
`HARD_DEP pantrywork 0.9.0 {depends fabric-api @ [*]}`, no world directory created; the harness
was restored and re-verified at 5 jars afterwards.
Log scan, all 27 boots: ZERO lines matching pack.mcmeta, overlay, pantrywork_gate,
pantrywork:gated, "Failed to load", "Missing data pack", "Tried to load invalid" or "Couldn't
load tag" - EXCEPT exactly the two documented KC-without-Quark TagLoader lines on the three
Kaleidoscope scenarios (S7, S9, S10) and on the two dev boots that carry it. The only recipe
parse error anywhere is the documented `brewinandchewin:pizza_from_dough` baseline.

**FULL 27-BOOT MATRIX RE-RUN ON THE REBUILD 2026-11-04 - every suite at its documented count,
zero regressions. THIS is the matrix the released bytes carry; the 2026-11-03 block above ran on
the superseded first cut and is kept only as the record of what those bytes measured.**
Payload delta between the two builds, measured entry by entry across all 151 files: **5 entries
lost, 0 gained, in 4 files** - `pamhc2foodextended:rawtofishitem` out of c/tags/item/rawfish.json,
fishes.json and raw_fishes.json, and the two live refs out of c/tags/item/foods/raw_fish.json. All
four jars still 151 payload files and still byte-identical to each other. Static gates re-run:
generator exit 0 (111 tag files, 16 gated in 14 overlays, 42 GATE / **91** EXCLUDE / 12 rescued
PASS - four more EXCLUDEs, all tofish), `-SelfTest` PASSED, AuditRoles full (**891 routes**, 45
gates proven conditional) and `-Minimal` both exit 0 with every counter 0.
Boots re-run on 26302D08 / 31DCC892: full dev `runServer` **9742 recipes** and all 16 suites at
their documented counts (tagtest 14/0, multi 14/0, reverse 18/0, crafttest-reverse 4/0, crafttest
4/0, addons 8/0, origins 11/0, letsdo 50/0, brewaqua 24/0, seedfix 10/0, collisions 17/0, milkshim
15/0, feedback 204/0, kaleido 212/0+5, nofandc 18/3 by design, pams 119/0); neo-server-1211 solo
(5/0 + 4/1 cake by design), S1 (gates 19/0+7, s1 7/0+4) and **S9 (20/0+3, the fish cut gates at
item level)**; fabric-server (tagtest-fabric 7/0, fabric-gates 22/0+10). Log scans clean except the
documented KC-without-Quark pair.

THEN THE WHOLE MATRIX WAS RE-RUN on the rebuilt jars, so no result in the release record rests on
superseded bytes any more. Fresh world + deleted latest.log/debug.log before every boot, stopped via
RCON, java confirmed exited and 25575 free between boots, every suite classified with
tools\CountSuite.ps1, and each harness's Pantrywork SHA-1 printed at boot.
DEV, 4 boots: full `runServer` **9742 recipes** with all 16 suites (tagtest 14/0, multi 14/0,
reverse 18/0, crafttest-reverse 4/0, crafttest 4/0, addons 8/0, origins 11/0, letsdo 50/0, brewaqua
24/0, seedfix 10/0, collisions 17/0, milkshim 15/0, feedback 204/0, kaleido 212/0+5, nofandc 18/3 by
design, pams 119/0); `-PnoFarmAndCharm` 9572 (nofandc 21/0, feedback 204/0); `-PnoCompatMods` 1291
(tagtest-nofd 5/0); `runGameTestServer` 9743, "All 7 required tests passed".
RELEASE, 23 boots, all on 26302D08 / 31DCC892 / 843A48F6 / 6056F2EA. neo-server-1211 (21.1.241):
solo tagtest-neo26 5/0 + tagtest-nofd 4/1 (the cake line, by design); S1-S4 each tagtest-gates
19/0+7 plus s1 7/0+4, s2 15/0+4, s3 18/0+1, s4 9/0+1; S5 6/0+5; S6 30/0+5; S7 16/0+4; S8 19/0+3;
S9 20/0+3; S10 7/0+3; S11 17/0+3; S12 27/0+3. neo-server-2612 (26.1.2.94): neo26-compat 7/0,
neo26-gates 7/0+12; solo neo26 5/0. neo-server-262 (26.2.0.64): compat262 5/0, neo26-feedback 37/0,
neo26-gates 7/0+12; solo neo26 5/0. Fabric: fabric-server, -12110, -2612 and -262 each
tagtest-fabric 7/0 + fabric-gates 22/0+10; -12111 tagtest-fabric-fd 9/0. No-Fabric-API boot: exit 1,
"Mod resolution failed", "Incompatible mods found!",
`HARD_DEP pantrywork 0.9.0 {depends fabric-api @ [*]}`, no world directory created.
The two 26.x solo boots and the no-API boot move the other mods aside and restore them; all three
printed the mod set as byte-identical afterwards (4, 7 and 5 jars).
Log scan, all 27: ZERO lines matching pack.mcmeta, overlay, pantrywork_gate, pantrywork:gated,
"Failed to load", "Missing data pack", "Tried to load invalid" or "Couldn't load tag" - EXCEPT
exactly the two documented KC-without-Quark TagLoader lines on the three Kaleidoscope scenarios
(S7, S9, S10) and on the three dev boots that carry it.

**TWO NEW UPSTREAM BASELINES, both Pam's and neither ours:**
- **Pam's Crops ships an unreadable `minecraft:rabbit_food`.** The dev log carries
  `Couldn't read tag list minecraft:rabbit_food ... in data pack mod/pamhc2crops`, and the
  GameTest log spells out why: its
  `data/minecraft/tags/item/rabbit_food.json` contains four invalid resource locations -
  `"pamhc2crops: blackberryitem"` (a space after the colon) and `minecraft:MELON`,
  `minecraft:SWEET_BERRIES`, `minecraft:GLOW_BERRIES` (uppercase, apparently pasted from Java
  enum constants). One bad id voids the whole list, so Pam's ENTIRE rabbit_food contribution is
  dropped. A scan of every jar in tools/work/jars found invalid ids in that one file and nowhere
  else. Pantrywork does not write rabbit_food and cannot fix it; treat the line as baseline on any
  boot carrying Pam's Crops.
- **Three malformed recipe files in Food Extended 1.0.0 that log NOTHING.**
  `cookedtofabbititem_campfire/forge/smoker.json` each close the JSON object one brace early, so
  `"experience"` and `"cookingtime"` are trailing garbage. Minecraft's GSON is lenient and stops at
  the first complete object, so the three recipes LOAD with default experience and cooking time
  and no log line at all - the earlier prediction that these would throw RecipeManager parse
  errors was WRONG, and the boots proved it. Nothing to chase in the logs; noted so nobody
  re-derives it from the jar.

## Tag audit (release gate)

```
powershell -File tools\AuditRoles.ps1            # with every compat jar loaded
powershell -File tools\AuditRoles.ps1 -Minimal   # Pantrywork ALONE, no Fabric API
```

Resolves every tag this mod asserts, transitively, and exits nonzero on either
failure class it guards:

1. **Seeds in food tags.** Croptopia files planting seeds *inside* its produce
   tags, so a plain tag reference drags them into our canonical/role tags. Run
   this after any generator or compat-jar change.
2. **Required-but-undefined tag references.** A required ref to a tag nobody
   defines is a hard datapack load failure. `-Minimal` is the case the rest of
   the harness never covered: the mod installed alone, where convention tags
   (`c:foods/berry`, `c:buckets/milk`) simply do not exist.

Seed classification deliberately combines three signals (the third added at
0.8.0) — a name rule alone condemns `croptopia:roasted_pumpkin_seeds` (real
food), and `c:seeds` membership alone condemns `farm_and_charm:onion`
(plantable food). (1) A trailing `_seed`/`_sapling` is decisive on its own.
(2) A trailing `_seeds` counts when the ecosystem also files the item under
`c:seeds`. (3) An item that its **OWN** mod files in a planting tag (`c:seeds`,
a `c:seeds/<crop>` leaf, `minecraft:villager_plantable_seeds`) and in none of
its own mod's food tags is a planting seed — the authority is the mod that owns
the item, so a third mod listing someone else's item can neither condemn nor
rescue it. Two `c:` tags are deliberately NOT food evidence, and without both
exclusions rule 3 does not fire: bare `c:crops`, a mixed plantable-crop bag
(Bountiful Fares files six of its own seeds there, beside its maize), and
`c:animal_foods`, which is feed (Hearth and Harvest's is corn, corn kernels and
universal feed). Rule 3 is what caught `culturaldelights:corn_kernels` and
`hearthandharvest:corn_kernels` before 0.8.0 shipped — both were reaching seven
corn/grain tags, `c:foods/vegetable`, canonical `c:foods` and the garnish role,
and the cost floor would NOT have caught CD's, which passes at exactly x1.50.
Both kernels REMAIN in Croptopia's own `c:corn`/`c:grain` (its tag references
`#c:seeds/corn` and a datapack cannot subtract a member): reported as
`upstream`, no Pantrywork path reaches it. The helpers are in
`tools/CostFloor.ps1` (`Test-IsPlantingTag`, `Test-IsFoodEvidenceTag`,
`Add-OwnFiledEntries`); keep `Test-IsSeed` byte-identical in this script and in
`GenerateBridges.ps1`, and read the generator's per-category "dropped seeds:"
line after every run — it is what nobody was reading when two seeds got in.

Tags we merely inject into (another mod's dialect tag) are reported as
`upstream` and never fail the build — a datapack cannot subtract members, and
re-classifying another mod's own choices is against the project's own rules.

Since 0.7.0 it also fails on provenance-based classes (every entry is
tagged with the jar it came from, or `pantrywork`; a member "comes from us" when
any path to it passes through a Pantrywork entry):

3. **c:foods/milk shim widening by Pantrywork.** The shim holds `minecraft:milk_bucket` only
   (review CF-1 removed FD's 1/4 bottle). An item the item's OWN mod lists
   directly in its c:foods/milk (Bountiful Fares' coconut_milk_bottle) is reported
   as `UPSTREAM WIDENING`; any other widening fails.
4. **Non-food items routed by us.** Melon/pumpkin blocks, BF's coconut (a sapling
   item), create:honeyed_apple and fishofthieves:mango_pit in ANY tag we assert;
   Refurbished toast/bread_slice/jams only in c:toast, c:toasts, c:jams,
   c:jellies/* (Refurbished's own c:foods/bread holds the slice - its call).
   mango_pit has no current tag path: it is a future-upstream guard, proven live
   only by `GenerateBridges.ps1 -SelfTest`.
5. **Dilution.** An independent, hand-kept table of (tag, item) pairs below a cost
   floor: `never` pairs fail on any Pantrywork path, `gated` pairs fail on a path not
   conditional on a listed mod. It does NOT read cost-floors.json, so an edit there that
   "fixes" a number to hide a dilution still fails here.
6. **Third-mod dependence.** Re-resolves c:fruits without Croptopia and c:dough /
   c:flour without Farm & Charm (and without the overlays only that mod satisfies);
   farm_and_charm:strawberry, croptopia:dough and create:wheat_flour must still be members.
7. **Cost floor.** Re-derives the verdict (tools/CostFloor.ps1 + tools/cost-floors.json)
   for every item on every resolved Pantrywork path into a judged tag, hand-authored refs
   and upstream chains included. EXCLUDE fails; GATE fails unless every path is conditional
   on a rescuing mod (an upstream entry of that mod on the path, or an overlay whose mods
   are all rescuers). Also fails on: an item with no cost, a scanned jar defining a judged
   tag with no declared floor, a DECLARED floor whose mod defines the tag in no scanned jar on
   any line (tools/work/jars, jars-26x, jars-12110; `Test-FloorDefiners` - a fictional floor
   self-rescues its own items for free, which is how FD's bottle stayed in c:foods/milk), a
   Pantrywork entry in a tag cost-floors.json does not know, and pack.mcmeta overlays whose
   `neoforge:overlays` and `fabric:overlays` do not name the same rescuers plus each loader's
   `modAliases` (with `fabric:any_mods_loaded` whenever the Fabric list has more than one id),
   or do not match the directories on disk.

Gated entries: checks 1-6 see a pantrywork_gate_* overlay only when one of its mods is a
scanned jar (never in -Minimal); check 7 walks every overlay.

Check 2 also fails on a bare (REQUIRED) item id from an optional mod in our data.
2, 5 and 6 were mutation-proven on 2026-09-13 (sandbox copies). The cost-floor pass
mutation-proved 5 and 7 in place on 2026-09-13 (each restored by regenerating, generated
tree hash-identical afterwards): Pam's toast re-added to c:toasts, FD's milk bottle
ungated in c:milk, the c:milk overlay gated on the wrong mod, NeoForge/Fabric overlay
declarations disagreeing, a hand ref c:foods/dough -> #c:doughs, cost-floors.json edited
so the toast passes (generator emits it; check 5 catches it), and Meadow's floor deleted
from c:milk (check 7 and the generator both stop).

`powershell -File tools\GenerateBridges.ps1 -ExtraJarDirs tools\work\jars-26x -SelfTest`
plants mango_pit, a c:seeds `_seeds` item, a `_sapling` name and an unvetted
namespace into the fruit tags, plus a 1/100-bucket milk (must be EXCLUDEd) and a
1/4-bucket milk (must be GATEd on Pam's in c:milk), generates into %TEMP% (src/generated
untouched) and exits nonzero if any plant leaks or never reaches a union, an exclusion or
gate is wrong in the written base/overlay files, or pack.mcmeta does not declare exactly
the overlay directories on disk for both loaders. Run it with the audit.

## Cost floors and gates (2026-09-13)

- Data: `tools/cost-floors.json` (every item cost with its recipe, every tag's floor per
  defining mod, conventions, judgment calls). Rule: `tools/CostFloor.ps1`, dot-sourced by
  the generator and the audit. TAXONOMY.md "What a bridge may add" rule 3 explains it.
- Adding a compat jar or a new emit target: rerun the generator. It STOPS (writes nothing)
  on an item with no cost, a target with no cost-floors.json entry, or a jar that defines a
  judged tag without a declared floor. Add the numbers from the jar's recipes; never guess.
- GATEd items ship in `src/generated/resources/pantrywork_gate_<n>/` overlays (numbered; the
  tag ids inside are `pantrywork:gated/<mods joined by _or_>/c/<tag>`, and naming the
  directories after every mod id pushed paths past Windows' 260-char MAX_PATH) declared in
  the generated `src/generated/resources/pack.mcmeta`. Conditions inside tag JSON are
  ignored by every loader (read in the NeoForge and Fabric sources, then booted on six
  loaders): never use them. The "pack" section in pack.mcmeta is mandatory (Fabric drops a
  mod pack whose metadata lacks it), and the vanilla `overlays` key is unconditional.
- build.gradle must ship `pack.mcmeta` and `pantrywork_gate_*/**` in all four jars
  (processResources does it for the NeoForge 1.21.1 jar; fabricPayload and neoJar26 include
  them explicitly). A jar without them silently loses every gated entry.
- Fabric: mod data (overlays included) is loaded by Fabric API's resource loader, so both Fabric
  jars declare `"fabric-api": "*"` (FC1; src/fabric/templates/fabric.mod.json) and publish.ps1 sends
  it as a required dependency. Without Fabric API, Fabric Loader refuses to start and names the
  missing dependency (booted 2026-09-13 on the staged -fabric jar B884D869, exit 1, no world). An
  earlier build WITHOUT that declaration started with Pantrywork listed but inert.
- Mod-id aliases: `modAliases` in cost-floors.json maps a build published under another id to
  its canonical mod (`croptopia-refabricated` -> croptopia, Fabric 1.21.10). Definers, floors and
  gates use the canonical id; each loader's overlay condition also names that loader's aliases
  (Fabric croptopia gate = `any_mods_loaded [croptopia, croptopia-refabricated]`). The generator
  ALWAYS scans `tools/work/jars-12110` (Croptopia Refabricated, FD Refabricated 3.4.2/3.6.13) on
  top of `-ExtraJarDirs`, so an unaliased variant id stops it as an undeclared defining mod.
- Review fixes 2026-09-13 (after the cost-floor pass): c:foods/milk shim = bucket only (CF-1);
  Croptopia Refabricated alias (CF-2); croptopia:ground_pork costs 0 meat (tofu route) and left
  Pam's c:groundmeats/groundpork (CF-3); melon juice re-costed in whole fruit (CF-4; its "Croptopia's
  is back in Pam's c:juices/melonjuice" was REVERSED by the final check FC1-1: the glass bottle is the
  juice's craftRemainder, so it costs 0 and Croptopia's juice is x2.00 below Pam's). FC2-4 (SapperSquad:
  raw gathered produce = 1 base unit): the melon slice is the melon block's drop, so it costs 1 produce and is
  back in c:fruits; Pam's melon juice = 2 slices, Croptopia's = 1, still x2.00 EXCLUDE (at this unit the
  bottle no longer decides it). Mutation-proven in place (each restored, protected tree
  hash identical): a fictional c:toasts floor (generator STOPS, audit fails), the alias data
  renamed (generator STOPS on 35 undeclared croptopia-refabricated definers, audit overlay fail),
  the Fabric gate without the alias and with all_mods_loaded (audit overlay fails), FD's bottle
  back in the shim (checks 3, 5, 7), croptopia:ground_pork back in Pam's ground pork (checks 5, 7).

## One-command verification (GameTest)

```
./gradlew runGameTestServer   # 7 gametests, exits nonzero on failure
```

No gametest skips checks: every compat mod is on the dev classpath unconditionally,
so a missing jar fails through `modItem()`.

`src/main/java/com/pantrywork/gametest/PantryworkGameTests.java` — role tags,
cross-mod identity, reverse bridges, and both foreign-ingredient recipe
resolutions via RecipeManager. Uses the `pantrywork:empty` template
(regenerate with `javac tools/MakeEmptyStructure.java -d tools/work &&
java -cp tools/work MakeEmptyStructure`). Gametest classes, the template,
and test recipes are all stripped from `-Prelease` builds (verified).

## Live testing (RCON harness)

The dev server runs with RCON on port 25575, password `pantrywork`
(`run/server.properties`; `run/eula.txt` pre-accepted). Wait for
`RCON running` in `run/logs/latest.log` — and **delete latest.log before
boot-detection loops**, stale logs from the previous run false-positive.

```
tools\rcon.ps1 -Command "say hi"           # one-off command
tools\rcon.ps1 -File tools\tagtest.txt > t.out     # scripted suite
powershell -File tools\CountSuite.ps1 -Suite tools\tagtest.txt -Output t.out   # classify it
```

`tools\CountSuite.ps1` pairs every answer with its suite line: "Test passed" = passed; an answer
matching an `# expect: <text>` comment directly above the command = expected; ANYTHING else
("Test failed", an unannotated "Unknown item tag", "No entity was found", a syntax error, a
missing answer) = failed, and an annotated line that answers "Test passed" also fails. Exit 1 on
any failure, on a suite/output mismatch, or on 0 classified lines (a 0/0 suite DID NOT RUN).
Closed-gate probes are written `execute if items ... #pantrywork:gated/...` with stone in the
slot plus `# expect: Unknown item tag`, so a LEAKED overlay answers "Test failed" (review TV-3).

Test suites (all re-verified green for 0.8.0 on the dev server 2026-10-06; three moved with the
0.8.0 payload and the numbers below are the NEW expected counts: **tagtest-letsdo 49 -> 50**
(FD's cod_slice is IN c:raw_fishes with Kaleidoscope Cookery loaded, plus a line on the overlay's
own tag; Ocean's Delight's 1/6 fugu slice stays out), **tagtest-feedback 203 -> 204** (FD's
cabbage leaf is back IN c:foods/vegetable with Cultural Delights and Rustic Delight loaded, plus
a line on that overlay's tag), and the NEW **tagtest-kaleido 212/0/5** (101/0/5 before the
blocker fix added 54 corn-kernel and glazed-berry assertions, 155/0/5 before the blueberry
wave added 57 more). Earlier boot-matrix blocks
below quote the 0.7.0 counts, which is correct as a record of what was measured then;
**every crafter check needs two `time query gametime` lines after the redstone
pulse** — with Create/BF/FoT/Refurbished loaded the crafter tick lands after the
next RCON command, so unpadded checks failed while the follow-up kill still
reported the result; tagtest-multi/-reverse, crafttest and tagtest-nofd were padded):
- `tools/tagtest.txt` — FD + vanilla tag membership (chest + `execute if items`)
- `tools/tagtest-nofd.txt` — vanilla-only run for `-PnoCompatMods` boots
- `tools/tagtest-multi.txt` — dialect bridges with Croptopia + Pam's, tri-mod craft
- `tools/tagtest-reverse.txt` / `tools/crafttest-reverse.txt` — reverse
  bridges: foreign items in dialect tags + real Croptopia/Pam's recipes
  crafted with foreign ingredients (the crafttest variant pads with dummy
  commands so contents checks land after the crafter tick)
- `tools/tagtest-feedback.txt` — 0.7.0 player-feedback bridges (Create, Bountiful
  Fares, Fish of Thieves, Refurbished Furniture, cooked eggs), the melon/pumpkin
  block fix, every cost-floor EXCLUDE that needs no Farm & Charm id (milk, cheese/
  butter, cuts and fillets, Pam's toast/oil/pasta, Croptopia's apple and melon juice (FC1-1), Croptopia's
  ground pork out of Pam's ground pork, the cabbage leaf, Ocean's Delight slices in c:foods/raw_fish;
  the melon slice is IN c:fruits since FC2-4: raw gathered produce = 1 unit), the
  GATEs whose gate mods are on both dev boots (FD milk in c:milk/c:milks, Pam's cheese; its Pam's
  salt line is reachability only, see the gates suites), and three crafts. Runs on BOTH the full
  and -PnoFarmAndCharm boots, so it holds no
  farm_and_charm id and no F&C-gated assertion (create:dough in c:doughs moved to letsdo)
- `tools/tagtest-letsdo.txt` — also holds the Farm & Charm cost floors (F&C cuts in
  Pam's tags, FD cuts against F&C's own floors, roasted_chicken out of Pam's
  c:cookedchicken AND FD's c:foods/cooked_chicken, F&C dough/pasta/farmer's bread out of
  FD's canonical tags, bacon_with_eggs out of c:cookedpork, cooked buffalo meat out of
  c:foods/cooked_meat), F&C corn in c:foods/corn and create:dough in c:doughs (gate open);
  full boot only
- `tools/tagtest-kaleido.txt` — **NEW at 0.8.0**, the five Farmer's Delight addons from the
  player report (Kaleidoscope Cookery, Hearth and Harvest, Cultural Delights + its hard dep
  Cook's Collection, Rustic Delight, Hybrid Delights). **FULL dev boot only** (`runServer` with
  every compat jar, Farm & Charm and Hybrid Delights included): several assertions sit behind a
  gate that is open only because its mod is on that boot, so the file is meaningless on
  `-PnoFarmAndCharm`, `-PnoHybridDelights`, `-PnoByg` or `-PnoCompatMods`. 212 passed / 0 failed / 5
  expected (132 `if`, 85 `unless`; the 5 expected are closed-gate identity probes naming tag ids
  that do not exist on that boot). Covers both hand-authored foreign-namespace oil tags, the KC
  fried egg into c:foods/cooked_egg, HD salt into c:salt/c:salts/c:dusts/salt, the oils into
  c:cookingoil and c:olive_oils, the butters, cabbage/leafy_green/onion/tomato, and RD's whole
  bell peppers in with its slices out. The blocker fix added 54 assertions (101 -> 155): both
  corn kernels OUT of the whole corn/grain family, c:foods/vegetable, canonical c:foods and the
  garnish role but IN c:seeds/c:seeds/corn and (upstream, unavoidable) c:corn/c:grain; the five
  real corn items still IN, so the `unless` block cannot pass on an empty family; and
  create:chocolate_glazed_berries OUT of c:fruits and pantrywork:bridged/fruit while openly
  asserted IN Create's own c:foods/berry and the garnish role. The BLUEBERRY wave added 57
  more (155 -> 212): Oh The Biomes We've Gone's blueberries into c:fruits/blueberry,
  c:blueberries and c:fruits with its three other fruits, the Croptopia/H&H pair that already
  worked asserted as already working, soul_fruit OUT of c:fruits and bridged/fruit while openly
  asserted IN BYG's own c:foods/fruit, and the singular c:blueberry / c:seeds/blueberry seed-tag
  negatives. Every `biomeswevegone:` line needs the BYG jar, which is the second reason the file
  is full-boot-only
- `tools/tagtest-pams.txt` — **NEW at 0.9.0**, the other three Pam's HarvestCraft 2 modules
  (Crops, Trees, Food Extended). **FULL dev boot only**: every `pamhc2crops:`/`pamhc2trees:`/
  `pamhc2foodextended:` id needs its jar, and the two crafts need Croptopia, Cultural Delights,
  Meadow and Pam's Food Core on the same boot. **119 passed / 0 failed / 0 expected** (117
  membership assertions + 2 crafts). Phases: A Crops produce into the canonical and dialect
  tags; B Trees fruit and nuts; C the seed rule (`...seeditem` out of every tag Pantrywork
  controls, while openly asserting it IS still in c:seeds and — upstream, via Croptopia's own
  `#c:seeds/<crop>` refs — in c:vegetables / c:grain / c:rice, which a datapack cannot undo);
  D the cost floor (the tofu/soy analogues stay in Pam's OWN c:rawbeef / c:butter / c:milk and
  never reach the canonical tags); E Food Extended's own pressed oils, which DO pass the floor.
  Phase F is the point of the release: two of Food Extended's own shapeless recipes built
  entirely from other mods' food — fried onions from **Croptopia's onion + Cultural Delights'
  butter**, and cheese on toast from **Croptopia's toast + Meadow's cheese slice**. Every
  membership claim was checked statically against the jars + src/main + src/generated before
  the first boot, so a live failure means the pack did not load what the files say
- `tools/tagtest-nofandc.txt` — Farm & Charm independence; only meaningful on a
  `runServer -PnoFarmAndCharm` boot (21/0 there), incl. Pam's bread from croptopia:dough
  without F&C and the Farm & Charm GATE closed live: Create, FD and Pam's dough OUT of
  c:doughs, still in c:dough. NOT vacuous on a full boot any more: there F&C opens that
  gate, so exactly the three `unless #c:doughs` lines fail (18/3, measured 2026-09-13) -
  the gate proven open and closed by the same three lines; any other failure is a bug
- `tools/tagtest-gates.txt` + `tagtest-gates-s1..s12.txt` — cost-floor gates on the
  NeoForge 1.21.1 RELEASE jar, one boot per scenario on tools/neo-server-1211. 0.8.0 took the
  overlay count from 5 to 14 and the matrix from S1-S5 to S1-S12 (S1 FD + Meadow; S2 + Pam's;
  S3 + Pam's + Croptopia; S4 FD + Meadow + Croptopia without Pam's; S5 Create ALONE; S6 FD +
  Hearth and Harvest + Cook's + Pam's, the salt family; S7 Create + Kaleidoscope Cookery, the
  only boot where KC alone opens the flour gate; S8 FD + Rustic Delight + Pam's, whole bell
  peppers in while the cut gate is closed; S9 FD + KC + Rustic Delight, the cut gates open at
  item level; S10 Farm & Charm + KC, the Farmer's Delight chicken gate CLOSED; S11 Farm & Charm
  + FD + H&H, that gate and the H&H flour gate OPEN; **S12 FD + H&H + Croptopia + Oh The Biomes
  We've Gone and its four hard deps, the blueberry scenario — the only release-jar boot that
  carries BYG, with two real crafts and the soul_fruit exclusion**). The common file runs on S1-S4 only; every
  other scenario runs its own file alone. Scenario jars and the full 14-gate table are in the
  tagtest-gates.txt header. **Expected counts live in each suite's own `# Expected:` header and
  nowhere else.** A copy of them used to sit right here, and it rotted twice without anything
  noticing: it was still the 0.8.0 set after 0.11.0 moved four (s5 6->16, s6 30->39, s7 16->21,
  s11 17->16), and 0.12.0 moved three more (s5 16->20, s9 20->25, s10 7->13). Do not re-add a
  list here - run `python -I tools\CheckGateScenarios.py --predict`, which resolves the tag
  graph per scenario, evaluates every suite against it, and exits 1 on any disagreement with a
  header. That is the same remedy the rotted jar list got: one machine-readable source, checked.
  13 of the 14 overlays get BOTH an open and a closed proof at
  item level here; `_5` (create) is the exception, closed at item level on S2 and open only on
  the dev boot, which is the one place Create and Pam's load together. Gate proofs assert the
  overlay's OWN tag
  (`#pantrywork:gated/croptopia_or_kaleidoscope_cookery/c/vegetables`,
  `#pantrywork:gated/cookscollection_or_croptopia/c/salts`) wherever a third mod's ref also
  reaches the item: Croptopia's c:vegetables -> #c:cabbage -> FD's #c:crops/cabbage reaches the
  cabbage leaf, Croptopia's c:salts -> #c:salt reaches Pam's salt with no overlay at all
  (review TV-1), and since 0.8.0 Cook's Collection's c:salt/c:salts are literally #c:dusts/salt,
  so anything we put in that new dialect is reachable from both. **Cultural Delights cannot
  boot on tools/neo-server-1211 at all** — its neoforge.mods.toml requires neoforge >= 21.1.247
  and that harness deliberately stays on 21.1.241 — so the culturaldelights half of the
  `culturaldelights_or_rusticdelight` gate and CD's four 1/2 cuts are dev-boot-only proofs.
  Dev-boot-only for the same kind of reason, and to be disclosed in release copy rather than
  glossed: the `bountifulfares` half of gates `_1` and `_2` (Bountiful Fares is in no scenario),
  the open half of `_5`, and Hybrid Delights' three salt bridges (its jar needs hapi + Kotlin for
  Forge, and its salt item exists only alongside Hybrid Aquatic, so it is behind
  `-PnoHybridDelights` for boot stability; the generator and audit read the jar directory, not
  the boot)
- `tools/tagtest-fabric-gates.txt` — the Fabric gate overlays at tag level plus item-level
  checks, for Fabric harnesses WITH a Croptopia build (fabric-server, -12110 with Croptopia
  Refabricated, -2612, -262): 22 passed + 10 expected (CountSuite). FD Refabricated's mod id is
  literally `farmersdelight`, so the two 0.8.0 Farmer's-Delight-rescued overlays open there too
- **0.8.0 BOOT MATRIX 2026-10-07 (CURRENT: the four jars in dist/0.8.0 and in all eight harness mods
  folders, the rebuild that carries BOTH the seed-rule blocker fix and the blueberry bridge; every
  earlier block below is a record of what older bytes were measured on and is SUPERSEDED as the
  release).** Static first: generator (documented command) **106 tag files** + pack.mcmeta, 16 gated,
  14 overlays, 42 GATE / 66 EXCLUDE / 11 rescued PASS (the blueberry work needed no new verdict),
  re-run byte-stable; `-SelfTest` PASSED; AuditRoles full 129 tags / 14 overlays /
  **720 routes** / 46 gates proven conditional, `-Minimal` **664 routes** / 42
  gates, every counter 0, both exit 0. Both tools print `neoforge 21.1.247 (the
  gradle.properties pin)`. All four jars: **146 payload files** (129 data + pack.mcmeta + 16 overlay
  tag files), identical across the four, re-measured file by file against the regenerated source
  tree: **0 missing / 0 extra / 0 differing**, the only two source files absent being the dev-only
  test recipe and the gametest structure `-Prelease` strips. No gametest / test recipe / structure,
  version 0.8.0, authors SapperSquad, fabric-api in both fabric.mod.json, **21**
  optional AFTER deps in the 1.21.1 toml and 12 in the 26.x one, no jar holding
  `corn_kernels` or `chocolate_glazed_berries`, and `biomeswevegone` in exactly 3 payload files per
  jar (c/tags/item/blueberries.json, fruits.json, fruits/blueberry.json) plus the 1.21.1 toml.
  SHA-1s: pantrywork-0.8.0.jar **E61935B3**, -fabric **0728AF65**, -fabric-mc26 **EB67143E**,
  -neoforge-mc26 **1E2615AF** (full values in PUBLISHING.md). Every
  suite classified with tools\CountSuite.ps1; fresh world + deleted latest.log/debug.log before
  every boot; stopped via RCON; java confirmed exited and 25575 free between boots.
  DEV, 4 boots: full `runServer` (**8601 recipes** — BYG adds ~1220) tagtest 14/0, multi 14/0,
  reverse 18/0, crafttest-reverse 4/0, crafttest 4/0, addons 8/0, origins 11/0, letsdo 50/0,
  brewaqua 24/0, seedfix 10/0, collisions 17/0, milkshim 15/0, feedback 204/0,
  **kaleido 212/0 + 5 expected**,
  nofandc 18/3 (the three documented open-gate `unless #c:doughs` lines); `-PnoFarmAndCharm` (8431)
  nofandc 21/0 + feedback 204/0; `-PnoCompatMods` (1291) tagtest-nofd 5/0; `runGameTestServer`
  (8602) "All 7 required tests passed". `-PnoByg` was NOT needed: the full boot with BYG and its
  three libraries came up normally and moved no suite. RELEASE, **23 boots / 34 suite runs**:
  neo-server-1211 (21.1.241, **E61935B3**) solo tagtest-neo26 5/0 + tagtest-nofd 4/1 (the cake line,
  by design - the dev recipe is stripped); S1-S4 each tagtest-gates **19/0 + 7 expected** plus
  s1 7/0+4, s2 15/0+4, s3 18/0+1, s4 9/0+1; S5 6/0+5; S6 30/0+5; S7 16/0+4; S8 19/0+3; S9 20/0+3;
  S10 7/0+3; S11 17/0+3; **S12 27/0+3 (the blueberry scenario, two real crafts)**.
  neo-server-2612 (26.1.2.94, **1E2615AF**): neo26-compat 7/0, **neo26-gates 7/0 + 12 expected**,
  solo neo26 5/0. neo-server-262 (26.2.0.64, **1E2615AF**): compat262 5/0, neo26-feedback 37/0,
  neo26-gates 7/0 + 12 expected, solo neo26 5/0. Fabric (Loader 0.19.3 on all five harnesses):
  fabric-server 1.21.1, -12110, -2612 and -262 each
  tagtest-fabric 7/0 + **fabric-gates 22/0 + 10 expected** (**0728AF65** on the 1.21.x harnesses,
  **EB67143E** on the 26.x ones); -12111 tagtest-fabric-fd 9/0 only (the other two suites are scoped
  by their own headers to a harness with a Croptopia build, and it has none). No-Fabric-API boot
  (scratch copy of fabric-server, the dist -fabric jar alone): "Mod resolution failed",
  "Incompatible mods found!", "requires any version of fabric-api, which is missing!", no world
  directory created. Log scan, all 23 release boots AND all four dev boots:
  ZERO lines matching pack.mcmeta, overlay, pantrywork_gate, pantrywork:gated, "Failed to load",
  "Missing data pack", "Tried to load invalid" or "Couldn't load tag" — EXCEPT exactly the two
  documented KC-without-Quark TagLoader lines on each of the three Kaleidoscope scenarios (S7, S9,
  S10). S12's scan is clean, so BYG and four library mods introduced nothing. The other ERROR/WARN
  lines on the dev boots are the upstream baselines in Gotchas (KC-without-Quark, Cook's Collection's
  pizza recipe, Rustic Delight's legacy forge tag, the Jupiter config notice, and the three BYG-era
  additions below).
- **BYG LOG BASELINE, ADDED 0.8.0 (dev boot):** adding Oh The Biomes We've Gone and its three
  libraries added exactly 5 new WARN/ERROR line classes to the full dev boot and lost none (169 ->
  174 distinct classes out of 176 lines). None is Pantrywork's: `terrablender.refmap.json` and
  `terrablender_neoforge.mixins.json` refmap WARNs (the dev-environment refmap class already
  represented by 15 other mods); two `Method overwrite conflict` WARNs for `scheduleRandomTick` and
  `getScheduledRandomTicks` between corgilib and ohthetreesyoullgrow (same author, same two methods);
  and a `ServerLifecycleHooks` ERROR that `minecraft:allay` has a spawn entry with no registered
  spawn placement, from a BYG biome. Treat all five as baseline on any boot carrying BYG.
- **FC2-4 re-cut 2026-09-13 (the 0.7.0 record; SUPERSEDED as the release by the 0.8.0 boot matrix
  above - dist/0.8.0 and all eight harness mods folders now hold the 0.8.0 jars).** SapperSquad's rule "raw gathered produce = 1 base unit": minecraft:melon_slice 1/5 -> 1 produce,
  Pam's melon juice 0.4 -> 2, Croptopia's 1/5 -> 1. Resolver: the slice PASSes c:fruits (x1.00, back as in
  0.6.0); c:juices/melonjuice <- croptopia:melon_juice 1 vs 2 = x2.00, still EXCLUDE. Generator (documented
  command) exit 0: 88 tag files + pack.mcmeta, 11 GATE / 45 EXCLUDE / 7 rescued PASS, only
  data/c/tags/item/fruits.json changed; -SelfTest passed; AuditRoles full 556 routes / 14 gates / 79 guard
  pairs, -Minimal 505 / 11 / 70, every counter 0 (check 5's (fruits, melon_slice) row removed;
  tagtest-feedback's slice line is now `execute if ... #c:fruits`, same 203 count; GameTest asserts the slice
  IN c:fruits). `gradlew clean build -Prelease fabricJar fabricJar26 neoJar26 --no-daemon`: pantrywork-0.7.0.jar
  8DDE4467859590019FD6031C8BA8B07818E76387, -fabric B884D869B237DB2588D6A8BBDABC4CEEEB7B47B5, -fabric-mc26
  ACC303CCEAC34B049DA87EA3446FBD71539FADF2, -neoforge-mc26 C3828E60ADD63C93078B5D4A27B86530DD19F2A8; each 126
  payload files (117 data + pack.mcmeta + 8 overlay files; FC1 removed juices/melonjuice.json) byte-identical
  to src, 0 missing/extra/differing/duplicate, no gametest/test recipe/structure, gate_1..5 for both loaders
  (Fabric gate_3 names croptopia-refabricated), "fabric-api" in both fabric.mod.json, croptopia:ground_pork in
  origins:meat, version 0.7.0, authors SapperSquad. Replaced jars (6993E4FB / F666A5AA / D79D4686 / 3E101DD7)
  moved to scratch, not deleted. publish.ps1 dry run (-SkipCurseForge) exit 0: four files resolve, Modrinth
  Fabric API (P7dR8mSH, required) on the two Fabric files only.
- **FC2 boot matrix 2026-09-13 (the 0.7.0 record, on the FC2-4 jars above; SUPERSEDED as the release
  by the 0.8.0 boot matrix at the top of this list, and every boot result in the blocks below ran
  bytes older still).** Counts re-derived in the docs pass by running tools\CountSuite.ps1 on
  every saved suite output (scratchpad fc2dev / fc2neo / fc2fab runs). Clean world + fresh logs per boot,
  stopped via RCON, java exited and 25575 free after each; every dedicated server's Pantrywork jar was
  SHA-1-checked against dist/0.7.0 before boot. DEV (source tree; its 126-file payload is 0 missing / extra
  / differing against all four dist jars): full `runServer` tagtest 14, multi 14, reverse 18 (Craft B kill
  2, negative craft no entity), crafttest-reverse 4, crafttest 4, addons 8, origins 11 (older blocks say 10),
  letsdo 49, brewaqua 24, seedfix 10, collisions 17, milkshim 15, feedback 203 (egg sandwich, bread from
  Create dough and banana nut bread killed; the melon slice line passes) = 13 suites 391/0; nofandc 18/3
  (the three open-gate `unless #c:doughs` lines). `-PnoFarmAndCharm`: nofandc 21/0, feedback 203/0.
  `-PnoCompatMods`: tagtest-nofd 5/0. `runGameTestServer`: "All 7 required tests passed". Recipes loaded
  5856 / 5686 / 1291 / 5857. neo-server-1211 (21.1.241, 8DDE4467): solo tagtest-neo26 5/0 + tagtest-nofd
  4/1 (the cake line, by design); S1 gates 12/0 + s1 5/0; S2 12/0 + s2 12/0; S3 12/0 + s3 16/0 (grilled
  cheese, kill 2); S4 12/0 + s4 7/0 (smoothie, kill 2); S5 s5 6/0 + 1 expected. neo-server-2612 (26.1.2.94,
  C3828E60; Croptopia 4.3.1 + EpheroLib 1.3.0 + Aquaculture 2.9.2): neo26-compat 7/0, neo26-gates 6/0 + 4
  expected; solo neo26 5/0. neo-server-262 (26.2.0.64; + Fish of Thieves 26.2.1.1, Refurbished 1.0.25):
  compat262 5/0, neo26-feedback 37/0 (Pineapple Chicken + Banana Smoothie killed, half_pineapple
  negative no entity), neo26-gates 6/0 + 4 expected; solo neo26 5/0. Fabric Loader 0.19.3: fabric-server
  1.21.1 (B884D869; FD Refab 3.3.3, Croptopia 4.2.4, API 0.116.14) tagtest-fabric 7/0 + fabric-gates 12/0 +
  4 expected; -12110 (Croptopia Refabricated 0.10.0, FD Refab 3.4.2, API 0.138.4) 7/0 + 12/0 + 4; -12111
  (FD Refab 3.6.13, API 0.141.6) tagtest-fabric-fd 9/0; -2612 (ACC303CC; API 0.155.2) and -262 (API
  0.156.0) 7/0 + 12/0 + 4 each; the FD-milk smoothie killed its result (2 entities) on all four Croptopia
  boots. No-Fabric-API boot (scratch copy of fabric-server, the dist -fabric jar alone): "Mod resolution
  failed", "Incompatible mods found!", Pantrywork 0.7.0 "requires any version of fabric-api, which is
  missing!", exit 1, no world. Logs (all 19 boots): zero lines matching pack.mcmeta, overlay,
  pantrywork_gate, pantrywork:gated, "Couldn't load tag", "Failed to load", "Missing data pack" or
  "Tried to load invalid"; WARN/ERROR lines are harness baseline.
- **Critic C1 doc fixes 2026-09-13 (docs only; payload, tests and jars unchanged).** Resolver
  scratchpad fc2crit\measure.ps1 (+ measure2/3): dist 0.6.0 jars against the staged 0.7.0 jars over 30
  installs (20 NeoForge 1.21.1 subsets on 21.1.241; the five Fabric harness sets plus 26.1.2 FD-only;
  neo-server-2612/-262 sets plus 26.2 Croptopia+FD and FD-only), loader tags included, recipe readers
  matched in `"tag":` and `"#tag"` form over 40 jars. C1-1: c:cabbage / c:onions / c:tomatoes / c:rice
  are read only by Croptopia recipes (4.2.4 and Refabricated 6/16/19/9; 4.3.1 builds 8/17/19/13), are
  identical in 0.6.0 and 0.7.0 wherever Croptopia loads, and removing the four generated files leaves
  every recipe-read tag unchanged in all 30 installs: store copy no longer lists them. C1-2: c:foods/milk
  readers are Bountiful Fares 1.21.1 (cocoa_cake + its minecraft:cake override) and FD Refabricated
  3.4.2's own 9 recipes on 1.21.10, where FD keeps its bottle; no FD addon reads it. C1-3: optional AFTER
  deps = 14 in the 1.21.1 template/jar, 12 in 26.x (minus create, bountifulfares). C1-4:
  create:wheat_flour in c:flour, 0.6.0/0.7.0: all mods Y/Y, no F&C n/Y, no BF+F&C+Pam's n/n,
  Create+Croptopia n/n, +F&C Y/Y, +Pam's n/Y, +BF n/Y, Create alone undef/n.
- **Re-cut 2026-09-13 (after the review-fix pass; SUPERSEDED bytes, see FC2-4 above).** Preflight: generator
  (documented command) hash-identical, AuditRoles full and -Minimal exit 0. `gradlew clean build -Prelease
  fabricJar fabricJar26 neoJar26 --no-daemon` reproduced the review-fix SHA-1s EXACTLY (the build is
  byte-reproducible), so every result in the review-fix block below ran the shipped bytes. dist/0.7.0
  re-staged from build/libs and inspected: 127 payload files each (118 data + pack.mcmeta + 8 overlay tag
  files) identical to src, pantrywork_gate_1..5 declared for both loaders (Fabric gate_3 names
  croptopia-refabricated), no test recipe/structure/gametest entries, version 0.7.0, authors SapperSquad,
  no personal-name string. Gap boots on these bytes (clean world, CountSuite): fabric-server-2612
  tagtest-fabric 7/0 (smoothie, game time 177->180, kill 2) + fabric-gates 12/0 + 4 expected;
  neo-server-1211 solo tagtest-neo26 5/0; neo-server-2612 solo and neo-server-262 solo tagtest-neo26 5/0
  each (compat jars moved to scratch and back, SHA-1s identical before/after, worlds wiped afterwards).
  Every dedicated harness has now run the shipped jars; only the no-Fabric-API boot (loader behaviour)
  was on an earlier build. Promo: gallery 2's "Zero hard dependencies." is now "No food mod required."
  (Fabric needs Fabric API); only that PNG changed. Store copy, CHANGELOG, README and TAXONOMY
  rewritten against a 0.6.0-vs-0.7.0 membership diff (TAXONOMY "What changed for players").
  `tools\publish.ps1 -Version 0.7.0 -ChangelogFile tools\changelog-current.md -DryRun -SkipCurseForge`: exit
  0, all four jars resolved (0.7.0+mc1.21.1, +mc1.21.x-fabric, +mc26-fabric, +mc26), dependencies empty (Fabric API
  goes on the two Fabric files by hand; PUBLISHING says so).
- **Review-fix pass 2026-09-13 (SUPERSEDED by FC2-4 + the FC2 boot matrix above: older bytes, 127-file
  payload, origins 10, s3 15; it had itself superseded the three cost-floor-pass blocks below).** Generator (documented command) 89 tag files, 11 GATE / 45 EXCLUDE / 7 rescued
  PASS, re-run hash-identical; -SelfTest passed; AuditRoles full 556 routes / 14 gates proven, -Minimal
  505 / 11, every counter 0. `gradlew clean build -Prelease fabricJar fabricJar26 neoJar26`:
  pantrywork-0.7.0.jar SHA1 6993E4FB2058D770B38B821975C146F88C89596E, -fabric F666A5AA989223F549C45F0BAF132355C29E01FA,
  -fabric-mc26 D79D46861C404BD70E8BF484747B7C46EF337EFE, -neoforge-mc26 3E101DD78E5EEB6941253C02DA9C05BBDA68556D;
  each 127 payload files (118 data + pack.mcmeta + 8 overlay tag files) byte-identical to src, no
  duplicates, no gametest/test recipe/structure. These exact bytes are staged in dist/0.7.0 and in
  all eight harness mods folders (replaced jars moved to scratch, not deleted). Every suite classified
  with tools\CountSuite.ps1; clean world + fresh logs per boot; stopped via RCON; java confirmed exited.
  DEV full `runServer`: tagtest 14, multi 14, reverse 18, crafttest-reverse 4, crafttest 4, addons 8,
  origins 10, letsdo 49, brewaqua 24, seedfix 10, collisions 17, milkshim 15, feedback 203 - all 0
  failed; nofandc 18/3 (the three open-gate lines, by design). `-PnoFarmAndCharm`: nofandc 21/0,
  feedback 203/0. `-PnoCompatMods`: tagtest-nofd 5/0. `runGameTestServer`: all 7 required tests passed.
  Every craft's kill reported its result. neo-server-1211 (release jar): S1 gates 12/0 + s1 5/0; S2
  12/0 + s2 12/0; S3 12/0 + s3 15/0 (grilled cheese, kill 2); S4 12/0 + s4 7/0 (smoothie, kill 2); S5
  (Create alone) s5 6/0 + 1 expected. neo-server-262: compat262 5/0, neo26-feedback 37/0 (Pineapple
  Chicken + Banana Smoothie killed), neo26-gates 6/0 + 4 expected. neo-server-2612: neo26-compat 7/0,
  neo26-gates 6/0 + 4 expected. fabric-server-12110 (Croptopia Refabricated): tagtest-fabric 7/0 (game
  time 191->194, kill 2) + fabric-gates 12/0 + 4 expected - CF-2 RESOLVED. fabric-server-12111:
  tagtest-fabric-fd 9/0. fabric-server (1.21.1): tagtest-fabric 7/0 + fabric-gates 12/0 + 4.
  fabric-server-262: tagtest-fabric 7/0 + fabric-gates 12/0 + 4. Logs: harness baseline only (dev: 136
  FoT translations, refmaps, Origins stacking_effect, knives/twilightforest tags, offline mode; 5856
  recipes), zero lines about pack.mcmeta, overlays or gated tags. Not re-booted in this pass (fabric-server-2612 and the
  NeoForge solo boots were closed by the re-cut block above): the no-Fabric-API boot (its result -
  mod inert without Fabric API - is about the loader, measured on the cost-floor jar).
- SUPERSEDED (earlier bytes; see the FC2 boot matrix): Cost-floor pass, NeoForge 1.21.1 DEV matrix re-run 2026-09-13 (clean world + fresh
  latest.log per boot; generator re-run first, src/generated hash-identical; both audits
  and -SelfTest exit 0). Full `runServer`: tagtest 14, multi 14, reverse 18 (incl. the
  negative craft: Pam's grilled cheese and ham refuses croptopia:cheese), crafttest-reverse
  4, crafttest 4, addons 8, origins 10, letsdo 49, brewaqua 24, seedfix 10, collisions 16,
  milkshim 15, feedback 202 - all 0 failed; nofandc 18/3 (the expected open-gate lines, see
  above). `-PnoFarmAndCharm`: nofandc 21/0, feedback 202/0. `-PnoCompatMods`: tagtest-nofd
  5/0. `runGameTestServer`: all 7 required tests passed. Every craft's follow-up kill
  reported its result (+ tool remainder); log scans on all four boots held only harness
  baseline (FoT missing translations, mixin refmaps, Origins stacking_effect decode, "Not
  all defined tags ... c:tools/knives" / twilightforest biome tag, offline mode) and zero
  lines about pack.mcmeta, overlays, pantrywork_gate_* or pantrywork:gated tags
- SUPERSEDED (earlier bytes; see the FC2 boot matrix): Cost-floor pass, NeoForge RELEASE jars 2026-09-13 (`gradlew clean build -Prelease neoJar26`;
  pantrywork-0.7.0.jar SHA1 7AE7D2A3..., -neoforge-mc26 SHA1 C95C77BA...; neither holds
  gametest classes, the test recipe or the structure; both carry pack.mcmeta + 8 overlay tag
  files and a data payload byte-identical to src). Clean world + fresh logs per boot, stopped
  via RCON, java confirmed exited. neo-server-1211: solo tagtest-nofd 4/1 (the cake line, by
  design on a release jar) + tagtest-neo26 5/0; S1 gates 12/0 + s1 4/0; S2 12/0 + s2 11/0; S3
  12/0 + s3 13/0 (grilled cheese from Pam's cheese, kill 2 entities); S4 12/0 + s4 6/0 (banana
  smoothie with FD milk, kill 2 entities). neo-server-2612: compat 7/0, neo26-gates 6 + 4
  expected; solo neo26 5/0. neo-server-262: compat262 5/0, feedback 37/0 (both crafts killed
  their result), neo26-gates 6 + 4 expected; solo neo26 5/0. Every log: harness baseline only,
  zero lines about pack.mcmeta, overlays or gated tags.
- SUPERSEDED (earlier bytes; see the FC2 boot matrix): Cost-floor pass, FABRIC jars 2026-09-13 (`gradlew fabricJar fabricJar26`; -fabric SHA1 CF2E3A03...,
  -fabric-mc26 SHA1 5BF344B3...; each 127 payload files byte-identical to src/main + src/generated, 8
  overlay tag files, no test recipe/structure/classes, no duplicate entries). All five Fabric harnesses
  now hold these jars (1.21.10 and 1.21.11 had the 0.1.0 jar until then). Clean world + fresh logs per
  boot, stopped via RCON, java confirmed exited. fabric-server (1.21.1): tagtest-fabric 7/0 (FD-milk
  smoothie crafted, kill 2 entities). fabric-server-12111: tagtest-fabric-fd 9/0, negatives proven
  non-vacuous (c:milk, c:milks, c:rawpork defined: stone probes "Test passed"; all 8 gated tags
  "Unknown item tag"). fabric-server-2612 and -262: tagtest-fabric 7/0 each. With Croptopia loaded,
  gate probes gave 12 passed + exactly 4 closed-gate "Unknown item tag" answers on 1.21.1, 26.1.2 and 26.2.
  Fabric WITHOUT Fabric API (fabric-server, Pantrywork alone, jars restored afterwards): `datapack list`
  = [vanilla (built-in)] only, "Missing data pack pantrywork" WARN (from initial-enabled-packs), every
  Pantrywork tag incl. gated ones "Unknown item tag" - the mod is inert, nothing leaks ungated (that jar
  had no fabric-api dependency; since FC1 Fabric Loader refuses to start instead, see the FC2 boot matrix).
  RESOLVED in the review-fix pass (was OPEN here): on fabric-server-12110 (1.21.10) this jar went
  tagtest-fabric 5/2 because Croptopia Refabricated's mod id `croptopia-refabricated` never opened the
  Fabric croptopia gate. Fixed by `modAliases` (the Fabric condition now also names that id) and the
  generator always scanning tools/work/jars-12110; measured 7/0 + fabric-gates 12/0 + 4 expected on the
  release jar (see the review-fix block above). Side note, 1.21.10 only: FD Refabricated 3.4.2 tags its
  milk bottle c:foods/milk, not c:drinks/milk, so the bottle reaches the dairy role there only through the
  (now opening) croptopia gate's c:milks.
- fabric-server-12110 and -12111 now set `pause-when-empty-seconds=-1` like the 26.x harnesses (a paused
  server never ticks crafters, so the 1.21.10 smoothie check would be vacuous).

Reverse-bridge data is GENERATED: `tools/GenerateBridges.ps1` (rerun after
compat-jar updates; writes src/generated/resources incl. pack.mcmeta and the gate
overlays, + tools/work/bridges-report.txt with every GATE/EXCLUDE and its ratios). The
category map and the non-food denylist live at the top of the script, the cost floors in
tools/cost-floors.json; the rules are written up in TAXONOMY.md "What a bridge may add".
ALWAYS run it as
`powershell -File tools\GenerateBridges.ps1 -ExtraJarDirs tools\work\jars-26x`:
0.6.0 shipped without Aquaculture 2.9.x's largemouth bass because a run left the
flag out (`tools\work\jars-12110` needs no flag: the script always scans it).
**ENFORCED since 2026-11-06: a `modern` run without the flag throws and writes
nothing.** Prose was not enough - the 0.10.0 gate run forgot it and dropped
largemouth bass from `c:fishes`, `c:raw_fishes` and `c:rawfish` all over again, caught
only by `git status src/generated`. The failure is invisible in the exit code: a run
without the jars reports exit 0 and a plausible verdict count, it just writes a
smaller payload. `-NoExtra26x` is the deliberate opt-out, and it is proven non-vacuous
- passing it reproduces exactly those three dropped files. `-Platform forge1201` is
exempt: jars-26x tags live at the singular `tags/item` path a 1.20.1 scan ignores. The flag unions the 26.x compat jars in
(26.x-only items like Aquaculture 2.9.x's largemouth bass enter the
bridges; on older lines those entries are required=false and skip). One
payload ships to every jar. After a jar update, read the report's
`dropped unvetted` lines: they name upstream ids for mods nobody has examined.

## NeoForge 1.21.1 release-jar harness (tools/neo-server-1211)

NeoForge 21.1.241 dedicated server, installed with the NeoForge installer; RCON
25575/pantrywork like every harness, flat world, chest at 8 -60 8. Launch from the dir
with JDK 21: `& "C:\Program Files\Java\jdk-21.0.11\bin\java.exe" @user_jvm_args.txt
@libraries/net/neoforged/neoforge/21.1.241/win_args.txt nogui`. First booted 2026-09-13
(clean on the release jar alone). The dev runServer only ever proved the dev classpath;
this is where the `-Prelease` jar (test recipe and gametests stripped) boots, and where
the cost-floor gates are proven closed and open: swap compat jars from tools/work/jars
into mods/ per the scenarios in tools/tagtest-gates.txt, one clean boot each (S1-S12 since
0.8.0). It stays on 21.1.241 on purpose, which means Cultural Delights (requires >= 21.1.247)
can never be part of a scenario here - check a new compat jar's `versionRange` before adding
it to the matrix. On a
release jar tagtest-nofd.txt's cake crafter check cannot pass (the dev test recipe is
stripped); assert purity on the unconsumed input the way tagtest-neo26.txt does.

## 26.x server harnesses (release-jar verification)

Per-line dedicated servers under tools/, all RCON on 25575/pantrywork,
one at a time: `fabric-server-2612`, `fabric-server-262` (launch:
`java -Xmx2G -jar fabric-server-<mc>.jar nogui`, JDK 25+), and
`neo-server-2612` (NeoForge 26.1.2.94 — ATM11's exact build),
`neo-server-262` (26.2.0.64), installed via the NeoForge installer
(launch from the dir: `java @user_jvm_args.txt
@libraries/net/neoforged/neoforge/<ver>/win_args.txt nogui`, use
jdk-26.0.1). Suites: `tagtest-neo26.txt` (solo boot: vanilla role tags +
release purity via a powered crafter), `tagtest-neo26-compat.txt`
(croptopia+epherolib+aquaculture — the ATM11 pair), `tagtest-neo26-compat262.txt`
(croptopia only; no Aquaculture on 26.2 yet), `tagtest-fabric.txt` (both
fabric 26.x harnesses, incl. the FD-milk smoothie craft).
`tagtest-neo26-gates.txt` (both NeoForge 26.x harnesses WITH Croptopia, never solo): no GATEd
item has a NeoForge 26.x build, so the gate overlays are proven at the tag level - since 0.8.0
Croptopia is the only rescuer with a NeoForge 26.x build, so exactly three of the fourteen
overlays open (four `pantrywork:gated/*` tags; 7 passed incl. three Croptopia member checks) and
the twelve closed-gate lines answer exactly "Unknown item tag" (expected; any other answer is a bug).
`tagtest-neo26-feedback.txt` (0.7.0, neo-server-262 only): Fish of Thieves
fruits into Croptopia's c:fruits / per-fruit tags, mango_pit/half_pineapple/
raw_mango exclusions, Refurbished cheese/dough/flour/salt in, toast/bread_slice/
jam out, Croptopia milk_bottle/soy_milk NOT in c:milk or c:drinks/milk (but still
in the dairy role), Croptopia cheese/butter NOT in c:cheese/c:butter (c:milk,
c:cheese and c:butter exist there only via Pantrywork's own files), plus two
Croptopia crafts with FoT fruit (shaped pineapple_chicken, shapeless
banana_smoothie) and a half_pineapple negative.
neo-server-262 now also carries Fish of Thieves 26.2.1.1 + Cloth Config 26.2.155
and Refurbished 1.0.25 + Framework 0.13.26 (list + hashes in
`tools/neo-server-262/HARNESS-MODS.txt`); compat262 still passes with them.
SUPERSEDED (review F11): an early 2026-09-13 "release smoke" recorded here (fabric 7/0 x3,
neo-2612 compat 7/0, neo-262 compat262 5/0 + feedback 37/0) ran jars from BEFORE the cost-floor
pass; the current jars and their measured results are in the "0.8.0 BOOT MATRIX 2026-10-07" block
above.
Boot recipe for any harness: delete
`logs\latest.log`, launch from the harness dir with jdk-26.0.1, wait for
`RCON running`, run the suite, send `stop`, then scan the log.
26.2 gotcha: `execute unless items entity @e[...]` with no matching entity ERRORS
("No entity was found") instead of passing - assert crafter negatives on the
unconsumed input slot, never on an empty entity selector.

**26.x harness gotcha:** dedicated servers pause when empty
(`pause-when-empty-seconds=60` default) — a paused server still answers
RCON and passes tag checks, but crafters never tick, so craft asserts
pass/fail vacuously. All four harnesses set `pause-when-empty-seconds=-1`;
assert tick flow with two `time query gametime` lines before trusting any
crafter result. Also: `execute if items ... container.N <item>` takes the
item predicate directly (no `with` keyword — that's `item replace` syntax).

Conventions used by the suites: chest at `8 -60 8` for membership checks
(no player needed headless); crafter at `8 -60 12` + redstone block at
`9 -60 12` for recipe tests. Crafter results race the 150ms RCON cadence —
the authoritative signal is the follow-up `kill @e[type=item]` reporting
what it killed.

## Forge 1.20.1 harness (tools/forge-server-1201)

The fifth loader line, and the only **Forge** (not NeoForge) one. Forge 1.20.1-47.4.28,
installed with the official installer, RCON 25575/pantrywork and the same flat peaceful world as
every other harness. Driven by a script, which the others are not:

```
powershell -File tools\boot-forge1201.ps1 -Scenario solo      # forge jar alone      -> 50/0
powershell -File tools\boot-forge1201.ps1 -Scenario compat    # + 22 jars (19 roster) -> 376/0
powershell -File tools\boot-forge1201.ps1 -Scenario control   # same 22, us REMOVED   -> no suite
```

Always a fresh world with logs cleared; refuses to start if a java process is already running;
prints the Pantrywork SHA-1, the four upstream error counts and the count of ERROR/FATAL lines
naming us (**0 in all three scenarios**). `-KeepRunning` leaves the server up.

It is scripted because three things here are easy to get wrong:

- **JDK 21, not the machine default.** Forge 1.20.1 is javafml 47 and will not start on
  jdk-26.0.1. Same JDK as tools/neo-server-1211. It also launches from an `@argfile` under
  `libraries/`, not from a server jar.
- **The probe pack must be in `world/datapacks` BEFORE the world loads.** 1.20.1 has neither
  `execute if items` nor `minecraft:crafter` (both 1.21), so tag membership is asserted through
  a predicate on an armor stand's mainhand. `tools/testpack-1201` holds those predicates and no
  tag of its own, is never shipped, and the script copies it in. Skip the copy and every probe
  answers nothing, which reads as ~300 failures. Regenerating the pack against a RUNNING server
  has the same effect - re-boot afterwards.
- **Every assertion is phrased to answer "Test passed".** Inside an `execute as` fork 1.20.1
  SWALLOWS "Test failed", so a failed assertion answers nothing. CountSuite already counts a
  missing answer as failed, so the suites are sound - but `# expect:` annotations would classify
  wrongly here. Positives use `if`, negatives use `unless`, and neither suite carries an
  annotation. Do not add one.

**The probe set must cover every tag the payload writes, not just `forge:` ones.** It filtered to
`forge:` until 2026-11-06, which silently left the three mod-namespaced tags the payload also
writes unasserted: `kaleidoscope_cookery:oil`, `rusticdelight:cooking_oil`, `origins:meat`. The
first is the gate in front of all 225 of Kaleidoscope's wok recipes - the claim 0.8.0 was built
on - so the highest-value bridge in the payload had no coverage on this line. Fixed; compat went
**314 -> 338** and the wok is confirmed to light on six mods' oils. (Tofu reaching `origins:meat`
is upstream's own call: Pam's Food Extended writes `forge:groundmeats -> #forge:groundmeats/`
`firmtofu` itself and our origins tag references that family. Not a cost-floor matter - a diet
tag is not a recipe ingredient tag.)

Suites (`tools/tagtest-forge1201.txt`, `tools/tagtest-forge1201-compat.txt`) are GENERATED by
`tools/GenForge1201Suites.py` and say so - re-derive, never hand-edit. It is Python (the project
already has two .java tools; the reasoning is in its header) and runs in two phases for compat,
because the merged tag graph names items from mods that are not in the boot:

```
python tools\GenForge1201Suites.py solo
python tools\GenForge1201Suites.py compat --candidates    # writes tools\work\forge1201-existence.txt
powershell -File tools\rcon.ps1 -File tools\work\forge1201-existence.txt > tools\work\forge1201-existence.out
python tools\GenForge1201Suites.py compat --final tools\work\forge1201-existence.out
python tools\GenForge1201Suites.py compat --check         # no server, no build - after any jar change
```

**`--check` is the guard on the compat header, and the reason it exists is worth keeping.** The
header's jar figures are derived now, so they cannot be typed wrong - but deriving them cannot
stop them going STALE. Add a jar to `tools/work/jars-1201` and `boot-forge1201.ps1` picks it up
on the very next boot, while the suite on disk keeps whatever header it was generated with. That
is the same "second copy" failure one step further along, and only a check somebody runs closes
it. `--check` rebuilds the header paragraph from the jar set, diffs it against the committed
suite, exits 1 on disagreement and prints the two-phase recipe. It deliberately reads neither the
payload jar, the MC jar nor the harness `mods/` folder, so it runs on a clean checkout with only
the jar set staged - which makes it the cheapest thing to run after staging a mod, before
anything is booted. Proven by staging a 27th jar: 22/19 -> 23/20, exit 1.

`write_pack` is additive on purpose - the two scenarios probe overlapping but different tag sets
from separate runs, so clearing would strip the other suite's predicates. To reset, delete
`tools/testpack-1201/data` and regenerate BOTH.

**The suite is mutation-proven on the port's central hazard:** rebuild the forge jar with 1.21's
singular `data/<ns>/tags/item/` instead of 1.20.1's plural `tags/items/`, nothing else changed,
and it goes **39 failed / 11 passed** - every positive collapses and exactly the negatives
survive (an empty tag satisfies a negative). That is also why the positives carry the suite.

**`forge:doughs` holds two doughs on this line, not six, and that is correct.** The four cheap
doughs (FD 1.083, Kaleidoscope 1.013, Pam's 0.6, Create 2/3) undercut Croptopia's 2.1-wheat
floor and are GATE verdicts, legitimate only with Farm & Charm. 1.21 ships that as a pack
overlay; **pack format 15 has no overlays**, so they are dropped. Upstream compounds it:
Croptopia's `forge:doughs -> #forge:dough` is optional and cycles with Kaleidoscope's
`forge:dough -> #forge:doughs`, so the game silently drops that edge. Net: `forge:dough` has all
six, `forge:doughs` has two. **A real capability difference between the 1.21 and 1.20.1 jars** -
the first place the 19 dropped GATE entries show up in game. Asserted as a negative in section 6
of the compat suite with the reason attached; say it plainly in Forge store copy rather than
implying overlay parity.

**FORGE 1.20.1 UPSTREAM BASELINE: 35 errors on the compat boot** (31 before AnvilCraft joined the
roster at 0.11.0, which brought its own `anvilcraft:lase_can_pass_though` - a tag misspelled twice
in its own id, listing references that do not resolve, a laser/block tag and not a food tag, and no
Pantrywork tag references it; then 35 at 0.13.0, the three added being upstream compat recipes the
two new mods ship for mods that are absent), **all proven not ours by `-Scenario control`** (same
22 jars without Pantrywork -> byte-identical error set, 35 for 35, nothing unique to either side).
Re-measured 2026-12-12 on the 0.13.0 mod set, 17 / 9 / 4 / 5:
- **17 TagLoader missing-reference errors**: 16 from `pamhc2foodextended` listing `pamhc2crops:*` /
  `pamhc2trees:*` items as bare required strings (`forge:berries` + 11 leaves,
  `forge:citrusfruits` + 3), plus AnvilCraft's `lase_can_pass_though` named above.
  **Crops and Trees have NO Forge 1.20.1 build** - their only 1.20.x
  builds declare javafml `[49,)` and 1.20.1 supplies 47, measured by trying them - so this is
  permanent on this line. It vindicates leaving both ids out of the optional deps in
  `src/forge1201/templates/META-INF/mods.toml`, and **no Pantrywork tag references any of the
  16** (checked: 0 refs), so nothing of ours cascades.
- **9 recipe parse errors**: 6 from the two Pam's jars, one being Food Core failing to find its
  own `caramelcupcakeitem`, plus the three that arrived with 0.13.0's two new mods -
  `brewinandchewin:fermenting/ghast_sourdough`, `farmersrespite:chilidog_alt` and
  `nethersdelight:cutting/hoglin_sausage_alt`, each a compat recipe for a mod not on this shelf.
- **4 empty-file + 5 loot-table parse errors** from `culturaldelights` 0.16.7, which ships
  zero-byte `data/minecraft/recipes/*.json` to delete vanilla recipes. NeoForge 1.21 has real
  recipe removal; 1.20.1 fails to parse an empty file.

Any OTHER error line on a Forge 1.20.1 boot is a real finding. Roster provenance, the four jars
excluded for missing libraries, and the Pam's javafml table are in
`tools/work/jars-1201/SOURCES.md`; the design record is `docs/FORGE-1201.md`.

**BOTH SOURCES.md files are TRACKED** - this leg's and `tools/work/jars/SOURCES.md` for the
modern set - **and the `.gitignore` negations that keep them so are deliberate**: do not tidy
them away. Everything else under `tools/work/` is ignored because committing it would
redistribute other people's mods, but provenance text is not a jar, and this file
cites both as the record. A record that only exists on one machine is not a record: it was
gitignored for the whole Forge port, which is why its heading still claimed "the 18 jars" two
releases after the set had grown to 22. The ignore block is written as `tools/work/*` plus
negations rather than `tools/work/`, because git cannot re-include a file whose parent
DIRECTORY is excluded.

## publish.ps1 has five legs now, and two new guards (2026-11-06)

The Forge 1.20.1 leg is in. Three things a future pass needs to know:

- **`-Only <terms>`** filters the file list, for a release that adds one artifact instead of
  rebuilding all of them. 0.10.0 is exactly that:
  `-Version 0.10.0 -ChangelogFile tools\changelog-current.md -Only forge`. Terms match an exact
  loader slug first, then an exact label, then a jar-name wildcard - in that order, because a
  plain substring match made `-Only forge` select the **neoforge** 26.x leg too ('forge' is a
  substring of 'neoforge'). It throws if a term matches nothing rather than publishing zero files.
- **`suffix` is now an explicit column in `$files`**, not derived from the loader. The old
  `if fabric then '-fabric' else ''` would have given the Forge file the NeoForge shape
  (`0.10.0+mc1.20.1`) instead of `0.10.0+mc1.20.1-forge`. The four existing values are
  **published ids** - dry-run verified unchanged. Do not touch them.
- **The jar check** re-reads every staged jar before uploading it and refuses on a mismatch:
  the loader metadata file must be the one its row expects (`META-INF/mods.toml` Forge /
  `neoforge.mods.toml` NeoForge / `fabric.mod.json` Fabric) and the declared version must equal
  `-Version`. Both failure modes were provoked and confirmed to skip. This catches the two
  mistakes with a precedent here: a jar staged under the wrong name (= uploaded under another
  loader's tag, installing for the wrong people and failing silently either way), and a jar built
  at the wrong version, since `mod_version` in gradle.properties is a separate edit from
  `-Version`. `-SkipJarCheck` exists; do not use it.

CurseForge ids for the new leg, dry-run resolved: `Forge` -> **7498**, MC `1.20.1` -> **9990**
(Client/Server 9638/9639 unchanged). Re-run a `-DryRun` before any real publish anyway - CF mints
new ids over time and the resolver warns and skips rather than guessing.

## 0.13.0 — PUBLISHED ON BOTH STORES (2026-12-12) — ONE ITEM LEFT — RESUME HERE

**Where the publish got to.** Committed `33d3d4f` and pushed. **Modrinth is COMPLETE**: five files,
summary, description and gallery 4, every one verified. **CurseForge is complete except the gallery
image**: five files (Approved + byte-checked), summary and description all verified. **The ONE thing
outstanding is the CurseForge gallery-4 upload, which needs a human** — see the bottom of this
section. Both stores' pages now say twenty-seven and carry the corrected verification numbers.

**What was done where.** Files on both stores by `tools/publish.ps1` (Modrinth leg, then
`-SkipModrinth` for the CurseForge leg). Page edits in **Claude in Chrome**, because the built-in
browser pane is signed in to neither store and the Modrinth PAT cannot write projects. Modrinth
summary 248 chars, body an **exact SHA-1 match** to the kit (`593bc175`), gallery 4 replaced and
featured with the stale twenty-five card deleted. CurseForge summary 248 chars and body hashing to
the kit's unwrapped form (`ae101c56`), both re-read after a reload. Source tab audited and clean
(GitHub, `SapperSquad/Pantrywork`).

**MODRINTH FILE VERIFICATION, DONE AND CLEAN** (public API, no credentials): the project went 39 →
44 versions; all five of `0.13.0+mc1.21.1`, `+mc1.21.x-fabric`, `+mc26-fabric`, `+mc26` and
`+mc1.20.1-forge` are present, `version_type` release, **SHA-1 and byte size matching the staged
jars exactly**, game versions 1 / 11 / 2 / 2 / 1 as the kit specifies, Fabric API (`P7dR8mSH`)
required on the two Fabric files and on nothing else, changelog 4,862 chars on each.

**THE MODRINTH TOKEN TEST FINALLY HAS AN ANSWER, AND IT IS "BOTH AT ONCE".** The kit asked for a
correct test because `GET /v2/user` 401s whether the PAT is dead or merely lacks the Read-user
scope. The answer: the stored PAT **creates versions fine** (five uploads, 2026-12-12) and **401s
`invalid_credentials` on `PATCH /v2/project/rNg1wypx`**. So it is ALIVE, holds `VERSION_CREATE`,
and has no project-write scope. **The only sound test is the action you actually intend** — the
question is per-scope, never per-token. Consequence: files by API, page edits by browser, until the
PAT is reissued with **Write projects**. The gallery endpoints need that same scope, so they are
out too.

**CURSEFORGE FILE VERIFICATION, DONE AND CLEAN, ON TWO INDEPENDENT SURFACES.** The **author
console** showed all five `Approved` 17 minutes after upload, with the right game-version chips and
release type, and **no duplicate rows**; and a **CDN HEAD byte-check** of all five returned the
exact staged `Content-Length` (file ids 10248040 / 041 / 044 / 048 / 049). Meanwhile
`api.cfwidget.com` still read 39 files / latest 0.12.0 — the documented false negative reproduced
exactly, so it is **not** evidence of anything. `legacy.curseforge.com` 403s a plain curl, and the
authors API has **no read endpoint** (`GET /api/projects/<id>/files` → 403, the bare project → 404).
**Never re-run an upload to "check".**

**MODRINTH'S OWN CACHE HAS THE SAME TRAP, AND A CLEAN WAY ROUND IT.** After the gallery delete,
three external `curl` reads of `GET /v2/project/rNg1wypx` over a minute all still returned the
deleted card, `Cache-Control: no-cache` included — while the page itself showed five. An **in-page
same-origin `fetch(url,{cache:'no-store'})`** returned the truth at once and agreed with the DOM.
Believe the surface closest to the origin; an external cached GET is not proof a write failed.

**`publish.ps1` now prints the CurseForge fileId** and the byte-check URL built from it, because it
had been capturing `$result` and throwing it away — and that id is the only handle on a new file
that exists outside the author console. Path scheme **verified 2026-12-12** against two live 0.12.0
files: `https://edge.forgecdn.net/files/<id div 1000>/<id mod 1000>/<jar>` answers `curl -sLI` with
the exact staged `Content-Length` (10149097 → 55,332 and 10149085 → 88,784, both MATCH). A ranged
GET on the same URL answers 404, so use **HEAD**.

### The store-copy audit caught four stale claims, three of them numbers

All four before anything went live. Same discipline, and the same shape of finding, as "Farmer's
Delight has cheese".

1. **`PUBLISHING.md`'s whole staged-jars paragraph was still 0.12.0** — its five SHA-1s, its byte
   sizes, `151`/`110` payload counts and ``Version `0.12.0` `` — sitting inside a kit headed
   "current as of v0.13.0", two lines above a sentence claiming `CheckReleaseJars.py dist\0.13.0`
   "asserts every line of that paragraph". Rewritten, with the arithmetic re-derived from the jars:
   modern **154** = 115 `c:` + 19 `pantrywork:` + 16 overlay + `pack.mcmeta` + 3 foreign; forge
   **112** = 88 + 20 + 1 + 3.
2. **Forge compat `358 across 86 tags` → `376 across 89`** in the description bound for both pages.
3. **`20 of the roster mods` → `19`.** The compat roster is DERIVED from `tools/work/jars-1201`, so
   it grew silently the moment MND and Hearty Delight were staged: 26 jars, 4 excluded, **22 load**
   — of which two are libraries (EpheroLib, architectury) and Hearty Delight is not on the roster
   at all.
4. **`the 32 errors` → `35`, and the claim was unproven for this mod set.** The control boot on
   disk was from **2026-12-04**, i.e. before both new mods existed in the harness. Re-ran
   `-Scenario control` on the 0.13.0 set: 17 / 9 / 4 / 5 = **35**, **byte-identical to the compat
   boot's list**, 0 error lines naming us. The three new ones are upstream compat recipes the new
   mods ship for mods that are absent: `brewinandchewin:fermenting/ghast_sourdough`,
   `farmersrespite:chilidog_alt`, `nethersdelight:cutting/hoglin_sausage_alt`. Also corrected in
   the same pass: **twelve → thirteen** gate combinations (S1-S13 now), and the "New at 0.12.0"
   marker re-pointed at 0.13.0.

**FIXED 2026-12-12, after the publish.** `GenForge1201Suites.py` hard-coded "the 18 roster jars"
into the header it writes onto the compat suite — the exact defect `boot-forge1201.ps1` warns about
ten lines above its own derived roster ("a hardcoded list of filenames is a second copy of the jar
set, and the second copy is the one nobody updates"), reappearing one layer up in the generator that
*writes* the header. `boot_roster()` now derives both figures from the same two files the boot script
reads — `tools/work/jars-1201` minus `tools/gate-scenarios.json`'s exclusions — and splits them
against the roster of record, the optional-dependency list in
`src/forge1201/templates/META-INF/mods.toml`. The header therefore prints **22 jars, 19 of them
roster mods** and names the three that are not (architectury, epherolib, heartydelight), so a mod
joining the roster moves it with nothing to hand-edit. Both suites re-derived through the two-phase
pipeline: the compat diff is **the header and nothing else** (892 body lines byte-identical, still
376 assertions = 362 `if` + 14 `unless` over 89 tags), solo regenerated byte-identical at 50, and
both boots re-confirm **solo 50/0, compat 376/0**. The same stale "18 jars" was live in two more
places and both are corrected in this pass: this file's own Forge harness section (which also still
promised `338/0` and a 32-error baseline) and the heading of `jars-1201/SOURCES.md`.

### THE ONE OUTSTANDING ITEM: CurseForge gallery 4 (needs SapperSquad)

Re-checked properly with the Add media dialog open, **fourth release running**: the page carries
**zero** `input[type=file]` and `window.showOpenFilePicker` is a function, so neither `file_upload`
nor a synthetic drop has anything to target. Modrinth's gallery, by contrast, exposes a real
sr-only file input and went through unattended. Steps, in the author console
(`#/projects/1617573/media`):

1. **Add media → Upload or Drag Image**, pick
   `promo/gallery-4-supported-mods.png` (257,855 bytes, the twenty-seven card).
2. The Title will default to the **filename** and that is the public caption, so set it to
   **`Twenty-seven mods bridged`**, description
   **`Every mod Pantrywork bridges, and the promise that you need none of them.`** Open the editor
   by clicking the **thumbnail image itself**; **Apply** needs the button's own `.click()` from JS,
   not a coordinate click, and Apply before navigating or the arrows offer to discard.
3. Star it as **Feature Media**, then delete the old **`Twenty-five mods bridged`** card.
4. Banner, galleries 1-3 and the icon regenerate byte-identical and **must not** be re-uploaded.

The replaced card is recoverable either way: `git show 33d3d4f~1:promo/gallery-4-supported-mods.png`
is 250,879 bytes hashing to `2ECD7BA9`, which was the live image's own hash on both stores.

**The roster round.** `docs/DECISIONS-0.13.0.md` is the design record and
its last section ("What the build actually found") is the part to read first — it overturns four
of the predictions made before the generator was run.

**What 0.13.0 is.** Two mods join the roster and two more are measured and deliberately kept off
it. **My Nether's Delight** is the entire payload delta: its `hoglin_loin` (meat 1) is the first
WHOLE cut of pork on the shelf, which is why `c:rawpork` and `c:cookedpork` exist as files again —
0.12.0 emitted neither, because Pam's floor on both is a whole porkchop and every pork was a 1/2
or 1/3 cut. Its sausages do not clear that floor and still land in `c:raw_pork` / `c:cooked_pork`,
where FD and Kaleidoscope set it at 1/2 and 1/3. **Twilight Forest** pays in nine berries into
`c:fruits`, NOT in meat (there is no generic raw/cooked-meat emit family, so its five meats are
costed floor anchors that emit nowhere). **Hearty Delight and Delightful add no payload entry** —
HD's only conventional tag is the moot `c:foods/soup` — so they ship as tested compat, never as
"bridged". Roster **25 -> 27** on 1.21.1, **22 -> 23** on Forge, **26.x stays 12** until a 26.x
jar of each is measured. **No new gate**, so `pantrywork_gate_1..9` did not renumber.

| leg | SHA-1 | payload |
|---|---|---|
| `pantrywork-0.13.0.jar` | 5081D5A80014F03C59139BED3C3B1F62FE02715B | 154, roster 27 |
| `-fabric` | 1983D3A1CD1A82AD0AD92E76AECBB233D487DC9E | 154 |
| `-fabric-mc26` | 7BBE21DC9093C22EA466601B3A6054F0D9969597 | 154 |
| `-neoforge-mc26` | 046E52CCE7F538136B091C041B744BC7CF310BF8 | 154, roster 12 |
| `-forge-mc1201` | 5458665D872405FF75D7CEE7BCAC21E4E180E6AD | 112, roster 23 |

**Verified.** neo-server-1211 **14** boots (S1-S12 unchanged; **solo is 4/1 by design**, the cake
line — `-Prelease` strips the dev test recipe; proven pre-existing by booting the published
0.12.0 jar F73D981B, which fails identically); **new S13 26/0**; Fabric 5 + the no-Fabric-API
refusal; NeoForge 26.x 2; Forge solo 50/0 and compat **376/0 over 89 tags** (+18 assertions, 12 of
them MND probes, after re-deriving both suites with `GenForge1201Suites.py`).

**Four dev boots.** Full (11,077 recipes): 15 suites green — tagtest 14, multi 14, reverse 18,
feedback **204**, letsdo **51**, kaleido **223**/0+5, pams **119**, addons 8, brewaqua 24,
collisions 17, milkshim 15, origins 11, seedfix 10, crafttest 4, crafttest-reverse 4.
`-PnoCulturalDelights`: tagtest-cooks **11/0**. `-PnoFarmAndCharm`: nofandc **21/0**, feedback
**204/0**. `-PnoCompatMods` (1291 recipes): tagtest-nofd **5/0** — the same suite that is 4/1 on a
release jar, which is the proof that the one failure is the `-Prelease` recipe strip and nothing
else. `runGameTestServer`: "All 7 required tests passed". `CheckReleaseJars.py dist\0.13.0` ALL CLEAN with
full payload parity; `CheckGateScenarios.py --predict` resolved S13 to 25/0/0 before it was booted.

### Four things this pass learned

1. **A tag with a `default` does not fail closed.** 50 modern judged tags carry one. Three new
   items landed in a defaulted tag and were priced silently, with no verdict and no report line:
   `ghasta` and `strider_slice` into the fish tags (tofish, third mod) and `ghasmati` into
   `c:rice`. The generator's fail-closed list is necessary, not sufficient.
2. **A tag-definition audit cannot see a routing hazard.** `ghasmati` was missed by the first
   fail-open pass because that pass checked tags the new jars *define*, and `c:crops/rice` is a
   **source**, not a target. It only appeared when the audit was re-run routed through the
   generator's own family table.
3. **A file that does not exist contains nothing.** `-SelfTest` had been FAILING on the released
   0.12.0 tree (reproduced on a clean `d54d2e3`): its `rawpork` assertion only ever checked that
   FD's bacon was *absent* from a file that was never written, so it was unfalsifiable. Assert the
   verdict in the report, not the absence from the output.
4. **One item can be two substances.** `ghasta` is filed in both `c:foods/pasta` (wheat) and
   `c:foods/raw_fish` (fish), and `Get-ItemCost` deliberately returns unknown on a unit mismatch
   rather than taking the tag default (the rule that makes the tofish fix work), so either single
   costing left the other family UNJUDGED. Items now take `alsoCosts`: one further cost per
   declared unit, each with its own `why`.

**One carried item closed.** The store prose's "**70** reverse bridges" finally has a derivation:
it is the count of `c:` dialect tags (not `c:foods/*`) that gain at least one direct item id. At
0.13.0 that is measured at **74**, out of 79 dialect tags and 115 `c:` tags in all.

**Still open at 0.13.0:** the nine canonical hand files still carrying live dialect refs (butter,
cheese, cooked_beef, cooked_fish, cooked_meat, cooked_mutton, cookie, raw_bacon, raw_meat) — six
remain after `cooked_pork` was enumerated here, and each is the same bet that caught
`nethersdelight:hoglin_sirloin`; a proper "processed item taking a default" guard that is not
defeated by crate pack/unpack recipes (the naive version produced 159 mostly-false positives);
`dist/0.10.0/` only ever got the forge jar; `platformFloors.forge1201.items` cleanup; and five
unanswered CurseForge comments, four of which ask for things that already ship.

## 0.12.0 — PUBLISHED AND COMPLETE ON BOTH STORES (2026-12-08)

Five files, summary, description and source link, live on Modrinth **and** CurseForge. No gallery
work either side - the roster is unchanged at 25, so no PNG moved. Nothing about 0.12.0 is
outstanding; the next release starts from the open items at the end of the 0.11.0 record below.

**Modrinth**: five versions, every file's SHA-1 matching `dist/0.12.0`, the changelog byte-identical
on all five, Fabric API required on exactly the two Fabric files, description byte-identical to the
kit. **CurseForge**: all five uploaded by `tools\publish.ps1 -SkipModrinth`, then verified per file
in the author console - Release type, right loader, the 0.12.0 changelog, **NeoForge 1.21.1 tagged
1.21.1 alone**, Fabric API required on the two Fabric files only - and all five `Content-Length`s
confirmed against the staged jars off the CDN.

**Four things this publish taught. All four are written up in `PUBLISHING.md`'s blocker list.**
1. **The store changelog had never been written.** `tools/changelog-current.md` still held 0.11.0's
   text two days after the release was "fully verified". A complete verification record is not a
   ready release - check `head -1 tools/changelog-current.md` names the version you are publishing.
2. **Modrinth's new upload wizard auto-detects game versions and over-reaches** - it tagged the
   NeoForge 1.21.1 jar as 1.21.1-1.21.11 and both 26.x jars with 26.3/26.1.1/26.1. Clear all and
   pick by hand on every file.
3. **Never verify a CurseForge publish from the public files page.** It hides files still being
   scanned and it is edge-cached, so it lags AND flaps - it read 34 files, then 35, then 34 again
   while all five were Approved and serving. `api.cfwidget.com` is no better. Read the author
   console's per-file status, and `curl -sLI` the CDN URL and compare `Content-Length`. Believing
   that page cost a false negative here, and the re-run it prompted uploaded every file twice.
4. **CurseForge rejected the duplicate set on its own within four minutes**, so the double upload
   needed no cleanup - and the per-row control is **Archive file**, never delete.

## 0.12.0 — the verification record (updated 2026-12-06, fully verified)

**Everything is built, booted and documented. The only thing standing between here and both
stores is a fresh Modrinth token and SapperSquad's go.** `docs/DECISIONS-0.12.0.md` is the design
record; `CHANGELOG.md` and `PUBLISHING.md` are written and current; `PUBLISHING.md`'s 0.12.0
blocker list is the upload checklist.

**What 0.12.0 is.** One finding, both halves: Kaleidoscope Cookery 1.7.0 moved its flour into
`c:flours/wheat` and from 0.11.0 it sat in no bridged tag at all. Half one reads the leaf, half two
fills it **by identity rather than price** - the flour union is not uniformly wheat, and the cost
floor provably cannot catch that, because Croptopia's 2 and Pam's 1 are both *dearer* than the
leaf's floor of 1 and sail straight through. Payload delta is **+2 tag files per leg** plus
`flours.json` on both and `foods/flour.json` + the flour overlay on the modern legs. No new swap,
so `pantrywork_gate_1..9` did **not** renumber - which is what spared this release the expensive
0.11.0-style gate re-cut.

| leg | SHA-1 | payload |
|---|---|---|
| `pantrywork-0.12.0.jar` | F73D981B40D6B2EF23C04AF7EA0194BA0DC12304 | 151, roster 25 |
| `-fabric` | 8D2778354A5710BAE96512777A89977BD7D5B14F | 151 |
| `-fabric-mc26` | 6B4E66D03F0565D16A11CCC97BE9B0F211D8C33E | 151 |
| `-neoforge-mc26` | C08F90E5F3DD5150BC5403D8741C26579295C351 | 151, roster 12 |
| `-forge-mc1201` | 0327698A1F4E0B78F4F80ECF41CE6646D91DF2EA | 110, roster 22 |

**Verified: 25 release boots + the dev boot, all green.** neo-server-1211 13 (s5 **20**/0+6,
s9 **25**/0+4, s10 **13**/0+3 are this release's new assertions; the rest unchanged); Fabric 5 + the
no-Fabric-API refusal; NeoForge 26.x 4; Forge 1.20.1 solo 50/0 and compat **358**/0; dev boot
11,077 recipes, 16 suites, **kaleido 223/0+5**. `CheckReleaseJars.py dist\0.12.0` ALL CLEAN; both
generator legs zero drift; `CheckGateScenarios.py --predict` and `--harnesses` both ALL CLEAN.

### Three things this pass learned, all of the same shape

1. **A guard can ask whether a present entry is justified, never whether one is missing.**
   `--predict` was ALL CLEAN *before* any suite edit, because every entry 0.12.0 adds was asserted
   **nowhere** on a release jar. Same root cause as the 0.11.0 cooking-oil omission. After adding
   a payload entry, go find the boot that would notice it - resolve membership per scenario with
   `--tag <tag> --scenario <S>` before writing a line.
2. **A jar's SHA-1 is not reproducible across rebuilds, so it is never the carry-over check.**
   The Forge leg was skipped this pass on the belief its jar was byte-identical. Its payload had
   in fact gained both wheat-leaf files and a rewritten `flours.json`, and its suite outputs
   predated the 0.12.0 jars by a day. Compare **payload entries** (unzip and hash per entry), not
   the jar. Re-booted: compat 348 -> **358**, because the 0.12.0 commit added ten Forge assertions
   the leg had never run.
3. **A count that lives in prose cannot be checked.** Five release suites - `tagtest-neo26`,
   `-compat`, `-compat262`, `-feedback` and `tagtest-fabric` - carried no expected count anywhere,
   so `feedback` reporting 36 took a trip through git history to prove it was a deliberate 0.11.0
   removal and not a regression. All five now carry `# Expected:`. `tagtest-kaleido`'s header said
   **212 while the file held 223** and nothing caught it: **CountSuite reports its own tally and
   never reads the header**, and only `--predict` cross-checks headers, for the gate suites alone.
   When you add a line to a suite, change its header in the same edit.

### Not blocking, but open

- **CLOSED, and it was not what it looked like.** `CHANGELOG.md`'s 0.11.0 entry said
  `c:flours/wheat` had **6** readers and held only Kaleidoscope's flour. Both wrong (5 recipes / 6
  slots; three mods' flours). But **the stores were already right** - all ten pages verified
  2026-12-06 and none of them ever carried either error. **The repo changelog and the store
  changelog are different documents**: the player-facing text lives in `tools/changelog-current.md`
  and is the only one audited against the jars before a release, so `CHANGELOG.md` is the one that
  drifts unnoticed. The 292->94 fix landed in both; this pair landed in neither until now. Diff the
  two, or audit both. **Quote `tools/CountReaders.py`, never arithmetic** - and mind that `--slots`
  answers a different question than the default.
- Three stale `292`s fixed in the toolchain this pass (`GenPromo.java`, `GenerateBridges.ps1`,
  `cost-floors.json`). `GenerateBridges.ps1` also claimed `c:flour` was the most-read tag in the
  project; measured, it is **third** behind `c:dough` 132 and `c:crops/onion` 120. Nothing renders
  any of them, so no shipped art was ever wrong.

## 0.11.0 — the record (released 2026-12-04; was RESUME HERE until 0.12.0)

**D1-D4 are landed and PUSHED. The Phase 5 dev matrix is done and GREEN. Nothing is
published.** SapperSquad's brief: *"i would rather do a big update. i just want the time and
effort spent making sure everything works flawlessly before we publish."*

Read in this order: `docs/PHASE5-0.11.0.md` (the live suites, and the three defects found
before any boot succeeded), then `docs/DECISIONS-0.11.0.md` (D1-D4, every judgment and why),
then `docs/REFRESH-0.11.0.md` (GATE 1). Each supersedes `docs/PLAN-0.11.0.md` where they
disagree.

### Where it stands

| | modern | forge1201 |
|---|---|---|
| tag files | **109** (16 gated in 14 overlays) | **68** |
| verdicts | 44 GATE / 86 EXCLUDE / 4 rescued PASS | 21 / 64 / 25 |
| `GenerateBridges.ps1` | exit 0, **0 files drift on regeneration** | exit 0, **0 drift** |
| `AuditRoles.ps1` | exit 0, all eight counters zero | exit 0, all eight counters zero |
| jar set | 40 jars (`tools/work/jars`) | 24 jars (`tools/work/jars-1201`) |

`mod_version` is now **0.11.0**. Phase 5 changed **no payload file** - `git diff` over the
whole phase reports 0 files under `src/generated` and `src/main/resources`.

**The modern generator needs `-ExtraJarDirs 'tools\work\jars-26x'` or it exits 1.** The
forge leg needs `-Platform forge1201`, and `AuditRoles.ps1` on that leg needs
`-JarsDir 'tools\work\jars-1201'` as well - auditing a payload against the wrong jar set
reports 9 cost-floor failures that are pure artefact.

### Phase 5 dev matrix: DONE, 5 boots, 18 suites, every count documented

| boot | flags | recipes | result |
|---|---|---|---|
| 1 | (full, Cultural Delights leg) | **11,077** | all 16 suites green |
| 2 | `-PnoCulturalDelights` | 10,907 | **cooks 11/0/0** |
| 3 | `-PnoFarmAndCharm` | 10,857 | nofandc 21/0, feedback 204/0 |
| 4 | `-PnoCompatMods` | **1,291** | nofd 5/0 |
| 5 | `runGameTestServer` | - | see `docs/PHASE5-0.11.0.md` |

Boot 1: tagtest 14/0, multi 14/0, reverse 18/0, crafttest-reverse 4/0, crafttest 4/0,
addons 8/0, origins 11/0, **letsdo 51/0**, brewaqua 24/0, seedfix 10/0, collisions 17/0,
**milkshim 15/0**, feedback 204/0, **kaleido 203/0+5**, nofandc 18/3 (by design), pams 119/0.
Log scan clean: zero hits on pack.mcmeta / overlay / pantrywork_gate / pantrywork:gated /
"Failed to load" / "Missing data pack" / "Tried to load invalid", and the only two
"Couldn't load tag" lines are the documented KC-without-Quark pair.

`milkshim 15/0` closes the `c:milk` question the last resume point flagged: its definer
swapped *inside* this release and it is now live-proven.

### Phase 5 release side: 24 of ~27 boots DONE and GREEN (2026-12-03)

**The gate suites are re-cut and the whole modern release matrix is booted.** `docs/PHASE5-0.11.0.md`
section 7 is the record. Jars are built, verified and staged in `dist/0.11.0`:

| leg | SHA-1 | roster |
|---|---|---|
| `pantrywork-0.11.0.jar` | C72D7EADB6AB79978FF1EA9F6DA8143417648AD3 | 25 |
| `-fabric` | 4D3099A251A6E41631426CB5F6A8A23381678C60 | — |
| `-fabric-mc26` | 715B172E13EA4221C086680F27FFC327AEAACEA5 | — |
| `-neoforge-mc26` | 2457E25EDBA7ACAA5ECE6E722A51ADD1C48DCD5B | 12 |
| `-forge-mc1201` | 6EDAE1DCCC746E612A92349DB205B9466268EFC6 | 22 |

149 payload files on the four 1.21/26.x jars (byte-identical to each other and to src), 108 on the
Forge jar. **Every count below was predicted statically BEFORE booting and every boot matched.**

neo-server-1211 (13 boots): solo neo26 5/0 + nofd 4/1 (the cake line, by design); S1-S4 each
gates **19/0+7** plus s1 7/0+4, s2 15/0+4, s3 18/0+1, s4 9/0+1; **s5 16/0+6**, **s6 39/0+5**,
**s7 21/0+4**, s8 19/0+3, s9 20/0+3, s10 7/0+3, **s11 16/0+3**, s12 27/0+3.
Fabric (5 harnesses): fabric-server / -12110 / -2612 / -262 each tagtest-fabric 7/0 +
fabric-gates **22/0+10**; -12111 tagtest-fabric-fd **7/0**. No-Fabric-API boot: refused, "Mod
resolution failed", no world created, harness restored.
neo-server-2612: compat 7/0, neo26-gates 7/0+12, solo 5/0. neo-server-262: compat262 5/0,
**neo26-feedback 36/0**, neo26-gates 7/0+12, solo 5/0.
Log scans clean on all 24 - zero hits on pack.mcmeta / overlay / pantrywork_gate /
pantrywork:gated / "Failed to load" / "Missing data pack" / "Tried to load invalid", and the only
"Couldn't load tag" lines are the documented KC-without-Quark pair on S9 and S10.

**New drivers - use them, do not hand-boot.** `tools/boot-neo1211.ps1 -Scenario S7`,
`tools/boot-harness.ps1 -Harness fabric-server [-Solo|-NoFabricApi]`. Both take the jar list and
the per-line JDK/classifier from `tools/gate-scenarios.json`; `-Solo`/`-NoFabricApi` restore the
harness in a `finally` block.

### Forge 1.20.1: DONE. solo 50/0, compat 348/0, control proves the baseline

Its two suites are GENERATED and were last derived against the 0.10.0 payload, three payload
commits earlier, so both halves were re-derived (`tools/testpack-1201/data` deleted first;
`write_pack` is additive). The existence pass rejected 15 of 190 candidates as belonging to mods
not in the boot. **compat went 338 -> 348 assertions** (337 positive / 11 negative) over 84 tags.

**`KNOWN_ABSENT` in `GenForge1201Suites.py` was one entry short** and the first compat boot came
back 347/1 naming it. That list declares the GATE-dropped entries this line deliberately does not
deliver - 1.21 ships the condition as a pack overlay and **pack format 15 has no overlays**, so a
gated entry is dropped rather than conditional. It held four doughs; `anvilcraft:dough` is the
fifth, same gate (`pantrywork_gate_9`), added by D2 after the list was written. The payload was
right, so the fix was a declaration: the assertion flipped positive -> negative, which is what
that list is for. **A new GATEd entry on a tag that appears in KNOWN_ABSENT needs a line there.**

**FORGE BASELINE IS NOW 32 ERRORS, NOT 31.** `-Scenario control` (same 20 jars, Pantrywork
removed) produced a **byte-identical error set**, 32 for 32, with 0 ERROR/FATAL lines naming us in
any of the three scenarios. The 32nd is **`anvilcraft:lase_can_pass_though`** - AnvilCraft's own
tag, misspelled twice in its own id, listing references that do not resolve. A laser/block tag,
not a food tag; no Pantrywork tag references it. Baseline on any Forge boot carrying AnvilCraft.

### 0.11.0 IS PUBLISHED AND COMPLETE ON BOTH STORES (2026-12-04)

Five files, summary, description, gallery and source link, on Modrinth **and** CurseForge.
Nothing is outstanding. `docs/PHASE6-0.11.0.md` is the record; `docs/PHASE5-0.11.0.md` is the boot
matrix. Next release starts from the open `c:flours/wheat` finding below.

**The only step that still needs a person is uploading images to CurseForge** - with the *Add
media* dialog open the page contains **no `input[type=file]` at all** and
`window.showOpenFilePicker` is present, so `file_upload` has nothing to target, and the 0.9.0 pass
already proved synthetic drops do nothing (27 DragEvents across 9 targets). Third release running.
Everything else on both stores is scriptable from here.

**After a human uploads, the captions need checking** - they came up as "25 mods" and "Banner"
against Modrinth's "Twenty-five mods bridged" and "One cheese. Every recipe.", which is live
cross-store drift. Fixed from here; all five captions now match on both stores. The CF media
editor opens on the image you clicked, the Title input's reported bounding box is **off by ~22px**
(click, then assert `document.activeElement` before typing), select with `ctrl+End` +
`ctrl+shift+Home` never `ctrl+a`, and **Apply needs the button's own `.click()`** - it then says
"Edit successful" and leaves the dialog open.

**The CF banner claim is closed.** It read "NeoForge & Fabric" from 0.10.0 until now, on a project
whose Forge 1.20.1 file had reached 757 downloads; it now reads "NeoForge, Fabric & Forge".
Verified by downloading it from the CDN and looking at it - **CF re-encodes images on upload, so a
live SHA-1 never matches `promo/`.**

**Two CurseForge drifts were found and fixed during the publish**, both of the kind only a
deliberate check catches:
- **A whole paragraph was missing since 0.10.0.** CF's "Verified, not assumed" section jumped from
  its opening paragraph straight to the closer - the entire Forge 1.20.1 verification paragraph was
  absent. The full replace restored it. This is the argument against "edit CF surgically" as a
  blanket rule: a per-line edit preserves a gap like that forever. Generate the unwrapped body with
  `tools/ExtractStoreCopy.py --description --unwrapped` instead.
- **The Source tab claimed "The source code is not publicly available"** while Modrinth linked the
  public repo. Now GitHub + `SapperSquad/Pantrywork`. **Check that tab every release.**

**CurseForge replaced react-mde with TipTap/ProseMirror**, so every note about "the Markdown-mode
textarea" is dead - there are no textareas on that page now. `PUBLISHING.md` has the working
method under "How the stores were actually driven at 0.11.0".

**The three audit items are done** (roster 24 -> 25 everywhere, MrCrayfish named, the Create
"needs a library" claim corrected in the new changelog), and the audit found two more things:

- **A fourth claim that was false when published.** "84 tag files in all, the other ten being
  canonical `c:foods/*` leaves" has never described any shipped jar - it is 74+10 arithmetic, while
  the real totals are 111 / 113 / 111 across 0.8.0-0.11.0. The *dialect* half of that sentence was
  measured correctly every time. A number maintained by incrementing is not a measured number.
- **A real missed bridge, fixed in this release.** `culturaldelights:cooking_oil` was absent from
  the hand-authored `kaleidoscope_cookery:oil` (gates 225 wok recipes) and `rusticdelight:cooking_oil`,
  though the generator had already admitted it to `c:cookingoil` and `c:olive_oils`. See below.

Standing store rules: `PUBLISHING.md` copy ships in the same pass as the changelog, and every
Modrinth change lands on CurseForge in the same pass - the stale CF banner is what happens when the
second half slips.

### Hand-authored foreign-namespace tags are the only unguarded part of the payload

Three tags are written by hand in other mods' namespaces, because those mods read their own tag in
code rather than a shared one: `kaleidoscope_cookery:oil` (the wok, **225 recipes**),
`rusticdelight:cooking_oil` (10 readers) and `origins:meat` (the diet predicate). No generator
refreshes them.

**Every other guard asks whether an entry that IS present is justified; none can ask whether one is
MISSING**, because an absence leaves nothing to inspect. That is how Cultural Delights 0.19.8's new
cooking oil - recipe byte-identical to Cook's Collection's, which was already in both tags - got
left out while the generator correctly bridged it into `c:cookingoil` and `c:olive_oils`.
`docs/PLAN-0.11.0.md` had flagged the follow-up in as many words ("needs a cost AND a look at
whether it joins the wok tag we write"); the cost was derived and the tag question was missed.

**`tools/CheckHandTags.py` now closes it** - set-checks each hand tag against the generated `c:`
family it mirrors, requires every gap to be declared with a reason, and fails on a new hand tag the
table does not know about. Mutation-proven against the pre-fix payload. Run it with the other
static checks; it is cheap.

The fix itself: two lines, then `GenerateBridges.ps1 -Platform forge1201` to re-mirror the hand
layer (verdicts came back identical at 21/64/25, which proves only the hand layer moved), then a
rebuild. `AuditRoles.ps1` went 682 -> 684 routes with 44 GATE unchanged, so the new entries were
cost-checked like any other. `tagtest-kaleido.txt` carries the four new assertions and runs
**207/0+5**, up from 203 - on the DEV boot, because Cultural Delights cannot boot the release
harness (floor 21.1.247 vs the deliberate 21.1.241 pin) and CD 0.19.8 declares Cook's Collection
incompatible, so those two are proved on separate dev boots.

### The gate re-cut (done; here for the index)

**`tagtest-gates.txt` and `tagtest-gates-s1..s12.txt` are stale, and they BLOCK the whole
release harness** - S1-S12 are what that harness runs. Three separate reasons:

1. **The overlays renumbered.** Numbers are assigned in sorted gate-key order, so AnvilCraft
   joining created a new alphabetically-first key (`_1 = anvilcraft|create`) and shifted
   everything. The documented table is off by one from `_1` on. Section 2 of
   `docs/PHASE5-0.11.0.md` has the re-derived table.
2. **Every scenario pins jar versions that moved** - FD 1.3.2, Meadow 1.4.8, H&H 1.3.4,
   KC 1.6.0, F&C 1.1.23, OTBWG 2.6.2, OTTYG 5.3.4.
3. **S7 is invalid.** It exists to prove the flour gate open "with Kaleidoscope Cookery as
   the ONLY rescuer", and KC 1.7.0 moved its flour to `c:flours/wheat`, so it is no longer a
   `c:flour` definer or rescuer at all.

Then the release harnesses, whose `mods/` folders all still hold 0.10.0-era jars and
`pantrywork-0.9.0`: `tools/neo-server-1211`, the two 26.x harnesses, the five Fabric
harnesses, the no-Fabric-API boot, and the Forge 1.20.1 leg via `tools/forge-server-1201` +
`tools/boot-forge1201.ps1` (**needs JDK 21**, not the machine default).

**Two mods can no longer boot `tools/neo-server-1211` at all** (it is pinned to 21.1.241 on
purpose, so the release jar is proven on an older build players run): Cultural Delights
(floor 21.1.247) as before, and now **Bountiful Fares**, because NexusLib 1.2.2 raised its
floor to 21.1.243.

### Boot mechanics, learned the hard way this pass

- **`tools/rcon.ps1` and `CountSuite.ps1` need `powershell -ExecutionPolicy Bypass -File`**;
  plain `-File` dies with "running scripts is disabled on this system".
- Stop a server with `tools/rcon.ps1 -Command stop`, never by killing java broadly.
- Booting `tools/neo-server-1211` by hand: use the **`win_args.txt`** argfile, not
  `unix_args.txt`, which uses `:` as its classpath separator and dies with
  `InvalidPathException: Illegal char <:>`.
- If Gradle fails with "Failed to clean up stale outputs" or "Unable to delete directory"
  (it did on three different tasks in a row), clear `.gradle/buildOutputCleanup` and then
  `build/` wholesale. `dist/` already holds every jar that was in `build/libs`.
- **`gradlew runServer -PnoCulturalDelights` is new** and is not a convenience flag: it is
  the only way to boot Cook's Collection, because Cultural Delights 0.19.8 declares it
  `incompatible` for `*`. See below.

### The two findings that most change how the project works

1. **A cost floor governs only what PANTRYWORK adds.** Farm & Charm 1.1.30 adopted the
   `c:foods/*` convention wholesale (47 tags added, 39 shared) and files `roasted_chicken`
   in `c:foods/cooked_meat` and `farmers_bread` in `c:foods/bread` itself - both of which
   Pantrywork's floors and a standing `never=` had deliberately kept out. A tag is a union
   and a mod's own entry cannot be withdrawn. **So an assertion about a `c:*` tag is a
   statement about the GAME, not about our judgment; to test the judgment, assert on
   `pantrywork:bridged/*`.** `tagtest-letsdo.txt` now does both.
2. **Upstream is starting to do what Pantrywork does.** F&C above is the clearest case. This
   is worth watching release over release: it changes what the store copy can claim.

### OPEN, and the best candidate for the next payload pass

**`c:flours/wheat` is bridged in neither direction** - proven in-game on boot 2, not
inferred. Kaleidoscope Cookery 1.7.0 moved its flour there from `c:flour`, and the
generator's flour category does not discover that path, so `kaleidoscope_cookery:flour`
reaches **none** of `c:flour` / `c:flours` / `c:foods/flour` (**94 reader recipes** on
`c:flour`, 106 across the family), while
`c:flours/wheat` itself has **6 readers** - 4 in Create 6.0.10, 2 in KC - and contains only
KC's own flour, so none of Pantrywork's five other flours arrive. Both halves are exactly
what Pantrywork exists to fix, and the cost is already measured
(`kaleidoscope_cookery:flour` = 1 wheat). The safe half of the fix is adding `flours/wheat`
as a *discovery* source, which cannot tighten anything because floors come from definers and
KC defines no `c:flour`. Emitting *into* `c:flours/wheat` needs per-item judgment - the
family is not uniformly wheat (`hearthandharvest:corn_meal`). Deliberately not done inside
Phase 5: it is a payload change needing its own regeneration, its own GATE 2 diff on both
legs, and a re-run of the suites above. Section 4 of `docs/PHASE5-0.11.0.md`.

### Then Phase 6, and three audit items found during the D-pass

- **The store copy claims Create has never been booted "for want of a library". That is
  false** - Create bundles flywheel, Ponder, Registrate and mixinextras via jarjar and its
  only other dependency, `jei`, is optional. Same class of error as the 0.8.0 "Farmer's
  Delight has cheese" finding, which sat live on both pages from 0.1.0.
- Name **"MrCrayfish's Furniture Mod: Refurbished"** properly - the jar's own `displayName`.
  The string "MrCrayfish" appears zero times in the store copy, on a page with 784 comments.
- Roster count moves **24 -> 25** (AnvilCraft): the summary, gallery 4's `FOOD_MOD_COUNT`,
  and the mod list all need it.

Plus the standing store rules: `PUBLISHING.md` copy ships in the same pass as the changelog,
and every Modrinth change lands on CurseForge in the same pass.

### Still open and NOT release work

- The CurseForge banner is **still** the stale "NeoForge & Fabric" image, while the Forge
  file sits at 673 downloads on that page. Manual upload.
- Four CurseForge comments are owed replies - three asked for things that have already
  shipped.
- A `Matcha Flavored` compat request is unresolved (needs a CurseForge lookup).
- `dist/0.10.0/` only ever got the forge-mc1201 jar; the three 1.21.x/26.x 0.10.0 jars were
  never staged there.
- **Deliberate cleanup left undone:** `platformFloors.forge1201.items` still carries
  `hearthandharvest:cheese_slice`, `goat_cheese_slice` and `raisin_cookie`, now redundant
  with identical base costs. Removing them is correct but must be done against a
  byte-identical Forge payload to prove it changes nothing, so it wants its own pass.
- **Cloth Config is required by nothing** in the modern jar set since Fish of Thieves
  21.1.3.1 moved to YACL. Kept on the classpath because it has always booted; dropping it is
  a jar-set change needing its own regeneration pass.

### Tools - use these, do not re-invent them

- `tools/CheckDevClasspath.py` - **NEW in Phase 5.** Proves `build.gradle`'s pinned jar paths
  all exist, that no mod is pinned twice, and that `farmers_delight_version` resolves the
  same FD the jar set holds. It exists because build.gradle had drifted 13 jars behind the
  measurement base, and Gradle's `files()` silently drops a missing path - so a dev boot
  would have run with 13 mods absent and read as clean. Mutation-tested on all four faults.
- `tools/CheckJarSet.py` - duplicate mod ids, unsatisfied dependency floors, and **since
  Phase 5 mutually exclusive mods**. Modern now exits 1 naming the Cultural Delights /
  Cook's Collection pair; forge1201 reports exactly the 7 known section 5.3 gaps.
- `tools/TagDiff.py` - diff one mod's item-tag graph between two builds. **Always pass
  `--dialect`**: a unioned diff hid nine Vinery tags relocating plural -> singular.
- `tools/VerifyReach.py` - proves every item a diff removed is still reached, by reading the
  jars in a second implementation. Its docstring records three traps in reading a git diff
  programmatically.
- `-JarsDir` on **both** `GenerateBridges.ps1` and `AuditRoles.ps1` - generate from and audit
  against a parked jar set without renaming directories.
- `tools/work/jars-0100` and `jars-1201-0100` - the reconstructed 0.10.0 sets. Keep them:
  they answer "did we break it or did upstream move?" in one run, and did so twice this pass.

### The rule the release keeps proving

**A fact measured from one leg's jar is a fact about that jar, not about the mod.** Three
mods disagree across the legs about which tags they even define (Farm & Charm 1.1.30 vs
1.0.14, Create 6.0.10 vs 6.0.8, AnvilCraft 1.5.5 vs 1.4.0), and `docs/TAXONOMY.md` has at
least one claim that is true of the old jar and false of the new one. Name the jar.

## Roster member: AnvilCraft — ON THE ROSTER since 0.11.0 (D2)

> **This heading used to read "candidate ... NOT bridged", and the paragraph below still reads as
> if nothing about AnvilCraft were in any payload. That is no longer true.** D2 put it on the
> roster in both jar sets, bridged its three chocolates, its cream and its flour, and boot-tested it
> on `tools/neo-server-1211`. See `docs/DECISIONS-0.11.0.md` under D2 for what landed and the nine
> `platformFloors` entries the two jars needed. The measurement below is still useful history, but
> note one claim in it is now wrong on the modern leg: AnvilCraft **1.5.5 has dropped plain
> `c:flour`** and moved to `c:foods/flour`; only the 1.20.1 jar (1.4.0) still dual-publishes.

SapperSquad relayed player feedback: AnvilCraft "has a bunch of incompatible food items, like the
chocolate bar and flour". Measured before believing it. **Nothing about AnvilCraft is in any payload
or any store claim** — this is the note that makes the next pass cheap.

Modrinth `vuISAWPc`, **163,834 downloads** (more than most of the current roster), and it lists
itself under the `food` category. It would be the first candidate that covers **both** live lines:

| line | latest release | fetched and scanned |
|---|---|---|
| 1.20.1 **forge** | 1.4.0 | `34e1e11a6acfc51572fc7c6a8d311fd9aebf1eaa`, 5,073,510 bytes |
| 1.21.1 neoforge | 1.5.5 | `813a0e5c8335b05930ae816311f47ddcb59a64dd`, 7,573,925 bytes |
| 26.1.2 neoforge | **no release** — alpha snapshots only | not scanned |

It is a tech mod with a food corner: flour, dough, cream, three chocolate bars, cocoa butter,
creamy bread roll, beef mushroom stew, cakes. 213 tag files on 1.21.1 (142 `c:`), 169 on 1.20.1
(97 `forge:` + 53 `c:`, dual-published).

**It tags better than the feedback suggests, and the gap is ours, not theirs.** Its flour and dough
reach `c:foods/flour` / `c:flour/wheat` and `c:foods/dough` / `c:dough/wheat` on 1.21.1, and the
`forge:` equivalents on 1.20.1. What has no home is **chocolate and cream**, and that is because
**Pantrywork bridges neither family on any platform** — three roster mods already ship chocolate in
three non-intersecting tags. The measurement, the hazards (cocoa butter is not dairy butter;
`anvilcraft:oil` is machine oil and must never reach the wok tag) and the three-way flour spelling
split are written up in `docs/TAXONOMY.md` under "Known gap: chocolate and cream are unbridged on
every platform".

Its own recipes read `c:foods/dough` in 4 slots, so there is inbound value too.

If it is added, it is a **roster change**: read its recipes for costs, derive floors per platform,
re-run both generator phases and both suites, and the roster counts move (24 → 25 on 1.21.1,
21 → 22 on Forge) in the summary, gallery 4's `FOOD_MOD_COUNT` and the mod list. Jars are in
`tools/work/anvilcraft-1106/` if still present; otherwise re-fetch from the hashes above.

## Promo art

`java tools/GenPromo.java` regenerates everything in `promo/` (icon,
banner, four gallery cards) from code + the real item textures in
`tools/work/tex/` (extracted from the compat jars and the vanilla client jar:
`assets/<ns>/textures/item/<name>.png` saved as `<ns>__<name>.png`, vanilla and
the original set unprefixed, e.g. `porkchop.png`; re-extract if missing). Same
philosophy as ReelRivals' GenCards.java: art with content claims must be
regenerable, never a source-less PNG. ASCII-only file. Claims baked into art:
- gallery 4 (`galleryRoster`) is the supported-mod roster. Its headline is
  derived from `FOOD_MOD_COUNT`, and the render throws if the roster disagrees.
- gallery 2 (`galleryCraft`) shows one cross-mod craft, which must be a craft a
  suite actually performs (0.7.0: tagtest-reverse.txt Craft B). Cost-floor
  changes can make it untrue; 0.7.0's did. Its headline counts the mods in that
  craft, and vanilla is not a mod ("Three mods and vanilla. One sandwich.").
- `fitOrFail` throws when text is wider than its space. Still Read every PNG
  after regenerating: a label collision shipped once.

## Gotchas

- **KNOWN HARNESS BASELINE, ADDED 0.8.0: Kaleidoscope Cookery logs a missing-tag-reference
  ERROR on every boot without Quark.** Its own
  `data/kaleidoscope_cookery/tags/item/cookery_mod_items.json` and
  `data/carryon/tags/block/block_blacklist.json` list nine Quark-only ids
  (`kaleidoscope_cookery:kalc/quark/{chair,table,cook_stool}_{azalea,ancient,blossom}`) as bare
  REQUIRED strings, not `{"id": …, "required": false}`. Nothing here is Pantrywork's and nothing
  we ship touches it — it is upstream's own rule-1 violation. Treat those lines as baseline on **any
  boot that loads Kaleidoscope Cookery** — the dev boots and gate scenarios S7, S9 and S10, not just
  the dev log — alongside the existing baseline (Fish of Thieves missing translations,
  mixin refmaps, Origins `stacking_effect` decode, "Not all defined tags … c:tools/knives" and the
  twilightforest biome tag, offline mode). The matching MappedRegistry "Not all defined tags …
  cookery_mod_items" line is part of the same baseline. Any OTHER tag-loading line is a real finding.
- **KNOWN HARNESS BASELINE, ADDED 0.8.0, DEV BOOT ONLY: RecipeManager "Parsing error loading recipe
  `brewinandchewin:pizza_from_dough`" with a stack trace.** Measured to its source:
  `cookscollection-0.6.1.jar` ships `data/brewinandchewin/recipe/pizza_from_dough.json` naming the
  item `farmersdelight:dough`, which Farmer's Delight renamed to `wheat_dough` after 1.20. It is
  Cook's Collection's own compat recipe, exact item ids only — no tag and no Pantrywork file is
  involved. It fires only where Brewin' & Chewin' is also loaded, which is the dev boots alone (no
  gate scenario carries B&C, S6's Cook's Collection included), so on a release boot this line
  appearing at all would be a finding.
- **Fabric harness baseline:** every Fabric boot log carries FD Refabricated's own WARNs — loot-table
  validation ("Unknown loot table called `farmersdelight:chests/fd_*`" on ~15 vanilla chest tables,
  and `croptopia:gameplay/fishing` where Croptopia is loaded) and client-mixin targets missing on a
  dedicated server (`refabricated.GuiGraphicsAccessor`, `GhostSlotsInvoker`, `GuiMixin`). Upstream's,
  dedicated-server-only, nothing to do with Pantrywork — do not chase them when scanning a Fabric log
  (read 2026-10-06 in `tools/fabric-server*/logs/latest.log`).
- `pantrywork:test/universal_sandwich` (recipe) is dev-only tooling for the
  crafter tests — REMOVE before any release.
- All cross-mod tag/item references must be `{"id": …, "required": false}`;
  the `-PnoCompatMods` boot is the regression test for that. Wipe
  `run/world` before that boot: leftover test chests holding modded items
  log a spurious (harmless) "Tried to load invalid item" ERROR that makes
  the log scan look dirty.
- Never make dialect tags reference canonical tags (cycle risk) — see
  TAXONOMY.md "one-directional". The only refs the generator writes into dialect
  tags point at our own `pantrywork:gated/*` item lists.
- Never add a hand-authored ref from a canonical tag to a dialect tag that holds an
  item below the canonical tag's floor: route it through a judged `pantrywork:bridged/*`
  enumeration (forwardSanitized in the generator). AuditRoles check 7 fails otherwise.
- 1.21.1 data layout: `tags/item` and `recipe` (singular), ingredient
  format `{"tag": "…"}` (the string `#` form is 1.21.2+).
